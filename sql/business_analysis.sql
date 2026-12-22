BEGIN ISOLATION LEVEL REPEATABLE READ;

-- =====================================================
-- SwiftMargin | Business Performance Analysis
-- Reporting period: January to March 2026
-- =====================================================

-- 1. Prevent accidental report overwrite

DO $$
DECLARE
    f TEXT;
BEGIN
    IF current_database() <> 'swiftmargin' THEN
        RAISE EXCEPTION 'Select the swiftmargin database';
    END IF;

    PERFORM pg_advisory_xact_lock(410026);

    FOREACH f IN ARRAY ARRAY[
        'store_performance.csv',
        'order_cost_analysis.csv',
        'inventory_wastage_analysis.csv'
    ]
    LOOP
        IF (pg_stat_file(
            'D:/SwiftMargin/reports/' || f, true
        )).size IS NOT NULL THEN
            RAISE EXCEPTION
                'Export stopped. File already exists: %', f;
        END IF;
    END LOOP;
END $$;


-- 2. Order profitability and delivery cost analysis
-- One row per delivered order

CREATE TEMP TABLE sm_orders ON COMMIT DROP AS

WITH q AS MATERIALIZED (
    SELECT
        order_id,
        store_id,
        business_date,
        gross_product_sales,
        discount,
        net_revenue,
        cogs,
        delivery_fee,
        packing_cost,
        distance_km,
        delivery_cost,
        contribution,
        is_negative_contribution,

        discount / NULLIF(gross_product_sales, 0)
            AS discount_rate

    FROM analytics.order_economics

    WHERE business_date BETWEEN
        DATE '2026-01-01' AND DATE '2026-03-31'
),

cutoff AS MATERIALIZED (
    SELECT
        PERCENTILE_DISC(0.90)
        WITHIN GROUP (ORDER BY delivery_cost) AS p90

    FROM q
)

SELECT
    q.*,
    p90,

    delivery_cost >= p90 AS high_cost,

    CASE
        WHEN distance_km <= 2 THEN '0-2 km'
        WHEN distance_km <= 4 THEN '>2-4 km'
        ELSE '>4 km'
    END AS distance_band,

    CASE
        WHEN discount_rate IS NULL THEN 'Undefined'
        WHEN discount = 0 THEN '0%'
        WHEN discount_rate <= 0.05 THEN '>0-5%'
        WHEN discount_rate <= 0.10 THEN '>5-10%'
        ELSE '>10%'
    END AS discount_band

FROM q
CROSS JOIN cutoff;


-- 3. Store profitability, ranking and productivity
-- One row per store

CREATE TEMP TABLE sm_stores ON COMMIT DROP AS

WITH daily AS (
    SELECT
        store_id,
        COUNT(*) AS store_days,
        SUM(open_store_day) AS open_days,
        SUM(delivered_orders) AS orders,
        SUM(net_revenue) AS net_revenue,
        SUM(delivery_cost) AS delivery_cost,
        SUM(contribution) AS contribution,
        SUM(inventory_wastage_cost) AS waste_cost,
        SUM(fixed_cost) AS fixed_cost,
        SUM(store_operating_profit) AS operating_profit

    FROM analytics.store_daily

    WHERE business_date BETWEEN
        DATE '2026-01-01' AND DATE '2026-03-31'

    GROUP BY store_id
),

flags AS (
    SELECT
        store_id,

        COUNT(*) FILTER (WHERE high_cost)
            AS high_cost_orders,

        COUNT(*) FILTER (WHERE is_negative_contribution)
            AS loss_orders

    FROM sm_orders

    GROUP BY store_id
)

SELECT
    d.*,
    s.area,
    s.city,

    COALESCE(f.loss_orders, 0) AS loss_orders,

    COALESCE(f.high_cost_orders, 0)
        AS high_cost_orders,

    ROUND(orders / NULLIF(open_days, 0), 2)
        AS orders_per_open_day,

    ROUND(contribution / NULLIF(orders, 0), 2)
        AS contribution_per_order,

    ROUND(delivery_cost / NULLIF(orders, 0), 2)
        AS delivery_cost_per_order,

    operating_profit < 0 AS loss_store,

    DENSE_RANK() OVER (
        ORDER BY net_revenue DESC
    ) AS revenue_rank,

    DENSE_RANK() OVER (
        ORDER BY operating_profit DESC
    ) AS profit_rank,

    DENSE_RANK() OVER (
        ORDER BY waste_cost DESC
    ) AS waste_rank

FROM daily d

JOIN raw.stores s USING (store_id)

LEFT JOIN flags f USING (store_id);


-- 4. Inventory wastage analysis
-- One row per store-product pair with recorded wastage

CREATE TEMP TABLE sm_waste ON COMMIT DROP AS

WITH pairs AS (
    SELECT
        w.store_id,
        w.product_id,
        p.product_name,
        p.category,

        COUNT(*) AS waste_records,

        SUM(w.units_wasted) AS units_wasted,

        SUM(w.units_wasted * p.unit_cost)
            AS waste_cost,

        SUM(SUM(w.units_wasted * p.unit_cost))
            OVER (PARTITION BY w.product_id)
            AS product_total

    FROM raw.wastage w

    JOIN raw.products p USING (product_id)

    WHERE w.business_date BETWEEN
        DATE '2026-01-01' AND DATE '2026-03-31'

    GROUP BY
        w.store_id,
        w.product_id,
        p.product_name,
        p.category
)

SELECT
    store_id,
    product_id,
    product_name,
    category,
    waste_records,
    units_wasted,
    waste_cost,

    DENSE_RANK() OVER (
        ORDER BY product_total DESC
    ) AS product_rank,

    DENSE_RANK() OVER (
        PARTITION BY store_id
        ORDER BY waste_cost DESC
    ) AS local_rank

FROM pairs;


-- 5. Validate financial totals before exporting

DO $$
BEGIN

    IF (
        SELECT ARRAY[
            COUNT(*),
            COUNT(DISTINCT order_id),
            SUM(net_revenue),
            SUM(contribution),
            SUM(delivery_cost),
            SUM(gross_product_sales),
            SUM(cogs),
            SUM(discount),
            SUM(delivery_fee),
            SUM(packing_cost)
        ]
        FROM sm_orders
    ) IS DISTINCT FROM ARRAY[
        100000, 100000, 44597951, 4228562,
        3987543, 46236904, 35631525,
        2786021, 1147068, 750321
    ]::NUMERIC[]

    OR (
        SELECT ARRAY[
            COUNT(*),
            SUM(store_days),
            SUM(open_days),
            SUM(orders),
            SUM(net_revenue),
            SUM(contribution),
            SUM(delivery_cost),
            SUM(waste_cost),
            SUM(fixed_cost),
            SUM(operating_profit)
        ]
        FROM sm_stores
    ) IS DISTINCT FROM ARRAY[
        12, 1080, 1074, 100000,
        44597951, 4228562, 3987543,
        454033, 3033000, 741529
    ]::NUMERIC[]

    OR (
        SELECT ARRAY[
            SUM(waste_records),
            SUM(waste_cost)
        ]
        FROM sm_waste
    ) IS DISTINCT FROM ARRAY[
        2584, 454033
    ]::NUMERIC[]

    THEN
        RAISE EXCEPTION
            'Quarterly reconciliation failed. No exports written.';
    END IF;

END $$;


-- 6. Export business reports

COPY (
    SELECT *
    FROM sm_stores
    ORDER BY profit_rank, store_id
)
TO 'D:/SwiftMargin/reports/store_performance.csv'
WITH (FORMAT CSV, HEADER);


COPY (
    SELECT *
    FROM sm_orders
    ORDER BY contribution, order_id
)
TO 'D:/SwiftMargin/reports/order_cost_analysis.csv'
WITH (FORMAT CSV, HEADER);


COPY (
    SELECT *
    FROM sm_waste
    ORDER BY store_id, local_rank, product_id
)
TO 'D:/SwiftMargin/reports/inventory_wastage_analysis.csv'
WITH (FORMAT CSV, HEADER);


-- 7. Business summary for pgAdmin

SELECT
    COALESCE(
        distance_band,
        discount_band,
        'Quarter'
    ) AS segment,

    COUNT(*) AS orders,

    MIN(p90) AS p90_cost,

    COUNT(*) FILTER (
        WHERE delivery_cost = p90
    ) AS tied_at_p90,

    COUNT(*) FILTER (
        WHERE high_cost
    ) AS high_cost_orders,

    COUNT(*) FILTER (
        WHERE is_negative_contribution
    ) AS loss_orders,

    ROUND(
        100.0 * AVG(is_negative_contribution::INT), 2
    ) AS loss_pct,

    ROUND(AVG(delivery_cost), 2)
        AS avg_delivery_cost,

    ROUND(AVG(contribution), 2)
        AS contribution_per_order

FROM sm_orders

GROUP BY GROUPING SETS (
    (),
    (distance_band),
    (discount_band)
)

ORDER BY
    GROUPING(distance_band) + GROUPING(discount_band) DESC,
    GROUPING(distance_band),
    segment;

COMMIT;