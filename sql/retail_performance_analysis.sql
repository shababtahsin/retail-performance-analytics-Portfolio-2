-- ============================================================
-- RETAIL PERFORMANCE ANALYSIS - FULL SQL SCRIPT
-- Author:   Shah Tahsin
-- Database: Microsoft SQL Server (T-SQL)
-- Data:     SampleSuperstore.csv (9,994 sales records, public sample data)
-- ============================================================
-- SECTION 0  - Database Setup and Data Import
-- SECTION 1  - Data Quality and Profiling
-- SECTION 2  - Data Cleaning and Transformation
-- SECTION 3  - Sales Performance
-- SECTION 4  - Product Profitability
-- SECTION 5  - Discount Analysis
-- SECTION 6  - Geographic Analysis
-- SECTION 7  - Customer Segments and Shipping
-- SECTION 8  - Loss-Making Records
-- SECTION 9  - Views
-- SECTION 10 - Stored Procedures
-- SECTION 11 - Conclusions
-- ============================================================
-- THE PROBLEM I AM SOLVING
-- The store sells $2.30M of goods but keeps only 12.47% of it as profit.
-- Some products and states sell a lot and still lose money.
--
-- Main question:
-- Why do high sales not always turn into profit, and what should the store change?
--
-- Smaller questions:
-- 1. Where do the sales come from? (Section 3)
-- 2. Which products make money and which lose it? (Section 4)
-- 3. How much do discounts hurt the profit? (Section 5)
-- 4. Which states lose money, and why? (Section 6)
-- 5. Do customer segments or shipping make a difference? (Section 7)
-- 6. What do the loss-making records have in common? (Section 8)
-- ============================================================
-- RULES I USED
-- 1. One row is one sales record, not one order. The data has no order ID.
-- 2. Profit margin is total profit divided by total sales.
-- 3. Sales is the amount after the discount, so I do not take the discount off again.
-- 4. A high discount means more than 20%.
-- 5. The data has no dates, so I do not look at trends over time.
-- ============================================================


-- ============================================================
-- SECTION 0 - DATABASE SETUP AND DATA IMPORT
-- ============================================================
-- Problem: The data is in a CSV file, so it has to be in a database first.

-- 0.1 Create the database
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'superstore_analysis')
    CREATE DATABASE superstore_analysis;
GO
USE superstore_analysis;
GO

-- 0.2 Drop the old tables so the script can be run again
IF OBJECT_ID('dbo.superstore_raw', 'U') IS NOT NULL DROP TABLE dbo.superstore_raw;
IF OBJECT_ID('dbo.superstore', 'U') IS NOT NULL DROP TABLE dbo.superstore;
GO

-- 0.3 Create the raw table
-- Every column is text here. Why: nothing gets changed or rejected while it loads.
CREATE TABLE dbo.superstore_raw (
    ship_mode    VARCHAR(100),
    segment      VARCHAR(100),
    country      VARCHAR(100),
    city         VARCHAR(100),
    state        VARCHAR(100),
    postal_code  VARCHAR(100),
    region       VARCHAR(100),
    category     VARCHAR(100),
    sub_category VARCHAR(100),
    sales        VARCHAR(100),
    quantity     VARCHAR(100),
    discount     VARCHAR(100),
    profit       VARCHAR(100)
);
GO

-- 0.4 Load the CSV file
-- Change the file path if SampleSuperstore.csv is saved somewhere else.
-- If this step fails on the row ending, change ROWTERMINATOR to '0x0a'.
BULK INSERT dbo.superstore_raw
FROM 'D:\Institute of Data.Data Analyst\Data analytics\01.FINAL PROJECTS\portfolio_2_github\Sample super store dataset\SampleSuperstore.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0d0a',
    CODEPAGE = '65001'
);
GO

-- 0.5 Create the main table with the correct data types
-- Why record_id: the data has no ID, so I need one to tell the rows apart.
CREATE TABLE dbo.superstore (
    record_id    INT NOT NULL IDENTITY(1,1),
    ship_mode    VARCHAR(50),
    segment      VARCHAR(50),
    country      VARCHAR(50),
    city         VARCHAR(100),
    state        VARCHAR(50),
    postal_code  VARCHAR(10),
    region       VARCHAR(20),
    category     VARCHAR(50),
    sub_category VARCHAR(50),
    sales        DECIMAL(15,4),
    quantity     INT,
    discount     DECIMAL(4,2),
    profit       DECIMAL(15,4),
    PRIMARY KEY (record_id)
);
GO

-- 0.6 Move the data from the raw table to the main table
INSERT INTO dbo.superstore (
    ship_mode, segment, country, city, state, postal_code, region,
    category, sub_category, sales, quantity, discount, profit
)
SELECT
    ship_mode, segment, country, city, state, postal_code, region,
    category, sub_category,
    CAST(sales AS DECIMAL(15,4)),
    CAST(quantity AS INT),
    CAST(discount AS DECIMAL(4,2)),
    CAST(profit AS DECIMAL(15,4))
FROM dbo.superstore_raw;
GO

-- 0.7 Check that all the rows arrived
-- Result: 9,994 in both tables
SELECT
    (SELECT COUNT(*) FROM dbo.superstore_raw) AS raw_rows,
    (SELECT COUNT(*) FROM dbo.superstore) AS main_rows;


-- ============================================================
-- SECTION 1 - DATA QUALITY AND PROFILING
-- ============================================================
-- Problem: If the data is wrong, the answers will be wrong. What is broken in it?
-- I only look at the data here. Nothing is changed until Section 2.

-- 1.1 Look for missing values
-- Result: 0 rows
SELECT *
FROM dbo.superstore
WHERE ship_mode IS NULL OR segment IS NULL OR city IS NULL OR state IS NULL
   OR postal_code IS NULL OR region IS NULL OR category IS NULL OR sub_category IS NULL
   OR sales IS NULL OR quantity IS NULL OR discount IS NULL OR profit IS NULL;

-- 1.2 Look for numbers that make no sense
-- Result: 0 rows
SELECT *
FROM dbo.superstore
WHERE sales <= 0
   OR quantity <= 0
   OR discount < 0
   OR discount >= 1;

-- 1.3 Look for rows that are exactly the same
-- Result: 17 groups with 2 rows each
SELECT
    city, state, sub_category, sales, quantity, discount, profit,
    COUNT(*) AS total_rows
FROM dbo.superstore
GROUP BY
    ship_mode, segment, country, city, state, postal_code, region,
    category, sub_category, sales, quantity, discount, profit
HAVING COUNT(*) > 1
ORDER BY sales DESC;

-- 1.4 Look for postal codes that are too short
-- Result: 449 records in 7 states. US postal codes have 5 digits, so the first 0 was lost.
SELECT state, COUNT(*) AS total_records, MIN(postal_code) AS example_code
FROM dbo.superstore
WHERE LEN(postal_code) < 5
GROUP BY state
ORDER BY total_records DESC;

-- 1.5 Look for city names that are used in more than one state
-- Result: 57 city names, for example Columbia is in 4 states
-- Why it matters: I have to group by city and state together, or different cities get mixed.
SELECT city, COUNT(DISTINCT state) AS total_states
FROM dbo.superstore
GROUP BY city
HAVING COUNT(DISTINCT state) > 1
ORDER BY total_states DESC, city;

-- 1.6 Check that every state belongs to only one region
-- Result: 0 rows
SELECT state, COUNT(DISTINCT region) AS total_regions
FROM dbo.superstore
GROUP BY state
HAVING COUNT(DISTINCT region) > 1;

-- 1.7 Check the spelling of the categories
-- Result: 3 categories and 17 sub-categories, with no spelling mistakes
SELECT category, sub_category, COUNT(*) AS total_records
FROM dbo.superstore
GROUP BY category, sub_category
ORDER BY category, sub_category;


-- ============================================================
-- SECTION 2 - DATA CLEANING AND TRANSFORMATION
-- ============================================================
-- Problem: Some postal codes are broken and some rows look repeated. How do I make the data safe to use?

-- ------------------------------------------------------------
-- PART A - DECIDE WHAT TO DO WITH THE REPEATED ROWS
-- ------------------------------------------------------------

-- 2.1 Number the repeated rows and see how much they are worth
-- Result: 17 extra rows worth $1,005.27 in sales, so they hardly change the results
-- Why I keep them: there is no order ID, so two customers could have bought the same thing.
WITH duplicate_cte AS
(
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY ship_mode, segment, country, city, state, postal_code, region,
                category, sub_category, sales, quantity, discount, profit
            ORDER BY record_id
        ) AS row_num
    FROM dbo.superstore
)
SELECT
    COUNT(*) AS extra_rows,
    SUM(sales) AS extra_sales,
    SUM(profit) AS extra_profit
FROM duplicate_cte
WHERE row_num > 1;

-- ------------------------------------------------------------
-- PART B - LOAD THE CLEANED DATA INTO A NEW TABLE
-- ------------------------------------------------------------
-- Why a new table: the original stays untouched, so I can always check back.

-- 2.2 Create the clean table
-- The 0 goes back in front of the short postal codes.
-- I leave out country, because every row says United States.
IF OBJECT_ID('dbo.superstore_clean', 'U') IS NOT NULL DROP TABLE dbo.superstore_clean;
GO

SELECT
    record_id,
    TRIM(ship_mode) AS ship_mode,
    TRIM(segment) AS segment,
    TRIM(city) AS city,
    TRIM(state) AS state,
    RIGHT('00000' + TRIM(postal_code), 5) AS postal_code,
    TRIM(region) AS region,
    TRIM(category) AS category,
    TRIM(sub_category) AS sub_category,
    sales,
    quantity,
    discount,
    profit
INTO dbo.superstore_clean
FROM dbo.superstore;
GO

-- ------------------------------------------------------------
-- PART C - TRANSFORMATION (ADD NEW COLUMNS)
-- ------------------------------------------------------------
-- Why: I work each rule out once here, so I do not repeat it in every query.

-- 2.3 Add the empty columns
ALTER TABLE dbo.superstore_clean ADD discount_band VARCHAR(20);
ALTER TABLE dbo.superstore_clean ADD high_discount INT;
ALTER TABLE dbo.superstore_clean ADD is_loss INT;
ALTER TABLE dbo.superstore_clean ADD full_price DECIMAL(15,4);
GO

-- 2.4 Discount band (the same groups as my Power BI report)
UPDATE dbo.superstore_clean
SET discount_band = CASE
        WHEN discount = 0 THEN 'No Discount'
        WHEN discount <= 0.2 THEN 'Low 1-20%'
        WHEN discount <= 0.4 THEN 'Medium 21-40%'
        WHEN discount <= 0.6 THEN 'High 41-60%'
        ELSE 'Extreme >60%'
    END;
GO

-- 2.5 High discount and loss (1 = yes, 0 = no)
UPDATE dbo.superstore_clean
SET high_discount = CASE WHEN discount > 0.2 THEN 1 ELSE 0 END,
    is_loss = CASE WHEN profit < 0 THEN 1 ELSE 0 END;
GO

-- 2.6 Full price before the discount
-- Example: a sale of $80 with a 20% discount had a full price of $100.
UPDATE dbo.superstore_clean
SET full_price = sales / (1 - discount);
GO

-- ------------------------------------------------------------
-- PART D - CHECK THE TABLE AFTER CLEANING
-- ------------------------------------------------------------

-- 2.7 Compare the totals before and after
-- Result: 9,994 records, the same sales and the same profit in both
SELECT 'Before' AS table_version, COUNT(*) AS total_records, SUM(sales) AS total_sales, SUM(profit) AS total_profit
FROM dbo.superstore
UNION ALL
SELECT 'After' AS table_version, COUNT(*) AS total_records, SUM(sales) AS total_sales, SUM(profit) AS total_profit
FROM dbo.superstore_clean;

-- 2.8 Check the postal codes again
-- Result: 0 rows
SELECT *
FROM dbo.superstore_clean
WHERE LEN(postal_code) != 5;


-- ============================================================
-- SECTION 3 - SALES PERFORMANCE
-- ============================================================
-- Problem: Where do the sales come from?

-- 3.1 The main numbers
-- Result: $2,297,200.86 in sales, $286,397.02 in profit and a margin of 12.47%
SELECT
    COUNT(*) AS total_records,
    SUM(quantity) AS total_units,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct,
    CAST(AVG(sales) AS DECIMAL(15,2)) AS avg_sales_per_record,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct
FROM dbo.superstore_clean;

-- 3.2 Sales by region
-- Result: West is the largest with 31.58% of the sales
SELECT
    region,
    COUNT(*) AS total_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(sales) * 100.0 / (SELECT SUM(sales) FROM dbo.superstore_clean) AS DECIMAL(6,2)) AS pct_of_sales
FROM dbo.superstore_clean
GROUP BY region
ORDER BY total_sales DESC;

-- 3.3 Sales by category
-- Result: Technology is the largest with 36.40% of the sales
SELECT
    category,
    COUNT(*) AS total_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(sales) * 100.0 / (SELECT SUM(sales) FROM dbo.superstore_clean) AS DECIMAL(6,2)) AS pct_of_sales
FROM dbo.superstore_clean
GROUP BY category
ORDER BY total_sales DESC;

-- 3.4 Running total of sales by sub-category
-- Result: the top 5 sub-categories bring in 56.27% of the sales
WITH sales_cte AS
(
    SELECT sub_category, SUM(sales) AS total_sales
    FROM dbo.superstore_clean
    GROUP BY sub_category
),
running_cte AS
(
    SELECT sub_category, total_sales,
        SUM(total_sales) OVER (ORDER BY total_sales DESC) AS running_sales
    FROM sales_cte
)
SELECT
    sub_category,
    CAST(total_sales AS DECIMAL(15,2)) AS total_sales,
    CAST(running_sales AS DECIMAL(15,2)) AS running_sales,
    CAST(running_sales * 100.0 / (SELECT SUM(sales) FROM dbo.superstore_clean) AS DECIMAL(6,2)) AS running_pct
FROM running_cte
ORDER BY total_sales DESC;


-- ============================================================
-- SECTION 4 - PRODUCT PROFITABILITY
-- ============================================================
-- Problem: Which products make money and which lose it?

-- 4.1 Profit by category
-- Result: Furniture sells more than Office Supplies, but its margin is only 2.49%
SELECT
    category,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct
FROM dbo.superstore_clean
GROUP BY category
ORDER BY total_profit DESC;

-- 4.2 Sub-categories that lose money
-- Result: Tables, Bookcases and Supplies
SELECT
    category,
    sub_category,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct
FROM dbo.superstore_clean
GROUP BY category, sub_category
HAVING SUM(profit) < 0
ORDER BY total_profit;

-- 4.3 Do the best sellers also make the most profit?
-- Result: no. Tables are 4th in sales but last in profit. Copiers are 8th in sales but 1st in profit
WITH product_cte AS
(
    SELECT sub_category, SUM(sales) AS total_sales, SUM(profit) AS total_profit
    FROM dbo.superstore_clean
    GROUP BY sub_category
)
SELECT
    sub_category,
    CAST(total_sales AS DECIMAL(15,2)) AS total_sales,
    CAST(total_profit AS DECIMAL(15,2)) AS total_profit,
    DENSE_RANK() OVER (ORDER BY total_sales DESC) AS sales_rank,
    DENSE_RANK() OVER (ORDER BY total_profit DESC) AS profit_rank
FROM product_cte
ORDER BY sales_rank;

-- 4.4 The 3 most profitable sub-categories in each region
WITH product_cte AS
(
    SELECT region, sub_category, SUM(profit) AS total_profit
    FROM dbo.superstore_clean
    GROUP BY region, sub_category
),
rank_cte AS
(
    SELECT region, sub_category, CAST(total_profit AS DECIMAL(15,2)) AS total_profit,
        DENSE_RANK() OVER (PARTITION BY region ORDER BY total_profit DESC) AS ranking
    FROM product_cte
)
SELECT *
FROM rank_cte
WHERE ranking <= 3
ORDER BY region, ranking;


-- ============================================================
-- SECTION 5 - DISCOUNT ANALYSIS
-- ============================================================
-- Problem: How much do discounts hurt the profit?

-- 5.1 Profit by discount band
-- Result: every band above 20% loses money
SELECT
    discount_band,
    COUNT(*) AS total_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct
FROM dbo.superstore_clean
GROUP BY discount_band
ORDER BY MIN(discount);

-- 5.2 Find the exact discount where the profit disappears
-- Result: no losses without a discount. At every level from 30% up, the total is a loss
SELECT
    CAST(discount * 100 AS INT) AS discount_pct,
    COUNT(*) AS total_records,
    SUM(is_loss) AS loss_records,
    CAST(SUM(is_loss) * 100.0 / COUNT(*) AS DECIMAL(6,2)) AS loss_record_pct,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit
FROM dbo.superstore_clean
GROUP BY discount
ORDER BY discount;

-- 5.3 Compare high discounts with everything else
-- Result: 13.94% of the records have a high discount, and they lose $135,376.06
SELECT
    CASE WHEN high_discount = 1 THEN 'More than 20%' ELSE '20% or less' END AS discount_group,
    COUNT(*) AS total_records,
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.superstore_clean) AS DECIMAL(6,2)) AS pct_of_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit
FROM dbo.superstore_clean
GROUP BY high_discount
ORDER BY total_profit DESC;

-- 5.4 Products that lose the most money on high discounts
-- Result: Binders lose the most ($38,510.50), then Tables and Machines
SELECT
    sub_category,
    COUNT(*) AS high_discount_records,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS high_discount_profit
FROM dbo.superstore_clean
WHERE high_discount = 1
GROUP BY sub_category
ORDER BY high_discount_profit;

-- 5.5 What if no discount was more than 20%?
-- The cost of an item is its sales minus its profit.
-- The new sales are 80% of the full price. The new profit is the new sales minus the same cost.
-- This is only an estimate. It assumes customers would still buy the same items.
-- Result: a loss of $135,376.06 becomes a profit of $83,814.94, which is $219,190.99 better
SELECT
    CAST(SUM(profit) AS DECIMAL(15,2)) AS profit_now,
    CAST(SUM(full_price * 0.8 - (sales - profit)) AS DECIMAL(15,2)) AS profit_with_20_pct_limit,
    CAST(SUM(full_price * 0.8 - sales) AS DECIMAL(15,2)) AS difference
FROM dbo.superstore_clean
WHERE high_discount = 1;


-- ============================================================
-- SECTION 6 - GEOGRAPHIC ANALYSIS
-- ============================================================
-- Problem: Which states lose money, and why?

-- 6.1 Profit by region
-- Result: Central has the lowest margin (7.92%) and the highest average discount (24.04%)
SELECT
    region,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct
FROM dbo.superstore_clean
GROUP BY region
ORDER BY profit_margin_pct DESC;

-- 6.2 Margin by region without the high discounts
-- Result: Central goes from 7.92% to 24.75%, almost the same as East
SELECT
    region,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct
FROM dbo.superstore_clean
WHERE high_discount = 0
GROUP BY region
ORDER BY profit_margin_pct DESC;

-- 6.3 The 10 most profitable states
-- Result: California is first with $76,381.39 and New York is second with $74,038.55
SELECT TOP 10
    state,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct
FROM dbo.superstore_clean
GROUP BY state
ORDER BY total_profit DESC;

-- 6.4 States that lose money
-- Result: 10 states. Texas loses the most ($25,729.36)
SELECT
    state,
    region,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct
FROM dbo.superstore_clean
GROUP BY state, region
HAVING SUM(profit) < 0
ORDER BY total_profit;

-- 6.5 Compare the loss-making states with the other states
-- Result: the 10 loss-making states hold 1,344 of the 1,393 high discount records
WITH state_cte AS
(
    SELECT
        state,
        CASE WHEN SUM(profit) < 0 THEN 'Loses money' ELSE 'Makes money' END AS state_group
    FROM dbo.superstore_clean
    GROUP BY state
)
SELECT
    sc.state_group,
    COUNT(DISTINCT s.state) AS total_states,
    CAST(SUM(s.profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(AVG(s.discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct,
    SUM(s.high_discount) AS high_discount_records
FROM dbo.superstore_clean AS s
INNER JOIN state_cte AS sc
    ON s.state = sc.state
GROUP BY sc.state_group
ORDER BY total_profit;

-- 6.6 The 10 cities that lose the most money
-- Result: Philadelphia loses the most ($13,837.77)
SELECT TOP 10
    city,
    state,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit
FROM dbo.superstore_clean
GROUP BY city, state
ORDER BY total_profit;


-- ============================================================
-- SECTION 7 - CUSTOMER SEGMENTS AND SHIPPING
-- ============================================================
-- Problem: Do customer segments or shipping make a difference?

-- 7.1 Results by customer segment
-- Result: Consumer sells the most, but Home Office has the best margin (14.03%)
SELECT
    segment,
    COUNT(*) AS total_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct,
    CAST(AVG(sales) AS DECIMAL(15,2)) AS avg_sales_per_record
FROM dbo.superstore_clean
GROUP BY segment
ORDER BY total_sales DESC;

-- 7.2 Results by shipping method
-- Result: Standard Class is used the most (59.72%). The margins are all between 12.08% and 13.93%
SELECT
    ship_mode,
    COUNT(*) AS total_records,
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.superstore_clean) AS DECIMAL(6,2)) AS pct_of_records,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct
FROM dbo.superstore_clean
GROUP BY ship_mode
ORDER BY total_records DESC;


-- ============================================================
-- SECTION 8 - LOSS-MAKING RECORDS
-- ============================================================
-- Problem: What do the loss-making records have in common?

-- 8.1 Compare the loss-making records with the others
-- Result: 18.72% of the records lose money. Their average discount is 48.09%, and none of them had less than 10%
SELECT
    CASE WHEN is_loss = 1 THEN 'Loss' ELSE 'No loss' END AS record_type,
    COUNT(*) AS total_records,
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.superstore_clean) AS DECIMAL(6,2)) AS pct_of_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct,
    CAST(MIN(discount) * 100 AS DECIMAL(6,2)) AS lowest_discount_pct
FROM dbo.superstore_clean
GROUP BY is_loss;

-- 8.2 Big sales that still lose money
-- Result: 550 records sold more than the average and still lost $122,372.60
SELECT
    COUNT(*) AS big_sales_with_loss,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit
FROM dbo.superstore_clean
WHERE sales > (SELECT AVG(sales) FROM dbo.superstore_clean)
  AND is_loss = 1;

-- 8.3 The 10 biggest losses
-- Result: half of them are Machines, and every one had a discount of 40% or more
SELECT TOP 10
    record_id, city, state, sub_category, sales, discount, profit
FROM dbo.superstore_clean
ORDER BY profit;

-- 8.4 Profit by region and category, side by side
-- PIVOT turns the categories into columns, so it reads like an Excel pivot table.
-- Result: Furniture in Central is the only one that loses money ($2,871.05)
SELECT region, [Furniture], [Office Supplies], [Technology]
FROM (
    SELECT region, category, profit
    FROM dbo.superstore_clean
) AS source_data
PIVOT (
    SUM(profit)
    FOR category IN ([Furniture], [Office Supplies], [Technology])
) AS pivot_table
ORDER BY region;

-- 8.5 Products that lose money in each region
-- Result: 14 combinations, and 7 of them are in Central. East Tables lose the most ($11,025.38)
SELECT
    region,
    sub_category,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct
FROM dbo.superstore_clean
GROUP BY region, sub_category
HAVING SUM(profit) < 0
ORDER BY total_profit;

-- 8.6 Do bigger sales lose money more often?
-- NTILE splits the records into 4 equal groups, from the biggest sales to the smallest.
-- Result: not really. About 23% of the biggest sales and 22% of the smallest lose money
WITH size_cte AS
(
    SELECT sales, profit, is_loss,
        NTILE(4) OVER (ORDER BY sales DESC) AS sales_group
    FROM dbo.superstore_clean
)
SELECT
    sales_group,
    COUNT(*) AS total_records,
    CAST(MIN(sales) AS DECIMAL(15,2)) AS smallest_sale,
    CAST(MAX(sales) AS DECIMAL(15,2)) AS biggest_sale,
    CAST(SUM(is_loss) * 100.0 / COUNT(*) AS DECIMAL(6,2)) AS loss_record_pct,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit
FROM size_cte
GROUP BY sales_group
ORDER BY sales_group;


-- ============================================================
-- SECTION 9 - VIEWS
-- ============================================================
-- Problem: The same numbers are needed again and again. How do I avoid writing the query every time?
-- Why views: they save a query under a name, so the stored procedures and other tools can reuse it.

-- 9.1 Sales detail view (one row for each sales record)
IF OBJECT_ID('dbo.vw_sales_detail', 'V') IS NOT NULL
    DROP VIEW dbo.vw_sales_detail;
GO
CREATE VIEW dbo.vw_sales_detail AS
SELECT
    record_id, ship_mode, segment, city, state, postal_code, region, category, sub_category,
    sales, quantity, discount, discount_band, high_discount, full_price, profit, is_loss
FROM dbo.superstore_clean;
GO

-- 9.2 Region view (one row for each region)
IF OBJECT_ID('dbo.vw_region_performance', 'V') IS NOT NULL
    DROP VIEW dbo.vw_region_performance;
GO
CREATE VIEW dbo.vw_region_performance AS
SELECT
    region,
    COUNT(*) AS total_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct
FROM dbo.superstore_clean
GROUP BY region;
GO

-- 9.3 Sub-category view (one row for each sub-category)
IF OBJECT_ID('dbo.vw_subcat_profitability', 'V') IS NOT NULL
    DROP VIEW dbo.vw_subcat_profitability;
GO
CREATE VIEW dbo.vw_subcat_profitability AS
SELECT
    category,
    sub_category,
    COUNT(*) AS total_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct
FROM dbo.superstore_clean
GROUP BY category, sub_category;
GO

-- 9.4 State view (one row for each state)
IF OBJECT_ID('dbo.vw_state_performance', 'V') IS NOT NULL
    DROP VIEW dbo.vw_state_performance;
GO
CREATE VIEW dbo.vw_state_performance AS
SELECT
    region,
    state,
    COUNT(*) AS total_records,
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct,
    CAST(AVG(discount) * 100 AS DECIMAL(6,2)) AS avg_discount_pct
FROM dbo.superstore_clean
GROUP BY region, state;
GO

-- 9.5 KPI summary view (the same numbers as the cards in my Power BI report)
IF OBJECT_ID('dbo.vw_kpi_summary', 'V') IS NOT NULL
    DROP VIEW dbo.vw_kpi_summary;
GO
CREATE VIEW dbo.vw_kpi_summary AS
SELECT
    CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
    CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit,
    CAST(SUM(profit) * 100.0 / SUM(sales) AS DECIMAL(6,2)) AS profit_margin_pct,
    COUNT(*) AS total_records,
    SUM(is_loss) AS loss_records,
    CAST(AVG(sales) AS DECIMAL(15,2)) AS avg_sales_per_record,
    CAST(SUM(is_loss) * 100.0 / COUNT(*) AS DECIMAL(6,2)) AS loss_record_pct
FROM dbo.superstore_clean;
GO

-- 9.6 Check that the views add up to the same sales
-- Result: 2,297,200.86 in all three
SELECT
    (SELECT total_sales FROM dbo.vw_kpi_summary) AS kpi_sales,
    (SELECT CAST(SUM(sales) AS DECIMAL(15,2)) FROM dbo.vw_sales_detail) AS detail_sales,
    (SELECT SUM(total_sales) FROM dbo.vw_region_performance) AS region_sales;
GO


-- ============================================================
-- SECTION 10 - STORED PROCEDURES
-- ============================================================
-- Problem: How can someone who does not know SQL get the report?
-- Why stored procedures: the report is saved in the database, so anyone can run it with one line.

-- 10.1 Summary report
IF OBJECT_ID('dbo.GetSalesSummary', 'P') IS NOT NULL
    DROP PROCEDURE dbo.GetSalesSummary;
GO
CREATE PROCEDURE dbo.GetSalesSummary AS
BEGIN
    -- Query 1: the main numbers
    SELECT *
    FROM dbo.vw_kpi_summary;

    -- Query 2: each region
    SELECT *
    FROM dbo.vw_region_performance
    ORDER BY total_profit DESC;

    -- Query 3: the products that lose money
    SELECT *
    FROM dbo.vw_subcat_profitability
    WHERE total_profit < 0
    ORDER BY total_profit;

    -- Query 4: the states that lose money
    SELECT *
    FROM dbo.vw_state_performance
    WHERE total_profit < 0
    ORDER BY total_profit;
END
GO

-- 10.2 Report for one region
-- The parameter lets you choose the region. If you leave it out, it uses Central.
IF OBJECT_ID('dbo.GetRegionReport', 'P') IS NOT NULL
    DROP PROCEDURE dbo.GetRegionReport;
GO
CREATE PROCEDURE dbo.GetRegionReport @region VARCHAR(20) = 'Central' AS
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.superstore_clean WHERE region = @region)
    BEGIN
        -- Query 1: the region numbers
        SELECT *
        FROM dbo.vw_region_performance
        WHERE region = @region;

        -- Query 2: the states in the region, with the lowest profit first
        SELECT state, total_sales, total_profit, profit_margin_pct, avg_discount_pct
        FROM dbo.vw_state_performance
        WHERE region = @region
        ORDER BY total_profit;

        -- Query 3: the products in the region, with the lowest profit first
        SELECT
            sub_category,
            CAST(SUM(sales) AS DECIMAL(15,2)) AS total_sales,
            CAST(SUM(profit) AS DECIMAL(15,2)) AS total_profit
        FROM dbo.vw_sales_detail
        WHERE region = @region
        GROUP BY sub_category
        ORDER BY total_profit;
    END
    ELSE
    BEGIN
        PRINT('Region not found. Use West, East, Central or South.');
    END
END
GO

-- 10.3 Run the region report
EXEC dbo.GetRegionReport;
EXEC dbo.GetRegionReport @region = 'West';
GO


-- ============================================================
-- SECTION 11 - CONCLUSIONS
-- ============================================================
-- Problem: Why do high sales not always turn into profit, and what should the store change?

-- 11.1 Run the summary report
-- The conclusions below come from this report and from Sections 3 to 8.
EXEC dbo.GetSalesSummary;
GO

-- ------------------------------------------------------------
-- 11.2 WHAT I FOUND
-- ------------------------------------------------------------
-- Answer to the main question:
-- High discounts take the profit away.
-- Sales with a discount of 20% or less made $421,773.08.
-- Sales with a higher discount lost $135,376.06.
--
-- 1. Every loss had a discount.
--    None of the 4,798 records without a discount lost money.
--    At every discount level from 30% up, the store loses money in total.
--
-- 2. The best sellers are not always the most profitable.
--    Tables are 4th in sales but last in profit, with a loss of $17,725.48.
--    Copiers are 8th in sales but 1st in profit, with $55,617.82.
--
-- 3. Ten states lose money, and they get the high discounts.
--    Their average discount is 33.57%. In the other states it is 4.24%.
--    They hold 1,344 of the 1,393 high discount records.
--
-- 4. Central has the lowest margin, but the region itself is not weak.
--    Its margin is 7.92%. Without the high discounts it is 24.75%, almost the same as East.
--
-- 5. Supplies have a different problem.
--    They lose $1,189.10 and never have a discount above 20%, so I would check their cost and price.
--
-- 6. Segments and shipping matter less.
--    Segment margins are between 11.55% and 14.03%, and shipping margins between 12.08% and 13.93%.

-- ------------------------------------------------------------
-- 11.3 WHAT I RECOMMEND
-- ------------------------------------------------------------
-- 1. Limit discounts to 20% and ask for a manager's approval above that.
-- 2. Start with Texas, Ohio, Pennsylvania and Illinois, because they lose the most.
-- 3. Start with Binders, Tables and Machines, because they lose the most on high discounts.
-- 4. Review the price and cost of Tables, Bookcases and Supplies.
-- 5. Test the limit in one state first, to see how many customers stop buying.

-- ------------------------------------------------------------
-- 11.4 WHAT THIS DATA CANNOT TELL US
-- ------------------------------------------------------------
-- 1. There are no dates, so I cannot show trends or say if things are getting better.
-- 2. There is no order ID or customer ID, so I cannot count orders or customers.
-- 3. The data does not say why a discount was given.
-- 4. The $219,190.99 in 5.5 is an estimate. Some customers would buy less without the discount.
-- 5. This is public sample data, not the records of a real store.

-- ============================================================
-- END OF SCRIPT
-- ============================================================
