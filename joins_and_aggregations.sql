USE retail_inventory;

-- INNER JOIN: each sale item with its product and sale timestamp.
SELECT s.sale_id, s.sold_at, p.sku, p.product_name,
       si.quantity, si.unit_price,
       si.quantity * si.unit_price AS line_total
FROM sales AS s
INNER JOIN sale_items AS si ON si.sale_id = s.sale_id
INNER JOIN products AS p ON p.product_id = si.product_id
WHERE s.status = 'COMPLETED'
ORDER BY s.sold_at, s.sale_id, p.product_name;

-- LEFT JOIN: include customers who have not placed an order.
SELECT c.customer_id, c.first_name, c.last_name,
       COUNT(DISTINCT s.sale_id) AS sale_count
FROM customers AS c
LEFT JOIN sales AS s
    ON s.customer_id = c.customer_id
   AND s.status = 'COMPLETED'
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY sale_count DESC, c.last_name, c.first_name;

-- RIGHT JOIN: include every category, even if it has no products.
SELECT c.category_name, p.sku, p.product_name
FROM products AS p
RIGHT JOIN categories AS c ON c.category_id = p.category_id
ORDER BY c.category_name, p.product_name;

-- Multiple-table join with SUM, COUNT, AVG, MIN, and MAX.
SELECT p.product_id, p.sku, p.product_name,
       SUM(si.quantity) AS units_sold,
       COUNT(DISTINCT si.sale_id) AS number_of_sales,
       ROUND(AVG(si.unit_price), 2) AS average_selling_price,
       MIN(si.unit_price) AS lowest_selling_price,
       MAX(si.unit_price) AS highest_selling_price,
       ROUND(SUM(si.quantity * si.unit_price), 2) AS revenue
FROM products AS p
INNER JOIN sale_items AS si ON si.product_id = p.product_id
INNER JOIN sales AS s ON s.sale_id = si.sale_id
WHERE s.status = 'COMPLETED'
GROUP BY p.product_id, p.sku, p.product_name
HAVING SUM(si.quantity) >= 2
ORDER BY revenue DESC;

-- Purchase history: supplier, purchase, product, and line value.
SELECT su.supplier_name, pu.reference_number, pu.purchased_at,
       p.sku, p.product_name, pi.quantity, pi.unit_cost,
       pi.quantity * pi.unit_cost AS line_cost
FROM suppliers AS su
INNER JOIN purchases AS pu ON pu.supplier_id = su.supplier_id
INNER JOIN purchase_items AS pi ON pi.purchase_id = pu.purchase_id
INNER JOIN products AS p ON p.product_id = pi.product_id
ORDER BY pu.purchased_at DESC, su.supplier_name, p.product_name;
