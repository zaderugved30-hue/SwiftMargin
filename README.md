# SwiftMargin
**Quick-commerce profitability and dark store intelligence**  
PostgreSQL · Power BI · January–March 2026 · Synthetic case study

## Business question

Where does a delivery warehouse lose money, and which operational change is worth testing first? A store can sell many products and still lose money after promotions, delivery, packing, spoilage and fixed operating costs.

## Data and scope

This teaching dataset covers 100,000 delivered orders across 12 fictional dark stores in Mumbai, Navi Mumbai and Pune. All prices, costs and activity are simulated. These figures describe no specific retailer. Store results exclude corporate overhead, financing, tax and other unmodelled expenses.

## Project plan

1. Load the six CSV files into PostgreSQL and validate keys and totals.
2. Calculate one contribution amount per order. Combine daily contribution, inventory losses and fixed costs at the store and date level.
3. Build a Power BI report with separate views for store results and order costs.
4. Reconcile SQL and dashboard totals, then propose operational experiments with measurable success criteria.

## Getting started

Read [Day 1](docs/project_setup.md) for the database setup, first CSV import and Git steps. See the [project guide](docs/project_implementation_guide.md) for file definitions, calculations and daily checkpoints.

The repository starts with the source data and store setup scripts. Later SQL, dashboard files and the final findings belong in `sql/`, `powerbi/` and `reports/` respectively.
