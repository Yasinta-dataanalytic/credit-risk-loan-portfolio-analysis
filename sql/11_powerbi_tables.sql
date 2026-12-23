
--dim_branch
SELECT Branch_ID, Branch_Name, Region, Branch_Type, Opening_Date
FROM `credit-risk-loan-portfolio.credit_risk.branches`
--dim_customer
SELECT
  *,
  CASE
    WHEN Credit_Score < 500 THEN 'a. under 500'
    WHEN Credit_Score < 600 THEN 'b. 500-599'
    WHEN Credit_Score < 700 THEN 'c. 600-699'
    ELSE 'd. 700+'
  END AS score_band
FROM `credit-risk-loan-portfolio.credit_risk.customers_clean`
--dim-date
SELECT
  LAST_DAY(m)                     AS date_key,
  EXTRACT(YEAR FROM m)            AS year,
  EXTRACT(QUARTER FROM m)         AS quarter,
  EXTRACT(MONTH FROM m)           AS month_no,
  FORMAT_DATE('%b', m)            AS month_name,
  FORMAT_DATE('%Y-%m', m)         AS year_month
FROM UNNEST(GENERATE_DATE_ARRAY('2022-01-01', '2025-12-01', INTERVAL 1 MONTH)) AS m
--dim_dpd_bucket
SELECT * FROM UNNEST([
  STRUCT('Current' AS dpd_bucket, 1 AS bucket_order, 0 AS min_dpd, 0 AS max_dpd, 'Stage 1' AS stage_indicative, FALSE AS is_par30, FALSE AS is_npl),
  ('1-29',   2,  1,   29, 'Stage 1', FALSE, FALSE),
  ('30-59',  3, 30,   59, 'Stage 2', TRUE,  FALSE),
  ('60-89',  4, 60,   89, 'Stage 2', TRUE,  FALSE),
  ('90+',    5, 90, 9999, 'Stage 3', TRUE,  TRUE)
])
--dim_loan
WITH first_default AS (
  SELECT
    Loan_ID,
    ARRAY_AGG(Total_Outstanding_Balance ORDER BY Snapshot_Date LIMIT 1)[OFFSET(0)] AS ead_at_default
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
  WHERE Default_Flag = 1
  GROUP BY Loan_ID
)
SELECT
  a.* EXCEPT (Principal_Outstanding, Interest_Outstanding,
              Total_Outstanding_Balance, Days_Past_Due),
  DATE_TRUNC(CAST(a.Loan_Origination_Date AS DATE), MONTH) AS vintage_month,
  EXTRACT(YEAR FROM CAST(a.Loan_Origination_Date AS DATE)) AS vintage_year,
  CASE
    WHEN a.Loan_Tenure_Months <= 6  THEN '1. up to 6'
    WHEN a.Loan_Tenure_Months <= 12 THEN '2. 7-12'
    WHEN a.Loan_Tenure_Months <= 24 THEN '3. 13-24'
    WHEN a.Loan_Tenure_Months <= 36 THEN '4. 25-36'
    WHEN a.Loan_Tenure_Months <= 60 THEN '5. 37-60'
    ELSE '6. over 60'
  END AS tenure_band,
  COALESCE(d.ead_at_default, 0) AS ead_at_default
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` a
LEFT JOIN first_default d
  ON a.Loan_ID = d.Loan_ID
--fact_recovery
SELECT
  Recovery_ID,
  Loan_ID,
  CAST(Recovery_Date AS DATE) AS Recovery_Date,
  Recovery_Method,
  Recovery_Amount,
  Recovery_Cost,
  Net_Recovery_Amount
FROM `credit-risk-loan-portfolio.credit_risk.loan_recovery`
--fact_snapshot
SELECT
  Loan_ID,
  CAST(Snapshot_Date AS DATE) AS Snapshot_Date,
  Months_On_Book,
  Days_Past_Due,
  DPD_Bucket,
  Principal_Outstanding,
  Total_Outstanding_Balance,
  Loan_Status_At_Snapshot,
  Default_Flag,
  Ever_Default_Flag,
  Write_Off_Flag
FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`