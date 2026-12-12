# retail_pro_analytics_project
# Retail Pro Customer RFM Segmentation & Cohort Retention Analytics (BigQuery)

## Project Overview
An end-to-end **Google BigQuery Standard SQL** analytics pipeline designed to mirror B2B/Pro contractor retention workflows in retail. Using Google's public `thelook_ecommerce` multi-table transactional dataset (`orders` and `order_items`), this project segments high-value repeat/bulk buyers from single-order shoppers, measures 6-month cohort retention curves, and automates overdue restock alerts using SQL window functions.

---

## Business Problem & Objectives
In retail environments serving both professional contractors ("Pro" accounts) and DIY consumers, a small tier of repeat bulk buyers drives a disproportionate share of total revenue. Waiting until quarterly reporting to detect churn risks losing high-LTV accounts. This pipeline solves three core analytical questions:
1. **Customer Tiering:** What share of total revenue and basket size is driven by high-frequency bulk buyers compared to one-time shoppers?
2. **Retention Dynamics:** At what month post-acquisition do newly acquired cohorts experience the steepest drop-off?
3. **Proactive Churn Prevention:** Which repeat customers have exceeded their personal historical reorder interval and require immediate retention outreach?

---

Key SQL Techniques & Methodology
1. Data Cleaning & Customer Segmentation (sql/01_data_cleaning.sql)
Data Hygiene: Joined orders and order_items while filtering out Cancelled and Returned statuses, null user IDs, and zero-dollar records to ensure accurate net revenue calculation.

Tier Classification: Used modular Common Table Expressions (WITH) and CASE WHEN logic to classify customers into Pro / Bulk Accounts (>= 3 orders and >= $250 spend), Repeat Buyers (2 orders), and Single-Order DIY (1 order).

2. Monthly Cohort Retention Matrix (sql/02_cohort_retention.sql)
Cohort Anchoring: Normalized order timestamps to acquisition months via DATE_TRUNC(..., MONTH) and computed elapsed tenure via DATE_DIFF(..., MONTH) across a 0-to-6-month window.

Retention Rates: Calculated normalized retention percentages (active_users / initial_customers) to compare retention stability across acquisition cohorts.

3. RFM Scoring & Overdue Reorder Alerts (sql/03_rfm_segmentation.sql)
Quartile Scoring: Applied NTILE(4) OVER (...) window functions across Recency (days since last order), Frequency (distinct order count), and Monetary value (total net spend) to assign granular 3-digit RFM cells (444 = Champion Pro).

Dynamic Restock Thresholds: Used LAG(order_date) OVER (PARTITION BY user_id ORDER BY order_date) to compute each buyer's personal average inter-order interval, triggering an Overdue for Restock flag whenever current recency exceeds 1.5x their historical restock cadence.

Key Findings (Summary Metrics)
Pro / Bulk Account Concentration: Pro/Bulk buyers ([2774] customers) generated $[1154588.88] in net revenue ([14.1%] of total revenue) with an average basket size of $[125.09].

Retention Drop-Off Window: Cohort retention saw its sharpest decline between Month 0 and Month 1, stabilizing across Months 2–6 among multi-order accounts.

Actionable Churn Flags: RFM + LAG() interval scoring isolated [XXX] repeat accounts currently overdue for restock, providing a prioritized target list for automated retention campaigns.

Tech Stack
Cloud Data Warehouse: Google BigQuery (Standard SQL)



Dataset: bigquery-public-data.thelook_ecommerce (orders, order_items)

Core SQL Concepts: Multi-stage CTEs, NTILE(), LAG() Partitioned Window Functions, DATE_TRUNC / DATE_DIFF Cohort Modeling
