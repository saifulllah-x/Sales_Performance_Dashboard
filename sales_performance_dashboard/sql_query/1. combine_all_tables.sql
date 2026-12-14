CREATE DATABASE sales_analysis;
USE sales_analysis;
-- ---------------------------------------------------------------------
-- A. CHECK THE IMPORT
-- ---------------------------------------------------------------------
-- A1. Row counts (expect 985, 490, 14596) According to our python cleaning code
SELECT 'customers' AS our_table , COUNT(*) AS no_of_rows FROM customers_clean
UNION ALL SELECT 'products', COUNT(*) FROM products_clean
UNION ALL SELECT 'sales', COUNT(*) FROM sales_clean;

-- A2. Orphan check: sales_clean rows with no matching customer or product (expect 0 and 0) According to our python code

SELECT 
COUNT(*) AS orphan_customers
FROM sales_clean AS s 
LEFT JOIN customers_clean AS c 
ON s.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

SELECT COUNT(*) AS orphan_products
FROM sales_clean s LEFT JOIN products_clean p ON s.product_id = p.product_id
WHERE p.product_id IS NULL;

-- ---------------------------------------------------------------------
-- PART B. JOIN THE THREE TABLES INTO ONE ANALYSIS TABLE FOR Further Dashboard And Calculation
-- ---------------------------------------------------------------------
CREATE TABLE sales_model AS
SELECT
    s.order_id,
    CAST(s.order_date AS DATE)                    AS order_date,
    YEAR(s.order_date)                            AS order_year,
    MONTH(s.order_date)                           AS order_month,
    DATE_FORMAT(s.order_date, '%Y-%m')            AS ym_label,
    s.customer_id,
    c.customer_name,
    c.gender,
    c.age,
    c.age_group,
    c.city,
    c.country,
    s.product_id,
    p.product_name,
    p.category,
    p.subcategory,
    s.quantity,
    s.discount,
    p.unit_cost,
    p.unit_price,
    s.total_sale,
    ROUND(s.total_sale - s.quantity * p.unit_cost, 2) AS profit,
    CASE WHEN s.is_return IN ('1', 'True', 'TRUE', 'true') THEN 1 ELSE 0 END AS is_returned
FROM sales_clean AS s
JOIN customers_clean AS c 
ON s.customer_id = c.customer_id
JOIN products_clean AS p 
ON s.product_id  = p.product_id;

-- B1. Same number of rows as sales_clean? (expect 14596)
SELECT COUNT(*) AS model_rows FROM sales_model;

