BEGIN;

-- 1. Verify data quality using existing constraints
DO $$
BEGIN
    IF ARRAY[
        (SELECT COUNT(*) FROM raw.stores),
        (SELECT COUNT(*) FROM raw.products),
        (SELECT COUNT(*) FROM raw.store_days),
        (SELECT COUNT(*) FROM raw.orders),
        (SELECT COUNT(*) FROM raw.order_items),
        (SELECT COUNT(*) FROM raw.wastage)
    ] <> ARRAY[12,60,1080,100000,324308,2584]::BIGINT[]
    THEN
        RAISE EXCEPTION 'Incorrect source row counts';
    END IF;

    -- Six primary keys, six foreign keys and ten CHECK constraints
    IF (
        SELECT ARRAY[
            COUNT(*) FILTER (WHERE contype = 'p'),
            COUNT(*) FILTER (WHERE contype = 'f'),
            COUNT(*) FILTER (WHERE contype = 'c')
        ]
        FROM pg_constraint
        WHERE convalidated
          AND conrelid IN (
              'raw.stores'::regclass, 'raw.products'::regclass,
              'raw.store_days'::regclass, 'raw.orders'::regclass,
              'raw.order_items'::regclass, 'raw.wastage'::regclass
          )
    ) <> ARRAY[6,6,10]::BIGINT[]
    THEN
        RAISE EXCEPTION 'Required constraints are missing';
    END IF;

    IF (
        SELECT COUNT(*) FROM information_schema.columns
        WHERE table_schema = 'raw'
          AND table_name IN (
              'stores','products','store_days',
              'orders','order_items','wastage'
          )
          AND is_nullable = 'NO'
    ) <> 27
    THEN
        RAISE EXCEPTION 'Required NOT NULL constraints are missing';
    END IF;

    -- Check invalid dates, closed-day orders and orders without items
    IF EXISTS (
        SELECT 1 FROM raw.store_days
        WHERE business_date NOT BETWEEN '2026-01-01' AND '2026-03-31'
    ) OR EXISTS (
        SELECT 1 FROM raw.orders o
        JOIN raw.store_days s USING (store_id, business_date)
        WHERE NOT s.is_open
    ) OR EXISTS (
        SELECT 1 FROM raw.orders o
        WHERE NOT EXISTS (
            SELECT 1 FROM raw.order_items i
            WHERE i.order_id = o.order_id
        )
    ) OR EXISTS (
        SELECT 1 FROM raw.stores
        WHERE store_id ~ '^[[:space:]]*$'
           OR area ~ '^[[:space:]]*$'
           OR city ~ '^[[:space:]]*$'
    ) OR EXISTS (
        SELECT 1 FROM raw.products
        WHERE product_id ~ '^[[:space:]]*$'
           OR product_name ~ '^[[:space:]]*$'
           OR category ~ '^[[:space:]]*$'
    ) OR (
        SELECT COUNT(*) FROM raw.store_days WHERE is_open
    ) <> 1074
    THEN
        RAISE EXCEPTION 'Data quality validation failed';
    END IF;

    RAISE NOTICE 'Data quality checks passed';
END $$;


-- 2. Create analytics schema
CREATE SCHEMA IF NOT EXISTS analytics;


-- 3. Order-level revenue, costs and contribution
CREATE OR REPLACE VIEW analytics.order_economics AS
WITH items AS (
    SELECT
        i.order_id,
        COUNT(*) AS item_lines,
        SUM(i.quantity) AS units_sold,
        SUM(i.quantity * p.unit_price) AS gross_product_sales,
        SUM(i.quantity * p.unit_cost) AS cogs
    FROM raw.order_items i
    JOIN raw.products p USING (product_id)
    GROUP BY i.order_id
),
economics AS (
    SELECT
        o.order_id, o.store_id, o.business_date, o.distance_km,
        i.item_lines, i.units_sold, i.gross_product_sales,
        o.discount,
        i.gross_product_sales - o.discount AS net_product_sales,
        o.delivery_fee,
        i.gross_product_sales - o.discount + o.delivery_fee AS net_revenue,
        i.cogs, o.delivery_cost, o.packing_cost,
        i.gross_product_sales - o.discount + o.delivery_fee
            - i.cogs - o.delivery_cost - o.packing_cost AS contribution
    FROM raw.orders o
    JOIN items i USING (order_id)
)
SELECT *, contribution < 0 AS is_negative_contribution
FROM economics;


-- 4. Daily store profitability
CREATE OR REPLACE VIEW analytics.store_daily AS
WITH sales AS (
    SELECT store_id, business_date,
        COUNT(*) AS delivered_orders,
        SUM(units_sold) AS units_sold,
        SUM(gross_product_sales) AS gross_product_sales,
        SUM(discount) AS discount,
        SUM(net_product_sales) AS net_product_sales,
        SUM(delivery_fee) AS delivery_fee,
        SUM(net_revenue) AS net_revenue,
        SUM(cogs) AS cogs,
        SUM(delivery_cost) AS delivery_cost,
        SUM(packing_cost) AS packing_cost,
        SUM(contribution) AS contribution
    FROM analytics.order_economics
    GROUP BY store_id, business_date
),
waste AS (
    SELECT w.store_id, w.business_date,
        SUM(w.units_wasted) AS units_wasted,
        SUM(w.units_wasted * p.unit_cost) AS inventory_wastage_cost
    FROM raw.wastage w
    JOIN raw.products p USING (product_id)
    GROUP BY w.store_id, w.business_date
)
SELECT
    s.store_id, s.business_date, s.is_open,
    CASE WHEN s.is_open THEN 1 ELSE 0 END AS open_store_day,
    COALESCE(o.delivered_orders, 0) AS delivered_orders,
    COALESCE(o.units_sold, 0) AS units_sold,
    COALESCE(o.gross_product_sales, 0) AS gross_product_sales,
    COALESCE(o.discount, 0) AS discount,
    COALESCE(o.net_product_sales, 0) AS net_product_sales,
    COALESCE(o.delivery_fee, 0) AS delivery_fee,
    COALESCE(o.net_revenue, 0) AS net_revenue,
    COALESCE(o.cogs, 0) AS cogs,
    COALESCE(o.delivery_cost, 0) AS delivery_cost,
    COALESCE(o.packing_cost, 0) AS packing_cost,
    COALESCE(o.contribution, 0) AS contribution,
    COALESCE(w.units_wasted, 0) AS units_wasted,
    COALESCE(w.inventory_wastage_cost, 0) AS inventory_wastage_cost,
    s.fixed_cost,
    COALESCE(o.contribution, 0)
        - COALESCE(w.inventory_wastage_cost, 0)
        - s.fixed_cost AS store_operating_profit
FROM raw.store_days s
LEFT JOIN sales o USING (store_id, business_date)
LEFT JOIN waste w USING (store_id, business_date);


-- 5. Financial reconciliation and duplicate verification
DO $$
DECLARE
    raw_totals NUMERIC[];
    order_totals NUMERIC[];
    daily_totals NUMERIC[];
BEGIN
    -- Independently calculate financial totals from raw tables
    WITH items AS (
        SELECT SUM(i.quantity*p.unit_price) AS gross,
               SUM(i.quantity*p.unit_cost) AS cogs
        FROM raw.order_items i JOIN raw.products p USING(product_id)
    ), charges AS (
        SELECT SUM(discount) AS disc, SUM(delivery_fee) AS fee,
               SUM(delivery_cost) AS delivery, SUM(packing_cost) AS packing
        FROM raw.orders
    ), waste AS (
        SELECT SUM(w.units_wasted*p.unit_cost) AS wastage
        FROM raw.wastage w JOIN raw.products p USING(product_id)
    ), fixed AS (
        SELECT SUM(fixed_cost) AS fixed_cost FROM raw.store_days
    )
    SELECT ARRAY[
        gross, cogs, disc, fee, delivery, packing,
        gross-disc, gross-disc+fee,
        gross-disc+fee-cogs-delivery-packing,
        wastage, fixed_cost,
        gross-disc+fee-cogs-delivery-packing-wastage-fixed_cost
    ] INTO raw_totals
    FROM items CROSS JOIN charges CROSS JOIN waste CROSS JOIN fixed;

    SELECT ARRAY[
        SUM(gross_product_sales), SUM(cogs), SUM(discount),
        SUM(delivery_fee), SUM(delivery_cost), SUM(packing_cost),
        SUM(net_product_sales), SUM(net_revenue), SUM(contribution)
    ] INTO order_totals FROM analytics.order_economics;

    SELECT ARRAY[
        SUM(gross_product_sales), SUM(cogs), SUM(discount),
        SUM(delivery_fee), SUM(delivery_cost), SUM(packing_cost),
        SUM(net_product_sales), SUM(net_revenue), SUM(contribution),
        SUM(inventory_wastage_cost), SUM(fixed_cost), SUM(store_operating_profit)
    ] INTO daily_totals FROM analytics.store_daily;

    IF raw_totals IS DISTINCT FROM ARRAY[
        46236904,35631525,2786021,1147068,3987543,750321,
        43450883,44597951,4228562,454033,3033000,741529
    ]::NUMERIC[]
    OR order_totals IS DISTINCT FROM raw_totals[1:9]
    OR daily_totals IS DISTINCT FROM raw_totals
    OR (SELECT COUNT(*) FROM analytics.order_economics) <> 100000
    OR (SELECT COUNT(DISTINCT order_id)
        FROM analytics.order_economics) <> 100000
    OR (SELECT COUNT(*) FROM analytics.store_daily) <> 1080
    OR (SELECT COUNT(DISTINCT (store_id,business_date))
        FROM analytics.store_daily) <> 1080
    OR (SELECT SUM(delivered_orders)
        FROM analytics.store_daily) IS DISTINCT FROM 100000::NUMERIC
    OR (SELECT contribution FROM analytics.order_economics
        WHERE order_id = 1) IS DISTINCT FROM 8::NUMERIC
    THEN
        RAISE EXCEPTION 'Financial reconciliation failed. Changes not committed.';
    END IF;

    RAISE NOTICE 'DAY 3 PASSED: Financial reconciliation successful';
END $$;

COMMIT;


-- 6. Final business summary
SELECT
    COUNT(*) AS store_days,
    SUM(delivered_orders) AS total_orders,
    SUM(gross_product_sales) AS gross_sales,
    SUM(net_revenue) AS net_revenue,
    SUM(cogs) AS product_cost,
    SUM(delivery_cost) AS delivery_cost,
    SUM(contribution) AS total_contribution,
    SUM(inventory_wastage_cost) AS wastage_cost,
    SUM(fixed_cost) AS fixed_cost,
    SUM(store_operating_profit) AS operating_profit,
    ROUND(SUM(contribution)/NULLIF(SUM(delivered_orders),0),2)
        AS contribution_per_order,
    ROUND(SUM(delivery_cost)/NULLIF(SUM(delivered_orders),0),2)
        AS delivery_cost_per_order,
    ROUND(SUM(delivered_orders)/NULLIF(SUM(open_store_day),0),2)
        AS orders_per_open_day
FROM analytics.store_daily;