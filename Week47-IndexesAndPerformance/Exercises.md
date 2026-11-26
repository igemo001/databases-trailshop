# Week 47 — Exercises: Indexes and Query Performance

> [!IMPORTANT]
> ***How to Complete These Exercises***
> Write your answers directly in the highlighted **Your Answer** / **Your SQL** fields below each task. Replace the placeholder text with your own work before submitting.

These exercises walk you through measuring, creating, and evaluating indexes on your TrailShop database. You will use PostgreSQL's `EXPLAIN ANALYZE` to gather real execution data and make evidence-based decisions about indexing.

---

## 1. TrailShop Project Task

### Step 1 — Baseline Measurement

Before creating any indexes, run `EXPLAIN ANALYZE` on the following five queries. For each, record the **scan type**, **execution time (ms)**, and **rows removed by filter**.

```sql
-- Query A: Find a product by name
SELECT * FROM products WHERE name = 'Trail Runner Pro 3';

-- Query B: Get all items for a specific order
SELECT * FROM order_items WHERE order_id = 42;

-- Query C: Get all orders for a customer
SELECT * FROM orders WHERE customer_id = 7;

-- Query D: Get products in a category
SELECT * FROM products WHERE category_id = 3;

-- Query E: Join order_items to products
SELECT oi.quantity, p.name, p.price
FROM order_items oi
JOIN products p ON p.id = oi.product_id
WHERE oi.order_id = 42;
```

Record your results in a table like this:

| Query | Scan Type | Exec Time (ms) | Rows Removed by Filter |
|-------|-----------|-----------------|------------------------|
| A     |   Seq      0.042                9                   |
| B     |   Seq       0.070               8                     |
| C     |   Seq       0.058               4                    |
| D     |  Bitmap Heap 0.061              0                     |
| E     |  Seq         0.114              8                       |

### Step 2 — Create Indexes

Now create the following indexes:

```sql
CREATE INDEX idx_product_name ON products (name);
CREATE INDEX idx_order_item_order_id ON order_items (order_id);
CREATE INDEX idx_order_item_product_id ON order_items (product_id);
CREATE INDEX idx_orders_customer_id ON orders (customer_id);
CREATE INDEX idx_products_category_id ON products (category_id);
```

### Step 3 — Re-measure

Run the same five queries with `EXPLAIN ANALYZE` again. Fill in your comparison table:

| Query | Before Scan | Before Time (ms) | After Scan | After Time (ms) | Improvement Factor |
|-------|-------------|-------------------|------------|------------------|--------------------|
| A     | Seq             0.042              |    index        |  0.110               | 0.38                   |
| B     | Seq            | 0.070                  |  index         |  0.082                | 0.85                
| C     | Seq            |  0.058                 |   index         |   0.040               | 1.45                
| D     | Bitmap Heap       0.061                |  index          |  0.059                   1.04     
| E     |  Seq           |   0.114               |  Nested loop        |       0.074         1.55                 |

### Step 4 — Recommendation

Write a paragraph (4–6 sentences) recommending which indexes to keep in production and why. Consider table size, query frequency, and write overhead. If any index showed minimal improvement, explain why you might drop it.

> [!NOTE]
> ***Your Answer***
>
>I recommend keeping the indexes on `products(name)`, `order_items(order_id)`, and `orders(customer_id)` because these columns are commonly used in search and filtering queries. The product name index changed the scan type from a sequential scan to an index scan, which can improve performance as the database grows. The other indexes showed small improvements and should become more useful with larger tables. The category index showed minimal improvement, so it could be removed if reducing write overhead becomes important.
>
>
>
>

---

## 2. Theory Review

Answer the following questions in your own words. See the corresponding theory sections for reference.

**Question 1** — What is a database index, and why is it needed? (See Theory Section 1)

> [!NOTE]
> ***Your Answer***
>
>A database index is a data structure that helps the database find rows more quickly without scanning the entire table. It is needed to improve query performance, especially for searches, filtering, joins, and sorting operations. By using an index, the database can locate the required data faster, reducing execution time and improving efficiency.
>
>
>
>


**Question 2** — Explain the difference between B-tree search at O(log n) and sequential scan at O(n). If a table has 1,000,000 rows, approximately how many comparisons does each approach need? (See Theory Section 2)

> [!NOTE]
> ***Your Answer***
>
>A B-tree search has a time complexity of O(log n), meaning the number of comparisons grows slowly as the table size increases. A sequential scan has a time complexity of O(n), meaning the database may need to check every row. For a table with 1,000,000 rows, a B-tree search needs about 20 comparisons (log₂ 1,000,000 ≈ 20), while a sequential scan may need up to 1,000,000 comparisons. This is why indexes can significantly improve query performance on large tables.
>
>
>
>


**Question 3** — PostgreSQL automatically creates indexes on primary keys. Why doesn't it also auto-index foreign key columns? (See Theory Section 3)

> [!NOTE]
> ***Your Answer***
>
>PostgreSQL automatically creates indexes on primary keys because they must be unique and are frequently used to identify rows. It does not automatically index foreign keys because not all foreign key columns are used in searches or joins, and extra indexes increase storage usage and slow down INSERT, UPDATE, and DELETE operations. Database designers can choose to add foreign key indexes only when they provide a performance benefit.
>
>
>
>


**Question 4** — What is the difference between an Index Scan and an Index Only Scan? When can PostgreSQL use Index Only Scan? (See Theory Section 4)

> [!NOTE]
> ***Your Answer***
>
> An Index Scan uses an index to find matching rows, but PostgreSQL still reads the actual table to retrieve the required data. An Index Only Scan retrieves all needed data directly from the index without accessing the table. PostgreSQL can use an Index Only Scan when all requested columns are contained in the index and the visibility map shows that the table rows are visible to all transactions. Because it avoids reading the table, an Index Only Scan is usually faster than an Index Scan.
>
>
>
>


**Question 5** — Give three situations where you should NOT create an index. Explain each briefly. (See Theory Section 5)

> [!NOTE]
> ***Your Answer***
>
> 1. Small tables: Indexes are often unnecessary because PostgreSQL can scan a small table very quickly.

2. Columns with low uniqueness: Columns that contain only a few different values (such as true/false status fields) usually do not benefit much from indexes.

3. Tables with frequent INSERT, UPDATE, or DELETE operations: Indexes must be updated whenever data changes, which can slow down write performance.
>
>
>
>


**Question 6** — What does `EXPLAIN ANALYZE` show that plain `EXPLAIN` does not? Why does this matter? (See Theory Section 6)

> [!NOTE]
> ***Your Answer***
>
> `EXPLAIN` shows PostgreSQL's estimated query plan and predicted costs without actually running the query. `EXPLAIN ANALYZE` executes the query and shows the actual execution plan, execution time, rows processed, and rows removed by filters. This matters because the estimates may differ from what happens in reality. `EXPLAIN ANALYZE` provides real performance data, making it much more useful for identifying and optimizing slow queries.
>
>
>
>


**Question 7** — What is a partial index? Give one concrete example where a partial index on a TrailShop table would be useful. (See Theory Section 7)

> [!NOTE]
> ***Your Answer***
>
>A partial index is an index that includes only the rows that meet a specified condition, rather than indexing the entire table. This reduces index size and maintenance overhead while improving performance for specific queries.

For example, if TrailShop frequently searches for products that are out of stock, a useful partial index would be:

```sql
CREATE INDEX idx_out_of_stock
ON products(product_id)
WHERE stock_quantity = 0;
```

This index only stores out-of-stock products, making those searches faster without indexing every row in the table.
>
>
>
>


**Question 8** — What is the leftmost prefix rule for multi-column indexes? If you create `CREATE INDEX idx ON orders (customer_id, order_date)`, which of the following queries can use the index and why?

```sql
-- a)
SELECT * FROM orders WHERE customer_id = 5;
-- b)
SELECT * FROM orders WHERE order_date = '2026-01-15';
-- c)
SELECT * FROM orders WHERE customer_id = 5 AND order_date = '2026-01-15';
```

(See Theory Section 8)

> [!NOTE]
> ***Your Answer***
>
> The leftmost prefix rule states that a multi-column index can be used only when a query filters on the leftmost column(s) of the index.

For the index:

```sql
CREATE INDEX idx ON orders (customer_id, order_date);
```

- Query (a) can use the index because it filters on the leftmost column (`customer_id`).
- Query (b) cannot efficiently use the index because it filters only on `order_date`, which is not the leftmost column.
- Query (c) can use the index because it filters on both `customer_id` and `order_date`, matching the index order.

Therefore, queries (a) and (c) can use the index, while query (b) generally cannot.
>
>
>
>


---

## 3. EXPLAIN Reading Exercise

Below are four `EXPLAIN ANALYZE` outputs. For each one, identify:

1. The scan type used
2. Estimated rows vs actual rows
3. Total execution time
4. Whether an index would help (and which column to index)

### Output A — Sequential Scan

```
Seq Scan on products  (cost=0.00..25.00 rows=5 width=72) (actual time=0.015..0.285 rows=3 loops=1)
  Filter: (category_id = 4)
  Rows Removed by Filter: 497
Planning Time: 0.065 ms
Execution Time: 0.312 ms
```

**Your analysis:**
- Scan type:
- Estimated vs actual rows:
- Execution time:
- Would an index help? Which one?




> [!NOTE]
> ***Your Answer***
>
>Scan type: Sequential Scan (Seq Scan)

Estimated vs actual rows: Estimated 5 rows, actual 3 rows

Execution time: 0.312 ms

Would an index help? Which one? 
Yes. An index on `category_id` would help because PostgreSQL had to scan all 500 rows and remove 497 rows with the filter. 
For example:

```sql
CREATE INDEX idx_products_category_id
ON products(category_id);
```
>
>
>
>

### Output B — Index Scan

```
Index Scan using idx_orders_customer_id on orders  (cost=0.28..8.30 rows=1 width=48) (actual time=0.021..0.024 rows=4 loops=1)
  Index Cond: (customer_id = 12)
Planning Time: 0.082 ms
Execution Time: 0.041 ms
```

**Your analysis:**
- Scan type:
- Estimated vs actual rows:
- Execution time:
- Is the index effective here?

> [!NOTE]
> ***Your Answer***
>
> Scan type: Index Scan

Estimated vs actual rows: Estimated 1 row, actual 4 rows

Execution time: 0.041 ms

Is the index effective here? 
Yes. The `idx_orders_customer_id` index is being used to find rows with `customer_id = 12`, resulting in a fast execution time and avoiding a full table scan.
>
>
>
>

### Output C — Bitmap Index Scan

```
Bitmap Heap Scan on order_items  (cost=4.32..35.76 rows=25 width=24) (actual time=0.045..0.098 rows=28 loops=1)
  Recheck Cond: (product_id = 15)
  Heap Blocks: exact=12
  ->  Bitmap Index Scan on idx_order_item_product_id  (cost=0.00..4.31 rows=25 width=0) (actual time=0.030..0.030 rows=28 loops=1)
        Index Cond: (product_id = 15)
Planning Time: 0.091 ms
Execution Time: 0.132 ms
```

**Your analysis:**
- Scan type:
- Estimated vs actual rows:
- Execution time:
- Why did PostgreSQL choose a Bitmap scan instead of a plain Index Scan?

> [!NOTE]
> ***Your Answer***
>
>Scan type: Bitmap Heap Scan with a Bitmap Index Scan on `idx_order_item_product_id`.

Estimated vs actual rows: Estimated 25 rows, actual 28 rows.

Execution time: 0.132 ms.

Why did PostgreSQL choose a Bitmap scan instead of a plain Index Scan? 
PostgreSQL expected multiple matching rows (`product_id = 15`). A Bitmap scan collects all matching row locations from the index first and then retrieves the table rows efficiently in batches. This is often faster than a plain Index Scan when many rows match the condition.
>
>
>
>

### Output D — Hash Join

```
Hash Join  (cost=33.50..75.82 rows=120 width=52) (actual time=0.452..1.205 rows=115 loops=1)
  Hash Cond: (oi.product_id = p.id)
  ->  Seq Scan on order_items oi  (cost=0.00..30.40 rows=2040 width=16) (actual time=0.008..0.195 rows=2040 loops=1)
  ->  Hash  (cost=20.00..20.00 rows=500 width=40) (actual time=0.410..0.411 rows=500 loops=1)
        Buckets: 1024  Batches: 1  Memory Usage: 45kB
        ->  Seq Scan on products p  (cost=0.00..20.00 rows=500 width=40) (actual time=0.005..0.180 rows=500 loops=1)
Planning Time: 0.215 ms
Execution Time: 1.340 ms
```

**Your analysis:**
- Scan type:
- Estimated vs actual rows:
- Execution time:
- Would adding an index improve this join? Which column?

> [!NOTE]
> ***Your Answer***
>
> Scan type: Hash Join

Estimated vs actual rows: Estimated 120 rows, actual 115 rows.

Execution time: 1.340 ms.

Would adding an index improve this join? Which column? 
Yes. An index on `order_items(product_id)` could help the join because `product_id` is used in the join condition (`oi.product_id = p.id`). However, since both tables are relatively small and PostgreSQL already chose a Hash Join, the improvement might be limited. For larger tables, indexes on `order_items(product_id)` and `products(id)` would be more beneficial.
>
>
>
>

---

## 4. Index Design Exercise

For each query below, recommend the best index(es), explain why, and predict the scan type PostgreSQL will use after indexing.

**Query 1**
```sql
SELECT * FROM customers WHERE email = 'anna.korhonen@email.fi';
```

**Query 2**
```sql
SELECT * FROM orders WHERE customer_id = 5 ORDER BY order_date DESC;
```

**Query 3**
```sql
SELECT product_id, SUM(quantity) FROM order_items GROUP BY product_id;
```

**Query 4**
```sql
SELECT * FROM products WHERE price BETWEEN 50 AND 100;
```

**Query 5**
```sql
SELECT p.name, c.name AS category
FROM products p
JOIN categories c ON c.id = p.category_id
WHERE p.category_id = 2;
```

**Query 6**
```sql
SELECT * FROM payments WHERE order_id = 88;
```

**Query 7**
```sql
SELECT * FROM orders WHERE status = 'shipped' AND order_date > '2026-06-01';
```

**Query 8**
```sql
SELECT customer_id, COUNT(*) FROM orders GROUP BY customer_id HAVING COUNT(*) > 5;
```

**Query 9**
```sql
SELECT oi.quantity, p.name
FROM order_items oi
JOIN products p ON p.id = oi.product_id
WHERE oi.order_id = 100;
```

**Query 10**
```sql
SELECT * FROM products WHERE name LIKE 'Trail%';
```

For each query, fill in:

| # | Recommended Index | Why It Helps | Expected Scan Type |
|---|-------------------|--------------|--------------------|
| 1 |customers(email)      Speeds up customer lookup by email             | Index Scan             |                    |
| 2 |orders(customer_id, order_date DESC)   Supports filtering and sorting                 |              |     Index Scan                |
| 3 |   `order_items(product_id)`                |  Helps grouping by product_id            | Index Only Scan                     |
| 4 | `products(price)                  | Efficient for range searches              | Index Scan                    |
| 5 |   products(category_id)                | Speeds up filtering before the join             |Index Scan + Join                    |
| 6 | `payments(order_id)                  |Fast lookup of payments by order              | Index Scan                   |
| 7 | orders(status, order_date)                  |Supports both filter conditions              |Index Scan                    |
| 8 |orders(customer_id)                   |Helps grouping orders by customer              |Index Only Scan                    |
| 9 |order_items(order_id)`, `order_items(product_id)                | Supports filtering and joining             |   Index Scan + Join                 |
| 10|   products(name)                |  Supports prefix search (`LIKE 'Trail%'`)             |Index Scan                     |

---

## 5. Performance Comparison Exercise

For each query below, follow these steps:

1. Run `EXPLAIN ANALYZE` **without** an index — record the full output
2. Create the recommended index
3. Run `EXPLAIN ANALYZE` **again** — record the full output
4. Calculate the improvement factor (before time ÷ after time)
5. Write one sentence explaining why the improvement occurred (in the **Explanation** field under each comparison)

### Comparison 1

```sql
-- Query
SELECT * FROM order_items WHERE order_id = 55;

-- Index to create
CREATE INDEX idx_oi_order_id ON order_items (order_id);
```

| Metric | Before | After |
|--------|--------|-------|
| Scan type | | |
| Execution time (ms) | | |
| Rows examined | | |
| Improvement factor | — | |

**Explanation:**

> [!NOTE]
> ***Your Answer***
>
> *(Write your answer here.)*
>
>
>
>


### Comparison 2

```sql
-- Query
SELECT * FROM products WHERE category_id = 2 AND price < 80;

-- Index to create
CREATE INDEX idx_products_cat_price ON products (category_id, price);
```

| Metric | Before | After |
|--------|--------|-------|
| Scan type | | |
| Execution time (ms) | | |
| Rows examined | | |
| Improvement factor | — | |

**Explanation:**

> [!NOTE]
> ***Your Answer***
>
> *(Write your answer here.)*
>
>
>
>


### Comparison 3

```sql
-- Query
SELECT * FROM customers WHERE email = 'test.user@example.com';

-- Index to create
CREATE UNIQUE INDEX idx_customers_email ON customers (email);
```

| Metric | Before | After |
|--------|--------|-------|
| Scan type | | |
| Execution time (ms) | | |
| Rows examined | | |
| Improvement factor | — | |

**Explanation:**

> [!NOTE]
> ***Your Answer***
>
> *(Write your answer here.)*
>
>
>
>


### Comparison 4

```sql
-- Query
SELECT order_id, SUM(quantity * unit_price) AS total
FROM order_items
WHERE order_id IN (10, 20, 30, 40, 50)
GROUP BY order_id;

-- Index to create
CREATE INDEX idx_oi_order_id_covering ON order_items (order_id) INCLUDE (quantity, unit_price);
```

| Metric | Before | After |
|--------|--------|-------|
| Scan type | | |
| Execution time (ms) | | |
| Rows examined | | |
| Improvement factor | — | |

**Explanation:**

> [!NOTE]
> ***Your Answer***
>
> *(Write your answer here.)*
>
>
>
>


### Comparison 5

```sql
-- Query
SELECT * FROM orders WHERE status = 'pending';

-- Index to create (partial index)
CREATE INDEX idx_orders_pending ON orders (status) WHERE status = 'pending';
```

| Metric | Before | After |
|--------|--------|-------|
| Scan type | | |
| Execution time (ms) | | |
| Rows examined | | |
| Improvement factor | — | |

**Explanation:**

> [!NOTE]
> ***Your Answer***
>
> *(Write your answer here.)*
>
>
>
>


---

## Submission Checklist

- [ ] All inline answer fields completed

Before submitting, verify you have:

- [ ] Baseline measurements for all 5 project queries
- [ ] All 5 indexes created and re-measured
- [ ] Comparison table filled with before/after data
- [ ] Recommendation paragraph written
- [ ] All 8 theory questions answered
- [ ] All 4 EXPLAIN outputs analyzed
- [ ] Index recommendations for all 10 queries
- [ ] All 5 performance comparisons completed with explanations
