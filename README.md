# SwiftMargin | Quick-commerce store profitability

**[Open the live dashboard](https://zaderugved30-hue.github.io/SwiftMargin/)** · [Power BI file](powerbi/SwiftMargin.pbix) · [SQL analysis](sql/business_analysis.sql) · [CSV reports](#csv-reports)

All three cities earned a profit, yet **4 of 12 dark stores lost a combined ₹390,233**. SwiftMargin uses 100,000 synthetic orders from January–March 2026 to show where delivery costs, inventory wastage and fixed costs affect store profitability.

[![SwiftMargin dashboard showing daily operating profit and city results for Q1 2026](docs/screenshots/executive-overview.png)](https://zaderugved30-hue.github.io/SwiftMargin/)

Open **Stores**, select **S11 · Wakad**, then switch to **Order risk**. Use **Reset filters** to compare Wakad with the full network.

<details>
<summary>View store profitability and order risk screenshots</summary>

![Quarterly operating profit ranked across all 12 stores](docs/screenshots/store-profitability.png)

![Monthly order loss rates and delivery costs by store](docs/screenshots/order-risk.png)

</details>

## Q1 results

| City | Delivered orders | Net revenue | Operating profit | Loss-making stores |
|---|---:|---:|---:|---:|
| Mumbai | 37,747 | ₹16,833,530 | ₹320,663 | 1 |
| Pune | 30,613 | ₹13,775,837 | ₹234,351 | 1 |
| Navi Mumbai | 31,640 | ₹13,988,584 | ₹186,515 | 2 |
| **Total** | **100,000** | **₹44,597,951** | **₹741,529** | **4** |

- **Wakad accounted for 53.6% of store losses.** Contribution averaged ₹11.24 per order against ₹42.29 across the network. Compare delivery zones for orders of similar basket value.
- **Order risk extends beyond high delivery costs.** Of 19,092 orders with negative contribution, 15,086 (79%) cost less than ₹51 to deliver. Review their discounts and product margins. The threshold stays at the Q1 90th percentile across filters.

## Workflow

1. **PostgreSQL** validates 428,044 rows across six CSV files, checking row counts, keys and constraints.
2. **[SQL views](sql/profitability_analytics.sql)** calculate contribution per order, then subtract wastage and fixed costs once per store per day. Contribution already includes delivery costs.
3. **Power BI** uses 26 DAX measures and shared date and store filters. The separate [HTML and JavaScript dashboard](docs/index.html) runs on GitHub Pages using a Q1 data snapshot.

**Profit check** · ₹4,228,562 contribution − ₹454,033 wastage − ₹3,033,000 fixed costs = **₹741,529 operating profit**.

## CSV reports

| Analysis | Files |
|---|---|
| Profitability | [City results](reports/city_profitability_q1_2026.csv) · [Store performance](reports/store_performance.csv) |
| Operations | [Store risk](reports/store_risk_q1_2026.csv) · [Order costs](reports/order_cost_analysis.csv) · [Inventory wastage](reports/inventory_wastage_analysis.csv) |
| Validation | [Financial checks](reports/financial_verification.csv) · [Database checks](reports/database_validation.csv) · [Store distribution](reports/store_distribution.csv) |
