CREATE VIEW item_totals AS
SELECT order_id, COUNT(*) item_count, SUM(price_cent) merchandise_cent, SUM(freight_cent) freight_cent
FROM items GROUP BY order_id;
CREATE VIEW payment_totals AS
SELECT order_id, SUM(payment_cent) payment_cent FROM payments GROUP BY order_id;
CREATE VIEW review_one AS
SELECT order_id, review_score FROM (
 SELECT order_id, review_score, ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY review_answer_timestamp DESC, review_creation_date DESC, review_id DESC, source_row DESC) seq
 FROM reviews
) WHERE seq=1;
CREATE VIEW order_fact AS
SELECT o.*, c.customer_unique_id, c.customer_state, c.customer_city, c.customer_zip_code_prefix,
 date(order_purchase_timestamp) purchase_date, substr(order_purchase_timestamp,1,7) month,
 COALESCE(i.item_count,0) item_count, COALESCE(i.merchandise_cent,0) merchandise_cent,
 COALESCE(i.freight_cent,0) freight_cent, p.payment_cent, r.review_score,
 julianday(order_delivered_customer_date)-julianday(order_purchase_timestamp) delivery_days,
 julianday(order_delivered_carrier_date)-julianday(order_approved_at) approval_carrier_days,
 julianday(order_delivered_customer_date)-julianday(order_delivered_carrier_date) carrier_delivery_days,
 julianday(date(order_delivered_customer_date))-julianday(date(order_estimated_delivery_date)) delay_days
FROM orders o JOIN customers c USING(customer_id)
LEFT JOIN item_totals i USING(order_id) LEFT JOIN payment_totals p USING(order_id)
LEFT JOIN review_one r USING(order_id);
CREATE VIEW delivered AS SELECT * FROM order_fact WHERE order_status='delivered';
CREATE VIEW item_fact AS
SELECT i.*, d.purchase_date,d.month,d.customer_unique_id,d.customer_state,d.customer_city,d.delay_days,d.review_score,
 s.seller_state, COALESCE(t.product_category_name_english,p.product_category_name,'Unknown') category,
 p.product_weight_g
FROM items i JOIN delivered d USING(order_id) JOIN sellers s USING(seller_id)
JOIN products p USING(product_id) LEFT JOIN translation t USING(product_category_name);
CREATE VIEW seller_order AS
SELECT seller_id,order_id,MAX(month) month,SUM(price_cent) merchandise_cent, MAX(review_score) review_score, MAX(delay_days) delay_days
FROM item_fact GROUP BY seller_id,order_id;
