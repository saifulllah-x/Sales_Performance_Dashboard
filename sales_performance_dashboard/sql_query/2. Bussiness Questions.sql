-- ---------------------------------------------------------------------
-- PART C. BUSINESS QUESTIONS
-- ---------------------------------------------------------------------

-- Q1. What are the total revenue, total profit, total orders, and average order value for the full period (2022 to 2024)? (Headline KPIs)
SELECT ROUND(SUM(total_sale), 2)                    AS total_revenue,
       ROUND(SUM(profit), 2)                        AS total_profit,
       COUNT(*)                                     AS orders,
	   ROUND(AVG(total_sale),2)         			AS avg_order_value
FROM sales_model;

-- Q2. Monthly revenue and profit or (How has monthly revenue changed over time? Is there a clear seasonal peak?)
SELECT ym_label,
       ROUND(SUM(total_sale), 2) AS revenue,
       ROUND(SUM(profit), 2)     AS profit
FROM sales_model
GROUP BY ym_label
ORDER BY ym_label;

-- Q3. What is the year-over-year revenue growth from 2022 to 2023 and from 2023 to 2024
WITH yearly AS (
    SELECT order_year, SUM(total_sale) AS revenue
    FROM sales_model GROUP BY order_year
)
SELECT order_year,
       ROUND(revenue, 2) AS revenue,
       ROUND((revenue - LAG(revenue) OVER (ORDER BY order_year)) * 100.0
             / LAG(revenue) OVER (ORDER BY order_year), 1) AS growth_pct
FROM yearly;

-- Q4. Which product categories and subcategories generate the most revenue, and which generate the most profit? Are they the same?Category performance (MAIN PROBLEM: compare Technology vs Furniture)
SELECT category,
       ROUND(SUM(total_sale), 2)                         AS revenue,
       ROUND(SUM(profit), 2)                             AS profit,
       ROUND(SUM(profit) * 100.0 / SUM(total_sale), 1)   AS margin_pct,
       ROUND(AVG(discount) * 100, 1)                     AS avg_discount_pct
FROM sales_model
WHERE is_returned = 0
GROUP BY category
ORDER BY revenue DESC;

-- Q5.  Which 10 products are the top sellers by revenue, and which 10 have the lowest profit margin?
SELECT category,
       ROUND(discount * 100) AS discount_pct,
       COUNT(*)              AS orders,
       ROUND(SUM(total_sale), 2) AS revenue,
       ROUND(SUM(profit) * 100.0 / SUM(total_sale), 1) AS margin_pct
FROM sales_model
WHERE is_returned = 0
GROUP BY category, discount
ORDER BY category, discount;

-- Q6. Top 10 products by revenue
SELECT product_name, category,
       ROUND(SUM(total_sale), 2) AS revenue,
       ROUND(SUM(profit), 2)     AS profit
FROM sales_model
GROUP BY product_id, product_name, category
ORDER BY revenue DESC
LIMIT 10;

-- Q7. Which countries and cities contribute the most revenue, and which have the highest average order value?
SELECT country,
       ROUND(SUM(total_sale), 2)            AS revenue,
       COUNT(*)                             AS orders,
       ROUND(SUM(total_sale) / COUNT(*), 2) AS avg_order_value
FROM sales_model
GROUP BY country
ORDER BY revenue DESC;

SELECT city,
       ROUND(SUM(total_sale), 2)            AS revenue,
       COUNT(*)                             AS orders,
       ROUND(SUM(total_sale) / COUNT(*), 2) AS avg_order_value
FROM sales_model
GROUP BY city
ORDER BY revenue DESC;

-- Q8.  Who are the top 10 customers by total spend, and what share of total revenue do they contribute 
SELECT customer_id, customer_name, country,
       ROUND(SUM(total_sale), 2) AS revenue,
       ROUND(SUM(total_sale) * 100.0 / (SELECT SUM(total_sale) FROM sales_model), 2) AS pct_of_total
FROM sales_model
GROUP BY customer_id, customer_name, country
ORDER BY revenue DESC
LIMIT 10;

-- Q9.  Which gender and age group spends the most per order and buys most often?
SELECT age_group, gender,
       COUNT(*) AS orders,
       ROUND(AVG(total_sale), 2) AS avg_order_value
FROM sales_model
WHERE is_returned = 0
GROUP BY age_group, gender
ORDER BY age_group, gender;

-- Q10. What is the return rate  and which categories or products are returned the most?
SELECT category,
       SUM(is_returned)                                  AS returned_orders,
       COUNT(*)                                        AS orders,
       ROUND(SUM(is_returned) * 100.0 / COUNT(*), 2)     AS return_rate_pct
FROM sales_model
GROUP BY category
ORDER BY return_rate_pct DESC;

-- Q11.  What percentage of customers are repeat buyers vs one-time buyers, and how much more do repeat buyers spend?
WITH per_customer AS (
    SELECT customer_id, COUNT(*) AS orders, SUM(total_sale) AS spend
    FROM sales_model WHERE is_returned = 0 GROUP BY customer_id
)
SELECT CASE WHEN orders = 1 THEN 'One-time' ELSE 'Repeat' END AS customer_type,
       COUNT(*)             AS customers,
       ROUND(AVG(spend), 2) AS avg_spend
FROM per_customer
GROUP BY CASE WHEN orders = 1 THEN 'One-time' ELSE 'Repeat' END;

-- Q12.  Which customers made no purchase in the last 6 months and which country do they come from? (churn risk)
SELECT c.customer_id, c.customer_name, c.country, MAX(s.order_date) AS last_order
FROM customers_clean c
JOIN sales_clean s ON s.customer_id = c.customer_id
GROUP BY c.customer_id, c.customer_name, c.country
HAVING MAX(s.order_date) < DATE_SUB((SELECT MAX(order_date) FROM sales_clean), INTERVAL 6 MONTH)
ORDER BY last_order;



-- Q13. How do discount levels (0%, 5%, 10%, 15%, 20%, 25%) affect quantity sold, revenue, and profit per order?

SELECT
    discount,
    SUM(quantity) AS total_quantity,
    ROUND(SUM(total_sale), 2) AS total_revenue,
    ROUND(SUM(profit), 2) AS total_profit,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(profit) / NULLIF(COUNT(DISTINCT order_id), 0), 2)
        AS profit_per_order
FROM sales_model
GROUP BY discount
ORDER BY discount;

-- Q14. Which category gives away the most discount value, and does heavier discounting lead to larger order quantities?
SELECT
    category,
    ROUND(
        SUM(quantity * unit_price * discount / 100),
        2
    ) AS total_discount_value,
    SUM(quantity) AS total_quantity,
    COUNT(DISTINCT order_id) AS total_orders
FROM sales_model
GROUP BY category
ORDER BY total_discount_value DESC;

SELECT
    discount,
    SUM(quantity) AS total_quantity,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(
        SUM(quantity) / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS avg_quantity_per_order
FROM sales_model
GROUP BY discount
ORDER BY discount;
-- Q15. Which products have a unit price lower than or too close to their unit cost, and how much profit is lost on them?
SELECT
    product_id,
    ROUND(AVG(unit_price), 2) AS avg_selling_price,
    ROUND(AVG(unit_cost), 2) AS avg_unit_cost,

    ROUND(
        (AVG(unit_price) - AVG(unit_cost))
        / NULLIF(AVG(unit_cost), 0) * 100,
        2
    ) AS profit_margin_pct,

    SUM(quantity) AS total_quantity,

    ROUND(
        SUM(
            CASE
                WHEN unit_price < unit_cost
                THEN (unit_cost - unit_price) * quantity
                ELSE 0
            END
        ), 2
    ) AS loss_amount
FROM sales_model
GROUP BY product_id
HAVING AVG(unit_price) <= AVG(unit_cost) * 1.05
ORDER BY loss_amount DESC;

