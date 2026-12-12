03_rfm_segmentation.sql
Purpose: Score customers using NTILE RFM window functions and detect overdue restocks via LAG()

WITH order_level AS (
  SELECT
    o.user_id,
    o.order_id,
    DATE(o.created_at) AS order_date,
    SUM(oi.sale_price) AS order_revenue
  FROM `bigquery-public-data.thelook_ecommerce.orders` AS o
  INNER JOIN `bigquery-public-data.thelook_ecommerce.order_items` AS oi
    ON o.order_id = oi.order_id
  WHERE o.status NOT IN ('Cancelled', 'Returned')
  GROUP BY o.user_id, o.order_id, order_date
),
order_intervals AS (
  SELECT
    user_id,
    order_id,
    order_date,
    order_revenue,
    DATE_DIFF(
      order_date,
      LAG(order_date) OVER (PARTITION BY user_id ORDER BY order_date),
      DAY
    ) AS days_since_prev_order
  FROM order_level
),
dataset_anchor AS (
  SELECT MAX(order_date) AS max_date FROM order_level
),
rfm_base AS (
  SELECT
    oi.user_id,
    DATE_DIFF(da.max_date, MAX(oi.order_date), DAY) AS recency_days,
    COUNT(DISTINCT oi.order_id) AS frequency_orders,
    ROUND(SUM(oi.order_revenue), 2) AS monetary_total,
    ROUND(AVG(oi.days_since_prev_order), 1) AS avg_restock_days
  FROM order_intervals AS oi
  CROSS JOIN dataset_anchor AS da
  GROUP BY oi.user_id, da.max_date
),
rfm_scores AS (
  SELECT
    *,
    NTILE(4) OVER (ORDER BY recency_days DESC) AS r_score,
    NTILE(4) OVER (ORDER BY frequency_orders ASC) AS f_score,
    NTILE(4) OVER (ORDER BY monetary_total ASC) AS m_score
  FROM rfm_base
)
SELECT
  user_id,
  recency_days,
  frequency_orders,
  monetary_total,
  avg_restock_days,
  CONCAT(CAST(r_score AS STRING), CAST(f_score AS STRING), CAST(m_score AS STRING)) AS rfm_cell,
  CASE
    WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Champion Pro'
    WHEN f_score >= 3 AND r_score <= 2 THEN 'At-Risk Repeat Buyer'
    WHEN r_score >= 3 AND f_score <= 2 THEN 'Recent / Growing Buyer'
    ELSE 'Churned / Low Activity'
  END AS rfm_segment,
  CASE
    WHEN frequency_orders >= 2 AND recency_days > (avg_restock_days * 1.5) THEN 'Overdue for Restock'
    ELSE 'On Track'
  END AS reorder_alert
FROM rfm_scores
ORDER BY monetary_total DESC
LIMIT 100;
