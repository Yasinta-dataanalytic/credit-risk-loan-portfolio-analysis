-- =====================================================================
-- 04_vintage_analysis.sql
-- Purpose: Cumulative default rate by origination quarter at MOB 6/12/18/24
-- Vintage = quarter of Loan_Origination_Date
-- Default = Default_Date not null (90+ days past due)
-- MOB bucket = months between origination and Default_Date
-- Censoring: a vintage is shown at MOB n only if its LAST origination day
-- is at least n months before the reporting date (2025-12-31); otherwise NULL.
-- =====================================================================
WITH loans AS (
  SELECT
    DATE_TRUNC(Loan_Origination_Date, QUARTER) AS vintage_quarter,
    LAST_DAY(Loan_Origination_Date, QUARTER) AS vintage_end,
    DATE_DIFF(Default_Date, Loan_Origination_Date, MONTH) AS months_to_default,
    Default_Date
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts`
)
SELECT
  vintage_quarter,
  COUNT(*) AS loans_originated,
  ROUND(IF(DATE_ADD(MIN(vintage_end), INTERVAL 6 MONTH) <= DATE '2025-12-31',
       100 * SAFE_DIVIDE(COUNTIF(months_to_default <= 6), COUNT(*)), NULL), 2) AS default_mob6_pct,
  ROUND(IF(DATE_ADD(MIN(vintage_end), INTERVAL 12 MONTH) <= DATE '2025-12-31',
       100 * SAFE_DIVIDE(COUNTIF(months_to_default <= 12), COUNT(*)), NULL), 2) AS default_mob12_pct,
  ROUND(IF(DATE_ADD(MIN(vintage_end), INTERVAL 18 MONTH) <= DATE '2025-12-31',
       100 * SAFE_DIVIDE(COUNTIF(months_to_default <= 18), COUNT(*)), NULL), 2) AS default_mob18_pct,
  ROUND(IF(DATE_ADD(MIN(vintage_end), INTERVAL 24 MONTH) <= DATE '2025-12-31',
       100 * SAFE_DIVIDE(COUNTIF(months_to_default <= 24), COUNT(*)), NULL), 2) AS default_mob24_pct,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(Default_Date IS NOT NULL), COUNT(*)), 2) AS ever_default_pct
FROM loans
GROUP BY vintage_quarter
ORDER BY vintage_quarter;
