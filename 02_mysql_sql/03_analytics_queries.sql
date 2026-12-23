USE retailx_dw;

SELECT d.full_date, COUNT(*) AS txn_count, ROUND(SUM(f.net_amount), 2) AS daily_revenue
FROM fact_sales f
JOIN dim_date d ON f.date_sk = d.date_sk
GROUP BY d.full_date
ORDER BY d.full_date;

SELECT channel, COUNT(*) AS txn_count, ROUND(SUM(net_amount), 2) AS total_revenue,
       ROUND(AVG(net_amount), 2) AS avg_order_value
FROM fact_sales
GROUP BY channel
ORDER BY total_revenue DESC;

SELECT payment_method, COUNT(*) AS txn_count, ROUND(SUM(net_amount), 2) AS total_revenue
FROM fact_sales
GROUP BY payment_method
ORDER BY total_revenue DESC;

SELECT st.store_id, ROUND(SUM(f.net_amount), 2) AS store_revenue,
       DENSE_RANK() OVER (ORDER BY SUM(f.net_amount) DESC) AS revenue_rank
FROM fact_sales f
JOIN dim_store st ON f.store_sk = st.store_sk
GROUP BY st.store_id
ORDER BY revenue_rank
LIMIT 10;

SELECT c.customer_id, COUNT(*) AS orders, ROUND(SUM(f.net_amount), 2) AS lifetime_spend
FROM fact_sales f
JOIN dim_customer c ON f.customer_sk = c.customer_sk
GROUP BY c.customer_id
ORDER BY lifetime_spend DESC
LIMIT 10;

SELECT p.product_id, SUM(f.quantity) AS total_qty, ROUND(SUM(f.net_amount), 2) AS total_revenue
FROM fact_sales f
JOIN dim_product p ON f.product_sk = p.product_sk
GROUP BY p.product_id
ORDER BY total_revenue DESC
LIMIT 10;

SELECT IFNULL(channel, 'ALL_CHANNELS') AS channel,
       IFNULL(payment_method, 'ALL_PAYMENTS') AS payment_method,
       ROUND(SUM(net_amount), 2) AS revenue
FROM fact_sales
GROUP BY channel, payment_method WITH ROLLUP;

SELECT d.is_weekend, COUNT(*) AS txn_count, ROUND(SUM(f.net_amount), 2) AS total_revenue
FROM fact_sales f
JOIN dim_date d ON f.date_sk = d.date_sk
GROUP BY d.is_weekend;

SELECT st.store_id,
       ROUND(SUM(CASE WHEN f.channel = 'STORE' THEN f.net_amount ELSE 0 END), 2) AS store_rev,
       ROUND(SUM(CASE WHEN f.channel = 'WEB' THEN f.net_amount ELSE 0 END), 2) AS web_rev,
       ROUND(SUM(CASE WHEN f.channel = 'MOBILE' THEN f.net_amount ELSE 0 END), 2) AS mobile_rev
FROM fact_sales f
JOIN dim_store st ON f.store_sk = st.store_sk
GROUP BY st.store_id
ORDER BY st.store_id
LIMIT 15;

SELECT ROUND(AVG(discount_pct), 2) AS avg_discount_pct,
       ROUND(SUM(gross_amount - net_amount), 2) AS total_discount_given,
       ROUND(SUM(net_amount), 2) AS total_net_revenue
FROM fact_sales;

EXPLAIN ANALYZE
SELECT channel, ROUND(SUM(net_amount), 2)
FROM fact_sales
WHERE date_sk BETWEEN 20261010 AND 20261020
GROUP BY channel;

CREATE INDEX idx_fact_date_channel ON fact_sales(date_sk, channel);

EXPLAIN ANALYZE
SELECT channel, ROUND(SUM(net_amount), 2)
FROM fact_sales
WHERE date_sk BETWEEN 20261010 AND 20261020
GROUP BY channel;