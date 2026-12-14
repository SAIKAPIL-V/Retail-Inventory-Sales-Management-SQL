-- CRUD examples use and clean up their own DEMO-CRUD-001 product.
USE retail_inventory;

-- CREATE
DELETE FROM products WHERE sku = 'DEMO-CRUD-001';

INSERT INTO products
    (sku, product_name, category_id, supplier_id, unit_price, stock_quantity, reorder_level)
VALUES
    ('DEMO-CRUD-001', 'CRUD Demonstration Notebook Stand', 4, 2, 34.99, 0, 3);

-- READ, filtering, and sorting
SELECT product_id, sku, product_name, unit_price, stock_quantity
FROM products
WHERE category_id = 4 AND is_active = TRUE
ORDER BY product_name ASC;

-- UPDATE
UPDATE products
SET unit_price = 36.99, reorder_level = 5
WHERE sku = 'DEMO-CRUD-001';

SELECT sku, unit_price, reorder_level
FROM products
WHERE sku = 'DEMO-CRUD-001';

-- DELETE
DELETE FROM products
WHERE sku = 'DEMO-CRUD-001';

-- Transaction examples: one committed customer insert and one rolled-back
-- price change. The customer is removed afterward so this script is repeatable.
START TRANSACTION;
INSERT INTO customers (first_name, last_name, email, phone)
VALUES ('Demo', 'Transaction', 'demo.transaction@example.com', '+1-555-0299');
COMMIT;

START TRANSACTION;
UPDATE products
SET unit_price = unit_price + 1.00
WHERE sku = 'MOU-2001';
ROLLBACK;

DELETE FROM customers
WHERE email = 'demo.transaction@example.com';

-- Aggregate query using GROUP BY and HAVING.
SELECT c.category_name,
       COUNT(p.product_id) AS product_count,
       ROUND(AVG(p.unit_price), 2) AS average_price
FROM categories AS c
LEFT JOIN products AS p ON p.category_id = c.category_id
GROUP BY c.category_id, c.category_name
HAVING COUNT(p.product_id) >= 1
ORDER BY average_price DESC;
