-- Install after database_schema.sql and triggers.sql.
USE retail_inventory;

DROP PROCEDURE IF EXISTS sp_process_sale;

DELIMITER $$

CREATE PROCEDURE sp_process_sale(
    IN p_customer_id BIGINT UNSIGNED,
    IN p_items JSON,
    OUT p_sale_id BIGINT UNSIGNED
)
BEGIN
    DECLARE v_item_count INT DEFAULT 0;
    DECLARE v_distinct_count INT DEFAULT 0;
    DECLARE v_invalid_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_sale_id = NULL;
    START TRANSACTION;

    IF p_items IS NULL OR JSON_TYPE(p_items) <> 'ARRAY'
       OR JSON_LENGTH(p_items) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Sale items must be a non-empty JSON array';
    END IF;

    SELECT COUNT(*), COUNT(DISTINCT item.product_id),
           COALESCE(SUM(
               item.product_id IS NULL
               OR item.quantity IS NULL
               OR item.quantity = 0
               OR product.product_id IS NULL
           ), 0)
    INTO v_item_count, v_distinct_count, v_invalid_count
    FROM JSON_TABLE(
        p_items,
        '$[*]' COLUMNS (
            product_id BIGINT PATH '$.product_id' ERROR ON EMPTY ERROR ON ERROR,
            quantity INT PATH '$.quantity' ERROR ON EMPTY ERROR ON ERROR
        )
    ) AS item
    LEFT JOIN products AS product ON product.product_id = item.product_id;

    IF v_item_count <> JSON_LENGTH(p_items)
       OR v_item_count <> v_distinct_count THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Sale items contain duplicate or malformed product lines';
    END IF;
    IF v_invalid_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Sale contains an unknown product or invalid quantity';
    END IF;

    INSERT INTO sales (customer_id, sold_at, status)
    VALUES (p_customer_id, CURRENT_TIMESTAMP, 'COMPLETED');
    SET p_sale_id = LAST_INSERT_ID();

    INSERT INTO sale_items (sale_id, product_id, quantity, unit_price)
    SELECT p_sale_id, item.product_id, item.quantity, product.unit_price
    FROM JSON_TABLE(
        p_items,
        '$[*]' COLUMNS (
            product_id BIGINT PATH '$.product_id' ERROR ON EMPTY ERROR ON ERROR,
            quantity INT PATH '$.quantity' ERROR ON EMPTY ERROR ON ERROR
        )
    ) AS item
    INNER JOIN products AS product ON product.product_id = item.product_id;

    COMMIT;
END$$

DELIMITER ;

-- Example:
-- CALL sp_process_sale(
--     1,
--     JSON_ARRAY(
--         JSON_OBJECT('product_id', 2, 'quantity', 1),
--         JSON_OBJECT('product_id', 6, 'quantity', 2)
--     ),
--     @new_sale_id
-- );
-- SELECT @new_sale_id AS created_sale_id;
