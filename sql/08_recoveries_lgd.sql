-- 08_recoveries_lgd.sql
-- Observed recovery rate and LGD. EAD = balance at first snapshot with Default_Flag = 1.
-- Only loans defaulted up to 2024-06-30 (workout mostly complete).

-- Query 1: recovery rate and LGD by collateral type
WITH d AS (
  SELECT
    Loan_ID,
    ARRAY_AGG(Total_Outstanding_Balance ORDER BY Snapshot_Date LIMIT 1)[OFFSET(0)] AS ead
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
  WHERE Default_Flag = 1
  GROUP BY Loan_ID
),
r AS (
  SELECT Loan_ID, SUM(Net_Recovery_Amount) AS net_recovered
  FROM `credit-risk-loan-portfolio.credit_risk.loan_recovery`
  GROUP BY Loan_ID
)
SELECT
  l.Collateral_Type,
  COUNT(*) AS defaulted_loans,
  ROUND(SUM(d.ead) / 1e6, 1) AS ead_tzs_m,
  ROUND(SUM(IFNULL(r.net_recovered, 0)) / 1e6, 1) AS net_recovered_tzs_m,
  ROUND(100 * SAFE_DIVIDE(SUM(IFNULL(r.net_recovered, 0)), SUM(d.ead)), 1) AS recovery_rate_pct,
  ROUND(100 - 100 * SAFE_DIVIDE(SUM(IFNULL(r.net_recovered, 0)), SUM(d.ead)), 1) AS lgd_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
JOIN d ON l.Loan_ID = d.Loan_ID
LEFT JOIN r ON l.Loan_ID = r.Loan_ID
WHERE l.Default_Date <= DATE '2024-06-30'
GROUP BY l.Collateral_Type
ORDER BY lgd_pct DESC;

-- Query 2: recoveries by method
SELECT
  r.Recovery_Method,
  COUNT(*) AS recovery_payments,
  COUNT(DISTINCT r.Loan_ID) AS loans,
  ROUND(SUM(r.Recovery_Amount) / 1e6, 1) AS gross_tzs_m,
  ROUND(SUM(r.Recovery_Cost) / 1e6, 1) AS cost_tzs_m,
  ROUND(100 * SAFE_DIVIDE(SUM(r.Recovery_Cost), SUM(r.Recovery_Amount)), 1) AS cost_pct_of_gross,
  ROUND(SUM(r.Net_Recovery_Amount) / 1e6, 1) AS net_tzs_m,
  ROUND(100 * SUM(r.Net_Recovery_Amount) / SUM(SUM(r.Net_Recovery_Amount)) OVER (), 1) AS share_of_net_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_recovery` r
JOIN `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
  ON r.Loan_ID = l.Loan_ID
WHERE l.Default_Date <= DATE '2024-06-30'
GROUP BY r.Recovery_Method
ORDER BY net_tzs_m DESC;
