
/*
=================================================================
         SAMPLE SUPERSTORE — END-TO-END BUSINESS DATA ANALYSIS
                     SQL MASTER RETRIEVAL HANDBOOK
=================================================================

                       TABLE OF CONTENTS

PHASE 1  — SQL ORIENTATION & SAMPLE BUSINESS RECORDS
PHASE 2  — BUSINESS DATA ACQUISITION & INITIAL EXPLORATION
PHASE 3  — ENTERPRISE REVENUE & PRODUCT PORTFOLIO PERFORMANCE
PHASE 4  — GEOGRAPHIC SALES & LOSS-MAKING PRODUCT LINES
PHASE 5  — BUSINESS TRANSACTION DATA QUALITY ASSESSMENT
PHASE 6  — TRANSACTION CLEANING & DATA STANDARDISATION
PHASE 7  — FINANCIAL DATA TRANSFORMATION & PROFIT MARGINS
PHASE 8  — PRODUCT & GEOGRAPHIC SALES BENCHMARKING
PHASE 9  — PRODUCT RANKING & REVENUE CONCENTRATION
PHASE 10 — TRANSACTION PERFORMANCE & STATE PROFIT LEADERS
PHASE 11 — REGIONAL SALES TARGET ATTAINMENT
PHASE 12 — REUSABLE BUSINESS INTELLIGENCE REPORTING
PHASE 13 — AUTOMATED REGIONAL & CUSTOMER PERFORMANCE REPORTS
PHASE 14 — BUSINESS ANALYTICS QUERY PERFORMANCE OPTIMISATION
PHASE 15 — MONTHLY SALES TRENDS & SHIPPING PERFORMANCE
PHASE 16 — CROSS-MARKET & ADVANCED REVENUE ANALYSIS
PHASE 17 — COMPREHENSIVE BUSINESS EDA & EXECUTIVE REPORTING

=================================================================

NOTE:
Original SQL logic is retained, including existing errors.
Some statements alter or delete data — execute on a safe copy.
Generated order/shipping dates are simulated, not historical.
Target values are demonstration benchmarks.

=================================================================
*/


/*
=================================================================
PHASE 1 — SQL ORIENTATION & SAMPLE BUSINESS RECORDS
=================================================================

CONTENTS

1.1 — Confirm SQL Query Execution
1.2 — Explore Sample Employee Attributes
1.3 — Establish Employee Reference Table
1.4 — Populate Employee Records
1.5 — Inspect Employee Records
1.6 — Update Employee Salary Information
1.7 — Validate Updated Employee Records

=================================================================
*/

-- 1.1 — Confirm SQL Query Execution

SELECT 'Hello, SQL World!'
AS my_first_message;


-- 1.2 — Explore Sample Employee Attributes

SELECT
    'John' as first_name,
    'Smith' as last_name,
    28 as Age,
    75000.00 as salary;


-- 1.3 — Establish Employee Reference Table

Create Table employees (
    employee_id INT,
    first_name varchar(50),
    last_name varchar(50),
    age INT,
    salary Decimal(10,2)
);


-- 1.4 — Populate Employee Records

Insert Into employees(employee_id, first_name, last_name, age, salary)
Values
(1, 'John', 'Smith', 28, 75000.00),
(2, 'Sarah', 'Johnson', 34, 92000.00),
(3, 'Mike', 'Davis', 45, 11000.00);


-- 1.5 — Inspect Employee Records

Select *
FROM employees;


-- 1.6 — Update Employee Salary Information

Update employees
SET salary = 110000.00
WHERE employee_id = 3;


-- 1.7 — Validate Updated Employee Records

SELECT * FROM employees;



/*
=================================================================
PHASE 2 — BUSINESS DATA ACQUISITION & INITIAL EXPLORATION
=================================================================

CONTENTS

2.1 — Establish Superstore Analytical Database
2.2 — Verify Retail Transaction Dataset
2.3 — Examine Technology Category Sales
2.4 — Identify Loss-Making Transactions
2.5 — Identify Highest-Value Sales in the Western Region

=================================================================
*/

-- 2.1 — Establish Superstore Analytical Database

CREATE DATABASE superstore_db;
USE superstore_db;
--DROP DATABASE superstore_db;


-- 2.2 — Verify Retail Transaction Dataset

SELECT TOP 10 *
FROM [Sample superstore].dbo.SampleSuperstore;


-- 2.3 — Examine Technology Category Sales

SELECT Category, Sub_Category, Sales, Profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Category = 'Technology'
ORDER BY Sales DESC;


-- 2.4 — Identify Loss-Making Transactions

SELECT Category, Sub_Category, Sales, Profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Profit < 0
ORDER BY Profit ASC;


-- 2.5 — Identify Highest-Value Sales in the Western Region

SELECT TOP 10
    City,
    State,
    Category,
    Sales,
    Profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Region = 'West'
ORDER BY Sales DESC;



/*
=================================================================
PHASE 3 — ENTERPRISE REVENUE & PRODUCT PORTFOLIO PERFORMANCE
=================================================================

CONTENTS

3.1 — Establish Enterprise Revenue & Profitability KPIs
3.2 — Compare Regional Revenue & Profit Contributions
3.3 — Evaluate Category Sales, Profitability & Discounts

=================================================================
*/

-- 3.1 — Establish Enterprise Revenue & Profitability KPIs

SELECT
    COUNT(*) AS total_orders,
    SUM(Sales) AS total_sales,
    SUM(Profit) AS total_profit,
    AVG(Sales) AS avg_sales,
    MIN(Sales) AS min_sales,
    MAX(Sales) AS max_sales
FROM [Sample superstore].dbo.SampleSuperstore;


-- 3.2 — Compare Regional Revenue & Profit Contributions

SELECT
    Region,
    SUM(Sales) AS total_sales,
    SUM(Profit) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Region
ORDER BY total_sales DESC;


-- 3.3 — Evaluate Category Sales, Profitability & Discounts

SELECT
    Category,
    COUNT(*) AS total_orders,
    SUM(Sales) AS total_sales,
    SUM(Profit) AS total_profit,
    AVG(Discount) AS avg_discount
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Category
ORDER BY total_profit DESC;


/*
ORIGINAL BUSINESS OBSERVATIONS

West is the top region for both sales and profit.

Central has high sales but weak profit — possibly related
to heavy discounting.

Furniture generates substantial sales but limited profit.

Technology is the most profitable category.
*/



/*
=================================================================
PHASE 4 — GEOGRAPHIC SALES & LOSS-MAKING PRODUCT LINES
=================================================================

CONTENTS

4.1 — Identify States Exceeding Sales Thresholds
4.2 — Identify Loss-Making Product Subcategories

=================================================================
*/

-- 4.1 — Identify States Exceeding Sales Thresholds

-- Original comment specified $50,000.
-- Original SQL threshold is $5,000.

SELECT
    State,
    SUM(Sales) AS total_sales
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY State
HAVING SUM(Sales) > 5000
ORDER BY total_sales DESC;


-- 4.2 — Identify Loss-Making Product Subcategories

SELECT
    Sub_Category,
    SUM(Profit) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Sub_Category
HAVING SUM(Profit) < 0
ORDER BY total_profit ASC;


/*
ORIGINAL BUSINESS OBSERVATIONS

California dominates total state revenue.

Tables, Bookcases and Supplies are identified
as loss-making product subcategories.

These findings indicate potential product-level
profitability problems requiring further investigation.
*/



/*
=================================================================
PHASE 5 — BUSINESS TRANSACTION DATA QUALITY ASSESSMENT
=================================================================

CONTENTS

5.1 — Identify Missing Sales & Operational Information
5.2 — Detect Potentially Duplicate Sales Records
5.3 — Audit Customer, Shipping & Geographic Classifications

=================================================================
*/

-- 5.1 — Identify Missing Sales & Operational Information

SELECT
    SUM(CASE WHEN Ship_Mode IS NULL THEN 1 ELSE 0 END)
        AS null_ship_mode,

    SUM(CASE WHEN Segment IS NULL THEN 1 ELSE 0 END)
        AS null_segment,

    SUM(CASE WHEN City IS NULL THEN 1 ELSE 0 END)
        AS null_city,

    SUM(CASE WHEN Sales IS NULL THEN 1 ELSE 0 END)
        AS null_sales,

    SUM(CASE WHEN Profit IS NULL THEN 1 ELSE 0 END)
        AS null_profit
FROM [Sample superstore].dbo.SampleSuperstore;


-- 5.2 — Detect Potentially Duplicate Sales Records

SELECT
    City,
    State,
    Category,
    Sales,
    Profit,
    COUNT(*) AS occurrences
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY City, State, Category, Sales, Profit
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


-- 5.3 — Audit Customer, Shipping & Geographic Classifications

SELECT *
FROM [Sample superstore].dbo.SampleSuperstore;

SELECT DISTINCT Ship_Mode
FROM [Sample superstore].dbo.SampleSuperstore;

SELECT DISTINCT Segment
FROM [Sample superstore].dbo.SampleSuperstore;

SELECT DISTINCT Region
FROM [Sample superstore].dbo.SampleSuperstore;



/*
=================================================================
PHASE 6 — TRANSACTION CLEANING & DATA STANDARDISATION
=================================================================

CONTENTS

6.1 — Identify Transactions With Missing Profit Values
6.2 — Apply Missing-Profit Treatment
6.3 — Validate Profit Data Completeness
6.4 — Identify Repeated Transaction Records
6.5 — Remove Records Classified as Duplicates
6.6 — Validate Transaction Count After Cleaning
6.7 — Standardise Business Dimension Labels
6.8 — Standardise Shipping Service Classifications
6.9 — Construct Geographic Reporting Labels

=================================================================
*/

-- 6.1 — Identify Transactions With Missing Profit Values

SELECT *
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Profit IS NULL;


-- 6.2 — Apply Missing-Profit Treatment

-- Original approach: replace missing profit with zero.
-- This assumes missing profit can legitimately represent zero.

UPDATE [Sample superstore].dbo.SampleSuperstore
SET Profit = 0
WHERE Profit IS NULL;


-- 6.3 — Validate Profit Data Completeness

SELECT
    SUM(CASE WHEN Profit IS NULL THEN 1 ELSE 0 END)
        AS null_profit
FROM [Sample superstore].dbo.SampleSuperstore;

SELECT *
FROM [Sample superstore].dbo.SampleSuperstore;


-- 6.4 — Identify Repeated Transaction Records

SELECT *,
    ROW_NUMBER() OVER (
        PARTITION BY City, State, Category, Sales, Profit
        ORDER BY (SELECT NULL)
    ) AS row_num
FROM [Sample superstore].dbo.SampleSuperstore;


-- 6.5 — Remove Records Classified as Duplicates

-- CAUTION: Matching attributes may represent genuine
-- separate transactions. Verify unique order identifiers
-- before applying this deletion to real data.

WITH cte AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY City, State, Category, Sales, Profit
            ORDER BY (SELECT NULL)
        ) AS row_num
    FROM [Sample superstore].dbo.SampleSuperstore
)
DELETE FROM cte
WHERE row_num > 1;


-- 6.6 — Validate Transaction Count After Cleaning

SELECT COUNT(*) AS total_rows
FROM [Sample superstore].dbo.SampleSuperstore;

SELECT *
FROM [Sample superstore].dbo.SampleSuperstore;


-- 6.7 — Standardise Business Dimension Labels

SELECT DISTINCT
    TRIM(Ship_Mode) AS ship_mode,
    TRIM(Segment) AS segment,
    TRIM(City) AS city,
    TRIM(State) AS state,
    TRIM(Region) AS region,
    TRIM(Category) AS category,
    TRIM(Sub_Category) AS sub_category
FROM [Sample superstore].dbo.SampleSuperstore;


-- 6.8 — Standardise Shipping Service Classifications

SELECT DISTINCT
    Ship_Mode AS original,
    REPLACE(REPLACE(REPLACE(REPLACE(
        TRIM(Ship_Mode),
        'Second Class', '2nd Class'),
        'First Class', '1st Class'),
        'Standard Class', 'Std Class'),
        'Same Day', 'Same Day')
    AS cleaned_ship_mode
FROM [Sample superstore].dbo.SampleSuperstore;


-- 6.9 — Construct Geographic Reporting Labels

SELECT DISTINCT
    CONCAT(TRIM(City), ',', TRIM(State)) AS full_location,
    Region,
    LEN(TRIM(City)) AS city_name_length
FROM [Sample superstore].dbo.SampleSuperstore
ORDER BY full_location ASC;


/*
BUSINESS PURPOSE

TRIM:
Prevent inconsistent customer, product and location labels.

REPLACE:
Consolidate naming variations across shipping classifications.

CONCAT:
Construct readable locations for geographic analysis.

LEN:
Support identification of potentially inconsistent city names.
*/



/*
=================================================================
PHASE 7 — FINANCIAL DATA TRANSFORMATION & PROFIT MARGINS
=================================================================

CONTENTS

7.1 — Quantify Individual Transaction Loss Magnitudes
7.2 — Standardise Financial Measures for Reporting
7.3 — Calculate Transaction-Level Profit Margins

=================================================================
*/

-- 7.1 — Quantify Individual Transaction Loss Magnitudes

SELECT
    City,
    Category,
    Sales,
    ROUND(Sales, 2) AS sales_rounded,
    Profit,
    ROUND(Profit, 2) AS profit_rounded,
    ABS(ROUND(Profit, 2)) AS loss_magnitude
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Profit < 0
ORDER BY Profit ASC;


-- 7.2 — Standardise Financial Measures for Reporting

SELECT
    Category,
    Sales,
    CAST(Sales AS INT) AS sales_as_int,
    CAST(Discount AS DECIMAL(5,2)) AS discount_clean,
    CAST(Profit AS DECIMAL(10,2)) AS profit_clean
FROM [Sample superstore].dbo.SampleSuperstore;


-- 7.3 — Calculate Transaction-Level Profit Margins

SELECT
    City,
    State,
    Category,
    Sub_Category,
    ROUND(Sales, 2) AS sales,
    ROUND(Profit, 2) AS profit,
    ROUND(
        (Profit / NULLIF(Sales, 0)) * 100,
        2
    ) AS profit_margin_pct
FROM [Sample superstore].dbo.SampleSuperstore
ORDER BY profit_margin_pct ASC;



/*
=================================================================
PHASE 8 — PRODUCT & GEOGRAPHIC SALES BENCHMARKING
=================================================================

CONTENTS

8.1 — Establish Category Revenue & Profit Benchmarks
8.2 — Identify States Exceeding Average Geographic Sales

=================================================================
*/

-- 8.1 — Establish Category Revenue & Profit Benchmarks

WITH category_summary AS (
    SELECT
        Category,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(AVG(Sales), 2) AS avg_sales,
        COUNT(*) AS total_orders
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Category
)
SELECT *
FROM category_summary
ORDER BY total_profit DESC;


-- 8.2 — Identify States Exceeding Average Geographic Sales

-- The benchmark uses State + Region groupings.

WITH state_sales AS (
    SELECT
        State,
        Region,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY State, Region
),

avg_sales AS (
    SELECT
        ROUND(AVG(total_sales), 2) AS avg_state_sales
    FROM state_sales
)

SELECT
    s.State,
    s.Region,
    s.total_sales,
    s.total_profit,
    a.avg_state_sales
FROM state_sales s
CROSS JOIN avg_sales a
WHERE s.total_sales > a.avg_state_sales
ORDER BY s.total_sales DESC;



/*
=================================================================
PHASE 9 — PRODUCT RANKING & REVENUE CONCENTRATION
=================================================================

CONTENTS

9.1 — Rank Product Subcategories by Profitability
9.2 — Measure Cumulative State Sales Within Regions
9.3 — Calculate Subcategory Revenue Contribution

=================================================================
*/

-- 9.1 — Rank Product Subcategories by Profitability

WITH sub_cat_profit AS (
    SELECT
        Category,
        Sub_Category,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(SUM(Sales), 2) AS total_sales
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Category, Sub_Category
)

SELECT
    Category,
    Sub_Category,
    total_sales,
    total_profit,
    RANK() OVER (
        PARTITION BY Category
        ORDER BY total_profit DESC
    ) AS profit_rank,

    DENSE_RANK() OVER (
        PARTITION BY Category
        ORDER BY total_profit DESC
    ) AS dense_rank
FROM sub_cat_profit
ORDER BY Category, profit_rank;


-- 9.2 — Measure Cumulative State Sales Within Regions

WITH region_sales AS (
    SELECT
        Region,
        State,
        ROUND(SUM(Sales), 2) AS state_sales
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Region, State
)

SELECT
    Region,
    State,
    state_sales,
    SUM(state_sales) OVER (
        PARTITION BY Region
        ORDER BY state_sales DESC
        ROWS BETWEEN UNBOUNDED PRECEDING
        AND CURRENT ROW
    ) AS running_total
FROM region_sales
ORDER BY Region, state_sales DESC;


-- 9.3 — Calculate Subcategory Revenue Contribution

WITH sub_sales AS (
    SELECT
        Category,
        Sub_Category,
        ROUND(SUM(Sales), 2) AS total_sales
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Category, Sub_Category
)

SELECT
    Category,
    Sub_Category,
    total_sales,
    ROUND(
        total_sales * 100.0 /
        SUM(total_sales) OVER(),
        2
    ) AS pct_of_total_sales
FROM sub_sales
ORDER BY pct_of_total_sales DESC;



/*
=================================================================
PHASE 10 — TRANSACTION PERFORMANCE & STATE PROFIT LEADERS
=================================================================

CONTENTS

10.1 — Identify Transactions Exceeding Average Sales
10.2 — Compare Sales Against Category Benchmarks
10.3 — Identify the Five Most Profitable State Markets

=================================================================
*/

-- 10.1 — Identify Transactions Exceeding Average Sales

SELECT
    City,
    State,
    Category,
    ROUND(Sales, 2) AS sales,
    ROUND(Profit, 2) AS profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Sales > (
    SELECT AVG(Sales)
    FROM [Sample superstore].dbo.SampleSuperstore
)
ORDER BY Sales DESC;


-- 10.2 — Compare Sales Against Category Benchmarks

SELECT
    Category,
    Sub_Category,
    ROUND(Sales, 2) AS sales,
    ROUND((
        SELECT AVG(s2.Sales)
        FROM [Sample superstore].dbo.SampleSuperstore s2
        WHERE s2.Category = s1.Category
    ), 2) AS category_avg_sales
FROM [Sample superstore].dbo.SampleSuperstore s1
ORDER BY Category, Sales DESC;


-- 10.3 — Identify the Five Most Profitable State Markets

SELECT TOP 5
    state_summary.State,
    state_summary.Region,
    state_summary.total_sales,
    state_summary.total_profit,
    state_summary.profit_margin
FROM (
    SELECT
        State,
        Region,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(
            SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
            2
        ) AS profit_margin
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY State, Region
) AS state_summary
ORDER BY total_profit DESC;



/*
=================================================================
PHASE 11 — REGIONAL SALES TARGET ATTAINMENT
=================================================================

CONTENTS

11.1 — Establish Regional Revenue Target Reference Table
11.2 — Populate Planned Sales Targets
11.3 — Calculate Regional Sales Target Variances
11.4 — Compare Actual Sales Against Available Targets
11.5 — Identify Unmatched Regional Actuals & Targets

=================================================================
*/

-- 11.1 — Establish Regional Revenue Target Reference Table

CREATE TABLE region_targets (
    REGION VARCHAR(50),
    sales_target DECIMAL(12,2)
);


-- 11.2 — Populate Planned Sales Targets

INSERT INTO region_targets (REGION, sales_target)
VALUES
('West', 800000.00),
('East', 700000.00),
('Central', 600000.00),
('South', 500000.00),
('North', 400000.00);


-- 11.3 — Calculate Regional Sales Target Variances
-- INNER JOIN: matched regions only.

WITH actual_sales AS (
    SELECT
        Region,
        ROUND(SUM(Sales), 2) AS actual_sales
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Region
)

SELECT
    a.Region,
    a.actual_sales,
    t.sales_target,
    ROUND(
        a.actual_sales - t.sales_target,
        2
    ) AS variance,

    CASE
        WHEN a.actual_sales >= t.sales_target
            THEN 'Target Met '
        ELSE 'Below Target'
    END AS status
FROM actual_sales a
INNER JOIN region_targets t
    ON a.Region = t.REGION
ORDER BY variance DESC;


-- 11.4 — Compare Actual Sales Against Available Targets
-- LEFT JOIN: retain all regions with actual sales.

WITH actual_sales AS (
    SELECT
        Region,
        ROUND(SUM(Sales), 2) AS actual_sales
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Region
)

SELECT
    a.Region,
    a.actual_sales,
    t.sales_target
FROM actual_sales a
LEFT JOIN region_targets t
    ON a.Region = t.REGION
ORDER BY a.actual_sales DESC;


-- 11.5 — Identify Unmatched Regional Actuals & Targets
-- FULL OUTER JOIN: retain both reference populations.

WITH actual_sales AS (
    SELECT
        Region,
        ROUND(SUM(Sales), 2) AS actual_sales
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Region
)

SELECT
    COALESCE(a.Region, t.Region) AS Region,
    a.actual_sales,
    t.sales_target
FROM actual_sales a
FULL OUTER JOIN region_targets t
    ON a.Region = t.Region
ORDER BY a.actual_sales DESC;



/*
=================================================================
PHASE 12 — REUSABLE BUSINESS INTELLIGENCE REPORTING
=================================================================

CONTENTS

12.1 — Create Regional Financial Performance View
12.2 — Create Product Subcategory Profitability View
12.3 — Examine Regional Margins & Loss-Making Products

=================================================================
*/

-- 12.1 — Create Regional Financial Performance View

CREATE VIEW vw_region_performance AS
SELECT
    Region,
    COUNT(*) AS total_orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profitm,
    ROUND(AVG(Discount), 2) AS avg_discount,
    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Region;


-- 12.2 — Create Product Subcategory Profitability View

CREATE VIEW vw_subcat_profitability AS
SELECT
    Category,
    Sub_Category,
    COUNT(*) AS total_orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Discount), 2) AS avg_discount,
    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct,

    CASE
        WHEN SUM(Profit) > 0 THEN 'Profitable'
        WHEN SUM(Profit) < 0 THEN 'Loss'
        ELSE 'Break Even'
    END AS profit_status
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Category, Sub_Category;


-- 12.3 — Examine Regional Margins & Loss-Making Products

SELECT *
FROM vw_region_performance
ORDER BY profit_margin_pct DESC;

SELECT *
FROM vw_subcat_profitability
WHERE profit_status = 'Loss'
ORDER BY total_profit ASC;



/*
=================================================================
PHASE 13 — AUTOMATED REGIONAL & CUSTOMER PERFORMANCE REPORTS
=================================================================

CONTENTS

13.1 — Create Parameterised Regional Performance Report
13.2 — Generate Performance Reports for Individual Regions
13.3 — Create Category & Customer Segment Profitability Reports
13.4 — Retrieve Customer-Category Profit Output

=================================================================
*/

-- 13.1 — Create Parameterised Regional Performance Report

CREATE PROCEDURE usp_sales_by_region
    @Region VARCHAR(50)
AS
BEGIN
    SELECT
        State,
        City,
        Category,
        Sub_Category,
        COUNT(*) AS total_orders,
        ROUND(SUM(Sales), 2) AS total_orders,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(
            SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
            2
        ) AS profit_margin_pct
    FROM [Sample superstore].dbo.SampleSuperstore
    WHERE Region = @Region
    GROUP BY State, City, Category, Sub_Category
    ORDER BY total_profit DESC;
END;


-- 13.2 — Generate Performance Reports for Individual Regions

EXEC usp_sales_by_region @Region = 'West';
EXEC usp_sales_by_region @Region = 'East';
EXEC usp_sales_by_region @Region = 'Central';
EXEC usp_sales_by_region @Region = 'South';


-- 13.3 — Create Category & Customer Segment Profitability Reports

CREATE PROCEDURE usp_category_segment_analysis
    @Category VARCHAR(50),
    @Segment VARCHAR(50),
    @TotalProfit DECIMAL(12,2) OUTPUT
AS
BEGIN

    SELECT
        Sub_Category,
        Ship_Mode,
        COUNT(*) AS total_orders,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(AVG(Discount), 2) AS avg_discount,
        ROUND(
            SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
            2
        ) AS profit_margin_pct
    FROM [Sample superstore].dbo.SampleSuperstore
    WHERE Category = @Category
      AND Segment = @Segment
    GROUP BY Sub_Category, Ship_Mode
    ORDER BY total_profit DESC;

    SELECT
        @TotalProfit = ROUND(SUM(Profit), 2)
    FROM [Sample superstore].dbo.SampleSuperstore
    WHERE Category = @Category
      AND Segment = @Segment;

END;


-- 13.4 — Retrieve Customer-Category Profit Output

DECLARE @profit DECIMAL(12,2);

EXEC usp_category_segment_analysis
    @Category = 'Technology',
    @Segment = 'Consumer',
    @TotalProfit = @profit OUTPUT;

SELECT @profit AS total_profit_returned;



/*
=================================================================
PHASE 14 — BUSINESS ANALYTICS QUERY PERFORMANCE OPTIMISATION
=================================================================

CONTENTS

14.1 — Establish Query Performance Baseline
14.2 — Create Indexes for Key Business Dimensions
14.3 — Evaluate Post-Index Query Performance

=================================================================
*/

-- 14.1 — Establish Query Performance Baseline

SET STATISTICS IO ON;
SET STATISTICS TIME ON;

SELECT
    Region,
    State,
    Category,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Region = 'West'
GROUP BY Region, State, Category
ORDER BY total_profit DESC;


-- 14.2 — Create Indexes for Key Business Dimensions

-- Original code drops existing indexes first.
-- These DROP statements require the indexes to exist.

DROP INDEX idx_region
ON [Sample superstore].dbo.SampleSuperstore;

DROP INDEX idx_category
ON [Sample superstore].dbo.SampleSuperstore;

DROP INDEX idx_region_category
ON [Sample superstore].dbo.SampleSuperstore;

DROP INDEX idx_state
ON [Sample superstore].dbo.SampleSuperstore;

DROP INDEX idx_segment
ON [Sample superstore].dbo.SampleSuperstore;


CREATE NONCLUSTERED INDEX idx_region
ON [Sample superstore].dbo.SampleSuperstore (Region);

CREATE NONCLUSTERED INDEX idx_category
ON [Sample superstore].dbo.SampleSuperstore (Category);

CREATE NONCLUSTERED INDEX idx_region_category
ON [Sample superstore].dbo.SampleSuperstore (Region, Category);

CREATE NONCLUSTERED INDEX idx_state
ON [Sample superstore].dbo.SampleSuperstore (State);

CREATE NONCLUSTERED INDEX idx_segment
ON [Sample superstore].dbo.SampleSuperstore (Segment);


-- 14.3 — Evaluate Post-Index Query Performance

SELECT
    Region,
    State,
    Category,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Region = 'West'
GROUP BY Region, State, Category
ORDER BY total_profit DESC;


-- Inspect index definitions.

SELECT
    i.name AS index_name,
    i.type_desc AS index_type,
    c.name AS column_name
FROM sys.indexes i
JOIN sys.index_columns ic
    ON i.object_id = ic.object_id
    AND i.index_id = ic.index_id
JOIN sys.columns c
    ON ic.object_id = c.object_id
    AND ic.column_id = c.column_id
WHERE i.object_id = OBJECT_ID('SampleSuperstore')
ORDER BY i.name;



/*
=================================================================
PHASE 15 — MONTHLY SALES TRENDS & SHIPPING PERFORMANCE
=================================================================

CONTENTS

15.1 — Establish Order & Shipping Date Fields
15.2 — Extract Business Reporting Calendar Dimensions
15.3 — Analyse Monthly Sales & Profit Trends
15.4 — Evaluate Shipping Lead Times by Service Type
15.5 — Compare Quarterly Regional Sales & Profitability

=================================================================
*/

-- 15.1 — Establish Order & Shipping Date Fields

ALTER TABLE [Sample superstore].dbo.SampleSuperstore
ADD Order_Date DATE,
    Ship_Date DATE;


-- Populate simulated dates.

UPDATE [Sample superstore].dbo.SampleSuperstore
SET
    Order_Date = DATEADD(
        DAY,
        ABS(CHECKSUM(NEWID()) % 1461),
        '2020-01-01'
    ),
    Ship_Date = DATEADD(
        DAY,
        ABS(CHECKSUM(NEWID()) % 1461) + 3,
        '2020-01-01'
    );


-- Inspect date fields.

SELECT TOP 5
    Order_Date,
    Ship_Date,
    Region,
    Sales
FROM [Sample superstore].dbo.SampleSuperstore;


-- 15.2 — Extract Business Reporting Calendar Dimensions

SELECT
    Order_Date,
    YEAR(Order_Date) AS order_year,
    MONTH(Order_Date) AS order_month,
    DAY(Order_Date) AS order_day,
    DATENAME(MONTH, Order_Date) AS month_name,
    DATENAME(WEEKDAY, Order_Date) AS day_of_week,
    DATEPART(QUARTER, Order_Date) AS quarter,
    DATEPART(WEEK, Order_Date) AS week_number
FROM [Sample superstore].dbo.SampleSuperstore
ORDER BY Order_Date ASC;


-- 15.3 — Analyse Monthly Sales & Profit Trends

SELECT
    YEAR(Order_Date) AS order_year,
    MONTH(Order_Date) AS order_month,
    DATENAME(MONTH, Order_Date) AS month_name,
    COUNT(*) AS total_orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Sales), 2) AS avg_order_value
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY
    YEAR(Order_Date),
    MONTH(Order_Date),
    DATENAME(MONTH, Order_Date)
ORDER BY order_year, order_month;


-- 15.4 — Evaluate Shipping Lead Times by Service Type

SELECT
    Ship_Mode,
    COUNT(*) AS total_orders,
    ROUND(
        AVG(DATEDIFF(DAY, Order_Date, Ship_Date)),
        1
    ) AS avg_ship_days,

    MIN(DATEDIFF(DAY, Order_Date, Ship_Date))
        AS min_ship_days,

    MAX(DATEDIFF(DAY, Order_Date, Ship_Date))
        AS max_ship_days,

    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Ship_Mode
ORDER BY avg_ship_days ASC;


-- 15.5 — Compare Quarterly Regional Sales & Profitability

SELECT
    YEAR(Order_Date) AS order_year,
    'Q' + CAST(
        DATEPART(QUARTER, Order_Date) AS VARCHAR
    ) AS quarter,

    Region,
    COUNT(*) AS total_orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY
    YEAR(Order_Date),
    DATEPART(QUARTER, Order_Date),
    Region
ORDER BY order_year, quarter, Region;



/*
=================================================================
PHASE 16 — CROSS-MARKET & ADVANCED REVENUE ANALYSIS
=================================================================

CONTENTS

16.1 — Compare Category Revenue Across Geographic Regions
16.2 — Compare Regional Profitability by Customer Segment
16.3 — Evaluate Quarterly Revenue Distribution by Region
16.4 — Measure Month-over-Month Revenue Growth
16.5 — Classify Sales Transactions Into Performance Quartiles
16.6 — Examine Category Profit Distribution & Percentiles

=================================================================
*/

-- 16.1 — Compare Category Revenue Across Geographic Regions

WITH pivot_result AS (
    SELECT Category, Central, East, South, West
    FROM (
        SELECT Category, Region, Sales
        FROM [Sample superstore].dbo.SampleSuperstore
    ) AS source_data

    PIVOT (
        SUM(Sales)
        FOR Region IN (
            [Central], [East], [South], [West]
        )
    ) AS pivot_table
)

SELECT
    Category,
    ROUND(Central, 2) AS Central,
    ROUND(East, 2) AS East,
    ROUND(South, 2) AS South,
    ROUND(West, 2) AS West
FROM pivot_result
ORDER BY Category;


-- 16.2 — Compare Regional Profitability by Customer Segment

WITH pivot_result AS (
    SELECT Region, Consumer, Corporate, [Home Office]
    FROM (
        SELECT Region, Segment, Profit
        FROM [Sample superstore].dbo.SampleSuperstore
    ) AS source_data

    PIVOT (
        SUM(Profit)
        FOR Segment IN (
            [Consumer], [Corporate], [Home Office]
        )
    ) AS pivot_table
)

SELECT
    Region,
    ROUND(Consumer, 2) AS Consumer,
    ROUND(Corporate, 2) AS Corporate,
    ROUND([Home Office], 2) AS Home_Office
FROM pivot_result
ORDER BY Region;


-- 16.3 — Evaluate Quarterly Revenue Distribution by Region

WITH pivot_result AS (
    SELECT Region, [Q1], [Q2], [Q3], [Q4]
    FROM (
        SELECT
            Region,
            'Q' + CAST(
                DATEPART(QUARTER, Order_Date) AS VARCHAR
            ) AS quarter,
            Sales
        FROM [Sample superstore].dbo.SampleSuperstore
    ) AS source_data

    PIVOT (
        SUM(Sales)
        FOR quarter IN ([Q1], [Q2], [Q3], [Q4])
    ) AS pivot_table
)

SELECT
    Region,
    ROUND([Q1], 2) AS Q1,
    ROUND([Q2], 2) AS Q2,
    ROUND([Q3], 2) AS Q3,
    ROUND([Q4], 2) AS Q4
FROM pivot_result
ORDER BY Region;


-- 16.4 — Measure Month-over-Month Revenue Growth

WITH monthly_sales AS (
    SELECT
        YEAR(Order_Date) AS order_year,
        MONTH(Order_Date) AS order_month,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY YEAR(Order_Date), MONTH(Order_Date)
)

SELECT
    order_year,
    order_month,
    total_sales,

    LAG(total_sales) OVER (
        ORDER BY order_year, order_month
    ) AS prev_month_sales,

    LEAD(total_sales) OVER (
        ORDER BY order_year, order_month
    ) AS next_month_sales,

    ROUND(
        (
            total_sales -
            LAG(total_sales) OVER (
                ORDER BY order_year, order_month
            )
        ) /
        NULLIF(
            LAG(total_sales) OVER (
                ORDER BY order_year, order_month
            ),
            0
        ) * 100,
        2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY order_year, order_month;


-- 16.5 — Classify Sales Transactions Into Performance Quartiles

WITH sales_buckets AS (
    SELECT
        Region,
        Category,
        Sub_Category,
        ROUND(Sales, 2) AS sales,
        ROUND(Profit, 2) AS profit,
        NTILE(4) OVER (
            ORDER BY Sales DESC
        ) AS sales_quartile
    FROM [Sample superstore].dbo.SampleSuperstore
)

SELECT
    Region,
    Category,
    Sub_Category,
    sales,
    profit,
    sales_quartile,

    CASE sales_quartile
        WHEN 1 THEN 'Top 25%'
        WHEN 2 THEN 'Upper Mid 25%'
        WHEN 3 THEN 'Lower Mid 25%'
        WHEN 4 THEN 'Bottom 25%'
    END AS performance_tier
FROM sales_buckets
ORDER BY sales_quartile, sales DESC;


-- 16.6 — Examine Category Profit Distribution & Percentiles

SELECT DISTINCT
    Category,

    ROUND(
        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY Profit)
        OVER (PARTITION BY Category),
        2
    ) AS p25_profit,

    ROUND(
        PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY Profit)
        OVER (PARTITION BY Category),
        2
    ) AS median_profit,

    ROUND(
        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY Profit)
        OVER (PARTITION BY Category),
        2
    ) AS p75_profit,

    ROUND(
        AVG(Profit) OVER (PARTITION BY Category),
        2
    ) AS avg_profit
FROM [Sample superstore].dbo.SampleSuperstore
ORDER BY Category;



/*
=================================================================
PHASE 17 — COMPREHENSIVE BUSINESS EDA & EXECUTIVE REPORTING
=================================================================

CONTENTS

17.1  — Calculate Enterprise-Wide Commercial KPIs
17.2  — Evaluate Regional Revenue Contributions
17.3  — Evaluate Customer Segment Revenue Contributions
17.4  — Evaluate Shipping Service Revenue Contributions
17.5  — Identify Top Ten Revenue-Generating States
17.6  — Identify Bottom Ten Revenue-Generating States
17.7  — Analyse Product Subcategory Revenue Concentration
17.8  — Establish Enterprise Profitability & Financial Loss KPIs
17.9  — Identify Regional Product Profitability Risks
17.10 — Identify Loss-Making Subcategories by Region
17.11 — Investigate Discounting & Profitability
17.12 — Analyse Monthly Profit Growth
17.13 — Profile Customer Segment Financial Performance
17.14 — Compare Customer, Product & Geographic Performance
17.15 — Evaluate Shipping Service Operational Performance
17.16 — Examine Shipping Preferences Across Customer Markets
17.17 — Develop Consolidated Executive Analytics View
17.18 — Validate Executive Reporting & Financial Results
17.19 — Recreate Regional & Product Reporting Views
17.20 — Inspect Final Enterprise Reporting Outputs

=================================================================
*/

-- =========================================================
-- 17.1 — Calculate Enterprise-Wide Commercial KPIs
-- =========================================================

SELECT
    COUNT(*) AS total_orders,
    SUM(Quantity) AS total_units_sold,
    ROUND(SUM(Sales), 2) AS total_revenue,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Sales), 2) AS avg_order_value,
    ROUND(AVG(Discount) * 100, 2) AS avg_discount_pct,
    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS overall_profit_margin_pct,
    ROUND(MIN(Sales), 2) AS min_order_value,
    ROUND(MAX(Sales), 2) AS max_order_value
FROM [Sample superstore].dbo.SampleSuperstore;


-- =========================================================
-- 17.2 — Evaluate Regional Revenue Contributions
-- =========================================================

SELECT
    Region,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(
        SUM(Sales) * 100.0 /
        SUM(SUM(Sales)) OVER(),
        2
    ) AS pct_of_total
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Region
ORDER BY total_sales DESC;


-- =========================================================
-- 17.3 — Evaluate Customer Segment Revenue Contributions
-- =========================================================

SELECT
    Segment,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(
        SUM(Sales) * 100.0 /
        SUM(SUM(Sales)) OVER(),
        2
    ) AS pct_of_total
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Segment
ORDER BY total_sales DESC;


-- =========================================================
-- 17.4 — Evaluate Shipping Service Revenue Contributions
-- =========================================================

SELECT
    Ship_Mode,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(
        SUM(Sales) * 100.0 /
        SUM(SUM(Sales)) OVER(),
        2
    ) AS pct_of_total
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Ship_Mode
ORDER BY total_sales DESC;


-- =========================================================
-- 17.5 — Identify Top Ten Revenue-Generating States
-- =========================================================

SELECT TOP 10
    State,
    Region,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY State, Region
ORDER BY total_sales DESC;


-- =========================================================
-- 17.6 — Identify Bottom Ten Revenue-Generating States
-- =========================================================

SELECT TOP 10
    State,
    Region,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY State, Region
ORDER BY total_sales ASC;


-- =========================================================
-- 17.7 — Analyse Product Subcategory Revenue Concentration
-- =========================================================

WITH subcat_sales AS (
    SELECT
        Category,
        Sub_Category,
        COUNT(*) AS orders,
        SUM(Quantity) AS units_sold,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(AVG(Discount) * 100, 2) AS avg_discount_pct,
        ROUND(
            SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
            2
        ) AS profit_margin_pct
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY Category, Sub_Category
)

SELECT
    Category,
    Sub_Category,
    orders,
    units_sold,
    total_sales,
    total_profit,
    avg_discount_pct,
    profit_margin_pct,

    RANK() OVER (
        ORDER BY total_sales DESC
    ) AS sales_rank,

    ROUND(
        total_sales * 100.0 /
        SUM(total_sales) OVER(),
        2
    ) AS pct_of_total,

    ROUND(
        SUM(total_sales) OVER (
            ORDER BY total_sales DESC
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ),
        2
    ) AS running_total_sales
FROM subcat_sales
ORDER BY sales_rank;


-- =========================================================
-- 17.8 — Establish Enterprise Profitability & Loss KPIs
-- =========================================================

SELECT
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Profit), 2) AS avg_profit_per_order,
    ROUND(MIN(Profit), 2) AS worst_loss,
    ROUND(MAX(Profit), 2) AS best_profit,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS overall_margin_pct,

    SUM(CASE WHEN Profit < 0 THEN 1 ELSE 0 END)
        AS loss_orders,

    SUM(CASE WHEN Profit = 0 THEN 1 ELSE 0 END)
        AS break_even_orders,

    SUM(CASE WHEN Profit > 0 THEN 1 ELSE 0 END)
        AS profitable_orders,

    ROUND(
        SUM(CASE WHEN Profit < 0 THEN 1.0 ELSE 0 END) /
        NULLIF(COUNT(*), 0) * 100,
        2
    ) AS loss_order_pct
FROM [Sample superstore].dbo.SampleSuperstore;


-- =========================================================
-- 17.9 — Identify Regional Product Profitability Risks
-- =========================================================

SELECT
    Region,
    Category,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS margin_pct,

    CASE
        WHEN SUM(Profit) < 0 THEN 'LOSS'
        WHEN SUM(Profit) = 0 THEN 'BREAK EVEN'
        ELSE 'PROFIT'
    END AS status
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Region, Category
ORDER BY total_profit ASC;


-- =========================================================
-- 17.10 — Identify Loss-Making Subcategories by Region
-- =========================================================

SELECT
    Category,
    Sub_Category,
    Region,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Discount) * 100, 2) AS avg_discount_pct,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS margin_pct
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Category, Sub_Category, Region
HAVING SUM(Profit) < 0
ORDER BY total_profit ASC;


-- =========================================================
-- 17.11 — Investigate Discounting & Profitability
-- =========================================================

SELECT
    CASE
        WHEN Discount = 0
            THEN 'No Discount'

        WHEN Discount > 0 AND Discount <= 0.2
            THEN 'Low (1-20%)'

        WHEN Discount > 0.2 AND Discount <= 0.4
            THEN 'Medium (21-40%)'

        WHEN Discount > 0.4 AND Discount <= 0.6
            THEN 'High (41-60%)'

        WHEN Discount > 0.6
            THEN 'Extreme (>60%)'
    END AS discount_bucket,

    COUNT(*) AS orders,
    ROUND(AVG(Sales), 2) AS avg_sales,
    ROUND(AVG(Profit), 2) AS avg_profit,
    ROUND(SUM(Profit), 2) AS total_profit,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS margin_pct
FROM [Sample superstore].dbo.SampleSuperstore

GROUP BY
    CASE
        WHEN Discount = 0
            THEN 'No Discount'

        WHEN Discount > 0 AND Discount <= 0.2
            THEN 'Low (1-20%)'

        WHEN Discount > 0.2 AND Discount <= 0.4
            THEN 'Medium (21-40%)'

        WHEN Discount > 0.4 AND Discount <= 0.6
            THEN 'High (41-60%)'

        WHEN Discount > 0.6
            THEN 'Extreme (>60%)'
    END
ORDER BY avg_profit DESC;


-- =========================================================
-- 17.12 — Analyse Monthly Profit Growth
-- =========================================================

;WITH monthly_profit AS (
    SELECT
        YEAR(Order_Date) AS order_year,
        MONTH(Order_Date) AS order_month,
        DATENAME(MONTH, Order_Date) AS month_name,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(SUM(Sales), 2) AS total_sales
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY
        YEAR(Order_Date),
        MONTH(Order_Date),
        DATENAME(MONTH, Order_Date)
)

SELECT
    order_year,
    order_month,
    month_name,
    total_sales,
    total_profit,

    ROUND(
        total_profit / NULLIF(total_sales, 0) * 100,
        2
    ) AS margin_pct,

    LAG(total_profit) OVER (
        ORDER BY order_year, order_month
    ) AS prev_month_profit,

    ROUND(
        (
            total_profit -
            LAG(total_profit) OVER (
                ORDER BY order_year, order_month
            )
        ) /
        NULLIF(
            ABS(
                LAG(total_profit) OVER (
                    ORDER BY order_year, order_month
                )
            ),
            0
        ) * 100,
        2
    ) AS mom_profit_growth_pct
FROM monthly_profit
ORDER BY order_year, order_month;


-- =========================================================
-- 17.13 — Profile Customer Segment Financial Performance
-- =========================================================

SELECT
    Segment,
    COUNT(*) AS total_orders,
    SUM(Quantity) AS total_units,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Sales), 2) AS avg_order_value,
    ROUND(AVG(Discount) * 100, 2) AS avg_discount_pct,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct,

    ROUND(
        SUM(Sales) * 100.0 /
        SUM(SUM(Sales)) OVER(),
        2
    ) AS pct_of_total_sales,

    SUM(CASE WHEN Profit < 0 THEN 1 ELSE 0 END)
        AS loss_orders
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Segment
ORDER BY total_profit DESC;


-- =========================================================
-- 17.14 — Compare Customer, Product & Geographic Performance
-- =========================================================

SELECT
    Segment,
    Category,
    Region,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Discount) * 100, 2) AS avg_discount_pct,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS margin_pct,

    CASE
        WHEN SUM(Profit) < 0 THEN 'LOSS'
        WHEN SUM(Profit) = 0 THEN 'BREAK EVEN'
        ELSE 'PROFIT'
    END AS status
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Segment, Category, Region
ORDER BY total_profit ASC;


-- =========================================================
-- 17.15 — Evaluate Shipping Service Operational Performance
-- =========================================================

SELECT
    Ship_Mode,
    COUNT(*) AS total_orders,
    SUM(Quantity) AS total_units,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Sales), 2) AS avg_order_value,
    ROUND(AVG(Discount) * 100, 2) AS avg_discount_pct,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS margin_pct,

    ROUND(
        AVG(DATEDIFF(DAY, Order_Date, Ship_Date)),
        1
    ) AS avg_ship_days,

    ROUND(
        SUM(Sales) * 100.0 /
        SUM(SUM(Sales)) OVER(),
        2
    ) AS pct_of_total_sales
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Ship_Mode
ORDER BY total_profit DESC;


-- =========================================================
-- 17.16 — Examine Shipping Preferences Across Customer Markets
-- =========================================================

SELECT
    Segment,
    Region,
    Ship_Mode,
    COUNT(*) AS orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,

    ROUND(
        AVG(DATEDIFF(DAY, Order_Date, Ship_Date)),
        1
    ) AS avg_ship_days,

    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (
            PARTITION BY Segment, Region
        ),
        2
    ) AS pct_of_segment_region
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Segment, Region, Ship_Mode
ORDER BY Segment, Region, orders DESC;


-- =========================================================
-- 17.17 — Develop Consolidated Executive Analytics View
-- =========================================================

CREATE VIEW vw_master_eda AS

WITH base AS (
    SELECT
        Region,
        State,
        City,
        Segment,
        Category,
        Sub_Category,
        Ship_Mode,

        YEAR(Order_Date) AS order_year,

        'Q' + CAST(
            DATEPART(QUARTER, Order_Date) AS VARCHAR
        ) AS quarter,

        MONTH(Order_Date) AS order_month,

        DATENAME(MONTH, Order_Date) AS month_name,

        COUNT(*) AS total_orders,
        SUM(Quantity) AS total_units,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit,
        ROUND(AVG(Sales), 2) AS avg_order_value,
        ROUND(AVG(Discount) * 100, 2) AS avg_discount_pct,

        ROUND(
            SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
            2
        ) AS profit_margin_pct,

        ROUND(
            AVG(DATEDIFF(DAY, Order_Date, Ship_Date)),
            1
        ) AS avg_ship_days,

        SUM(CASE WHEN Profit < 0 THEN 1 ELSE 0 END)
            AS loss_orders,

        CASE
            WHEN SUM(Profit) > 0 THEN 'Profitable'
            WHEN SUM(Profit) < 0 THEN 'Loss'
            ELSE 'Break Even'
        END AS profit_status

    FROM [Sample superstore].dbo.SampleSuperstore

    GROUP BY
        Region,
        State,
        City,
        Segment,
        Category,
        Sub_Category,
        Ship_Mode,
        YEAR(Order_Date),
        DATEPART(QUARTER, Order_Date),
        MONTH(Order_Date),
        DATENAME(MONTH, Order_Date)
)

SELECT
    *,

    RANK() OVER (
        ORDER BY total_sales DESC
    ) AS sales_rank,

    RANK() OVER (
        ORDER BY total_profit DESC
    ) AS profit_rank,

    ROUND(
        total_sales * 100.0 /
        SUM(total_sales) OVER(),
        2
    ) AS pct_of_total_sales,

    ROUND(
        total_profit * 100.0 /
        NULLIF(SUM(total_profit) OVER(), 0),
        2
    ) AS pct_of_total_profit
FROM base;


-- =========================================================
-- 17.18 — Validate Executive Reporting & Financial Results
-- =========================================================

-- Inspect all reporting-level performance records.

SELECT *
FROM vw_master_eda
ORDER BY profit_rank;


-- Identify the ten most profitable reporting groups.

SELECT TOP 10 *
FROM vw_master_eda
ORDER BY total_profit DESC;


-- Identify reporting groups generating losses.

SELECT *
FROM vw_master_eda
WHERE profit_status = 'Loss'
ORDER BY total_profit ASC;


-- Reconcile the reporting view to regional financial totals.

SELECT
    Region,
    SUM(total_orders) AS orders,
    SUM(total_sales) AS sales,
    SUM(total_profit) AS profit
FROM vw_master_eda
GROUP BY Region
ORDER BY profit DESC;


-- =========================================================
-- 17.19 — Recreate Regional & Product Reporting Views
-- =========================================================

-- Original source repeats these CREATE VIEW statements.
-- Existing views would need appropriate handling before
-- re-creation.

CREATE VIEW vw_region_performance AS
SELECT
    Region,
    COUNT(*) AS total_orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Discount), 2) AS avg_discount,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Region;


CREATE VIEW vw_subcat_profitability AS
SELECT
    Category,
    Sub_Category,
    COUNT(*) AS total_orders,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit,
    ROUND(AVG(Discount), 2) AS avg_discount,

    ROUND(
        SUM(Profit) / NULLIF(SUM(Sales), 0) * 100,
        2
    ) AS profit_margin_pct,

    CASE
        WHEN SUM(Profit) > 0 THEN 'Profitable'
        WHEN SUM(Profit) < 0 THEN 'Loss'
        ELSE 'Break Even'
    END AS profit_status
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Category, Sub_Category;


-- =========================================================
-- 17.20 — Inspect Final Enterprise Reporting Outputs
-- =========================================================

-- Regional revenue and profitability view.

SELECT *
FROM vw_region_performance;


-- Product subcategory profitability view.

SELECT *
FROM vw_subcat_profitability;


-- Consolidated enterprise analysis view.

SELECT *
FROM vw_master_eda;


-- Raw data reference.

SELECT TOP 10 *
FROM SampleSuperstore;


/*
=================================================================
                  END OF SQL BUSINESS ANALYSIS
=================================================================

ANALYTICAL COVERAGE

1.  Business data exploration
2.  Enterprise revenue analysis
3.  Regional sales performance
4.  Product category profitability
5.  Data quality assessment
6.  Transaction cleaning
7.  Financial metric transformation
8.  Business benchmarking
9.  Product ranking
10. Revenue concentration
11. Sales target performance
12. Reusable reporting views
13. Automated business reporting
14. Query performance optimisation
15. Temporal & shipping analysis
16. Advanced comparative analysis
17. Consolidated enterprise EDA

=================================================================
*/
