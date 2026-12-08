# 03. PAR and NPL Trend

**Goal:** Measure how asset quality has moved month by month, and when the loan book's problem loans built up.

**Script:** [`sql/03_par_npl_trend.sql`](../sql/03_par_npl_trend.sql) | **Source:** `loan_monthly_snapshot` | **Period:** Jan 2022 - Dec 2025 | **Data:** synthetic, TZS

**Definitions:** PAR30 and PAR90 are the share of on-book principal that is 30+ and 90+ days past due. NPL ratio is the total outstanding balance of defaulted loans (90+ days past due) divided by the total outstanding balance on book. Closed and written-off loans carry no balance and are excluded. See [`docs/BUSINESS_GLOSSARY.md`](../docs/BUSINESS_GLOSSARY.md).

---

## Q1. How have PAR30, PAR90 and NPL ratio moved month by month?

```sql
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
```

**Result** (green line: PAR30; the two lower, overlapping lines: PAR90 and NPL ratio)

<img width="1280" height="716" alt="03_par_npl_trend_chart" src="https://github.com/user-attachments/assets/379e2130-0428-49a3-aa86-976bb94d67ef" />


**Insight:**
- **The book was clean at first because it was young.** NPL stayed at 0% until May 2022 and below 1% for all of 2022. A loan cannot reach 90 days past due until months after disbursement, so early figures understate risk.
- **NPL climbed steadily for about two years.** It crossed 2% in July 2023 and 4% in September 2024, then peaked at **4.55% in April 2025**.
- **Since 2025 it has plateaued and eased slightly**, from 4.55% in April to 4.21% in December 2025 (about 0.3 points lower).
- **PAR30 is higher and more volatile than PAR90.** It first passed 5% in June 2024, peaked at **5.90% in June 2025**, and has moved between 5.0% and 5.9% since June 2024. The month-to-month swings show early-stage delinquency moving in and out of the 30-89 day bucket.
- **PAR90 and NPL move almost together** (4.12% and 4.21% in December 2025). NPL is slightly higher because it includes overdue interest, while PAR90 counts principal only.

**Recommendation:** Treat 2025 as a plateau, not a recovery: NPL has stayed between 4.2% and 4.6% since November 2024 (14 months), close to the 5% level often used as a benchmark. The volatile PAR30 line says early-arrears collections are the lever to watch, because those loans are the feeder for next quarter's NPL.

---

## Q2. Where did the book stand at each year-end?

```sql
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
```

**Result**
<img width="1540" height="715" alt="03_year_end_table" src="https://github.com/user-attachments/assets/3c2cfd66-5a37-4e5e-909a-61806c968333" />

**Insight:**
- The book grew from **TZS 20.2bn to 72.4bn** (3.6 times) between December 2022 and December 2025, and from 2,743 to 10,282 loans.
- Growth is slowing: +125% in 2023, +43% in 2024 and **+12% in 2025** (TZS 64.9bn to 72.4bn).
- NPL rose from 0.85% to 2.41% to 4.32% and then **edged down to 4.21%**; PAR90 followed the same path (0.83%, 2.33%, 4.21%, 4.12%).
- The gap between PAR30 and PAR90 is **1.13 points at December 2025**, about TZS 0.8bn of principal that is 30-89 days past due and has not yet defaulted.

**Recommendation:** The NPL ratio stopped rising at about the same time as lending growth slowed, but this trend alone does not say why. The next step is to find which products, segments and origination vintages hold the defaults. That is the vintage and segment analysis (steps 04 and 05).

---

## Caveat
The data is synthetic and the book starts from zero in January 2022, so the low early NPL reflects an unseasoned portfolio rather than good underwriting.

## Conclusion
Asset quality deteriorated for about two and a half years, from 0% to a peak NPL of 4.55% (April 2025), and has plateaued around 4.2-4.5% since. Early arrears (PAR30) remain the main warning signal.
