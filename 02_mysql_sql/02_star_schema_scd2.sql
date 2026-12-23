USE retailx_dw;

CREATE TABLE IF NOT EXISTS dim_date (
    date_sk      INT PRIMARY KEY,
    full_date    DATE UNIQUE,
    day_num      INT,
    month_num    INT,
    month_name   VARCHAR(15),
    quarter_num  INT,
    year_num     INT,
    is_weekend   CHAR(1)
);

CREATE TABLE IF NOT EXISTS dim_store (
    store_sk     INT AUTO_INCREMENT PRIMARY KEY,
    store_id     VARCHAR(20) UNIQUE,
    store_name   VARCHAR(100),
    city         VARCHAR(50)
);

CREATE TABLE IF NOT EXISTS dim_customer (
    customer_sk    INT AUTO_INCREMENT PRIMARY KEY,
    customer_id    VARCHAR(20) UNIQUE,
    customer_name  VARCHAR(100),
    city           VARCHAR(50),
    segment        VARCHAR(50),
    signup_date    DATE
);

CREATE TABLE IF NOT EXISTS dim_product (
    product_sk     INT AUTO_INCREMENT PRIMARY KEY,
    product_id     VARCHAR(20),
    product_name   VARCHAR(150),
    category       VARCHAR(80),
    unit_price     DECIMAL(12,2),
    valid_from     DATE,
    valid_to       DATE,
    is_current     CHAR(1)
);

CREATE TABLE IF NOT EXISTS fact_sales (
    transaction_id  VARCHAR(50) PRIMARY KEY,
    date_sk         INT,
    store_sk        INT,
    customer_sk     INT,
    product_sk      INT,
    quantity        DECIMAL(10,2),
    unit_price      DECIMAL(12,2),
    discount_pct    DECIMAL(5,2),
    payment_method  VARCHAR(30),
    channel         VARCHAR(30),
    gross_amount    DECIMAL(14,2),
    net_amount      DECIMAL(14,2),
    FOREIGN KEY (date_sk) REFERENCES dim_date(date_sk),
    FOREIGN KEY (store_sk) REFERENCES dim_store(store_sk),
    FOREIGN KEY (customer_sk) REFERENCES dim_customer(customer_sk),
    FOREIGN KEY (product_sk) REFERENCES dim_product(product_sk)
);

INSERT IGNORE INTO dim_date (date_sk, full_date, day_num, month_num, month_name, quarter_num, year_num, is_weekend)
VALUES (-1, '1900-01-01', 1, 1, 'UNKNOWN', 1, 1900, 'N');

INSERT IGNORE INTO dim_store (store_sk, store_id, store_name, city)
VALUES (-1, 'UNKNOWN', 'UNKNOWN STORE', 'UNKNOWN');

INSERT IGNORE INTO dim_customer (customer_sk, customer_id, customer_name, city, segment, signup_date)
VALUES (-1, 'UNKNOWN', 'UNKNOWN CUSTOMER', 'UNKNOWN', 'UNKNOWN', '1900-01-01');

INSERT IGNORE INTO dim_product (product_sk, product_id, product_name, category, unit_price, valid_from, valid_to, is_current)
VALUES (-1, 'UNKNOWN', 'UNKNOWN PRODUCT', 'UNKNOWN', 0.00, '1900-01-01', '9999-12-31', 'Y');

INSERT IGNORE INTO dim_date (date_sk, full_date, day_num, month_num, month_name, quarter_num, year_num, is_weekend)
SELECT DISTINCT
    CAST(DATE_FORMAT(txn_date, '%Y%m%d') AS UNSIGNED),
    txn_date,
    DAY(txn_date),
    MONTH(txn_date),
    MONTHNAME(txn_date),
    QUARTER(txn_date),
    YEAR(txn_date),
    IF(DAYOFWEEK(txn_date) IN (1, 7), 'Y', 'N')
FROM stg_sales
WHERE txn_date IS NOT NULL;

INSERT IGNORE INTO dim_store (store_id, store_name, city)
SELECT DISTINCT store_id, CONCAT('Store ', store_id), 'UNKNOWN'
FROM stg_sales
WHERE store_id IS NOT NULL AND store_id <> '';

INSERT IGNORE INTO dim_customer (customer_id, customer_name, city, segment, signup_date)
SELECT DISTINCT customer_id, CONCAT('Customer ', customer_id), 'UNKNOWN', 'UNKNOWN', NULL
FROM stg_sales
WHERE customer_id IS NOT NULL AND customer_id <> '';

INSERT INTO dim_product (product_id, product_name, category, unit_price, valid_from, valid_to, is_current)
SELECT DISTINCT product_id, CONCAT('Product ', product_id), 'UNKNOWN', MAX(unit_price), '2026-10-01', '9999-12-31', 'Y'
FROM stg_sales
WHERE product_id IS NOT NULL AND product_id <> ''
  AND product_id NOT IN (SELECT product_id FROM dim_product)
GROUP BY product_id;

INSERT IGNORE INTO fact_sales (
    transaction_id, date_sk, store_sk, customer_sk, product_sk,
    quantity, unit_price, discount_pct, payment_method, channel, gross_amount, net_amount
)
SELECT
    s.transaction_id,
    IFNULL(d.date_sk, -1),
    IFNULL(st.store_sk, -1),
    IFNULL(c.customer_sk, -1),
    IFNULL(p.product_sk, -1),
    s.quantity,
    s.unit_price,
    s.discount_pct,
    s.payment_method,
    s.channel,
    s.gross_amount,
    s.net_amount
FROM stg_sales s
LEFT JOIN dim_date d ON s.txn_date = d.full_date
LEFT JOIN dim_store st ON s.store_id = st.store_id
LEFT JOIN dim_customer c ON s.customer_id = c.customer_id
LEFT JOIN dim_product p ON s.product_id = p.product_id
    AND s.txn_date >= p.valid_from
    AND s.txn_date < p.valid_to;