CREATE DATABASE IF NOT EXISTS retailx_dw;
USE retailx_dw;

-- 1. Raw Sales Table (as ingested from CSV)
CREATE TABLE IF NOT EXISTS raw_sales (
    transaction_id VARCHAR(50),
    sale_date VARCHAR(20),
    store_id VARCHAR(20),
    product_id VARCHAR(20),
    quantity INT,
    unit_price DECIMAL(10, 2),
    net_amount DECIMAL(12, 2),
    channel VARCHAR(20),
    load_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Staging Table (cleaned and typed)
CREATE TABLE IF NOT EXISTS stg_sales (
    transaction_id VARCHAR(50) PRIMARY KEY,
    sale_date DATE NOT NULL,
    store_id VARCHAR(20) NOT NULL,
    product_id VARCHAR(20) NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10, 2) NOT NULL,
    net_amount DECIMAL(12, 2) NOT NULL,
    channel VARCHAR(20) NOT NULL,
    processed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3. Reject Table (for invalid records)
CREATE TABLE IF NOT EXISTS reject_sales (
    reject_id INT AUTO_INCREMENT PRIMARY KEY,
    transaction_id VARCHAR(50),
    sale_date VARCHAR(20),
    store_id VARCHAR(20),
    product_id VARCHAR(20),
    quantity INT,
    unit_price DECIMAL(10, 2),
    net_amount DECIMAL(12, 2),
    channel VARCHAR(20),
    reject_reason VARCHAR(255),
    rejected_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4. Stored Procedure for Validation & Routing
DELIMITER //

CREATE PROCEDURE sp_validate_and_load_sales()
BEGIN
    -- Route invalid rows to reject_sales
    INSERT INTO reject_sales (
        transaction_id, sale_date, store_id, product_id,
        quantity, unit_price, net_amount, channel, reject_reason
    )
    SELECT
        transaction_id, sale_date, store_id, product_id,
        quantity, unit_price, net_amount, channel,
        CASE
            WHEN transaction_id IS NULL OR transaction_id = '' THEN 'Missing transaction_id'
            WHEN store_id IS NULL OR store_id = '' THEN 'Missing store_id'
            WHEN product_id IS NULL OR product_id = '' THEN 'Missing product_id'
            WHEN quantity IS NULL OR quantity <= 0 THEN 'Invalid quantity (<= 0)'
            WHEN unit_price IS NULL OR unit_price < 0 THEN 'Negative unit_price'
            WHEN channel NOT IN ('STORE', 'WEB', 'MOBILE') THEN 'Invalid sales channel'
            ELSE 'Invalid record'
        END AS reject_reason
    FROM raw_sales
    WHERE transaction_id IS NULL OR transaction_id = ''
       OR store_id IS NULL OR store_id = ''
       OR product_id IS NULL OR product_id = ''
       OR quantity IS NULL OR quantity <= 0
       OR unit_price IS NULL OR unit_price < 0
       OR channel NOT IN ('STORE', 'WEB', 'MOBILE');

    -- Load valid rows into stg_sales (idempotent using INSERT IGNORE)
    INSERT IGNORE INTO stg_sales (
        transaction_id, sale_date, store_id, product_id,
        quantity, unit_price, net_amount, channel
    )
    SELECT
        transaction_id,
        STR_TO_DATE(sale_date, '%Y-%m-%d'),
        store_id,
        product_id,
        quantity,
        unit_price,
        net_amount,
        UPPER(channel)
    FROM raw_sales
    WHERE transaction_id IS NOT NULL AND transaction_id <> ''
      AND store_id IS NOT NULL AND store_id <> ''
      AND product_id IS NOT NULL AND product_id <> ''
      AND quantity > 0
      AND unit_price >= 0
      AND channel IN ('STORE', 'WEB', 'MOBILE');
END //

DELIMITER ;