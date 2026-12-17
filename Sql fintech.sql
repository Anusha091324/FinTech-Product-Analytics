CREATE DATABASE fintech_analytics;

USE fintech_analytics;

SHOW TABLES;

SELECT COUNT(*) FROM customers;

SELECT COUNT(*) FROM products;

SELECT COUNT(*) FROM transactions;

SELECT COUNT(*) FROM user_activity;

SELECT COUNT(*) FROM fraud_flags;


SELECT
    t.transaction_id,
    t.customer_id,
    c.city,
    t.product_id,
    p.product_name,
    t.amount,
    t.status
FROM transactions t
LEFT JOIN customers c
    ON t.customer_id = c.customer_id
LEFT JOIN products p
    ON t.product_id = p.product_id
LIMIT 10;

SELECT
    COUNT(*) AS total_customers,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(*) - COUNT(customer_id) AS missing_customer_ids
FROM customers;

#Task 1: Customer Analysis
#Business question: How many customers use our FinTech platform, and how are they distributed across customer segments?

#Query 1 – Total customers
SELECT
    COUNT(DISTINCT customer_id) AS total_customers
FROM customers;


#Query 2 – Customers by segment
SELECT
    customer_segment,
    COUNT(*) AS total_customers
FROM customers
GROUP BY customer_segment
ORDER BY total_customers DESC;


#Query 3 – Customers by city
SELECT
    city,
    COUNT(*) AS total_customers
FROM customers
GROUP BY city
ORDER BY total_customers DESC
LIMIT 10;


#Task 2: Transaction Analysis
#Business question: How many transactions are successful, failed, or pending?
SELECT
    status,
    COUNT(*) AS total_transactions,
    ROUND(
        COUNT(*) * 100.0 / (SELECT COUNT(*) FROM transactions),
        2
    ) AS percentage
FROM transactions
GROUP BY status
ORDER BY total_transactions DESC;


#Task 3: Monthly Transaction Analysis
#Business question: How does transaction volume change every month?
SELECT
    DATE_FORMAT(transaction_date, '%Y-%m') AS month,
    COUNT(*) AS total_transactions,
    ROUND(SUM(amount), 2) AS total_transaction_value
FROM transactions
GROUP BY DATE_FORMAT(transaction_date, '%Y-%m')
ORDER BY month;


#Task 4: Revenue Analysis
#Business question: Which product generates the highest modeled revenue?
SELECT
    p.product_name,
    COUNT(t.transaction_id) AS total_transactions,
    ROUND(SUM(t.revenue_amount), 2) AS total_revenue
FROM transactions t
JOIN products p
    ON t.product_id = p.product_id
WHERE t.status = 'Success'
GROUP BY p.product_name
ORDER BY total_revenue DESC;


#Note: This uses revenue_amount from your synthetic dataset. It represents illustrative modeled revenue, not actual company earnings.
#Task 5: Top 10 Customers
#Business question: Who are the top 10 customers by successful transaction value?
SELECT
    c.customer_id,
    c.city,
    c.customer_segment,
    COUNT(t.transaction_id) AS total_transactions,
    ROUND(SUM(t.amount), 2) AS total_transaction_value
FROM customers c
JOIN transactions t
    ON c.customer_id = t.customer_id
WHERE t.status = 'Success'
GROUP BY
    c.customer_id,
    c.city,
    c.customer_segment
ORDER BY total_transaction_value DESC
LIMIT 10;

#Task 6: JOIN – Product performance
#Business question: Which products have the highest successful transaction value?
SELECT
    p.product_name,
    p.product_category,
    COUNT(t.transaction_id) AS total_transactions,
    ROUND(SUM(t.amount), 2) AS transaction_value,
    ROUND(SUM(t.revenue_amount), 2) AS revenue
FROM products p
JOIN transactions t
    ON p.product_id = t.product_id
WHERE t.status = 'Success'
GROUP BY
    p.product_name,
    p.product_category
ORDER BY revenue DESC;


#Task 7: Subquery – Above-average customers
#Business question: Which customers have spent more than the average customer?
SELECT
    customer_id,
    total_spent
FROM (
    SELECT
        customer_id,
        SUM(amount) AS total_spent
    FROM transactions
    WHERE status = 'Success'
    GROUP BY customer_id
) AS customer_spending
WHERE total_spent > (
    SELECT AVG(total_spent)
    FROM (
        SELECT
            customer_id,
            SUM(amount) AS total_spent
        FROM transactions
        WHERE status = 'Success'
        GROUP BY customer_id
    ) AS avg_spending
)
ORDER BY total_spent DESC;


#Task 8: CTE – Monthly revenue
#Business question: What is the monthly revenue trend?
WITH monthly_revenue AS (
    SELECT
        DATE_FORMAT(transaction_date, '%Y-%m') AS month,
        SUM(revenue_amount) AS revenue
    FROM transactions
    WHERE status = 'Success'
    GROUP BY DATE_FORMAT(transaction_date, '%Y-%m')
)
SELECT
    month,
    ROUND(revenue, 2) AS monthly_revenue
FROM monthly_revenue
ORDER BY month;


#Task 9: Window function – Rank customers
#Business question: Who are the top 10 customers by transaction value?
WITH customer_spending AS (
    SELECT
        customer_id,
        SUM(amount) AS total_spending
    FROM transactions
    WHERE status = 'Success'
    GROUP BY customer_id
),
customer_ranking AS (
    SELECT
        customer_id,
        total_spending,
        DENSE_RANK() OVER (
            ORDER BY total_spending DESC
        ) AS spending_rank
    FROM customer_spending
)
SELECT *
FROM customer_ranking
WHERE spending_rank <= 10;


#Task 10: Customer retention analysis
#Business question: How many customers who transacted in one month returned in the following month?
WITH monthly_customers AS (
    SELECT DISTINCT
        customer_id,
        DATE_FORMAT(transaction_date, '%Y-%m-01') AS month
    FROM transactions
    WHERE status = 'Success'
),
retention AS (
    SELECT
        a.month,
        COUNT(DISTINCT a.customer_id) AS active_customers,
        COUNT(DISTINCT b.customer_id) AS returning_customers
    FROM monthly_customers a
    LEFT JOIN monthly_customers b
        ON a.customer_id = b.customer_id
        AND b.month = DATE_FORMAT(
            DATE_ADD(STR_TO_DATE(a.month, '%Y-%m-%d'), INTERVAL 1 MONTH),
            '%Y-%m-01'
        )
    GROUP BY a.month
)
SELECT
    month,
    active_customers,
    returning_customers,
    ROUND(
        returning_customers * 100.0 / NULLIF(active_customers, 0),
        2
    ) AS next_month_retention_percentage
FROM retention
ORDER BY month;
