-- Load after database_schema.sql and triggers.sql.
USE retail_inventory;

INSERT INTO categories (category_name, description) VALUES
    ('Computers', 'Laptops and computer hardware'),
    ('Accessories', 'Peripherals and small electronics'),
    ('Displays', 'Computer monitors and display equipment'),
    ('Furniture', 'Office and home-office furniture');

INSERT INTO suppliers (supplier_name, contact_name, email, phone, address) VALUES
    ('Northstar Technology Supply', 'Maya Patel', 'orders@northstar.example', '+1-555-0101', '1200 Market Street, Denver, CO'),
    ('Metro Office Wholesale', 'Jordan Lee', 'sales@metrooffice.example', '+1-555-0102', '44 Westlake Avenue, Seattle, WA'),
    ('Brightline Electronics', 'Avery Chen', 'hello@brightline.example', '+1-555-0103', '800 Harbor Road, Boston, MA');

INSERT INTO customers (first_name, last_name, email, phone) VALUES
    ('Olivia', 'Martin', 'olivia.martin@example.com', '+1-555-0201'),
    ('Liam', 'Johnson', 'liam.johnson@example.com', '+1-555-0202'),
    ('Emma', 'Davis', 'emma.davis@example.com', '+1-555-0203'),
    ('Noah', 'Wilson', 'noah.wilson@example.com', '+1-555-0204');

-- Stock starts at zero and is increased by purchase_items triggers.
INSERT INTO products
    (sku, product_name, category_id, supplier_id, unit_price, stock_quantity, reorder_level)
VALUES
    ('LAP-1001', 'Aster 14-inch Business Laptop', 1, 1, 999.00, 0, 5),
    ('MOU-2001', 'Ergo Wireless Mouse', 2, 3, 25.00, 0, 95),
    ('KEY-2002', 'Mechanical Office Keyboard', 2, 3, 45.00, 0, 10),
    ('MON-3001', '27-inch IPS Monitor', 3, 3, 229.00, 0, 25),
    ('CHR-4001', 'Adjustable Mesh Office Chair', 4, 2, 179.00, 0, 5),
    ('USB-2003', '128GB USB-C Flash Drive', 2, 3, 12.50, 0, 120);

INSERT INTO purchases (supplier_id, purchased_at, reference_number, notes) VALUES
    (1, '2026-02-20 09:00:00', 'PO-2026-001', 'Monthly laptop replenishment'),
    (3, '2026-02-22 10:30:00', 'PO-2026-002', 'Peripherals and displays'),
    (2, '2026-02-24 14:15:00', 'PO-2026-003', 'Office furniture delivery');

INSERT INTO purchase_items (purchase_id, product_id, quantity, unit_cost) VALUES
    (1, 1, 20, 700.00),
    (2, 2, 100, 12.00),
    (2, 3, 60, 22.00),
    (2, 4, 25, 145.00),
    (3, 5, 30, 110.00),
    (2, 6, 120, 5.50);

INSERT INTO sales (customer_id, sold_at, status, notes) VALUES
    (1, '2026-03-05 11:10:00', 'COMPLETED', 'In-store order'),
    (2, '2026-03-12 15:45:00', 'COMPLETED', 'Business customer order'),
    (3, '2026-03-24 13:20:00', 'COMPLETED', 'Office furniture and accessories'),
    (1, '2026-04-02 10:05:00', 'COMPLETED', 'Online order');

-- Inserting these lines deducts the sold quantities from product stock.
INSERT INTO sale_items (sale_id, product_id, quantity, unit_price) VALUES
    (1, 1, 1, 999.00),
    (1, 2, 2, 25.00),
    (1, 6, 3, 12.50),
    (2, 2, 5, 25.00),
    (2, 3, 2, 45.00),
    (2, 4, 1, 229.00),
    (3, 5, 2, 179.00),
    (3, 3, 1, 45.00),
    (4, 1, 1, 999.00),
    (4, 6, 3, 12.50);
