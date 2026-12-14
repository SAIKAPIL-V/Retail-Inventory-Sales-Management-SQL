USE retail_inventory;

-- Monthly revenue by calendar month, excluding voided sales.
SELECT DATE_FORMAT(s.sold_at, '%Y-%m') AS sales_month,
       COUNT(DISTINCT s.sale_id) AS completed_sales,
       SUM(si.quantity) AS units_sold,
       ROUND(SUM(si.quantity * si.unit_price), 2) AS monthly_revenue
FROM sales AS s
INNER JOIN sale_items AS si ON si.sale_id = s.sale_id
WHERE s.status = 'COMPLETED'
GROUP BY DATE_FORMAT(s.sold_at, '%Y-%m')
ORDER BY sales_month;

-- Top-selling products ranked by units sold, then revenue.
SELECT p.sku, p.product_name,
       SUM(si.quantity) AS units_sold,
       ROUND(SUM(si.quantity * si.unit_price), 2) AS revenue
FROM products AS p
INNER JOIN sale_items AS si ON si.product_id = p.product_id
INNER JOIN sales AS s ON s.sale_id = si.sale_id
WHERE s.status = 'COMPLETED'
GROUP BY p.product_id, p.sku, p.product_name
ORDER BY units_sold DESC, revenue DESC
LIMIT 10;

-- Available inventory and estimated retail value.
SELECT sku, product_name, category_name, stock_quantity, unit_price,
       ROUND(stock_quantity * unit_price, 2) AS retail_stock_value
FROM vw_inventory_report
WHERE is_active = TRUE
ORDER BY product_name;

-- Products at or below their configured reorder level.
SELECT sku, product_name, category_name, supplier_name,
       stock_quantity, reorder_level,
       reorder_level - stock_quantity AS units_to_reorder
FROM vw_inventory_report
WHERE is_active = TRUE
  AND stock_quantity <= reorder_level
ORDER BY stock_quantity ASC, product_name;

-- Supplier purchases: total purchased quantity and spend.
SELECT su.supplier_name,
       COUNT(DISTINCT pu.purchase_id) AS purchase_count,
       SUM(pi.quantity) AS units_received,
       ROUND(SUM(pi.quantity * pi.unit_cost), 2) AS purchase_spend
FROM suppliers AS su
INNER JOIN purchases AS pu ON pu.supplier_id = su.supplier_id
INNER JOIN purchase_items AS pi ON pi.purchase_id = pu.purchase_id
GROUP BY su.supplier_id, su.supplier_name
ORDER BY purchase_spend DESC;
