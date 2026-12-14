-- Install after database_schema.sql and before loading sample_data.sql.
USE retail_inventory;

DROP TRIGGER IF EXISTS trg_purchase_items_before_insert;
DROP TRIGGER IF EXISTS trg_purchase_items_after_insert;
DROP TRIGGER IF EXISTS trg_purchase_items_before_update;
DROP TRIGGER IF EXISTS trg_purchase_items_after_update;
DROP TRIGGER IF EXISTS trg_purchase_items_before_delete;
DROP TRIGGER IF EXISTS trg_purchase_items_after_delete;
DROP TRIGGER IF EXISTS trg_sale_items_before_insert;
DROP TRIGGER IF EXISTS trg_sale_items_after_insert;
DROP TRIGGER IF EXISTS trg_sale_items_before_update;
DROP TRIGGER IF EXISTS trg_sale_items_after_update;
DROP TRIGGER IF EXISTS trg_sale_items_before_delete;
DROP TRIGGER IF EXISTS trg_sale_items_after_delete;
DROP TRIGGER IF EXISTS trg_sales_before_update;
DROP TRIGGER IF EXISTS trg_sales_after_update;

DELIMITER $$

CREATE TRIGGER trg_purchase_items_before_insert
BEFORE INSERT ON purchase_items
FOR EACH ROW
BEGIN
    IF NEW.quantity = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Purchase quantity must be greater than zero';
    END IF;
    IF NEW.unit_cost < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Purchase unit cost cannot be negative';
    END IF;
END$$

CREATE TRIGGER trg_purchase_items_after_insert
AFTER INSERT ON purchase_items
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_quantity = stock_quantity + NEW.quantity
    WHERE product_id = NEW.product_id;
END$$

CREATE TRIGGER trg_purchase_items_before_update
BEFORE UPDATE ON purchase_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT UNSIGNED;

    IF NEW.quantity = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Purchase quantity must be greater than zero';
    END IF;
    IF NEW.unit_cost < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Purchase unit cost cannot be negative';
    END IF;
    IF OLD.product_id = NEW.product_id AND NEW.quantity < OLD.quantity THEN
        SELECT stock_quantity INTO v_stock
        FROM products
        WHERE product_id = OLD.product_id
        FOR UPDATE;
        IF v_stock < OLD.quantity - NEW.quantity THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot reduce purchase below stock already sold';
        END IF;
    ELSEIF OLD.product_id <> NEW.product_id THEN
        SELECT stock_quantity INTO v_stock
        FROM products
        WHERE product_id = OLD.product_id
        FOR UPDATE;
        IF v_stock < OLD.quantity THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot move purchase line; stock has already been sold';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_purchase_items_after_update
AFTER UPDATE ON purchase_items
FOR EACH ROW
BEGIN
    IF OLD.product_id = NEW.product_id THEN
        UPDATE products
        SET stock_quantity = stock_quantity + NEW.quantity - OLD.quantity
        WHERE product_id = NEW.product_id;
    ELSE
        UPDATE products
        SET stock_quantity = stock_quantity - OLD.quantity
        WHERE product_id = OLD.product_id;
        UPDATE products
        SET stock_quantity = stock_quantity + NEW.quantity
        WHERE product_id = NEW.product_id;
    END IF;
END$$

CREATE TRIGGER trg_purchase_items_before_delete
BEFORE DELETE ON purchase_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT UNSIGNED;

    SELECT stock_quantity INTO v_stock
    FROM products
    WHERE product_id = OLD.product_id
    FOR UPDATE;
    IF v_stock < OLD.quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot delete purchase line; stock has already been sold';
    END IF;
END$$

CREATE TRIGGER trg_purchase_items_after_delete
AFTER DELETE ON purchase_items
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_quantity = stock_quantity - OLD.quantity
    WHERE product_id = OLD.product_id;
END$$

CREATE TRIGGER trg_sale_items_before_insert
BEFORE INSERT ON sale_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT UNSIGNED DEFAULT NULL;
    DECLARE v_status VARCHAR(10) DEFAULT NULL;

    IF NEW.quantity = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale quantity must be greater than zero';
    END IF;
    IF NEW.unit_price < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale unit price cannot be negative';
    END IF;

    SELECT status INTO v_status
    FROM sales
    WHERE sale_id = NEW.sale_id;
    IF v_status IS NULL OR v_status <> 'COMPLETED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale items can only be added to a completed sale';
    END IF;

    SELECT stock_quantity INTO v_stock
    FROM products
    WHERE product_id = NEW.product_id
    FOR UPDATE;
    IF v_stock IS NULL OR v_stock < NEW.quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock for this sale';
    END IF;
END$$

CREATE TRIGGER trg_sale_items_after_insert
AFTER INSERT ON sale_items
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE product_id = NEW.product_id;
END$$

CREATE TRIGGER trg_sale_items_before_update
BEFORE UPDATE ON sale_items
FOR EACH ROW
BEGIN
    DECLARE v_stock INT UNSIGNED DEFAULT NULL;
    DECLARE v_status VARCHAR(10) DEFAULT NULL;

    IF NEW.quantity = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale quantity must be greater than zero';
    END IF;
    IF NEW.unit_price < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale unit price cannot be negative';
    END IF;

    SELECT status INTO v_status
    FROM sales
    WHERE sale_id = NEW.sale_id;
    IF v_status IS NULL OR v_status <> 'COMPLETED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale items can only be changed on a completed sale';
    END IF;

    IF OLD.product_id = NEW.product_id THEN
        SELECT stock_quantity INTO v_stock
        FROM products
        WHERE product_id = NEW.product_id
        FOR UPDATE;
        IF NEW.quantity > OLD.quantity
           AND v_stock < NEW.quantity - OLD.quantity THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock to increase sale quantity';
        END IF;
    ELSE
        SELECT stock_quantity INTO v_stock
        FROM products
        WHERE product_id = NEW.product_id
        FOR UPDATE;
        IF v_stock IS NULL OR v_stock < NEW.quantity THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock for replacement sale item';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_sale_items_after_update
AFTER UPDATE ON sale_items
FOR EACH ROW
BEGIN
    IF OLD.product_id = NEW.product_id THEN
        UPDATE products
        SET stock_quantity = stock_quantity + OLD.quantity - NEW.quantity
        WHERE product_id = NEW.product_id;
    ELSE
        UPDATE products
        SET stock_quantity = stock_quantity + OLD.quantity
        WHERE product_id = OLD.product_id;
        UPDATE products
        SET stock_quantity = stock_quantity - NEW.quantity
        WHERE product_id = NEW.product_id;
    END IF;
END$$

CREATE TRIGGER trg_sale_items_before_delete
BEFORE DELETE ON sale_items
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10) DEFAULT NULL;

    SELECT status INTO v_status
    FROM sales
    WHERE sale_id = OLD.sale_id;
    IF v_status IS NULL OR v_status <> 'COMPLETED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sale items cannot be removed from a non-completed sale';
    END IF;
END$$

CREATE TRIGGER trg_sale_items_after_delete
AFTER DELETE ON sale_items
FOR EACH ROW
BEGIN
    UPDATE products
    SET stock_quantity = stock_quantity + OLD.quantity
    WHERE product_id = OLD.product_id;
END$$

CREATE TRIGGER trg_sales_before_update
BEFORE UPDATE ON sales
FOR EACH ROW
BEGIN
    IF OLD.status = 'VOIDED' AND NEW.status <> 'VOIDED' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A voided sale cannot be reopened';
    END IF;
END$$

CREATE TRIGGER trg_sales_after_update
AFTER UPDATE ON sales
FOR EACH ROW
BEGIN
    IF OLD.status = 'COMPLETED' AND NEW.status = 'VOIDED' THEN
        UPDATE products AS p
        INNER JOIN (
            SELECT product_id, SUM(quantity) AS quantity_to_restore
            FROM sale_items
            WHERE sale_id = NEW.sale_id
            GROUP BY product_id
        ) AS sale_lines ON sale_lines.product_id = p.product_id
        SET p.stock_quantity = p.stock_quantity + sale_lines.quantity_to_restore;
    END IF;
END$$

DELIMITER ;
