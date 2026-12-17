CREATE DATABASE GiftRetail;

-- Imported both CSVs with Import Flat File as sales_2009_2010 and sales_2010_2011

-- CHECK ROW COUNTS AFTER IMPORT 

SELECT COUNT(*) AS Rows_2009_2010 FROM dbo.sales_2009_2010;
SELECT COUNT(*) AS Rows_2010_2011 FROM dbo.sales_2010_2011;

-- COMBINE BOTH YEARS AND CONVERT TYPES SAFELY

-- USE GiftRetail;

SELECT
    Invoice,
    StockCode,
    Description,
    TRY_CONVERT(int, Quantity) AS Quantity,
    TRY_CONVERT(datetime2, InvoiceDate, 105) AS InvoiceDate,
    TRY_CONVERT(decimal(10,3), Price) AS Price,
    Customer_ID,
    Country,
    '2009-2010' AS SourceSheet
INTO dbo.RetailCombined
FROM dbo.sales_2009_2010

UNION ALL

SELECT
    Invoice,
    StockCode,
    Description,
    TRY_CONVERT(int, Quantity),
    TRY_CONVERT(datetime2, InvoiceDate, 105),
    TRY_CONVERT(decimal(10,3), Price),
    Customer_ID,
    Country,
    '2010-2011'
FROM dbo.sales_2010_2011;


-- COUNT ROWS OF RetailCombined 

SELECT COUNT(*) FROM dbo.RetailCombined;  -- expect 1067371


-- CHECK THE DATES AND NUMBERS CONVERTED PROPERLY

SELECT
    COUNT(*) AS Total_Rows,
    COUNT(*) - COUNT(InvoiceDate) AS Failed_Dates,
    COUNT(*) - COUNT(Price) AS Failed_Prices,
    COUNT(*) - COUNT(Quantity) AS Failed_Quantities,
    MIN(InvoiceDate) AS First_Date,
    MAX(InvoiceDate) AS Last_Date
FROM dbo.RetailCombined;


-- 4. Data exploration
-- Missing customer ID
SELECT COUNT(*) AS Missing_CustomerID
FROM dbo.RetailCombined
WHERE NULLIF(Customer_ID, '') IS NULL;

-- Zero or negative quantity
SELECT COUNT(*) AS Negative_Qty
FROM dbo.RetailCombined
WHERE Quantity <= 0;

-- Missing description
SELECT COUNT(*) AS Missing_Description
FROM dbo.RetailCombined
WHERE NULLIF(Description, '') IS NULL;

-- Cancelled rows and bad prices
SELECT COUNT(*) AS Cancelled_Rows
FROM dbo.RetailCombined
WHERE Invoice LIKE 'C%';

SELECT COUNT(*) AS Bad_Price
FROM dbo.RetailCombined
WHERE Price <= 0;

-- Extra duplicate rows
SELECT SUM(Copies - 1) AS Extra_Duplicate_Rows
FROM (
    SELECT COUNT(*) AS Copies
    FROM dbo.RetailCombined
    GROUP BY Invoice, StockCode, Description, Quantity,
             InvoiceDate, Price, Customer_ID, Country
) AS d;



-- 5. Create the cleaned table

WITH Deduped AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY Invoice, StockCode, Description, Quantity,
                         InvoiceDate, Price, Customer_ID, Country
            ORDER BY (SELECT NULL)
        ) AS RowNum
    FROM dbo.RetailCombined
)
SELECT Invoice, StockCode, Description, Quantity, InvoiceDate,
       Price, Customer_ID, Country, SourceSheet
INTO dbo.RetailCleaned
FROM Deduped
WHERE RowNum = 1
  AND NULLIF(Customer_ID, '') IS NOT NULL
  AND Invoice NOT LIKE 'C%'
  AND Quantity > 0
  AND Price > 0;

-- CHECK AFTER CLEANING
  SELECT COUNT(*) AS Clean_Rows,
       COUNT(DISTINCT Customer_ID) AS Customers,
       SUM(Quantity * Price) AS Revenue
FROM dbo.RetailCleaned;

-- EXECUTE BEFORE EXPORTING DATASET
SELECT * FROM dbo.RetailCleaned;