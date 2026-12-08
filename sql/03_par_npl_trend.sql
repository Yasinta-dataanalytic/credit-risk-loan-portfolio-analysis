-- =====================================================================
-- 03_par_npl_trend.sql
-- Purpose: PAR30, PAR90 and NPL ratio trend (monthly and year-end)
-- Source: loan_monthly_snapshot (month-end history per loan)
-- On-book = Closed and Written Off loans excluded (they carry no balance)
-- PAR30/PAR90: principal basis, Days_Past_Due >= 30 / >= 90
-- NPL ratio: total outstanding of Defaulted loans / total outstanding on book
-- =====================================================================

-- A) Monthly trend (48 months)
SELECT
  Snapshot_Date,
  COUNT(*) AS on_book_loans,
  ROUND(SUM(Principal_Outstanding) / 1e9, 2) AS principal_tzs_bn,
  ROUND(SAFE_DIVIDE(SUM(IF(Days_Past_Due >= 30, Principal_Outstanding, 0)),
                    SUM(Principal_Outstanding)) * 100, 2) AS par30_pct,
  ROUND(SAFE_DIVIDE(SUM(IF(Days_Past_Due >= 90, Principal_Outstanding, 0)),
                    SUM(Principal_Outstanding)) * 100, 2) AS par90_pct,
  ROUND(SAFE_DIVIDE(SUM(IF(Loan_Status_At_Snapshot = 'Defaulted', Total_Outstanding_Balance, 0)),
                    SUM(Total_Outstanding_Balance)) * 100, 2) AS npl_ratio_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
WHERE Loan_Status_At_Snapshot NOT IN ('Closed', 'Written Off')
GROUP BY Snapshot_Date
ORDER BY Snapshot_Date;

-- B) Year-end view
SELECT * FROM (
  SELECT
    Snapshot_Date,
    COUNT(*) AS on_book_loans,
    ROUND(SUM(Principal_Outstanding) / 1e9, 2) AS principal_tzs_bn,
    ROUND(SAFE_DIVIDE(SUM(IF(Days_Past_Due >= 30, Principal_Outstanding, 0)),
                      SUM(Principal_Outstanding)) * 100, 2) AS par30_pct,
    ROUND(SAFE_DIVIDE(SUM(IF(Days_Past_Due >= 90, Principal_Outstanding, 0)),
                      SUM(Principal_Outstanding)) * 100, 2) AS par90_pct,
    ROUND(SAFE_DIVIDE(SUM(IF(Loan_Status_At_Snapshot = 'Defaulted', Total_Outstanding_Balance, 0)),
                      SUM(Total_Outstanding_Balance)) * 100, 2) AS npl_ratio_pct
  FROM `credit-risk-loan-portfolio.credit_risk.loan_monthly_snapshot`
  WHERE Loan_Status_At_Snapshot NOT IN ('Closed', 'Written Off')
  GROUP BY Snapshot_Date)
WHERE Snapshot_Date IN ('2022-12-31', '2023-12-31', '2024-12-31', '2025-12-31')
ORDER BY Snapshot_Date;
