# SwiftMargin | Quick-commerce profitability

**PostgreSQL · Power BI · DAX · HTML & JavaScript**  
January–March 2026 · 100,000 delivered orders · 12 dark stores · Synthetic data

**All three cities earned a profit, yet four stores lost a combined ₹390,233.** SwiftMargin traces each order from sales to contribution, then accounts for inventory wastage and fixed costs at each dark store, a local warehouse that fulfils online orders.

[Executive report (PDF)](reports/SwiftMargin_Q1_2026.pdf) · [Power BI report](powerbi/SwiftMargin.pbix) · [Interactive HTML file](docs/index.html) · [SQL analysis](sql/business_analysis.sql) · [All reports](#reports)

![Executive overview of daily operating profit, city results and quarterly totals](docs/screenshots/executive-overview.png)

*The screenshots show the interactive HTML dashboard. To try it offline, download [index.html](docs/index.html) using the raw-file download button and open it in a browser. The file includes the Q1 data and works without a Power BI account.*

## Where did the stores earn money?

The network earned **₹741,529 in operating profit** on ₹44,597,951 in net revenue, a **1.66% operating margin**. Eight profitable stores earned ₹1,131,762 before losses at the other four reduced the total.

| City | Orders | Net revenue | Operating profit | Margin | Stores in loss |
|---|---:|---:|---:|---:|---:|
| Mumbai | 37,747 | ₹16,833,530 | ₹320,663 | 1.90% | 1 of 4 |
| Pune | 30,613 | ₹13,775,837 | ₹234,351 | 1.70% | 1 of 4 |
| Navi Mumbai | 31,640 | ₹13,988,584 | ₹186,515 | 1.33% | 2 of 4 |
| **Total** | **100,000** | **₹44,597,951** | **₹741,529** | **1.66%** | **4 of 12** |

Navi Mumbai generated ₹212,747 more revenue than Pune but earned ₹47,836 less profit. It had ₹91,993 less contribution and ₹14,343 more wastage. Lower fixed costs offset ₹58,500 of that gap.

### Store profitability

![Store profitability ranked from Wakad at a loss of ₹209,224 to Andheri at a profit of ₹213,505](docs/screenshots/store-profitability.png)

**Wakad (S11) accounted for 53.6% of the combined store losses.** It earned ₹11.24 in contribution per order against a network average of ₹42.29. At 65.29 orders per open day, it also handled fewer orders than the network average of 93.11.

To explore the difference, select **Stores**, then choose **S11 · Wakad** in the store filter, then switch to **Order risk**. Use **Reset filters** to return to the full quarter.

### Order risk and operational efficiency

![Order risk dashboard showing monthly loss rates, high delivery costs and orders per open day for 12 stores](docs/screenshots/order-risk.png)

High delivery costs were associated with a higher loss rate, but most loss-making orders were in the much larger group with delivery costs below ₹51.

| Delivery cost | Orders | Orders with negative contribution | Loss rate within group |
|---|---:|---:|---:|
| Below ₹51 | 89,188 | 15,086 | 16.91% |
| ₹51 or more | 10,812 | 4,006 | 37.05% |
| **All orders** | **100,000** | **19,092** | **19.092%** |

The high-cost flag uses the **full-quarter 90th percentile of ₹51**. The threshold stays fixed when filtering by month, city or store. Including the 1,324 orders exactly at ₹51 brings the high-cost rate to 10.812%. The two risk groups overlap on 4,006 orders.

## What should operations test first?

| Priority | Evidence | Proposed test and success measure |
|---|---|---|
| Delivery economics in Wakad | Delivery cost averaged ₹47.64 per order against ₹39.88 across the network. | Compare delivery zones at similar basket sizes. Track contribution per order and delivered volume together. |
| Discounts in Dadar and Kharghar | Of 5,824 negative orders across these stores, 5,531 cost less than ₹51 to deliver. | Compare product margins and discount bands for similar baskets. Test whether a smaller discount improves total contribution without a material fall in orders. |
| Dairy wastage | Dairy accounted for ₹239,648 of ₹454,033 in wastage, or 52.8%. | Pilot smaller replenishment batches. Track wastage per open day and collect stockout counts to check availability. |

These are proposals for future tests. The synthetic data describes no specific retailer, and the analysis does not establish causation or estimate realised savings.

## Reports

| File | What to check |
|---|---|
| [Quarterly executive brief · PDF](reports/SwiftMargin_Q1_2026.pdf) | One-page summary of store losses, city results and proposed tests |
| [City profitability · CSV](reports/city_profitability_q1_2026.csv) | Revenue, contribution, fixed costs, wastage and operating margin by city |
| [Store performance · CSV](reports/store_performance.csv) | Rank all 12 stores by profit and compare productivity |
| [Store risk · CSV](reports/store_risk_q1_2026.csv) | Compare negative orders below ₹51 with those at or above ₹51 by store |
| [Order cost analysis · CSV](reports/order_cost_analysis.csv) | Inspect individual orders, distance bands, discounts and costs |
| [Inventory wastage · CSV](reports/inventory_wastage_analysis.csv) | Find products and categories with the highest waste cost by store |
| [Financial verification · CSV](reports/financial_verification.csv) | Reconcile order and store-day totals against the dashboard |
| [Database validation · CSV](reports/database_validation.csv) | Check row counts, keys and constraints |
| [Store distribution · CSV](reports/store_distribution.csv) | Confirm four stores in each of the three cities |

## How the analysis works

PostgreSQL checks **428,044 source rows** across six [CSV files](data/raw/). The model separates order costs from daily store costs so that fixed costs and wastage are counted once per store per day.

| Analytical view | One row represents | Main calculations |
|---|---|---|
| `analytics.order_economics` | One delivered order, 100,000 rows | Aggregate items before applying discounts, delivery fees, product costs, delivery costs and packing costs. |
| `analytics.store_daily` | One store on one date, 1,080 rows | Combine daily contribution, wastage and fixed costs. Retain all six closed store-days and use only the 1,074 open store-days for productivity. |

### Financial reconciliation

| Calculation | Q1 result |
|---|---:|
| Gross product sales − discounts + delivery fees | ₹46,236,904 − ₹2,786,021 + ₹1,147,068 = **₹44,597,951** |
| Net revenue − product cost − delivery cost − packing cost | ₹44,597,951 − ₹35,631,525 − ₹3,987,543 − ₹750,321 = **₹4,228,562** |
| Contribution − inventory wastage − fixed costs | ₹4,228,562 − ₹454,033 − ₹3,033,000 = **₹741,529** |

Delivery cost is already included in contribution. Store operating profit excludes corporate overhead, financing and taxes. A negative order has contribution below zero before daily store expenses.

<details>
<summary><strong>Verify the order-risk split in PostgreSQL</strong></summary>

Run this read-only query after creating the analytics views. It calculates the threshold once across Q1 before grouping orders.

```sql
WITH q1 AS (
    SELECT delivery_cost, contribution
    FROM analytics.order_economics
    WHERE business_date >= DATE '2026-01-01'
      AND business_date <  DATE '2026-04-01'
),
cutoff AS (
    SELECT percentile_disc(0.90) WITHIN GROUP (ORDER BY delivery_cost) AS p90
    FROM q1
)
SELECT p90,
       delivery_cost >= p90 AS high_cost,
       COUNT(*) AS orders,
       COUNT(*) FILTER (WHERE contribution < 0) AS negative_orders
FROM q1 CROSS JOIN cutoff
GROUP BY p90, delivery_cost >= p90
ORDER BY high_cost;
```

</details>

### Power BI model

The [Power BI Desktop file](powerbi/SwiftMargin.pbix) uses 26 DAX measures organised in a disconnected `KPI` table. The model uses `DimDate` and `DimStore` to filter `FactOrders` and `FactDaily` through single-direction, one-to-many relationships. This lets a city or month selection filter both levels of detail.

To check the executive overview, clear the month, city and store slicers. Compare the four cards with the [financial controls](reports/financial_verification.csv). The HTML dashboard uses a separate, embedded snapshot of the same quarter.

## Reproduce the analysis

1. **Set up PostgreSQL.** In pgAdmin 4, create a fresh database named `swiftmargin`. Run [01_create_stores.sql](sql/01_create_stores.sql), import `stores.csv` into `raw.stores` and run [02_validate_stores.sql](sql/02_validate_stores.sql). The [setup guide](docs/project_setup.md) covers the first import.
2. **Load the remaining tables.** Run [database_schema.sql](sql/database_schema.sql). Import the matching CSVs into `raw` in this order — `products`, `store_days`, `orders`, `order_items`, then `wastage`. Enable the CSV header option for each import.
3. **Build and validate the views.** Run [profitability_analytics.sql](sql/profitability_analytics.sql). Check for 100,000 orders, 1,080 store-days and ₹741,529 operating profit.
4. **Regenerate the SQL exports if needed.** In a local copy of [business_analysis.sql](sql/business_analysis.sql), change all four occurrences of `D:/SwiftMargin/reports/` to the same empty directory on the PostgreSQL server. The script checks for existing files before writing three reports. It requires server file access and write permission.
5. **Open the report.** Download `SwiftMargin.pbix` and open it in Power BI Desktop. To refresh from your own PostgreSQL instance, use **File → Options and settings → Data source settings** to update the connection, then select **Home → Refresh**.

---

**[Rugved Zade](https://github.com/zaderugved30-hue)** · [SwiftMargin repository](https://github.com/zaderugved30-hue/SwiftMargin)
