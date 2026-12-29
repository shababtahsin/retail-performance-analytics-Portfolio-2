 # Sample Superstore — Retail Performance Analytics

![SQL Server](https://img.shields.io/badge/SQL%20Server-SSMS-blue) ![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-yellow) ![T-SQL](https://img.shields.io/badge/SQL-T--SQL-orange)

**Author:** Shah Tahsin

## Executive summary

This portfolio project investigates retail revenue, profitability, discount exposure and geographic performance using SQL Server and Power BI. The central business question is whether high revenue translates into sustainable profitability.

## Business problem

Strong sales can hide weak profit. This retailer recorded **$2.30M in sales but kept only $286K as profit, a 12.47% margin**. Nearly one in five sales records (18.72%) lost money.

The headline numbers don't show where that profit is leaking:

- **Products:** Furniture brings in 32% of sales but only 6% of profit. Tables, Bookcases and Supplies lose money overall.
- **Discounts:** records discounted above 20% make up 16% of sales, yet they lost a combined **$135K**.
- **Regions:** Central outsells South but earns less profit, with the lowest margin of any region (7.92%).
- **States:** five of the ten highest-selling states lose money: Texas, Pennsylvania, Florida, Illinois and Ohio.

**The question:** where is the business selling well but losing money, and what should it look at first?

## How this project tackles it

| Stage | What was done | What it gives the business |
|---|---|---|
| **1. Validate** | Checked 9,994 records for missing values and repeated rows in SQL Server | Numbers that can be trusted |
| **2. Diagnose** | Broke profit down by product, region, state, customer segment and discount level | The exact places where profit is leaking |
| **3. Automate** | Built reusable SQL views and stored procedures | The same report on demand, without rewriting code |
| **4. Visualise** | Designed a five-page interactive Power BI dashboard with drill-through | A clear view for managers, from the big picture down to one region |
| **5. Recommend** | Turned the findings into four prioritised actions | A starting point for pricing, discount and regional decisions |

## Value to industry

Any business that sells many products, offers discounts or works across regions can face this problem. The same approach can help:

- **Pricing teams** find products that sell well but lose money.
- **Sales managers** see which discount levels go with losses, and set approval limits.
- **Regional managers** compare areas on profit, not just sales.
- **Finance teams** track margin with the same definitions in every report.





| KPI | Result |
|---|---:|
| Sales records | 9,994 |
| Total sales | $2,297,200.86 |
| Total profit | $286,397.02 |
| Profit margin | 12.47% |
| Units sold | 37,873 |
| Loss-making records | 1,871 |
| Loss record rate | 18.72% |
| Average sales per record | $229.86 |
| Average discount | 15.62% |

## Dataset and analytical approach

The public Sample Superstore dataset contains 13 columns: Ship Mode, Segment, Country, City, State, Postal Code, Region, Category, Sub-Category, Sales, Quantity, Discount and Profit.

- **Grain:** one source sales record, not a uniquely identified order or customer.
- **Validation:** inspect missing values, numeric ranges, categorical values and identical rows. Preserve all 9,994 records because identical attributes do not prove duplicate transactions.
- **SQL:** use reporting views, grouping, joins, CTEs, window functions, ranking, percentiles, PIVOT and parameterised stored procedures.
- **Power BI:** use a dimensional model, DAX measures, interactive slicers, bookmarks and regional drill-through.
- **Reconciliation:** source CSV totals were independently checked and agree with the corrected dashboard's displayed headline figures.

## Business findings

### Regional performance

| Region | Sales | Profit | Margin |
|---|---:|---:|---:|
| West | $725.46K | $108.42K | 14.94% |
| East | $678.78K | $91.52K | 13.48% |
| Central | $501.24K | $39.71K | 7.92% |
| South | $391.72K | $46.75K | 11.93% |

West leads in sales and profit. Central generates more revenue than South but less profit, making it a priority for margin investigation.

### Product profitability

| Category | Sales | Profit | Margin |
|---|---:|---:|---:|
| Technology | $836.15K | $145.45K | 17.40% |
| Furniture | $742.00K | $18.45K | 2.49% |
| Office Supplies | $719.05K | $122.49K | 17.04% |

Furniture generates substantial revenue with weak margins. Three sub-categories record negative aggregate profit:

| Sub-category | Sales | Profit | Margin |
|---|---:|---:|---:|
| Tables | $206.97K | -$17.73K | -8.56% |
| Bookcases | $114.88K | -$3.47K | -3.02% |
| Supplies | $46.67K | -$1.19K | -2.55% |

### Discount exposure

| Discount band | Profit | Margin |
|---|---:|---:|
| No discount | $320.99K | 29.50% |
| Above 0% to 20% | $100.79K | 11.91% |
| Above 20% to 40% | -$35.82K | -15.30% |
| Above 40% to 60% | -$28.94K | -40.74% |
| Above 60% | -$70.61K | -122.63% |

Higher discount bands are associated with weaker profitability. Loss-making records account for $468.71K in sales and have an aggregate margin of -33.31%, with an average discount of 48.09%. These associations are descriptive, not evidence that discounting alone causes losses.

### Customer segments and shipping

Consumer generates the most revenue ($1.16M). Home Office has the highest average sales per record ($240.97), followed by Corporate ($233.82) and Consumer ($223.73). Standard Class is the most frequently recorded shipping method (5,968 records; 59.71%).

## Recommendations

1. Prioritise a pricing and product-cost review for Tables, Bookcases and Supplies.
2. Investigate Central's lower margin, including its product mix and discount practices.
3. Test targeted discount approval thresholds while monitoring sales volume and profit.
4. Examine Technology's stronger performance for transferable commercial practices.

## Power BI report

The corrected report contains five analytical pages:

| Page | Purpose |
|---|---|
| Executive Summary | Core KPIs, category sales, regional profit and profit by discount band |
| Sales Analysis | Regional sales and profit, top ten sub-categories, segment mix, shipping methods and sales-versus-profit scatter plot |
| Geographic Analysis | State-level performance, US city map and top ten states by profit |
| Profit Analysis | Product and regional profitability, segment margins and interactive discount and profit-status filters |
| Drill Through Detail | Region-specific state and product breakdown, sales ranking and contextual KPIs |

Profit Analysis includes All Regions, West Region and Loss Records bookmarks as preset filter states. Activating a preset can reset existing slicer selections. Slicers may also be used independently.

### Executive Summary

![Executive Summary](screenshots/01.Exec%20Summary.png)

### Sales Analysis

![Sales Analysis](screenshots/02.Sales%20Analysis.png)

### Geographic Analysis

![Geographic Analysis](screenshots/03.Geographic%20Analysis.png)

### Profit Analysis

![Profit Analysis](screenshots/04.Profit%20Analysis.png)

### Drill Through Detail

![Drill Through Detail](screenshots/05.Drill%20Through%20Detail.png)

## Data model

```text
Dim_Product   (1) ──── (*) Fact_Sales
Dim_Geography (1) ──── (*) Fact_Sales
Dim_Segment   (1) ──── (*) Fact_Sales
```

| Table | Purpose | Relationship field |
|---|---|---|
| Fact_Sales | Record-level sales, profit, quantity and discount | Central fact table |
| Dim_Product | Category and sub-category | Sub Category |
| Dim_Geography | Country, region, state, city and postal geography | Geography_Key |
| Dim_Segment | Customer segment | Segment |

The model uses single-direction dimension-to-fact filtering. SQL summary views are independent analytical benchmarks, not dimensions in the Power BI model.

## Metric definitions

| Metric | Definition |
|---|---|
| Total Sales | Sum of recorded Sales |
| Total Profit | Sum of Profit |
| Total Quantity | Sum of Quantity |
| Total Sales Records | Count of fact rows |
| Profit Margin % | Total Profit / Total Sales |
| Average Sales per Record | Total Sales / record count |
| Avg Discount % | Arithmetic mean of record-level Discount |
| Loss-Making Records | Count of records where Profit is negative |
| Loss Record % | Loss-making records / total records |

Percentages are displayed as percentages in Power BI and on a 0–100 scale in SQL output. Sales is treated as the recorded revenue amount; discount is not deducted a second time.

## SQL implementation and reproduction

Everything is in one script, [retail_performance_analysis.sql](sql/retail_performance_analysis.sql). The full list of its 17 phases is at the top of the file.

| Phases | What they cover |
|---|---|
| 1–2 | SQL basics, database setup and first look at the data |
| 3–4 | Revenue, profit, products and states |
| 5–7 | Data quality checks, cleaning and profit margins |
| 8–10 | Benchmarks, rankings and top markets |
| 11 | Regional sales against practice targets |
| 12–13 | Reusable views and stored procedures |
| 14 | Indexes and query performance |
| 15–16 | Monthly trends (practice dates), pivots, quartiles and percentiles |
| 17 | Full exploratory analysis and executive reporting |

**How to run it**

1. In SQL Server 2017 or later, create a database called `Sample superstore`.
2. Import `data/SampleSuperstore.csv` into it as `dbo.SampleSuperstore`. Name the columns `Ship_Mode`, `Postal_Code` and `Sub_Category`, and keep at least four decimal places for sales and profit.
3. Run the script. It creates a second database, `superstore_db`, which holds the views and stored procedures.
4. Compare the results with the headline KPIs above.
5. Open the Power BI report in Power BI Desktop. Update its source path if needed.

| SQL object (in `superstore_db`) | Purpose |
|---|---|
| `vw_region_performance` | Sales, profit, discount and margin by region |
| `vw_subcat_profitability` | Profit and status for each sub-category |
| `vw_master_eda` | Consolidated reporting view (uses the practice dates) |
| `usp_sales_by_region` | Performance report for one chosen region |
| `usp_category_segment_analysis` | Profit report for one category and customer segment |

## Limitations and validation status

- The data has no Order ID, Order Date or Ship Date. Order counts, seasonality and delivery times cannot be measured. Columns named `total_orders` in the SQL count sales records.
- The SQL script adds random dates and made-up sales targets to practise time analysis and joins. These results are not findings, and they are not used in this README or the dashboard.
- The script practises removing 248 repeated rows, then undoes it with a rollback. All 9,994 records are kept.
- The analysis is observational; causal effects and future outcomes cannot be inferred from these records alone.
- The headline KPIs were reconciled between the source CSV and the dashboard.

## Repository contents

| File | Description |
|---|---|
| [SQL analysis](sql/retail_performance_analysis.sql) | All queries, views and stored procedures |
| [Power BI dashboard](Sample%20superstore%20Dashboard.pbix) | Five-page interactive dashboard |
| [Dataset](data/SampleSuperstore.csv) | Sample Superstore, 9,994 records |
| [Screenshots](screenshots/) | Five dashboard pages |
| [Licence](LICENSE) | Repository licence |
