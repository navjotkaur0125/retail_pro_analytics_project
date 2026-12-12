01_data_cleaning.sql
Purpose: Clean e-commerce order records, exclude returns/cancellations, and classify Pro/Bulk buyers

WITH valid_orders AS (
  SELECT
    o.order_id,
    o.user_id,
    DATE(o.created_at) AS order_date,
    DATE_TRUNC(DATE(o.created_at), MONTH) AS order_month,
    oi.product_id,
    oi.sale_price
  FROM `bigquery-public-data.thelook_ecommerce.orders` AS o
  INNER JOIN `bigquery-public-data.thelook_ecommerce.order_items` AS oi
    ON o.order_id = oi.order_id
  WHERE o.status NOT IN ('Cancelled', 'Returned')
    AND o.user_id IS NOT NULL
    AND oi.sale_price > 0
),
customer_summary AS (
  SELECT
    user_id,
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(product_id) AS total_units,
    ROUND(SUM(sale_price), 2) AS total_spend,
    ROUND(SUM(sale_price) / COUNT(DISTINCT order_id), 2) AS avg_order_value
  FROM valid_orders
  GROUP BY user_id
)
SELECT
  CASE
    WHEN total_orders >= 3 AND total_spend >= 250 THEN 'Pro / Bulk Account'
    WHEN total_orders = 2 THEN 'Repeat Buyer'
    ELSE 'Single-Order DIY'
  END AS customer_segment,
  COUNT(user_id) AS customer_count,
  ROUND(AVG(total_orders), 2) AS avg_orders_per_customer,
  ROUND(AVG(avg_order_value), 2) AS avg_basket_size,
  ROUND(SUM(total_spend), 2) AS segment_revenue
FROM customer_summary
GROUP BY customer_segment
ORDER BY segment_revenue DESC;
