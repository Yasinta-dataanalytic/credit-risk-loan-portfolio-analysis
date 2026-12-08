# 04. Vintage Analysis

**Goal:** Find which origination cohorts (vintages) perform worst, and how quickly loans deteriorate after disbursement.

**Script:** [`sql/04_vintage_analysis.sql`](../sql/04_vintage_analysis.sql) | **Source:** `loan_accounts` | **Data:** synthetic, TZS

**Definitions:** A *vintage* is the group of loans originated in the same quarter. *MOB* (months on book) is the loan's age in months. The cumulative default rate at MOB *n* is the share of the vintage's loans that reached default (90+ days past due) within *n* months of origination. A vintage is only shown at MOB *n* once all its loans are at least *n* months old, so young vintages are not compared unfairly (those cells are `null`).

---

## Q1. Which vintages default most, and how fast do loans deteriorate?

```sql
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
```

**Result** (16 vintages; the second screenshot is scrolled to show the last rows)
<img width="1264" height="721" alt="04_vintage_default_table_1" src="https://github.com/user-attachments/assets/fee062e5-06b7-40e2-aee0-bb82dfd6677c" />

)<img width="1255" height="718" alt="04_vintage_default_table_2" src="https://github.com/user-attachments/assets/ab9ef80d-18f1-4002-9bcf-2e56da954fe9" />


**Chart: default rate at MOB 12 by origination quarter**
)<img width="1278" height="773" alt="Screenshot 2026-12-08 212218" src="https://github.com/user-attachments/assets/1ea1a3e4-efe1-42fb-9b99-c2c5a07053b2" />


**Insight:**
- **Four consecutive vintages are clearly weaker.** At MOB 12, loans originated in 2023-Q3 (8.71%) and 2023-Q4 (8.54%) default far more than the 2022 to mid-2023 vintages (4.38% to 6.71%), and 2024-Q1 (7.23%) and 2024-Q2 (7.21%) are still elevated.
- **The gap is large at maturity.** At MOB 24 the 2023-Q3 and 2023-Q4 vintages reach **12.30%** and **11.61%**, against 6.92% to 8.33% for the six earlier vintages (average 7.3%), roughly 1.6 to 1.7 times the average.
- **The warning appears early.** At MOB 6, the weak vintages are already at 3.26% (2023-Q3), 3.30% (2023-Q4) and 3.19% (2024-Q1), versus 1.31% to 2.54% for earlier cohorts.
- **Most defaults happen in the first year.** In a normal vintage such as 2022-Q1, the rate rises from 2.52% at MOB 6 to 6.71% at MOB 12 and then almost flattens (7.05% at MOB 18, 7.21% at MOB 24). The weak vintages keep deteriorating after MOB 12 (2023-Q3: 8.71%, 11.07%, 12.30%).
- **Performance appears to have recovered.** From 2024-Q3 the MOB 12 default rate returns to 4.33% (2024-Q3) and 4.79% (2024-Q4), back within the range of the 2022 to mid-2023 vintages (4.4% to 6.7%).
- **Do not compare 2025 vintages yet.** Their ever-default rates (4.61%, 1.98%, 0.66%, 0.00%) fall only because those loans are too young to have defaulted.

**Recommendation:**
1. Use the **MOB 6 default rate as an early-warning indicator**: it already separated the weak cohorts six months after disbursement, long before they showed up in the NPL ratio.
2. Investigate what changed in credit policy for loans approved between July 2023 and June 2024 (product mix, risk categories, debt-to-income limits). That is the segment analysis in the next step.
3. Keep monitoring 2024-Q3 onward at MOB 18 and 24 before concluding that credit quality has fully recovered, since only 12 to 18 months of history exist for them.

---

## Caveat
The data is synthetic, and the weaker 2023-H2 to 2024-H1 pattern was built into the data generator on purpose to create a realistic vintage effect (disclosed in the project README). The method, however, is the standard one used for vintage analysis in credit risk.

## Conclusion
Credit quality depends strongly on when loans were originated. Four vintages (2023-Q3 to 2024-Q2) default noticeably more than the others (at MOB 12 they average 7.9% against 5.5% for the six earlier vintages), they signal this at MOB 6, and most of the damage occurs within the first 12 months.
