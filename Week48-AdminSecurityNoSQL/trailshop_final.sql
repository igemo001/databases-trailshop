-- TrailShop Final Database Script (PostgreSQL)
-- Run in dependency order: parent tables -> dependent tables -> seed data -> views -> indexes -> roles -> transaction

BEGIN;

-- 1. Core parent tables
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    full_name   VARCHAR(120) NOT NULL,
    email       VARCHAR(255) NOT NULL UNIQUE,
    city        VARCHAR(100) NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE products (
    product_id     SERIAL PRIMARY KEY,
    sku            VARCHAR(40) NOT NULL UNIQUE,
    name           VARCHAR(150) NOT NULL,
    unit_price     NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0),
    stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    is_active      BOOLEAN NOT NULL DEFAULT TRUE,
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. Junction and dependent transactional tables
CREATE TABLE product_categories (
    product_id  INTEGER NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    category_id INTEGER NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    PRIMARY KEY (product_id, category_id)
);

CREATE TABLE orders (
    order_id     SERIAL PRIMARY KEY,
    customer_id  INTEGER NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    order_status VARCHAR(30) NOT NULL DEFAULT 'pending'
                 CHECK (order_status IN ('pending', 'paid', 'shipped', 'cancelled')),
    ordered_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE order_items (
    order_item_id INTEGER SERIAL PRIMARY KEY,
    order_id      INTEGER NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id    INTEGER NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT,
    quantity      INTEGER NOT NULL CHECK (quantity > 0),
    unit_price    NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0),
    UNIQUE (order_id, product_id)
);

CREATE TABLE payments (
    payment_id     SERIAL PRIMARY KEY,
    order_id       INTEGER NOT NULL UNIQUE REFERENCES orders(order_id) ON DELETE RESTRICT,
    amount         NUMERIC(10, 2) NOT NULL CHECK (amount > 0),
    payment_method VARCHAR(30) NOT NULL CHECK (payment_method IN ('card', 'bank_transfer', 'mobile_pay')),
    payment_status VARCHAR(20) NOT NULL DEFAULT 'completed'
                   CHECK (payment_status IN ('pending', 'completed', 'refunded')),
    paid_at        TIMESTAMP
);

-- New table: Stores verified customer ratings and written reviews per product,
-- which the seven core tables do not capture.
-- ON DELETE CASCADE removes a customer's reviews if that customer account is deleted,
-- avoiding orphaned review rows tied to non-existent customers.
CREATE TABLE product_reviews (
    review_id   SERIAL PRIMARY KEY,
    product_id  INTEGER NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT,
    customer_id INTEGER NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    rating      SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    headline    VARCHAR(150) NOT NULL,
    comment     TEXT,
    created_at  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (product_id, customer_id)
);

-- 3. Sample data (5+ rows per table, parent rows first)
INSERT INTO customers (full_name, email, city) VALUES
('Aino Koskinen', 'aino.koskinen@example.fi', 'Mikkeli'),
('Mikko Lahtinen', 'mikko.lahtinen@example.fi', 'Helsinki'),
('Sanna Virtanen', 'sanna.virtanen@example.fi', 'Tampere'),
('Olli Nieminen', 'olli.nieminen@example.fi', 'Turku'),
('Elina Heikkinen', 'elina.heikkinen@example.fi', 'Oulu');

INSERT INTO categories (name, description) VALUES
('Footwear', 'Trail running shoes and hiking boots'),
('Backpacks', 'Daypacks and hydration vests'),
('Apparel', 'Moisture-wicking layers and rain shells'),
('Navigation', 'Compasses, headlamps, and trail tools'),
('Nutrition', 'Energy gels and trail snacks');

INSERT INTO products (sku, name, unit_price, stock_quantity, is_active) VALUES
('TS-SHOE-01', 'Lakeland Trail Runner', 139.00, 25, TRUE),
('TS-PACK-02', 'Saimaa 18L Daypack', 94.50, 18, TRUE),
('TS-JKT-03', 'Nordic Shell Jacket', 179.00, 12, TRUE),
('TS-LAMP-04', 'Ridge 400 Headlamp', 49.00, 40, TRUE),
('TS-GEL-05', 'Berry Trail Gel 6-Pack', 16.50, 60, TRUE);

INSERT INTO product_categories (product_id, category_id) VALUES
(1, 1),
(2, 2),
(3, 3),
(4, 4),
(5, 5);

INSERT INTO orders (customer_id, order_status, ordered_at) VALUES
(1, 'shipped', '2026-10-04 09:15:00'),
(2, 'paid', '2026-10-09 14:20:00'),
(3, 'shipped', '2026-10-15 11:05:00'),
(4, 'pending', '2026-11-01 16:40:00'),
(5, 'paid', '2026-11-12 10:30:00');

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
(1, 1, 1, 139.00),
(2, 2, 1, 94.50),
(3, 3, 1, 179.00),
(4, 4, 2, 49.00),
(5, 5, 3, 16.50);

INSERT INTO payments (order_id, amount, payment_method, payment_status, paid_at) VALUES
(1, 139.00, 'card', 'completed', '2026-10-04 09:16:00'),
(2, 94.50, 'mobile_pay', 'completed', '2026-10-09 14:21:00'),
(3, 179.00, 'bank_transfer', 'completed', '2026-10-15 11:10:00'),
(4, 98.00, 'card', 'pending', NULL),
(5, 49.50, 'mobile_pay', 'completed', '2026-11-12 10:31:00');

INSERT INTO product_reviews (product_id, customer_id, rating, headline, comment) VALUES
(1, 1, 5, 'Great wet-rock grip', 'Handled muddy forest trails without slipping.'),
(2, 2, 4, 'Light and sturdy', 'Fits rain gear and water flask comfortably.'),
(3, 3, 5, 'Keeps rain out', 'Breathable on brisk uphill climbs.'),
(4, 4, 4, 'Bright beam', 'Easy switch operation with gloves on.'),
(5, 5, 5, 'Easy on the stomach', 'Steady energy on long runs.');

COMMIT;

-- 4. Views (at least 2)
CREATE OR REPLACE VIEW v_order_summaries AS
SELECT
    o.order_id,
    o.ordered_at,
    o.order_status,
    c.customer_id,
    c.full_name,
    c.city,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS order_total
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.ordered_at, o.order_status, c.customer_id, c.full_name, c.city;

CREATE OR REPLACE VIEW v_product_review_metrics AS
SELECT
    p.product_id,
    p.sku,
    p.name AS product_name,
    COUNT(pr.review_id) AS review_count,
    ROUND(AVG(pr.rating)::NUMERIC, 2) AS avg_rating
FROM products p
LEFT JOIN product_reviews pr ON pr.product_id = p.product_id
GROUP BY p.product_id, p.sku, p.name;

-- 5. Indexes (at least 3, each with a query-support comment)
-- Supports lookups and sorting of a customer's order history by date.
CREATE INDEX idx_orders_customer_ordered_at
    ON orders (customer_id, ordered_at DESC);

-- Supports fast retrieval of all line items belonging to an order.
CREATE INDEX idx_order_items_order_id
    ON order_items (order_id);

-- Supports product rating rollups and filtering reviews by product and rating.
CREATE INDEX idx_product_reviews_product_rating
    ON product_reviews (product_id, rating);

-- 6. Roles and privileges (at least 2)
CREATE ROLE trailshop_readonly NOLOGIN;
GRANT USAGE ON SCHEMA public TO trailshop_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO trailshop_readonly;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO trailshop_readonly;

CREATE ROLE trailshop_app LOGIN PASSWORD 'change_me_in_prod';
GRANT USAGE ON SCHEMA public TO trailshop_app;
GRANT SELECT, INSERT, UPDATE ON customers, orders, order_items, payments, product_reviews TO trailshop_app;
GRANT SELECT ON products, categories, product_categories, v_order_summaries, v_product_review_metrics TO trailshop_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO trailshop_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO trailshop_app;

-- 7. Transaction demonstration (stock update + order line succeed or roll back together)
-- Demonstrates atomic inventory decrement and line-item insertion for an existing order.
BEGIN;

UPDATE products
SET stock_quantity = stock_quantity - 1
WHERE product_id = 1
  AND stock_quantity >= 1;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (2, 1, 1, 139.00);

COMMIT;
