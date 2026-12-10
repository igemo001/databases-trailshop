-- 1. Business question: Which customers have placed orders, what did they buy, and in which category?
-- (3+ table join across customers, orders, order_items, products, product_categories, categories)
SELECT
    c.full_name,
    o.order_id,
    p.name AS product_name,
    cat.name AS category_name,
    oi.quantity,
    oi.unit_price
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN product_categories pc ON pc.product_id = p.product_id
JOIN categories cat ON cat.category_id = pc.category_id
ORDER BY o.order_id, p.name;

-- 2. Business question: Which products have generated at least 100.00 in total line-item revenue?
-- (Aggregation with GROUP BY and HAVING)
SELECT
    p.product_id,
    p.name,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.quantity * oi.unit_price) AS gross_sales
FROM products p
JOIN order_items oi ON oi.product_id = p.product_id
GROUP BY p.product_id, p.name
HAVING SUM(oi.quantity * oi.unit_price) >= 100.00
ORDER BY gross_sales DESC;

-- 3. Business question: Which reviews have a rating higher than that product's own average rating?
-- (Correlated subquery + uses new product_reviews table)
SELECT
    pr.review_id,
    p.name AS product_name,
    c.full_name AS reviewer_name,
    pr.rating,
    pr.headline
FROM product_reviews pr
JOIN products p ON p.product_id = pr.product_id
JOIN customers c ON c.customer_id = pr.customer_id
WHERE pr.rating > (
    SELECT AVG(pr2.rating)
    FROM product_reviews pr2
    WHERE pr2.product_id = pr.product_id
);

-- 4. Business question: How much has each customer spent across non-cancelled orders?
-- (CTE)
WITH customer_spend AS (
    SELECT
        o.customer_id,
        SUM(oi.quantity * oi.unit_price) AS total_spent
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status <> 'cancelled'
    GROUP BY o.customer_id
)
SELECT
    c.customer_id,
    c.full_name,
    COALESCE(cs.total_spent, 0.00) AS total_spent
FROM customers c
LEFT JOIN customer_spend cs ON cs.customer_id = c.customer_id
ORDER BY total_spent DESC;

-- 5. Business question: How should each product be classified based on current stock level?
-- (CASE expression)
SELECT
    sku,
    name,
    stock_quantity,
    CASE
        WHEN stock_quantity = 0 THEN 'Out of Stock'
        WHEN stock_quantity < 15 THEN 'Low Stock'
        ELSE 'Healthy Stock'
    END AS stock_status
FROM products
ORDER BY stock_quantity ASC;

-- 6. Business question: Which distinct customers either live in Mikkeli or have placed an order?
-- (Set operation: UNION)
SELECT customer_id, full_name
FROM customers
WHERE city = 'Mikkeli'
UNION
SELECT c.customer_id, c.full_name
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id;

-- 7. Business question: What is the average rating and review count for every product (including unreviewed ones)?
-- (New product_reviews table + LEFT JOIN)
SELECT
    p.sku,
    p.name,
    COUNT(pr.review_id) AS review_count,
    ROUND(AVG(pr.rating)::NUMERIC, 2) AS avg_rating
FROM products p
LEFT JOIN product_reviews pr ON pr.product_id = p.product_id
GROUP BY p.sku, p.name
ORDER BY avg_rating DESC NULLS LAST;

-- 8. Business question: Which orders still have an unpaid or pending payment record?
SELECT
    o.order_id,
    c.full_name,
    o.order_status,
    pay.payment_status,
    pay.amount
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN payments pay ON pay.order_id = o.order_id
WHERE pay.payment_status <> 'completed';

-- 9. Business question: Which products have never appeared on any order item?
SELECT
    p.product_id,
    p.sku,
    p.name
FROM products p
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.product_id = p.product_id
);

-- 10. Business question: What is the total revenue per payment method for completed payments?
SELECT
    payment_method,
    COUNT(*) AS completed_payments,
    SUM(amount) AS total_collected
FROM payments
WHERE payment_status = 'completed'
GROUP BY payment_method
ORDER BY total_collected DESC;
