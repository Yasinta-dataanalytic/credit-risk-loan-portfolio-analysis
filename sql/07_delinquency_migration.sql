-- 07_delinquency_migration.sql
-- Roll rates between DPD buckets, month to month, from loan_monthly_snapshot.

-- Query 1: portfolio roll-rate matrix
WITH s AS (
  SELECT
    Loan_ID,
    DPD_Bucket AS bucket_from,
    Loan_Status_At_Snapshot AS status_from,
    LEAD(DPD_Bucket) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS bucket_to,
    LEAD(Loan_Status_At_Snapshot) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS status_to
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
)
SELECT
  bucket_from,
  COUNT(*) AS loan_months,
  ROUND(100 * COUNTIF(bucket_to = 'Current') / COUNT(*), 1) AS to_current_pct,
  ROUND(100 * COUNTIF(bucket_to = '1-29')    / COUNT(*), 1) AS to_1_29_pct,
  ROUND(100 * COUNTIF(bucket_to = '30-59')   / COUNT(*), 1) AS to_30_59_pct,
  ROUND(100 * COUNTIF(bucket_to = '60-89')   / COUNT(*), 1) AS to_60_89_pct,
  ROUND(100 * COUNTIF(bucket_to = '90+')     / COUNT(*), 1) AS to_90_plus_pct
FROM s
WHERE bucket_to IS NOT NULL
  AND status_from NOT IN ('Closed', 'Written Off')
  AND status_to   NOT IN ('Closed', 'Written Off')
GROUP BY bucket_from
ORDER BY CASE bucket_from
  WHEN 'Current' THEN 1 WHEN '1-29' THEN 2 WHEN '30-59' THEN 3
  WHEN '60-89' THEN 4 ELSE 5 END;

-- Query 2: key roll rates, weak vs other vintages
WITH s AS (
  SELECT
    Loan_ID,
    DPD_Bucket AS bucket_from,
    Loan_Status_At_Snapshot AS status_from,
    LEAD(DPD_Bucket) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS bucket_to,
    LEAD(Loan_Status_At_Snapshot) OVER (PARTITION BY Loan_ID ORDER BY Snapshot_Date) AS status_to
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
),
g AS (
  SELECT s.*,
    IF(l.Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30',
       'Weak vintages', 'Other vintages') AS vintage_group
  FROM s
  JOIN `credit-risk-loan-portfolio.credit_risk.loan_accounts` l USING (Loan_ID)
  WHERE bucket_to IS NOT NULL
    AND status_from NOT IN ('Closed', 'Written Off')
    AND status_to   NOT IN ('Closed', 'Written Off')
)
SELECT
  vintage_group,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = 'Current' AND bucket_to = '1-29'),
                          COUNTIF(bucket_from = 'Current')), 2) AS current_to_1_29_pct,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = '1-29' AND bucket_to = '30-59'),
                          COUNTIF(bucket_from = '1-29')), 1) AS b1_29_to_30_59_pct,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = '30-59' AND bucket_to = '60-89'),
                          COUNTIF(bucket_from = '30-59')), 1) AS b30_59_to_60_89_pct,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(bucket_from = '60-89' AND bucket_to = '90+'),
                          COUNTIF(bucket_from = '60-89')), 1) AS b60_89_to_90_plus_pct
FROM g
GROUP BY vintage_group
ORDER BY vintage_group DESC;
