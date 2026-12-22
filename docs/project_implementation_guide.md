# SwiftMargin | Seven-day project guide

**Quick-commerce profitability and dark store intelligence**  
22–28 December 2026 · Suggested time of 2–3 hours daily · Windows PowerShell, PostgreSQL, pgAdmin 4, Power BI Desktop and GitHub

## The decision

Which stores lose money, what costs explain the gap, and what should the operations manager test first? Separate weak order economics from low order volume and inventory losses. A high-sales store can still struggle to cover fixed costs.

This is a simulated retail case. The six UTF-8 CSVs contain fictional activity for 1 January through 31 March 2026. All amounts are whole Indian rupees. Dates use local Indian business days. Only delivered orders are included. No cancellations, refunds, tax, customer identities or corporate overhead are modelled. Product selling prices and purchase costs are constant across the quarter. Avoid claims of production impact or real-company performance.

## Data dictionary

The proposed folder is `D:\SwiftMargin`. Adjust it if necessary. The database is `swiftmargin`. Match each table in the `raw` schema to the CSV filename without its extension. Preserve the column order during import.

| File in data/raw | Rows | What a row represents | Unique key |
| --- | ---: | --- | --- |
| stores.csv | 12 | One delivery warehouse | store_id |
| products.csv | 60 | One product and its standard selling price and purchase cost | product_id |
| store_days.csv | 1,080 | One store on one calendar date, including closures | store_id, business_date |
| orders.csv | 100,000 | One delivered order with its fees and variable costs | order_id |
| order_items.csv | 324,308 | One distinct product in an order, possibly multiple units | order_id, product_id |
| wastage.csv | 2,584 | One product written off by one store on a date | store_id, business_date, product_id |

### Columns in import order

All fields are required. Use TEXT for prefixed IDs and labels, INTEGER for order_id and quantities, DATE for business_date, BOOLEAN for is_open, NUMERIC(12,2) for money and NUMERIC(5,1) for distance_km.

- **stores** — store_id, area, city. Store IDs run from S01 to S12.
- **products** — product_id, product_name, category, unit_price, unit_cost. Prices and costs are per unit of the named pack.
- **store_days** — store_id, business_date, is_open, fixed_cost. The daily allocation for rent, regular staffing and overhead applies even when closed.
- **orders** — order_id, store_id, business_date, discount, delivery_fee, delivery_cost, packing_cost, distance_km. Discount is funded by the store. The customer pays the fee and the business pays the delivery cost. Packing includes the variable fulfilment expense.
- **order_items** — order_id, product_id, quantity. Multiply quantities by the corresponding product prices or costs.
- **wastage** — store_id, business_date, product_id, units_wasted. Missing rows for a store day mean zero recorded wastage in this simulation.

### Relationships and checks

Load stores and products before dependent rows. Each store day references a store. Each order references a store day. Each order item references an order and a product. Wastage references both a store day and a product. Require unique keys, positive quantities and nonnegative costs. Check that every order has items and belongs to an open store day. Check dates, blanks and unmatched keys. Do not invent cleaning issues when the tests pass.

## Agreed calculations

| Metric | Calculation | Decision it supports |
| --- | --- | --- |
| Gross product sales | Sum of quantity × unit_price | Compare product demand before discounts |
| Product cost (COGS) | Sum of quantity × unit_cost for sold units | Check how much of sales pays for products |
| Order contribution | Gross product sales − discount + delivery_fee − COGS − delivery_cost − packing_cost | Identify orders that lose money before fixed costs |
| Contribution per order | Total contribution ÷ delivered orders | Compare order economics across stores |
| Delivery cost per order | Total delivery_cost ÷ delivered orders | Check expensive distance ranges |
| Orders per open store day | Delivered orders ÷ open store-day rows for the same selection | Check whether low volume limits cost recovery |
| Inventory wastage cost | Sum of units_wasted × unit_cost | Prioritise products for replenishment review |
| Store operating profit | Total contribution − wastage cost − all fixed costs | Rank stores and investigate losses |

Use NULLIF in SQL and DIVIDE in DAX when a denominator can be zero. Recalculate ratios from summed amounts and counts under filters. Avoid averaging averages. Define a high-cost delivery as an order at or above the 90th percentile of delivery cost across the full quarter for this exercise. Report the threshold and any ties. Negative contribution is a separate flag.

## How to avoid double counting

1. Join order_items to products and sum by order_id. Join that result to orders once. This should give exactly 100,000 rows in `analytics.order_economics`.
2. Aggregate order economics by store_id and business_date. Separately join wastage to products and sum its cost by the same two fields.
3. Start from store_days and left join the two daily summaries. Replace absent activity with zero after checking for missing keys. Keep all 1,080 rows in `analytics.store_daily`. Closed days still incur fixed costs.
4. In Power BI use a shared store dimension and a shared calendar with one-to-many, single-direction relationships to both views. Avoid linking the two fact views directly. Use the daily view for store profit and open-day calculations. Keep order-only filters such as delivery distance on the order analysis page.

**Order 1 check** — S01 on 1 January. One each of P001, P002 and P021 gives ₹224 gross and ₹180 product cost. The calculation is ₹224 − ₹10 + ₹19 − ₹180 − ₹38 − ₹7 = ₹8 contribution. Three items share a single delivery.

## Daily checkpoints

| Day | Main work and reason | Evidence to save |
| --- | --- | --- |
| 1 · 22 Dec | Follow docs/project_setup.md. Check the files, create the database and import stores to test the workflow on 12 rows. | 12 unique stores, four per city, repository URL and first commit |
| 2 · 23 Dec | Create the other five tables and import products, store_days, orders, order_items, then wastage. Define keys so broken links cannot pass unnoticed. | SQL scripts and six matching counts |
| 3 · 24 Dec | Check keys, dates, signs and coverage. Build order and daily views to prevent repeated costs. | Quality log, order 1 result, view counts and control totals |
| 4 · 25 Dec | Rank stores, compare high-cost deliveries, study discounts, waste and open-day volumes to explain differences. | SQL analysis, small results tables and three findings with numbers |
| 5 · 26 Dec | Import the two views, store lookup and calendar into Power BI. Set relationships and create measures. | Saved PBIX, model screenshot and SQL comparison |
| 6 · 27 Dec | Make an overview and an order-cost page. Test store, city and date filters so the report answers operational questions. | Two screenshots, updated PBIX and three filtered cross-checks |
| 7 · 28 Dec | Recheck results, write one page of findings, document limits, review GitHub and practise explaining the project. | Final README, executive summary, screenshots, reproducible SQL and 60-second pitch |

### Reference totals for Day 3 onward

Use these to check your own work after running SQL. All are synthetic full-quarter totals with no filters.

| Control | Expected |
| --- | ---: |
| Open / closed store days | 1,074 / 6 |
| Gross product sales | ₹46,236,904 |
| Sold product cost | ₹35,631,525 |
| Order discounts | ₹2,786,021 |
| Customer delivery fees | ₹1,147,068 |
| Delivery cost | ₹3,987,543 |
| Packing cost | ₹750,321 |
| Order contribution | ₹4,228,562 |
| Inventory wastage cost | ₹454,033 |
| Fixed costs | ₹3,033,000 |
| Modelled store operating profit | ₹741,529 |

If a figure differs, compare the number of rows and money totals before and after each join. Start by checking whether order charges were repeated for every item or daily costs were repeated for each order.

## Seven separate chats

Keep this guide in the same ChatGPT project or attach it to each new chat. The project folder on your computer and the ChatGPT project are separate. At the end of each day, keep the latest checkpoint below in your own notes. Paste it together with the relevant prompt. Include the SQL already written if the new chat cannot see it. Never include passwords or tokens.

```text
SwiftMargin | Day completed =
Actual folder and GitHub URL =
Latest commit and push status =
Tables or views created and row counts =
Checks passed and results =
Errors, decisions or remaining work =
Next day =
```

**Common instruction for every chat**

```text
Use the SwiftMargin seven-day guide and my checkpoint. Teach only today's work
in simple language. For every step give the purpose, exact file or menu,
code or clicks, expected output, how to verify it and how to fix common errors.
Explain SQL and DAX with one small example. Use PostgreSQL, Windows PowerShell
and Power BI Desktop. Keep the existing names and formulas. Do not assume
a checkpoint passed without evidence. Finish with a Git checkpoint, three
short revision questions and a copy-ready handoff for the next chat.
```

| Chat | Add this request |
| --- | --- |
| Day 1 | Set up the folder, PostgreSQL and GitHub. Load only raw.stores and verify the three cities. |
| Day 2 | Keep raw.stores. Create and import the remaining five tables in dependency order. Verify all counts and keys. |
| Day 3 | Run data quality checks, build analytics.order_economics and analytics.store_daily, and reconcile the totals. |
| Day 4 | Write business SQL with CTEs, rankings and a delivery-cost percentile. Explain three evidence-based findings and limitations. |
| Day 5 | Connect Power BI to PostgreSQL, model the views with shared dimensions and create validated DAX measures. |
| Day 6 | Build two report pages, choose each chart for a business question and test the filters against SQL. |
| Day 7 | Audit the numbers, write an executive summary and README, verify the repository and rehearse an interview pitch. |

## Day 1 self-check

1. Why does order 1 have three item rows and just one delivery charge?
2. Why does a closed day count towards fixed cost while being excluded from orders per open day?
3. If the customer pays ₹10 less for order 1 and other costs stay the same, what happens to contribution?
