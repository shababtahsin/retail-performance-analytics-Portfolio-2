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
