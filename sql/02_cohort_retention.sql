02_cohort_retention.sql
Purpose: Calculate monthly customer cohort retention percentages over the first 6 months

WITH clean_orders AS (
  SELECT DISTINCT
    user_id,
    order_id,
    DATE_TRUNC(DATE(created_at), MONTH) AS order_month
  FROM `bigquery-public-data.thelook_ecommerce.orders`
  WHERE status NOT IN ('Cancelled', 'Returned')
    AND user_id IS NOT NULL
),
first_purchase AS (
  SELECT
    user_id,
    MIN(order_month) AS cohort_month
  FROM clean_orders
  GROUP BY user_id
),
cohort_activity AS (
  SELECT
    fp.cohort_month,
    DATE_DIFF(co.order_month, fp.cohort_month, MONTH) AS month_number,
    COUNT(DISTINCT co.user_id) AS active_users
  FROM first_purchase AS fp
  INNER JOIN clean_orders AS co
    ON fp.user_id = co.user_id
  WHERE fp.cohort_month >= '2024-01-01'
    AND DATE_DIFF(co.order_month, fp.cohort_month, MONTH) BETWEEN 0 AND 6
  GROUP BY fp.cohort_month, month_number
),
cohort_sizes AS (
  SELECT
    cohort_month,
    active_users AS initial_customers
  FROM cohort_activity
  WHERE month_number = 0
)
SELECT
  ca.cohort_month,
  cs.initial_customers,
  ca.month_number,
  ca.active_users,
  ROUND(100.0 * ca.active_users / cs.initial_customers, 2) AS retention_rate_pct
FROM cohort_activity AS ca
INNER JOIN cohort_sizes AS cs
  ON ca.cohort_month = cs.cohort_month
ORDER BY ca.cohort_month, ca.month_number;
