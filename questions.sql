-- q: 01_status_mix
SELECT order_status,COUNT(*) orders FROM orders GROUP BY 1 ORDER BY 2 DESC;
-- q: 02_executive_totals
SELECT COUNT(*) orders,COUNT(DISTINCT customer_unique_id) customers,SUM(item_count) items,SUM(merchandise_cent) merchandise_cent,SUM(freight_cent) freight_cent,AVG(merchandise_cent)/100 aov_brl FROM delivered;
-- q: 03_monthly_sales
WITH m AS (SELECT month,COUNT(*) orders,SUM(merchandise_cent)/100.0 revenue_brl,AVG(merchandise_cent)/100 aov_brl FROM delivered GROUP BY month)
SELECT a.*,CASE WHEN a.month BETWEEN '2017-02' AND '2018-08' AND b.month BETWEEN '2017-01' AND '2018-08' THEN 100*(a.revenue_brl/NULLIF(b.revenue_brl,0)-1) END mom_pct,
CASE WHEN a.month BETWEEN '2017-01' AND '2018-08' AND c.month BETWEEN '2017-01' AND '2018-08' THEN 100*(a.revenue_brl/NULLIF(c.revenue_brl,0)-1) END yoy_pct
FROM m a LEFT JOIN m b ON b.month=strftime('%Y-%m',date(a.month||'-01','-1 month')) LEFT JOIN m c ON c.month=strftime('%Y-%m',date(a.month||'-01','-1 year')) ORDER BY a.month;
-- q: 04_quarterly_sales
SELECT substr(month,1,4)||'-Q'||((CAST(substr(month,6,2) AS INTEGER)+2)/3) quarter,COUNT(*) orders,SUM(merchandise_cent)/100.0 revenue_brl,COUNT(DISTINCT month) months_with_delivery_orders, CASE WHEN MIN(month)>='2017-01' AND MAX(month)<='2018-08' AND COUNT(DISTINCT month)=3 AND CAST(substr(MIN(month),6,2) AS INTEGER)%3=1 THEN 1 ELSE 0 END complete_quarter FROM delivered GROUP BY 1 ORDER BY 1;
-- q: 05_black_friday_daily
SELECT purchase_date,COUNT(*) orders,SUM(merchandise_cent)/100.0 revenue_brl FROM delivered WHERE purchase_date BETWEEN '2017-11-17' AND '2017-11-30' GROUP BY 1 ORDER BY 1;
-- q: 06_category_sales
SELECT category,SUM(price_cent)/100.0 revenue_brl,COUNT(*) items,COUNT(DISTINCT order_id) orders,1.0*SUM(price_cent)/COUNT(DISTINCT order_id)/100 category_aov_brl FROM item_fact GROUP BY 1 ORDER BY 2 DESC,1;
-- q: 07_products_sales
SELECT product_id,category,SUM(price_cent)/100.0 revenue_brl,COUNT(*) items,COUNT(DISTINCT order_id) orders FROM item_fact GROUP BY 1,2 ORDER BY 3 DESC,1;
-- q: 08_state_sales
SELECT customer_state, COUNT(*) orders,SUM(merchandise_cent)/100.0 revenue_brl,AVG(merchandise_cent)/100 aov_brl,COUNT(DISTINCT customer_unique_id) customers FROM delivered GROUP BY 1 ORDER BY 3 DESC,1;
-- q: 09_city_sales
SELECT customer_state,customer_city,COUNT(*) orders,SUM(merchandise_cent)/100.0 revenue_brl,AVG(merchandise_cent)/100 aov_brl,COUNT(DISTINCT customer_unique_id) customers FROM delivered GROUP BY 1,2 ORDER BY 4 DESC,1,2;
-- q: 10_repeat_rate
WITH counts AS (SELECT customer_unique_id,COUNT(*) orders FROM delivered GROUP BY 1)
SELECT COUNT(*) customers,SUM(orders>1) repeat_customers,100.0*AVG(orders>1) repeat_pct FROM counts;
-- q: 11_customer_frequency
WITH counts AS (SELECT customer_unique_id,COUNT(*) orders FROM delivered GROUP BY 1)
SELECT orders,COUNT(*) customers FROM counts GROUP BY 1 ORDER BY 1;
-- q: 12_customer_lifetime
SELECT customer_unique_id,COUNT(*) orders,SUM(merchandise_cent)/100.0 historical_revenue_brl,MIN(purchase_date) first_purchase,MAX(purchase_date) last_purchase FROM delivered GROUP BY 1 ORDER BY 3 DESC,1;
-- q: 13_delivery_sla
SELECT COUNT(*) delivered,COUNT(delay_days) eligible,SUM(delay_days<=0) on_time,SUM(delay_days>0) late,100.0*AVG(delay_days<=0) on_time_pct,AVG(CASE WHEN delay_days>0 THEN delay_days END) mean_late_days FROM delivered;
-- q: 14_logistics_stages
SELECT month,COUNT(CASE WHEN approval_carrier_days>=0 THEN 1 END) approval_carrier_n,AVG(CASE WHEN approval_carrier_days>=0 THEN approval_carrier_days END) approval_carrier_mean_days,COUNT(CASE WHEN carrier_delivery_days>=0 THEN 1 END) carrier_delivery_n,AVG(CASE WHEN carrier_delivery_days>=0 THEN carrier_delivery_days END) carrier_delivery_mean_days
FROM delivered GROUP BY 1 ORDER BY 1;
-- q: 15_delay_review
SELECT CASE WHEN delay_days<=0 THEN 'On time' WHEN delay_days<=3 THEN '1–3 days late' WHEN delay_days<=7 THEN '4–7 days late' ELSE '8+ days late' END timing,COUNT(*) reviewed_orders,AVG(review_score) mean_review,100.0*AVG(review_score=1) one_star_pct,100.0*AVG(review_score=5) five_star_pct
FROM delivered WHERE delay_days IS NOT NULL AND review_score IS NOT NULL GROUP BY 1 ORDER BY MIN(delay_days);
-- q: 16_shipping_lanes
WITH lanes AS (SELECT order_id,CASE WHEN seller_state=customer_state THEN 'Same-state' ELSE 'Cross-state' END lane,SUM(price_cent) price_cent,SUM(freight_cent) freight_cent,MAX(delay_days) delay_days FROM item_fact GROUP BY 1,2)
SELECT lane,COUNT(*) order_lanes,COUNT(delay_days) sla_eligible,AVG(freight_cent)/100 mean_freight_brl,100.0*SUM(freight_cent)/NULLIF(SUM(price_cent),0) freight_pct,100.0*AVG(delay_days<=0) on_time_pct FROM lanes GROUP BY 1;
-- q: 17_freight_by_weight
SELECT CASE WHEN product_weight_g IS NULL OR product_weight_g<=0 THEN 'Unknown' WHEN product_weight_g<=1000 THEN 'Up to 1 kg' WHEN product_weight_g<=5000 THEN '1–5 kg' ELSE 'Over 5 kg' END weight_band,COUNT(*) items,100.0*SUM(freight_cent)/NULLIF(SUM(price_cent),0) freight_pct FROM item_fact GROUP BY 1;
-- q: 18_seller_scorecard
SELECT seller_id,COUNT(*) fulfilled_orders,SUM(merchandise_cent)/100.0 revenue_brl,COUNT(review_score) reviewed_orders,AVG(review_score) mean_review,COUNT(delay_days) sla_eligible,100.0*AVG(delay_days<=0) on_time_pct FROM seller_order GROUP BY 1 ORDER BY 3 DESC,1;
-- q: 19_seller_concentration
WITH s AS (SELECT seller_id,SUM(merchandise_cent) cents FROM seller_order GROUP BY 1),
r AS (SELECT *,ROW_NUMBER() OVER(ORDER BY cents DESC,seller_id) rn,SUM(cents) OVER() total, SUM(cents) OVER(ORDER BY cents DESC,seller_id ROWS UNBOUNDED PRECEDING) running FROM s)
SELECT seller_id,rn,cents/100.0 revenue_brl,100.0*cents/total share_pct,100.0*running/total cumulative_pct FROM r ORDER BY rn;
-- q: 20_cancellations_marketplace
SELECT month,COUNT(*) orders,SUM(order_status='canceled') canceled,100.0*AVG(order_status='canceled') canceled_pct,SUM(order_status='canceled' AND item_count>0) canceled_with_items FROM order_fact GROUP BY 1 ORDER BY 1;
-- q: 21_payments_methods
SELECT payment_type,COUNT(*) payment_records,COUNT(DISTINCT order_id) orders,SUM(payment_cent)/100.0 paid_brl,100.0*SUM(payment_cent)/SUM(SUM(payment_cent)) OVER() pct_of_paid FROM payments GROUP BY 1 ORDER BY 4 DESC;
-- q: 22_installments
SELECT p.payment_type,p.payment_installments,COUNT(*) payment_records,AVG(p.payment_cent)/100 mean_payment_brl FROM payments p JOIN delivered d USING(order_id) GROUP BY 1,2 ORDER BY 1,2;
-- q: 23_aov_by_payment_method
WITH methods AS (SELECT DISTINCT order_id,payment_type FROM payments)
SELECT payment_type,COUNT(*) delivered_orders,AVG(merchandise_cent)/100 aov_brl FROM methods JOIN delivered USING(order_id) GROUP BY 1 ORDER BY 2 DESC;
-- q: 24_payment_reconciliation
SELECT order_status,COUNT(*) orders,COUNT(payment_cent) orders_with_payment,
SUM(CASE WHEN payment_cent=merchandise_cent+freight_cent THEN 1 ELSE 0 END) exact_match,
SUM(CASE WHEN payment_cent IS NOT NULL AND payment_cent<>merchandise_cent+freight_cent THEN 1 ELSE 0 END) mismatch,
SUM(CASE WHEN payment_cent IS NOT NULL THEN payment_cent-merchandise_cent-freight_cent END)/100.0 signed_gap_brl,
SUM(CASE WHEN payment_cent IS NOT NULL THEN ABS(payment_cent-merchandise_cent-freight_cent) END)/100.0 absolute_gap_brl
FROM order_fact GROUP BY 1 ORDER BY 1;
-- q: 25_category_growth
WITH m AS (SELECT category,month,SUM(price_cent)/100.0 revenue_brl FROM item_fact GROUP BY 1,2)
SELECT a.*,CASE WHEN a.month BETWEEN '2017-02' AND '2018-08' AND b.month BETWEEN '2017-01' AND '2018-08' THEN 100*(a.revenue_brl/NULLIF(b.revenue_brl,0)-1) END mom_pct FROM m a LEFT JOIN m b ON a.category=b.category AND b.month=strftime('%Y-%m',date(a.month||'-01','-1 month')) ORDER BY a.category,a.month;
-- q: 26_category_pareto
WITH c AS (SELECT category,SUM(price_cent) cents FROM item_fact GROUP BY 1)
SELECT category,cents/100.0 revenue_brl,100.0*SUM(cents) OVER(ORDER BY cents DESC,category ROWS UNBOUNDED PRECEDING)/SUM(cents) OVER() cumulative_pct FROM c ORDER BY cents DESC,category;
-- q: 27_high_value_categories
SELECT category,COUNT(*) items,AVG(price_cent)/100 mean_item_brl FROM item_fact GROUP BY 1 HAVING COUNT(*)>=100 ORDER BY 3 DESC,1;
-- q: 28_cohort_observations
WITH first AS (SELECT customer_unique_id,MIN(month) cohort_month FROM delivered WHERE month BETWEEN '2017-01' AND '2018-08' GROUP BY 1),
historical AS (SELECT customer_unique_id,MIN(month) first_month FROM delivered GROUP BY 1),
activity AS (SELECT DISTINCT customer_unique_id,month FROM delivered WHERE month BETWEEN '2017-01' AND '2018-08')
SELECT cohort_month,month,COUNT(*) active_customers FROM first JOIN historical USING(customer_unique_id) JOIN activity USING(customer_unique_id) WHERE cohort_month=first_month GROUP BY 1,2 ORDER BY 1,2;
-- q: 29_repeat_by_initial_state
WITH ranked AS (SELECT *,ROW_NUMBER() OVER(PARTITION BY customer_unique_id ORDER BY order_purchase_timestamp,order_id) seq,COUNT(*) OVER(PARTITION BY customer_unique_id) frequency FROM delivered)
SELECT customer_state first_order_state,COUNT(*) customers,100.0*AVG(frequency>1) repeat_pct FROM ranked WHERE seq=1 GROUP BY 1 ORDER BY 2 DESC,1;
-- q: 30_review_freight_bands
WITH bands AS (SELECT *,CASE WHEN merchandise_cent<=0 THEN 'Undefined' WHEN 1.0*freight_cent/merchandise_cent<=0.1 THEN '<=10%' WHEN 1.0*freight_cent/merchandise_cent<=0.3 THEN '>10–30%' ELSE '>30%' END band FROM delivered)
SELECT band,COUNT(*) reviewed_orders,AVG(review_score) mean_review FROM bands WHERE review_score IS NOT NULL GROUP BY 1 ORDER BY 2 DESC,1;
-- q: 31_above_average_sellers
SELECT seller_id,COUNT(*) eligible_orders,100.0*AVG(delay_days<=0) on_time_pct FROM seller_order WHERE delay_days IS NOT NULL GROUP BY 1 HAVING COUNT(*)>=100 AND AVG(delay_days<=0)>(SELECT AVG(delay_days<=0) FROM delivered WHERE delay_days IS NOT NULL) ORDER BY 3 DESC,2 DESC,1;
-- q: 32_peak_category_month
WITH monthly AS (SELECT category,month,SUM(price_cent)/100.0 revenue_brl FROM item_fact GROUP BY 1,2),
ranked AS (SELECT *,ROW_NUMBER() OVER(PARTITION BY category ORDER BY revenue_brl DESC,month) rank FROM monthly)
SELECT category,month,revenue_brl FROM ranked WHERE rank=1 ORDER BY 3 DESC,1;
-- q: 33_seasonality
SELECT substr(month,6,2) month_of_year,COUNT(DISTINCT month) observed_months,COUNT(*) orders,1.0*SUM(merchandise_cent)/COUNT(DISTINCT month)/100 mean_month_revenue_brl FROM delivered WHERE month BETWEEN '2017-01' AND '2018-08' GROUP BY 1 ORDER BY 1;
