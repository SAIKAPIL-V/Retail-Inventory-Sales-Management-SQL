USE retail_inventory;

CREATE OR REPLACE VIEW vw_sales_summary AS
SELECT s.sale_id,
       s.sold_at,
       s.status,
       s.customer_id,
       CONCAT_WS(' ', c.first_name, c.last_name) AS customer_name,
       COUNT(si.sale_item_id) AS line_count,
       COALESCE(SUM(si.quantity), 0) AS units_sold,
       COALESCE(ROUND(SUM(si.quantity * si.unit_price), 2), 0.00) AS sale_total
FROM sales AS s
LEFT JOIN customers AS c ON c.customer_id = s.customer_id
LEFT JOIN sale_items AS si ON si.sale_id = s.sale_id
GROUP BY s.sale_id, s.sold_at, s.status, s.customer_id,
         c.first_name, c.last_name;

CREATE OR REPLACE VIEW vw_inventory_report AS
SELECT p.product_id,
       p.sku,
       p.product_name,
       c.category_name,
       su.supplier_name,
       p.unit_price,
       p.stock_quantity,
       p.reorder_level,
       CASE
           WHEN p.stock_quantity = 0 THEN 'OUT_OF_STOCK'
           WHEN p.stock_quantity <= p.reorder_level THEN 'LOW_STOCK'
           ELSE 'IN_STOCK'
       END AS stock_status,
       p.is_active
FROM products AS p
INNER JOIN categories AS c ON c.category_id = p.category_id
LEFT JOIN suppliers AS su ON su.supplier_id = p.supplier_id;

-- Example view queries
SELECT * FROM vw_sales_summary ORDER BY sold_at, sale_id;
SELECT * FROM vw_inventory_report ORDER BY stock_quantity, product_name;
