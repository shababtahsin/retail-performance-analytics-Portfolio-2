/* SAMPLE SUPERSTORE | Retail performance analysis | Shah Tahsin
   SQL Server 2017+ / SSMS
   Prerequisite: import the original 13-column CSV into
   [Sample superstore].dbo.SampleSuperstore using the column names below.
   Run Section 1 first; stop if the source does not reconcile.
   This production analysis replaces the earlier practice script.
   No source records are updated or deleted; no synthetic dates are used.
   Grain: one source sales record, not a distinct order or customer.
   Sales is reported as recorded; discounts are not deducted again.
   SQL percentages below are expressed on a 0–100 scale.
*/
USE [Sample superstore];
GO

-- 1. Source validation and reconciliation
SELECT COUNT_BIG(*) AS total_records,
       SUM(CAST(Sales AS decimal(19,4))) AS total_sales,
       SUM(CAST(Profit AS decimal(19,4))) AS total_profit,
       SUM(CAST(Quantity AS bigint)) AS total_quantity,
       SUM(CASE WHEN Profit < 0 THEN 1 ELSE 0 END) AS loss_records
FROM dbo.SampleSuperstore;
-- Expected: 9994 records, 2297200.86 sales, 286397.02 profit,
-- 37873 units, 1871 loss records (financial totals rounded to cents).
SELECT COUNT_BIG(*) AS records_with_missing_or_invalid_values
FROM dbo.SampleSuperstore
WHERE Ship_Mode IS NULL OR Segment IS NULL OR Country IS NULL
   OR City IS NULL OR State IS NULL OR Postal_Code IS NULL
   OR Region IS NULL OR Category IS NULL OR Sub_Category IS NULL
   OR Sales IS NULL OR Quantity IS NULL OR Discount IS NULL OR Profit IS NULL
   OR Sales < 0 OR Quantity <= 0 OR Discount < 0 OR Discount > 1;
-- Identical rows are candidates for review, not proven duplicate orders.
SELECT Ship_Mode, Segment, Country, City, State, Postal_Code, Region,
       Category, Sub_Category, Sales, Quantity, Discount, Profit,
       COUNT_BIG(*) AS matching_records
FROM dbo.SampleSuperstore
GROUP BY Ship_Mode, Segment, Country, City, State, Postal_Code, Region,
         Category, Sub_Category, Sales, Quantity, Discount, Profit
HAVING COUNT_BIG(*) > 1;
GO

-- 2. Reusable record-level reporting view (preserves all rows)
CREATE OR ALTER VIEW dbo.vw_master_eda AS
SELECT TRIM(Ship_Mode) AS Ship_Mode, TRIM(Segment) AS Segment,
       TRIM(Country) AS Country, TRIM(City) AS City, TRIM(State) AS State,
       Postal_Code, TRIM(Region) AS Region, TRIM(Category) AS Category,
       TRIM(Sub_Category) AS Sub_Category,
       CAST(Sales AS decimal(19,4)) AS Sales,
       Quantity, CAST(Discount AS decimal(9,4)) AS Discount,
       CAST(Profit AS decimal(19,4)) AS Profit,
       CASE WHEN Profit < 0 THEN 'Loss' WHEN Profit > 0 THEN 'Profitable'
            WHEN Profit = 0 THEN 'Break Even' ELSE 'Unknown' END AS profit_status,
       CASE WHEN Discount = 0 THEN 'No Discount'
            WHEN Discount > 0 AND Discount <= 0.2 THEN 'Low 1-20%'
            WHEN Discount > 0.2 AND Discount <= 0.4 THEN 'Medium 21-40%'
            WHEN Discount > 0.4 AND Discount <= 0.6 THEN 'High 41-60%'
            WHEN Discount > 0.6 AND Discount <= 1 THEN 'Extreme >60%'
            ELSE 'Unknown' END AS discount_bucket,
       CASE WHEN Discount = 0 THEN 1 WHEN Discount > 0 AND Discount <= 0.2 THEN 2
            WHEN Discount > 0.2 AND Discount <= 0.4 THEN 3
            WHEN Discount > 0.4 AND Discount <= 0.6 THEN 4
            WHEN Discount > 0.6 AND Discount <= 1 THEN 5 ELSE 6 END AS discount_bucket_sort
FROM dbo.SampleSuperstore;
GO

-- 3. Reusable regional and product summaries (not dimension tables)
CREATE OR ALTER VIEW dbo.vw_region_performance AS
SELECT Region, COUNT_BIG(*) AS total_records, SUM(Sales) AS total_sales,
       SUM(Profit) AS total_profit, AVG(Discount)*100.0 AS avg_discount_pct,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct
FROM dbo.vw_master_eda GROUP BY Region;
GO
CREATE OR ALTER VIEW dbo.vw_subcat_profitability AS
SELECT Category, Sub_Category, COUNT_BIG(*) AS total_records,
       SUM(Sales) AS total_sales, SUM(Profit) AS total_profit,
       AVG(Discount)*100.0 AS avg_discount_pct,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct,
       CASE WHEN SUM(Profit)<0 THEN 'Loss' WHEN SUM(Profit)>0 THEN 'Profitable'
            ELSE 'Break Even' END AS profit_status
FROM dbo.vw_master_eda GROUP BY Category, Sub_Category;
GO

-- 4. Executive KPIs (weighted portfolio margin; unweighted average discount)
SELECT COUNT_BIG(*) AS total_records, SUM(Sales) AS total_sales,
       SUM(Profit) AS total_profit, SUM(CAST(Quantity AS bigint)) AS total_quantity,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct,
       AVG(Sales) AS avg_sales_per_record, AVG(Discount)*100.0 AS avg_discount_pct,
       SUM(CASE WHEN Profit<0 THEN 1 ELSE 0 END) AS loss_records,
       100.0*SUM(CASE WHEN Profit<0 THEN 1 ELSE 0 END)/NULLIF(COUNT_BIG(*),0) AS loss_record_pct,
       MIN(Profit) AS lowest_record_profit, MAX(Profit) AS highest_record_profit
FROM dbo.vw_master_eda;

-- 5. Revenue and profitability by region, product and segment
SELECT * FROM dbo.vw_region_performance ORDER BY total_sales DESC;
SELECT Category, SUM(Sales) AS total_sales, SUM(Profit) AS total_profit,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct,
       100.0*SUM(Sales)/NULLIF(SUM(SUM(Sales)) OVER(),0) AS sales_share_pct
FROM dbo.vw_master_eda GROUP BY Category ORDER BY total_sales DESC;
SELECT TOP (10) * FROM dbo.vw_subcat_profitability ORDER BY total_sales DESC, Sub_Category;
SELECT * FROM dbo.vw_subcat_profitability WHERE total_profit<0 ORDER BY total_profit;
SELECT Segment, COUNT_BIG(*) AS total_records, SUM(Sales) AS total_sales,
       SUM(Profit) AS total_profit, AVG(Sales) AS avg_sales_per_record,
       SUM(CAST(Quantity AS bigint)) AS total_quantity, AVG(Discount)*100.0 AS avg_discount_pct,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct
FROM dbo.vw_master_eda GROUP BY Segment ORDER BY total_sales DESC;
SELECT Region, Segment, SUM(Sales) AS total_sales,
       100.0*SUM(Sales)/NULLIF(SUM(SUM(Sales)) OVER(PARTITION BY Region),0) AS regional_sales_share_pct
FROM dbo.vw_master_eda GROUP BY Region, Segment ORDER BY Region, total_sales DESC;
SELECT Region, Category, SUM(Profit) AS total_profit
FROM dbo.vw_master_eda GROUP BY Region, Category ORDER BY Region, total_profit DESC;

-- 6. Geography and shipping method (no delivery speed inference)
SELECT State, SUM(Sales) AS total_sales, SUM(Profit) AS total_profit,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct
FROM dbo.vw_master_eda GROUP BY State ORDER BY total_sales DESC;
SELECT TOP (10) State, SUM(Profit) AS total_profit
FROM dbo.vw_master_eda GROUP BY State ORDER BY total_profit DESC, State;
SELECT Country, State, City, SUM(Sales) AS total_sales, SUM(Profit) AS total_profit
FROM dbo.vw_master_eda GROUP BY Country, State, City ORDER BY total_sales DESC;
SELECT Ship_Mode, COUNT_BIG(*) AS total_records, SUM(Sales) AS total_sales,
       100.0*COUNT_BIG(*)/NULLIF(SUM(COUNT_BIG(*)) OVER(),0) AS record_share_pct
FROM dbo.vw_master_eda GROUP BY Ship_Mode ORDER BY total_sales DESC;

-- 7. Discount association and loss-record profile (not causal inference)
SELECT discount_bucket, COUNT_BIG(*) AS total_records, SUM(Sales) AS total_sales,
       SUM(Profit) AS total_profit, AVG(Discount)*100.0 AS avg_discount_pct,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct
FROM dbo.vw_master_eda GROUP BY discount_bucket, discount_bucket_sort ORDER BY discount_bucket_sort;
SELECT COUNT_BIG(*) AS loss_records, SUM(Sales) AS total_sales,
       SUM(Profit) AS total_profit, AVG(Discount)*100.0 AS avg_discount_pct,
       100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct
FROM dbo.vw_master_eda WHERE Profit<0;

-- 8. Advanced analytical techniques: CTE, ranking, cumulative share, quartiles
WITH ranked AS (
    SELECT Category, Sub_Category, total_sales, total_profit,
           RANK() OVER (PARTITION BY Category ORDER BY total_profit DESC) AS profit_rank,
           SUM(total_sales) OVER (ORDER BY total_sales DESC, Category, Sub_Category ROWS UNBOUNDED PRECEDING) AS cumulative_sales
    FROM dbo.vw_subcat_profitability
)
SELECT *, 100.0*cumulative_sales/NULLIF(SUM(total_sales) OVER(),0) AS cumulative_sales_pct
FROM ranked ORDER BY total_sales DESC, Category, Sub_Category;
WITH states AS (
    SELECT State, SUM(Sales) AS total_sales FROM dbo.vw_master_eda GROUP BY State
), benchmark AS (SELECT AVG(total_sales) AS avg_state_sales FROM states)
SELECT s.State, s.total_sales, b.avg_state_sales FROM states s CROSS JOIN benchmark b
WHERE s.total_sales>b.avg_state_sales ORDER BY s.total_sales DESC;
SELECT Category, Sub_Category, total_profit,
       NTILE(4) OVER(ORDER BY total_profit DESC, Category, Sub_Category) AS profit_quartile
FROM dbo.vw_subcat_profitability;
SELECT DISTINCT Category,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Sales) OVER(PARTITION BY Category) AS median_record_sales
FROM dbo.vw_master_eda;
SELECT Region, [Consumer], [Corporate], [Home Office]
FROM (SELECT Region, Segment, Profit FROM dbo.vw_master_eda) AS src
PIVOT (SUM(Profit) FOR Segment IN ([Consumer],[Corporate],[Home Office])) AS p;
GO

-- 9. Parameterised reporting procedures
CREATE OR ALTER PROCEDURE dbo.usp_sales_by_region @Region varchar(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT State, City, Category, Sub_Category, COUNT_BIG(*) AS total_records,
           SUM(Sales) AS total_sales, SUM(Profit) AS total_profit,
           100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct
    FROM dbo.vw_master_eda WHERE Region=@Region
    GROUP BY State, City, Category, Sub_Category ORDER BY total_profit DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_category_segment_analysis
    @Category varchar(50), @Segment varchar(50), @TotalProfit decimal(19,4) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Sub_Category, Ship_Mode, COUNT_BIG(*) AS total_records,
           SUM(Sales) AS total_sales, SUM(Profit) AS total_profit,
           AVG(Discount)*100.0 AS avg_discount_pct,
           100.0*SUM(Profit)/NULLIF(SUM(Sales),0) AS profit_margin_pct
    FROM dbo.vw_master_eda WHERE Category=@Category AND Segment=@Segment
    GROUP BY Sub_Category, Ship_Mode ORDER BY total_profit DESC;
    SELECT @TotalProfit=SUM(Profit) FROM dbo.vw_master_eda
    WHERE Category=@Category AND Segment=@Segment;
END;
GO
EXEC dbo.usp_sales_by_region @Region='West';
DECLARE @profit decimal(19,4);
EXEC dbo.usp_category_segment_analysis @Category='Technology', @Segment='Consumer', @TotalProfit=@profit OUTPUT;
SELECT @profit AS total_profit_returned;
GO

-- 10. Optional indexing exercise (not executed; benchmark before and after).
-- SET STATISTICS IO ON;
-- SET STATISTICS TIME ON;
-- SELECT SUM(Sales) FROM dbo.SampleSuperstore WHERE Region='West' AND Category='Technology';
-- CREATE NONCLUSTERED INDEX idx_region_category ON dbo.SampleSuperstore(Region, Category) INCLUDE (Sales);
-- Repeat the identical query and compare execution plan and logical reads.
-- SET STATISTICS IO OFF;
-- SET STATISTICS TIME OFF;
-- No performance improvement is claimed without measurement.

-- Power BI uses Fact_Sales and three dimensions, not joined summary views.
-- SQL outputs are independent reconciliation benchmarks; live connection not asserted.


/*
=================================================================
              SAMPLE SUPERSTORE
       SQL MASTER RETRIEVAL — PHASE LIST
=================================================================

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
TOTAL PHASES: 17
=================================================================
*/

-- ============================================================

-- Dataset: Sample Superstore — Employee Practice
-- ============================================================


-- ============================================================
-- 1.1 — Confirm SQL Query Execution
-- ============================================================
-- Business Question:
-- Can SQL Server execute a simple SELECT statement and
-- return a text message?

SELECT
    'Hello, SQL World!' AS my_first_message;


-- ============================================================
-- 1.2 — Explore Sample Employee Attributes
-- ============================================================
-- Business Question:
-- How can we display sample employee names, ages,
-- and salaries using literal values?

SELECT
    'John' AS first_name,
    'Smith' AS last_name,
    28 AS Age,
    75000.00 AS salary;


-- ============================================================
-- 1.3 — Establish Employee Reference Table
-- ============================================================
-- Business Question:
-- How do we create an employees table containing
-- employee identifiers, names, ages, and salaries?

CREATE TABLE employees (
    employee_id INT,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    age INT,
    salary DECIMAL(10,2)
);


-- ============================================================
-- 1.4 — Populate Employee Records
-- ============================================================
-- Business Question:
-- How do we insert the three supplied employee
-- records into the employees table?

INSERT INTO employees (
    employee_id,
    first_name,
    last_name,
    age,
    salary
)
VALUES
    (1, 'John', 'Smith', 28, 75000.00),
    (2, 'Sarah', 'Johnson', 34, 92000.00),
    (3, 'Mike', 'Davis', 45, 11000.00);


-- ============================================================
-- 1.5 — Inspect Employee Records
-- ============================================================
-- Business Question:
-- What employee information is currently stored
-- in the employees table?

SELECT *
FROM employees;


-- ============================================================
-- 1.6 — Update Employee Salary Information
-- ============================================================
-- Business Question:
-- How can we change the salary of employee 3
-- to 110000 while preserving other employee records?

UPDATE employees
SET salary = 110000.00
WHERE employee_id = 3;


-- ============================================================
-- 1.7 — Validate Updated Employee Records
-- ============================================================
-- Business Question:
-- Was the salary update applied correctly, and
-- what employee records are now stored?

SELECT *
FROM employees;



-- ============================================================
-- LISTING 2 — BUSINESS DATA ACQUISITION
--             & INITIAL EXPLORATION
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 2.1 — Establish Superstore Analytical Database
-- ============================================================
-- Business Question:
-- How do we create a database named superstore_db
-- and select it as our working analytical database?
--
-- Simple Explanation:
-- Create a new workspace for SQL analysis.
--
-- Original GitHub SQL restored.
-- Run CREATE DATABASE only if the database does not exist.

CREATE DATABASE superstore_db;
GO

USE superstore_db;
GO


-- ============================================================
-- 2.2 — Verify Retail Transaction Dataset
-- ============================================================
-- Business Question:
-- What do the first ten records of SampleSuperstore
-- contain?
--
-- Simple Explanation:
-- Look at ten rows to understand the dataset.

SELECT TOP 10 *
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 2.3 — Examine Technology Category Sales
-- ============================================================
-- Business Question:
-- Which Technology transactions generate the highest
-- sales, and what profit does each transaction produce?
--
-- Simple Explanation:
-- Find Technology sales and rank them by sales value.

SELECT
    Category,
    Sub_Category,
    Sales,
    Profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Category = 'Technology'
ORDER BY Sales DESC;


-- ============================================================
-- 2.4 — Identify Loss-Making Transactions
-- ============================================================
-- Business Question:
-- Which individual retail transactions generate
-- negative profits, ranked from greatest loss?
--
-- Simple Explanation:
-- Find transactions where the business lost money.

SELECT
    Category,
    Sub_Category,
    Sales,
    Profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Profit < 0
ORDER BY Profit ASC;


-- ============================================================
-- 2.5 — Identify Highest-Value Sales in the Western Region
-- ============================================================
-- Business Question:
-- What are the ten highest-value sales transactions
-- recorded in the Western region?
--
-- Simple Explanation:
-- Find the ten biggest sales in the West.

SELECT TOP 10
    City,
    State,
    Category,
    Sales,
    Profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Region = 'West'
ORDER BY Sales DESC;


-- ============================================================
-- END OF LISTING 2
-- ============================================================




-- ============================================================
-- LISTING 3 — ENTERPRISE REVENUE & PRODUCT PORTFOLIO
--             PERFORMANCE
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 3.1 — Establish Enterprise Revenue & Profitability KPIs
-- ============================================================
-- Business Question:
-- Across the entire retail dataset, how many transaction
-- records exist, how much total sales and profit were
-- generated, and what are the average, minimum, and
-- maximum transaction sales values?

SELECT
    COUNT(*) AS total_orders,
    SUM(Sales) AS total_sales,
    SUM(Profit) AS total_profit,
    AVG(Sales) AS avg_sales,
    MIN(Sales) AS min_sales,
    MAX(Sales) AS max_sales
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 3.2 — Compare Regional Revenue & Profit Contributions
-- ============================================================
-- Business Question:
-- How much total sales and total profit does each
-- geographic region generate, and which regions
-- rank highest by total sales?

SELECT
    Region,
    SUM(Sales) AS total_sales,
    SUM(Profit) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Region
ORDER BY total_sales DESC;


-- ============================================================
-- 3.3 — Evaluate Category Sales, Profitability & Discounts
-- ============================================================
-- Business Question:
-- For each product category, how many transaction records
-- exist, how much total sales and profit were generated,
-- and what is the average discount?
-- Rank categories by highest total profit.

SELECT
    Category,
    COUNT(*) AS total_orders,
    SUM(Sales) AS total_sales,
    SUM(Profit) AS total_profit,
    AVG(Discount) AS avg_discount
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Category
ORDER BY total_profit DESC;



-- ============================================================
-- LISTING 4 — GEOGRAPHIC SALES & LOSS-MAKING PRODUCT LINES
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 4.1 — Identify States Exceeding Sales Thresholds
-- ============================================================
-- Business Question:
-- Which states generate total sales greater than $5,000?
-- Calculate total sales for each state, retain only states
-- exceeding $5,000, and rank them from highest to lowest
-- total sales.
--
-- Original source discrepancy:
-- The original comment mentioned $50,000, but the actual
-- SQL query used $5,000. This reconstruction retains
-- the executable SQL threshold of $5,000.

SELECT
    State,
    SUM(Sales) AS total_sales
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY State
HAVING SUM(Sales) > 5000
ORDER BY total_sales DESC;


-- ============================================================
-- 4.2 — Identify Loss-Making Product Subcategories
-- ============================================================
-- Business Question:
-- Which product subcategories generate negative total
-- profit across all their transactions?
-- Calculate total profit by subcategory, retain only
-- negative totals, and rank the greatest losses first.

SELECT
    Sub_Category,
    SUM(Profit) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY Sub_Category
HAVING SUM(Profit) < 0
ORDER BY total_profit ASC;



-- ============================================================
-- LISTING 5 — BUSINESS TRANSACTION DATA QUALITY ASSESSMENT
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 5.1 — Identify Missing Sales & Operational Information
-- ============================================================
-- Business Question:
-- Across all retail transactions, how many records
-- contain NULL values in Ship_Mode, Segment, City,
-- Sales, or Profit?
-- Calculate a separate missing-value count for
-- each of the five business columns.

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


-- ============================================================
-- 5.2 — Detect Potentially Duplicate Sales Records
-- ============================================================
-- Business Question:
-- Which combinations of City, State, Category,
-- Sales, and Profit occur more than once?
-- Count the occurrences of each combination,
-- retain those appearing more than once,
-- and rank them by highest occurrence count.

SELECT
    City,
    State,
    Category,
    Sales,
    Profit,
    COUNT(*) AS occurrences
FROM [Sample superstore].dbo.SampleSuperstore
GROUP BY
    City,
    State,
    Category,
    Sales,
    Profit
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


-- ============================================================
-- 5.3 — Audit Customer, Shipping & Geographic Classifications
-- ============================================================
-- Business Question:
-- What records and classifications exist in the
-- retail dataset?
-- First inspect all records, then separately identify
-- distinct shipping modes, customer segments,
-- and geographic regions.

-- 5.3.1 — Inspect All Retail Transactions

SELECT *
FROM [Sample superstore].dbo.SampleSuperstore;


-- 5.3.2 — Identify Distinct Shipping Modes

SELECT DISTINCT
    Ship_Mode
FROM [Sample superstore].dbo.SampleSuperstore;


-- 5.3.3 — Identify Distinct Customer Segments

SELECT DISTINCT
    Segment
FROM [Sample superstore].dbo.SampleSuperstore;


-- 5.3.4 — Identify Distinct Geographic Regions

SELECT DISTINCT
    Region
FROM [Sample superstore].dbo.SampleSuperstore;




-- ============================================================
-- LISTING 6 — TRANSACTION CLEANING
--             & DATA STANDARDISATION
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 6.1 — Identify Transactions With Missing Profit Values
-- ============================================================
-- Business Question:
-- Which retail transactions contain NULL values
-- in the Profit column?
--
-- Simple Explanation:
-- Find transactions where profit information is missing.

SELECT *
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Profit IS NULL;


-- ============================================================
-- 6.2 — Apply Missing-Profit Treatment
-- ============================================================
-- Business Question:
-- How can all transactions with missing Profit values
-- be updated to contain zero?
--
-- Simple Explanation:
-- Replace missing profit values with zero.
--
-- WARNING:
-- This changes the original dataset.
-- Execute only if NULL-to-zero treatment is approved.

UPDATE [Sample superstore].dbo.SampleSuperstore
SET Profit = 0
WHERE Profit IS NULL;


-- ============================================================
-- 6.3 — Validate Profit Data Completeness
-- ============================================================
-- Business Question:
-- After missing-profit treatment, how many NULL
-- profit values remain, and what transaction
-- records are currently stored?
--
-- Simple Explanation:
-- Check whether any missing profits remain.

SELECT
    SUM(CASE WHEN Profit IS NULL THEN 1 ELSE 0 END)
        AS null_profit
FROM [Sample superstore].dbo.SampleSuperstore;


SELECT *
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 6.4 — Identify Repeated Transaction Records
-- ============================================================
-- Business Question:
-- Which retail records share the same City, State,
-- Category, Sales, and Profit values?
-- Assign sequential row numbers within matching groups.
--
-- Simple Explanation:
-- Number records that look identical across
-- the five selected columns.
--
-- Original GitHub ORDER BY restored.
-- The selected surviving row is not deterministic.

SELECT
    *,
    ROW_NUMBER() OVER (
        PARTITION BY City, State, Category, Sales, Profit
        ORDER BY (SELECT NULL)
    ) AS row_num
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 6.5 — Remove Records Classified as Duplicates
-- ============================================================
-- Business Question:
-- How can we retain the first occurrence of each
-- matching transaction group and remove occurrences
-- with ROW_NUMBER greater than 1?
--
-- Simple Explanation:
-- Keep one record from each matching group and
-- delete the additional records.
--
-- WARNING:
-- This permanently deletes records unless recovered
-- through a backup or transaction rollback.
--
-- Matching five business columns does not necessarily
-- prove that two rows represent the same transaction.
-- Confirm the deletion criteria before execution.
--
-- Original GitHub DELETE operation restored.

;WITH cte AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY City, State, Category, Sales, Profit
            ORDER BY (SELECT NULL)
        ) AS row_num
    FROM [Sample superstore].dbo.SampleSuperstore
)

DELETE FROM cte
WHERE row_num > 1;


-- ============================================================
-- 6.6 — Validate Transaction Count After Cleaning
-- ============================================================
-- Business Question:
-- How many retail records currently exist after
-- cleaning, and what are the remaining records?
--
-- Simple Explanation:
-- Count the remaining transactions and inspect them.

SELECT
    COUNT(*) AS total_rows
FROM [Sample superstore].dbo.SampleSuperstore;


SELECT *
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 6.7 — Standardise Business Dimension Labels
-- ============================================================
-- Business Question:
-- How can leading and trailing whitespace be removed
-- from shipping, customer, geography, and product
-- classifications while displaying distinct combinations?
--
-- Simple Explanation:
-- Show text values without unwanted spaces.

SELECT DISTINCT
    TRIM(Ship_Mode) AS ship_mode,
    TRIM(Segment) AS segment,
    TRIM(City) AS city,
    TRIM(State) AS state,
    TRIM(Region) AS region,
    TRIM(Category) AS category,
    TRIM(Sub_Category) AS sub_category
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 6.8 — Standardise Shipping Service Classifications
-- ============================================================
-- Business Question:
-- How can shipping service classifications be
-- standardized into shortened labels?
-- Preserve the original name for comparison.
--
-- Simple Explanation:
-- Display shorter, consistent shipping labels.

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


-- ============================================================
-- 6.9 — Construct Geographic Reporting Labels
-- ============================================================
-- Business Question:
-- How can City and State values be combined into
-- readable geographic labels?
-- Display each location's Region and calculate
-- the length of its cleaned City name.
--
-- Simple Explanation:
-- Combine city and state and measure city-name length.

SELECT DISTINCT
    CONCAT(TRIM(City), ',', TRIM(State)) AS full_location,
    Region,
    LEN(TRIM(City)) AS city_name_length
FROM [Sample superstore].dbo.SampleSuperstore
ORDER BY full_location ASC;


-- ============================================================
-- END OF LISTING 6
-- ============================================================




-- ============================================================
-- LISTING 7 — FINANCIAL DATA TRANSFORMATION & PROFIT MARGINS
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 7.1 — Quantify Individual Transaction Loss Magnitudes
-- ============================================================
-- Business Question:
-- Which retail transactions generate negative profits?
-- For each loss-making transaction, display the city,
-- category, original sales and profit values, rounded
-- financial values, and the absolute magnitude of
-- the financial loss.
-- Rank transactions from the greatest loss upward.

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


-- ============================================================
-- 7.2 — Standardise Financial Measures for Reporting
-- ============================================================
-- Business Question:
-- How can financial values be converted into specific
-- reporting data types?
-- Display the product category and original sales value,
-- convert Sales into an integer, Discount into
-- DECIMAL(5,2), and Profit into DECIMAL(10,2).

SELECT
    Category,
    Sales,
    CAST(Sales AS INT) AS sales_as_int,
    CAST(Discount AS DECIMAL(5,2)) AS discount_clean,
    CAST(Profit AS DECIMAL(10,2)) AS profit_clean
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 7.3 — Calculate Transaction-Level Profit Margins
-- ============================================================
-- Business Question:
-- What percentage of each transaction's sales value
-- represents profit?
-- Display City, State, Category, Sub_Category, rounded
-- Sales and Profit, and calculate the profit margin
-- percentage rounded to two decimal places.
-- Protect the calculation against zero sales and
-- rank transactions by lowest profit margin first.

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



-- ============================================================
-- LISTING 8 — PRODUCT & GEOGRAPHIC SALES BENCHMARKING
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 8.1 — Establish Category Revenue & Profit Benchmarks
-- ============================================================
-- Business Question:
-- For each product category, calculate total sales,
-- total profit, average transaction sales, and the
-- total number of transaction records.
-- Use a CTE to organize the category-level aggregation
-- and rank categories from highest to lowest profit.

;WITH category_summary AS (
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


-- ============================================================
-- 8.2 — Identify States Exceeding Average Geographic Sales
-- ============================================================
-- Business Question:
-- For each State and Region combination, calculate
-- total sales and total profit.
-- Calculate the average total sales across all
-- State-Region combinations, then identify only those
-- combinations generating sales above this benchmark.
-- Display the geographic totals alongside the benchmark
-- and rank qualifying combinations by highest sales.

;WITH state_sales AS (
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



-- ============================================================
-- LISTING 9 — PRODUCT RANKING & REVENUE CONCENTRATION
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 9.1 — Rank Product Subcategories by Profitability
-- ============================================================
-- Business Question:
-- For each product category and subcategory, calculate
-- total sales and total profit.
-- Rank subcategories within their respective categories
-- from highest to lowest total profit using both RANK()
-- and DENSE_RANK().
-- Display the category, subcategory, financial totals,
-- and both rankings.

;WITH sub_cat_profit AS (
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


-- ============================================================
-- 9.2 — Measure Cumulative State Sales Within Regions
-- ============================================================
-- Business Question:
-- For each region and state, calculate total sales.
-- Within each region, arrange states from highest
-- to lowest total sales and calculate a running total.
-- The running total should accumulate sales from
-- the highest-selling state to the current state.

;WITH region_sales AS (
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


-- ============================================================
-- 9.3 — Calculate Subcategory Revenue Contribution
-- ============================================================
-- Business Question:
-- For every product category and subcategory, calculate
-- total sales and determine what percentage of total
-- enterprise sales each combination contributes.
-- Calculate the enterprise total using a window
-- aggregation and display contributions from
-- highest to lowest percentage.

;WITH sub_sales AS (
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



-- ============================================================
-- LISTING 10 — TRANSACTION PERFORMANCE & STATE PROFIT LEADERS
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 10.1 — Identify Transactions Exceeding Average Sales
-- ============================================================
-- Business Question:
-- Across the entire retail dataset, calculate the
-- average sales value per transaction.
-- Identify transactions whose individual sales values
-- exceed that enterprise-wide average.
-- Display City, State, Category, Sales, and Profit,
-- with financial values rounded to two decimal places.
-- Rank qualifying transactions by highest sales.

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


-- ============================================================
-- 10.2 — Compare Sales Against Category Benchmarks
-- ============================================================
-- Business Question:
-- For every retail transaction, display the product
-- Category, Sub_Category, and individual Sales value.
-- Calculate the average sales value for all transactions
-- belonging to the same Category using a correlated
-- subquery, and display this category-level benchmark
-- alongside each transaction.
-- Order results by Category and descending Sales.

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


-- ============================================================
-- 10.3 — Identify the Five Most Profitable State Markets
-- ============================================================
-- Business Question:
-- For every State and Region combination, calculate
-- total sales, total profit, and profit margin percentage.
-- Use a derived table to prepare the geographic totals.
-- Return only the five combinations generating the
-- highest total profit, together with their financial KPIs.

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




-- ============================================================
-- LISTING 11 — REGIONAL SALES TARGET ATTAINMENT
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 11.1 — Establish Regional Revenue Target Reference Table
-- ============================================================
-- Business Question:
-- How can we create a separate regional target table
-- to store geographic region names and their planned
-- revenue targets using appropriate data types?

CREATE TABLE region_targets (
    REGION VARCHAR(50),
    sales_target DECIMAL(12,2)
);


-- ============================================================
-- 11.2 — Populate Planned Sales Targets
-- ============================================================
-- Business Question:
-- How can we populate the region_targets table with
-- the five planned revenue targets for West, East,
-- Central, South, and North?

INSERT INTO region_targets (REGION, sales_target)
VALUES
    ('West', 800000.00),
    ('East', 700000.00),
    ('Central', 600000.00),
    ('South', 500000.00),
    ('North', 400000.00);


-- ============================================================
-- 11.3 — Calculate Regional Sales Target Variances
-- ============================================================
-- Business Question:
-- For every region appearing in both actual retail
-- sales and the planned sales target table, calculate
-- total actual sales and compare them with the target.
-- Calculate the difference between actual and target
-- revenue, classify each region as Target Met or
-- Below Target, and rank by highest variance.
-- Use INNER JOIN to retain only matched regions.

;WITH actual_sales AS (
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


-- ============================================================
-- 11.4 — Compare Actual Sales Against Available Targets
-- ============================================================
-- Business Question:
-- For every region with actual retail sales, calculate
-- total sales and display its corresponding planned
-- revenue target where available.
-- Preserve regions even when they have no matching
-- record in the sales target table.
-- Rank the results by highest actual sales.

;WITH actual_sales AS (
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


-- ============================================================
-- 11.5 — Identify Unmatched Regional Actuals & Targets
-- ============================================================
-- Business Question:
-- How can we compare the complete set of geographic
-- regions from actual sales and planned sales targets?
-- Retain all regions from both datasets, including
-- those without matching records.
-- Display the available Region name using COALESCE,
-- together with actual sales and target sales.

;WITH actual_sales AS (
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




-- ============================================================
-- LISTING 12 — REUSABLE BUSINESS INTELLIGENCE REPORTING
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 12.1 — Create Regional Financial Performance View
-- ============================================================
-- Business Question:
-- For each geographic region, calculate the total
-- number of transaction records, total sales,
-- total profit, average discount, and overall
-- profit margin percentage.
-- Store these calculations in a reusable SQL view
-- named vw_region_performance.
--
-- Simple Explanation:
-- Create a reusable report showing how much money
-- each region makes and keeps as profit.
--
-- FIX:
-- Restored the original alias: total_profitm.
-- This matches the uploaded original SQL exactly
-- at the calculation and output-column level.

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

GO


-- ============================================================
-- 12.2 — Create Product Subcategory Profitability View
-- ============================================================
-- Business Question:
-- For each product Category and Sub_Category,
-- calculate transaction count, total sales,
-- total profit, average discount, and profit margin.
-- Classify each combination as Profitable, Loss,
-- or Break Even according to its total profit.
-- Store the results in a reusable reporting view.
--
-- Simple Explanation:
-- Create a report showing which product groups
-- make money, lose money, or break even.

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

GO


-- ============================================================
-- 12.3 — Examine Regional Margins & Loss-Making Products
-- ============================================================
-- Business Question 1:
-- Which geographic regions have the highest overall
-- profit margin percentages?
-- Retrieve the regional reporting view and rank
-- its results from highest to lowest profit margin.
--
-- Business Question 2:
-- Which Category and Sub_Category combinations
-- have been classified as loss-making?
-- Retrieve only Loss records from the product
-- profitability view and rank the greatest
-- negative profits first.
--
-- Simple Explanation:
-- Identify the most profitable regions and
-- the product groups losing money.


-- 12.3.1 — Regional Financial Performance

SELECT *
FROM vw_region_performance
ORDER BY profit_margin_pct DESC;


-- 12.3.2 — Loss-Making Product Subcategories

SELECT *
FROM vw_subcat_profitability
WHERE profit_status = 'Loss'
ORDER BY total_profit ASC;


-- ============================================================
-- END OF LISTING 12
-- ============================================================

-- ============================================================
-- LISTING 13 — AUTOMATED REGIONAL & CUSTOMER
--              PERFORMANCE REPORTS
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 13.1 — Create Parameterised Regional Performance Report
-- ============================================================
-- Business Question:
-- How can we create a reusable stored procedure that
-- accepts a geographic region as an input parameter
-- and returns sales performance by State, City,
-- Category, and Sub_Category?
-- Calculate transaction counts, total sales, total
-- profit, and profit margin percentage, then rank
-- the results by highest total profit.
--
-- Simple Explanation:
-- Create a report that accepts a region name and
-- automatically displays its financial performance.
--
-- ORIGINAL GITHUB SQL RESTORED:
-- CREATE PROCEDURE instead of CREATE OR ALTER.
--
-- IMPORTANT:
-- The original assigns total_orders to both
-- COUNT(*) and SUM(Sales).
-- This is preserved for exact source correspondence.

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
    GROUP BY
        State,
        City,
        Category,
        Sub_Category
    ORDER BY total_profit DESC;
END;

GO


-- ============================================================
-- 13.2 — Generate Performance Reports for Individual Regions
-- ============================================================
-- Business Question:
-- How can the regional performance stored procedure
-- be executed separately for West, East, Central,
-- and South without rewriting the underlying SQL?
--
-- Simple Explanation:
-- Run the same report for four different regions.

EXEC usp_sales_by_region @Region = 'West';

EXEC usp_sales_by_region @Region = 'East';

EXEC usp_sales_by_region @Region = 'Central';

EXEC usp_sales_by_region @Region = 'South';

GO


-- ============================================================
-- 13.3 — Create Category & Customer Segment Profitability Reports
-- ============================================================
-- Business Question:
-- How can we create a stored procedure that accepts
-- a product Category and customer Segment, then
-- calculates financial performance by Sub_Category
-- and Ship_Mode?
-- Return transaction counts, total sales, total
-- profit, average discount, and profit margin.
-- Also return the overall profit for the selected
-- Category and Segment using an OUTPUT parameter.
--
-- Simple Explanation:
-- Create a report that filters by product category
-- and customer segment, then returns total profit.
--
-- ORIGINAL GITHUB SQL RESTORED:
-- CREATE PROCEDURE instead of CREATE OR ALTER.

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
    GROUP BY
        Sub_Category,
        Ship_Mode
    ORDER BY total_profit DESC;

    SELECT
        @TotalProfit = ROUND(SUM(Profit), 2)
    FROM [Sample superstore].dbo.SampleSuperstore
    WHERE Category = @Category
      AND Segment = @Segment;
END;

GO


-- ============================================================
-- 13.4 — Retrieve Customer-Category Profit Output
-- ============================================================
-- Business Question:
-- For customers belonging to the Consumer segment
-- who purchased Technology products, how can we
-- execute the profitability stored procedure,
-- capture its calculated total profit in a variable,
-- and display that value?
--
-- Simple Explanation:
-- Run the procedure, store its calculated profit,
-- and display the result.

DECLARE @profit DECIMAL(12,2);

EXEC usp_category_segment_analysis
    @Category = 'Technology',
    @Segment = 'Consumer',
    @TotalProfit = @profit OUTPUT;

SELECT
    @profit AS total_profit_returned;


-- ============================================================
-- END OF LISTING 13
-- ============================================================

 
-- ============================================================
-- LISTING 14 — BUSINESS ANALYTICS QUERY
--              PERFORMANCE OPTIMISATION
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 14.1 — Establish Query Performance Baseline
-- ============================================================
-- Business Question:
-- Before creating indexes, calculate total sales
-- and total profit for each Region, State, and Category
-- combination within the Western region.
-- Measure SQL Server's query I/O and execution time.
-- Rank results by highest total profit.
--
-- Simple Explanation:
-- Measure how much work SQL Server does before
-- we add indexes to the retail table.
--
-- FIX:
-- Restored the two original SET STATISTICS statements.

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
GROUP BY
    Region,
    State,
    Category
ORDER BY total_profit DESC;


-- ============================================================
-- 14.2 — Create Indexes for Key Business Dimensions
-- ============================================================
-- Business Question:
-- How can we create five nonclustered indexes
-- on Region, Category, Region and Category together,
-- State, and Segment to support analytical queries?
--
-- First remove the five existing indexes, then
-- recreate them with the original definitions.
--
-- Simple Explanation:
-- Rebuild five indexes to help SQL Server locate
-- business data more efficiently.
--
-- FIX:
-- Restored all five executable DROP INDEX statements.
--
-- WARNING:
-- DROP INDEX fails if the named index does not exist.
-- Confirm existing indexes before running this section.


-- 14.2.1 — Remove Existing Region Index

DROP INDEX idx_region
ON [Sample superstore].dbo.SampleSuperstore;


-- 14.2.2 — Remove Existing Category Index

DROP INDEX idx_category
ON [Sample superstore].dbo.SampleSuperstore;


-- 14.2.3 — Remove Existing Region-Category Index

DROP INDEX idx_region_category
ON [Sample superstore].dbo.SampleSuperstore;


-- 14.2.4 — Remove Existing State Index

DROP INDEX idx_state
ON [Sample superstore].dbo.SampleSuperstore;


-- 14.2.5 — Remove Existing Segment Index

DROP INDEX idx_segment
ON [Sample superstore].dbo.SampleSuperstore;


-- 14.2.6 — Create Region Index

CREATE NONCLUSTERED INDEX idx_region
ON [Sample superstore].dbo.SampleSuperstore (Region);


-- 14.2.7 — Create Category Index

CREATE NONCLUSTERED INDEX idx_category
ON [Sample superstore].dbo.SampleSuperstore (Category);


-- 14.2.8 — Create Region-Category Composite Index

CREATE NONCLUSTERED INDEX idx_region_category
ON [Sample superstore].dbo.SampleSuperstore (Region, Category);


-- 14.2.9 — Create State Index

CREATE NONCLUSTERED INDEX idx_state
ON [Sample superstore].dbo.SampleSuperstore (State);


-- 14.2.10 — Create Segment Index

CREATE NONCLUSTERED INDEX idx_segment
ON [Sample superstore].dbo.SampleSuperstore (Segment);


-- ============================================================
-- 14.3 — Evaluate Post-Index Query Performance
-- ============================================================
-- Business Question:
-- After creating the five indexes, execute the same
-- Western-region aggregation used in 14.1.
-- Compare the query's I/O and execution time with
-- the original baseline.
-- Then inspect SQL Server's index metadata to
-- identify index names, index types and columns.
--
-- Simple Explanation:
-- Run the same query again to see whether indexes
-- improved its performance, and inspect the indexes.
--
-- FIX:
-- Restored the original OBJECT_ID('SampleSuperstore').


-- 14.3.1 — Repeat Original Analytical Query

SELECT
    Region,
    State,
    Category,
    ROUND(SUM(Sales), 2) AS total_sales,
    ROUND(SUM(Profit), 2) AS total_profit
FROM [Sample superstore].dbo.SampleSuperstore
WHERE Region = 'West'
GROUP BY
    Region,
    State,
    Category
ORDER BY total_profit DESC;


-- 14.3.2 — Inspect Index Definitions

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


-- ============================================================
-- END OF LISTING 14
-- ============================================================


-- ============================================================
-- LISTING 15 — MONTHLY SALES TRENDS
--              & SHIPPING PERFORMANCE
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 15.1 — Establish Order & Shipping Date Fields
-- ============================================================
-- Business Question:
-- How can we add Order_Date and Ship_Date columns
-- to the retail transaction table, populate them
-- with simulated dates, and verify the results?
--
-- Simple Explanation:
-- Give every transaction an artificial order date
-- and shipping date so we can practise time analysis.
--
-- FIX:
-- Restored the original GitHub DATEADD, ABS,
-- CHECKSUM, and NEWID calculations.
--
-- WARNING:
-- ALTER TABLE changes the table structure.
-- Run it only when these columns do not already exist.


-- 15.1.1 — Add Order and Shipping Date Columns

ALTER TABLE [Sample superstore].dbo.SampleSuperstore
ADD
    Order_Date DATE,
    Ship_Date DATE;


-- 15.1.2 — Populate Simulated Dates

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


-- 15.1.3 — Inspect Date Fields

SELECT TOP 5
    Order_Date,
    Ship_Date,
    Region,
    Sales
FROM [Sample superstore].dbo.SampleSuperstore;


-- ============================================================
-- 15.2 — Extract Business Reporting Calendar Dimensions
-- ============================================================
-- Business Question:
-- For every retail transaction, extract the order
-- year, month, day, month name, weekday name,
-- quarter, and week number.
-- Sort the records chronologically by Order_Date.
--
-- Simple Explanation:
-- Break each order date into useful calendar information.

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


-- ============================================================
-- 15.3 — Analyse Monthly Sales & Profit Trends
-- ============================================================
-- Business Question:
-- For each year and month, calculate the number
-- of retail transaction records, total sales,
-- total profit, and average transaction sales.
-- Display the month name and sort chronologically.
--
-- Simple Explanation:
-- See how much money the business makes each month.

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


-- ============================================================
-- 15.4 — Evaluate Shipping Lead Times by Service Type
-- ============================================================
-- Business Question:
-- For every shipping service, calculate transaction
-- count, average shipping duration, minimum and
-- maximum shipping duration, total sales, and profit.
-- Measure shipping duration as days between Order_Date
-- and Ship_Date.
-- Rank shipping modes by lowest average shipping days.
--
-- Simple Explanation:
-- Compare delivery times across shipping services.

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


-- ============================================================
-- 15.5 — Compare Quarterly Regional Sales & Profitability
-- ============================================================
-- Business Question:
-- For each year, quarter, and geographic region,
-- calculate transaction count, total sales,
-- total profit, and profit margin percentage.
-- Display the quarter using Q1, Q2, Q3, or Q4,
-- and order the results by year, quarter, and region.
--
-- Simple Explanation:
-- Compare each region's sales and profitability
-- across the four quarters of the year.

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


-- ============================================================
-- END OF LISTING 15
-- ============================================================


-- ============================================================
-- LISTING 16 — CROSS-MARKET & ADVANCED REVENUE ANALYSIS
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 16.1 — Compare Category Revenue Across Geographic Regions
-- ============================================================
-- Business Question:
-- For each product category, calculate total sales
-- separately for Central, East, South, and West.
-- Display each region as an independent column.
-- Order the results alphabetically by Category.
--
-- Simple Explanation:
-- Compare how much each product category sells
-- across the four geographic regions.
--
-- FIX:
-- Restored the original PIVOT construction.

;WITH pivot_result AS (
    SELECT
        Category,
        Central,
        East,
        South,
        West
    FROM (
        SELECT
            Category,
            Region,
            Sales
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


-- ============================================================
-- 16.2 — Compare Regional Profitability by Customer Segment
-- ============================================================
-- Business Question:
-- For each geographic region, calculate total profit
-- separately for Consumer, Corporate, and Home Office.
-- Display each customer segment as an independent
-- reporting column and order results by Region.
--
-- Simple Explanation:
-- See how much profit each customer segment
-- produces in each region.
--
-- FIX:
-- Restored the original PIVOT construction.

;WITH pivot_result AS (
    SELECT
        Region,
        Consumer,
        Corporate,
        [Home Office]
    FROM (
        SELECT
            Region,
            Segment,
            Profit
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


-- ============================================================
-- 16.3 — Evaluate Quarterly Revenue Distribution by Region
-- ============================================================
-- Business Question:
-- For each region, calculate total sales separately
-- for Q1, Q2, Q3, and Q4 using Order_Date.
-- Display each quarter as an independent column
-- and order results by Region.
--
-- Simple Explanation:
-- Compare each region's sales across four quarters.
--
-- FIX:
-- Restored the original PIVOT construction.
--
-- Requirement:
-- Valid Order_Date values must exist.

;WITH pivot_result AS (
    SELECT
        Region,
        [Q1],
        [Q2],
        [Q3],
        [Q4]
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


-- ============================================================
-- 16.4 — Measure Month-over-Month Revenue Growth
-- ============================================================
-- Business Question:
-- For every year-month period, calculate total sales
-- and total profit, then compare sales against both
-- the previous and following reporting months.
-- Calculate percentage sales growth against the
-- previous month and order results chronologically.
--
-- Simple Explanation:
-- Compare each month's sales with the previous
-- and following months.

;WITH monthly_sales AS (
    SELECT
        YEAR(Order_Date) AS order_year,
        MONTH(Order_Date) AS order_month,
        ROUND(SUM(Sales), 2) AS total_sales,
        ROUND(SUM(Profit), 2) AS total_profit
    FROM [Sample superstore].dbo.SampleSuperstore
    GROUP BY
        YEAR(Order_Date),
        MONTH(Order_Date)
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


-- ============================================================
-- 16.5 — Classify Sales Transactions Into Performance Quartiles
-- ============================================================
-- Business Question:
-- Across all retail transactions, rank individual
-- sales values from highest to lowest.
-- Divide the records into four approximately equal
-- groups using NTILE(4).
-- Classify each record into its corresponding
-- sales performance tier.
--
-- Simple Explanation:
-- Divide transactions into four groups based
-- on how much sales revenue they generated.

;WITH sales_buckets AS (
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


-- ============================================================
-- 16.6 — Examine Category Profit Distribution & Percentiles
-- ============================================================
-- Business Question:
-- For every product category, calculate:
-- 25th percentile profit,
-- median profit,
-- 75th percentile profit,
-- average transaction profit.
--
-- Simple Explanation:
-- Examine the distribution of profits within
-- each product category, not just its average.
--
-- FIX:
-- Restored all three original PERCENTILE_CONT
-- calculations and the windowed AVG calculation.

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


 
-- ============================================================
-- LISTING 17 — COMPREHENSIVE BUSINESS EDA
--              & EXECUTIVE REPORTING
-- Source Priority: Alex PRIMARY | Baraa SECONDARY
-- Dataset: Sample Superstore
-- ============================================================


-- ============================================================
-- 17.1 — Calculate Enterprise-Wide Commercial KPIs
-- ============================================================
-- Business Question:
-- Across the entire business, calculate transaction
-- count, units sold, total revenue, total profit,
-- average transaction sales, average discount,
-- overall profit margin, minimum sales and maximum sales.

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


-- ============================================================
-- 17.2 — Evaluate Regional Revenue Contributions
-- ============================================================
-- Business Question:
-- For each geographic region, calculate transaction
-- count, total sales and percentage contribution
-- to enterprise-wide sales.
-- Rank regions by highest total sales.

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


-- ============================================================
-- 17.3 — Evaluate Customer Segment Revenue Contributions
-- ============================================================
-- Business Question:
-- How many transaction records and how much total
-- revenue come from each customer Segment?
-- What percentage of enterprise sales does each
-- Segment contribute?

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


-- ============================================================
-- 17.4 — Evaluate Shipping Service Revenue Contributions
-- ============================================================
-- Business Question:
-- For each shipping service, calculate transaction
-- count, total sales and percentage contribution
-- to enterprise revenue.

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


-- ============================================================
-- 17.5 — Identify Top Ten Revenue-Generating States
-- ============================================================
-- Business Question:
-- Which ten State and Region combinations generate
-- the highest sales revenue?
-- Display transaction counts, total sales,
-- total profit and profit margin percentage.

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


-- ============================================================
-- 17.6 — Identify Bottom Ten Revenue-Generating States
-- ============================================================
-- Business Question:
-- Which ten State and Region combinations generate
-- the lowest sales revenue?
-- Display their transaction counts, sales,
-- profit and profit margin percentage.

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


-- ============================================================
-- 17.7 — Analyse Product Subcategory Revenue Concentration
-- ============================================================
-- Business Question:
-- For every Category and Sub_Category, calculate
-- transaction count, units sold, sales, profit,
-- average discount and profit margin.
-- Rank subcategories by total sales, calculate their
-- enterprise revenue contributions, and determine
-- cumulative sales from highest to lowest.

;WITH subcat_sales AS (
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


-- ============================================================
-- 17.8 — Establish Enterprise Profitability & Loss KPIs
-- ============================================================
-- Business Question:
-- What are enterprise-wide total profit, average
-- transaction profit, worst loss, best profit and
-- overall profit margin?
-- How many transactions are loss-making, break-even,
-- or profitable, and what percentage are loss-making?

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


-- ============================================================
-- 17.9 — Identify Regional Product Profitability Risks
-- ============================================================
-- Business Question:
-- For each Region and Category, calculate transactions,
-- total sales, total profit and profit margin.
-- Classify each combination as LOSS, BREAK EVEN
-- or PROFIT according to aggregate profit.
-- Display the lowest-profit groups first.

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


-- ============================================================
-- 17.10 — Identify Loss-Making Subcategories by Region
-- ============================================================
-- Business Question:
-- Which Category, Sub_Category and Region combinations
-- generate negative total profit?
-- Show transaction counts, sales, profit,
-- average discount and profit margin.
-- Rank the greatest financial losses first.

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


-- ============================================================
-- 17.11 — Investigate Discounting & Profitability
-- ============================================================
-- Business Question:
-- Classify transaction discounts into No Discount,
-- Low, Medium, High and Extreme groups.
-- For each group, calculate transaction count,
-- average sales, average profit, total profit,
-- and profit margin.
-- Rank discount groups by highest average profit.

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


-- ============================================================
-- 17.12 — Analyse Monthly Profit Growth
-- ============================================================
-- Business Question:
-- For each year and month, calculate total profit,
-- total sales and profit margin.
-- Retrieve the previous month's total profit using LAG,
-- then calculate the percentage change against
-- the absolute previous-month profit.
-- Display results chronologically.
--
-- Requires valid Order_Date values from Listing 15.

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


-- ============================================================
-- 17.13 — Profile Customer Segment Financial Performance
-- ============================================================
-- Business Question:
-- For every customer Segment, calculate transaction
-- count, units, sales, profit, average transaction sales,
-- average discount, profit margin, revenue contribution,
-- and number of loss-making transactions.
-- Rank segments by highest profit.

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


-- ============================================================
-- 17.14 — Compare Customer, Product & Geographic Performance
-- ============================================================
-- Business Question:
-- For every Segment, Category and Region combination,
-- calculate transaction count, total sales, total profit,
-- average discount and profit margin.
-- Classify each group as LOSS, BREAK EVEN or PROFIT,
-- ranking groups by the lowest total profit first.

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


-- ============================================================
-- 17.15 — Evaluate Shipping Service Operational Performance
-- ============================================================
-- Business Question:
-- For each shipping service, calculate transaction
-- count, units, sales, profit, average transaction sales,
-- average discount, profit margin, average shipping
-- duration and revenue contribution.
-- Rank services by highest total profit.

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


-- ============================================================
-- 17.16 — Examine Shipping Preferences Across Customer Markets
-- ============================================================
-- Business Question:
-- For every Segment, Region and Ship_Mode combination,
-- calculate transaction count, sales, profit,
-- average shipping duration and the percentage
-- of that segment-region's transactions associated
-- with the shipping method.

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


-- ============================================================
-- 17.17 — Develop Consolidated Executive Analytics View
-- ============================================================
-- Business Question:
-- How can we construct a reusable executive view combining
-- geography, customer, product, shipping and calendar
-- dimensions, including aggregated financial performance,
-- shipping duration, profit classification, sales/profit
-- rankings and contribution percentages?
--
-- ORIGINAL GITHUB SQL RESTORED:
-- CREATE VIEW, without conditional DROP VIEW.
--
-- CREATE VIEW requires its own SQL Server batch.

GO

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

GO


-- ============================================================
-- 17.18 — Validate Executive Reporting & Financial Results
-- ============================================================
-- Business Question:
-- What does the executive view contain?
-- Which ten reporting groups generate the highest profit?
-- Which groups generate losses?
-- How do aggregated regional figures reconcile with
-- transaction-level data?


-- 17.18.1 — Inspect All Reporting Records

SELECT *
FROM vw_master_eda
ORDER BY profit_rank;


-- 17.18.2 — Identify Ten Most Profitable Groups

SELECT TOP 10 *
FROM vw_master_eda
ORDER BY total_profit DESC;


-- 17.18.3 — Identify Loss-Making Reporting Groups

SELECT *
FROM vw_master_eda
WHERE profit_status = 'Loss'
ORDER BY total_profit ASC;


-- 17.18.4 — Aggregate View Results by Region

SELECT
    Region,
    SUM(total_orders) AS orders,
    SUM(total_sales) AS sales,
    SUM(total_profit) AS profit
FROM vw_master_eda
GROUP BY Region
ORDER BY profit DESC;


-- ============================================================
-- 17.19 — Recreate Regional & Product Reporting Views
-- ============================================================
-- Business Question:
-- How can we recreate the regional financial performance
-- view and product subcategory profitability view while
-- preserving all original measures and classifications?
--
-- ORIGINAL GITHUB SQL RESTORED:
-- Both CREATE VIEW statements without conditional drops.
--
-- NOTE:
-- The same view names were first created in Listing 12.
-- Creating them again will fail if they already exist.


-- 17.19.1 — Regional Performance View

GO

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

GO


-- 17.19.2 — Product Subcategory Profitability View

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

GO


-- ============================================================
-- 17.20 — Inspect Final Enterprise Reporting Outputs
-- ============================================================
-- Business Question:
-- What information is available from the final regional,
-- subcategory and executive reporting views?
-- How can these results be inspected alongside a sample
-- of the original retail transactions?


-- 17.20.1 — Regional Reporting Results

SELECT *
FROM vw_region_performance;


-- 17.20.2 — Product Reporting Results

SELECT *
FROM vw_subcat_profitability;


-- 17.20.3 — Consolidated Executive Results

SELECT *
FROM vw_master_eda;


-- 17.20.4 — Source Transaction Sample

SELECT TOP 10 *
FROM SampleSuperstore;


-- ============================================================
-- END OF LISTING 17
-- ============================================================
