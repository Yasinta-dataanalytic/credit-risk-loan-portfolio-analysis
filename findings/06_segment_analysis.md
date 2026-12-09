# 06. Segment Analysis: Where Is the Risk?

**Business question:** Step 04 showed *when* loans went bad (2023-Q3 to 2024-Q2 vintages) and Step 05 showed that credit policy did not visibly change. Now: **which segments carry the risk, and where did the weak vintages deteriorate most?**

**Method:** For every segment I compare the **MOB 12 default rate** (default within 12 months of origination) of the *weak vintages* (originated Jul 2023 to Jun 2024) against *other vintages*. Only loans originated up to 31 Dec 2024 are included so that every loan has 12 months of history (13,038 loans). The change is read in **percentage points (pp)**, not as a multiple, because small segments give misleading multiples.

---

## Query 1: Default rate by product

```sql
SELECT
  Loan_Product,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(Default_Date, Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(Default_Date, Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(Default_Date, Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct,
  ROUND(100 * COUNTIF(is_weak) / SUM(COUNTIF(is_weak)) OVER (), 1) AS share_of_weak_loans_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
)
GROUP BY Loan_Product
ORDER BY default_mob12_pct DESC;
```
<img width="473" height="154" alt="06_default_by_product" src="https://github.com/user-attachments/assets/1ffbf9e4-2047-4128-b0e7-6504d7a7e00c" />


**Insight:**
- **Agriculture Loan is the riskiest product:** 12.34% overall, and 17.07% in the weak vintages against 9.43% in the others (**+7.6 pp**).
- **SME, Education and Personal Loan** rose by +3.1 pp (9.73% vs 6.59%), +2.9 pp (7.23% vs 4.27%) and +2.6 pp (9.31% vs 6.71%).
- **Salary-Backed Loan barely moved** (1.48% vs 1.28%, +0.2 pp), and Home Loan stayed below 1% (0.85% vs 0.51%).
- **Personal Loan holds 36.6% of the weak-vintage loans**, so even a moderate increase there matters most for the whole portfolio.
- Asset Finance (3.74% vs 1.28%) and Home Loan (314 loans) are small groups, so read them with care.

**Recommendation:** Limit exposure to Agriculture Loan or align repayments with harvest cycles. Treat Salary-Backed Loan (payroll deduction) as the safer base for growth.

---

## Query 2: Default rate by region

```sql
SELECT
  c.Residential_Region,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct,
  ROUND(100 * COUNTIF(is_weak) / SUM(COUNTIF(is_weak)) OVER (), 1) AS share_of_weak_loans_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
) l
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY c.Residential_Region
ORDER BY default_mob12_pct DESC;
```
<img width="589" height="223" alt="06_default_by_region" src="https://github.com/user-attachments/assets/8a9c5d36-e465-48b6-a7ef-a7551f4e7e61" />



**Insight:**
- **Regional spread is wide:** from 5.16% (Dodoma) to 9.40% (Tanga).
- **Tanga is structurally risky, not vintage-driven:** highest overall rate, but no deterioration in the weak vintages (9.09% vs 9.61%).
- **Largest deterioration in the weak vintages:** Zanzibar (8.80% vs 3.33%, **+5.5 pp**), Iringa (10.45% vs 5.52%, +4.9 pp), Mwanza (9.85% vs 4.91%, +4.9 pp), then Mbeya and Kilimanjaro (about +3.4 pp).
- **Smallest changes:** Kagera (+1.0 pp), Mtwara (+1.1 pp), Dodoma (+2.0 pp).
- **Dar es Salaam** has 30.2% of the weak-vintage loans, with a moderate rise (6.76% vs 4.67%, +2.1 pp), so it has the biggest effect on the portfolio total.
- Almost every region rose, so this is not a one-region problem. Smaller regions (for example Iringa, about 200 weak-vintage loans) are noisy.

**Recommendation:** Put Tanga on permanent watch, and Zanzibar, Iringa and Mwanza on early-warning monitoring. Base decisions on large regions (Dar es Salaam, Mwanza, Arusha), where the numbers are more stable.

---

## Query 3: Default rate by credit score band

```sql
SELECT
  CASE
    WHEN c.Credit_Score < 550 THEN '1. Below 550'
    WHEN c.Credit_Score < 600 THEN '2. 550-599'
    WHEN c.Credit_Score < 650 THEN '3. 600-649'
    WHEN c.Credit_Score < 700 THEN '4. 650-699'
    ELSE '5. 700+'
  END AS credit_score_band,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
) l
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY credit_score_band
ORDER BY credit_score_band;
```

<img width="424" height="129" alt="06_default_by_credit_score" src="https://github.com/user-attachments/assets/9a191c45-af6f-4800-a011-c431709f3fef" />


**Insight:**
- **Credit score ranks risk correctly:** 14.12% (below 550), 8.56%, 6.35%, 3.44%, and 2.24% (700+). The lowest band defaults about 6 times as often as the highest.
- **The deterioration sits in the lower bands:** below 550 (16.15% vs 12.74%), 550-599 (10.94% vs 6.98%) and 600-649 (8.78% vs 4.74%) rose by 3.4 to 4.0 pp.
- **High-score borrowers were not affected:** 700+ is flat (2.23% vs 2.25%) and 650-699 rose only 1.3 pp.
- 62% of loans (8,105 of 13,038) are to borrowers with a score below 650.

**Recommendation:** Use the credit score as the first underwriting filter (smaller limits, collateral or higher pricing below 550). In the Excel model, stress the bands below 650 by +3 to 4 pp.

---

## Query 4: Default rate by employment status

```sql
SELECT
  c.Employment_Status,
  COUNT(*) AS loans,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12), COUNT(*)), 2) AS default_mob12_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(is_weak)), 2) AS weak_vintages_pct,
  ROUND(100 * SAFE_DIVIDE(
    COUNTIF(NOT is_weak AND DATE_DIFF(l.Default_Date, l.Loan_Origination_Date, MONTH) <= 12),
    COUNTIF(NOT is_weak)), 2) AS other_vintages_pct
FROM (
  SELECT *,
    Loan_Origination_Date BETWEEN DATE '2023-07-01' AND DATE '2024-06-30' AS is_weak
  FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean`
  WHERE Loan_Origination_Date <= DATE '2024-12-31'
) l
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY c.Employment_Status
ORDER BY default_mob12_pct DESC;
```
<img width="535" height="272" alt="06_default_by_employment" src="https://github.com/user-attachments/assets/63a3a21d-1dbd-4085-93e6-a8647bf0b1c4" />


**Insight:**
- **Income stability drives risk.** Permanent Employees default at 2.61%, Contract Employees at 6.27%, Business Owners at 6.39%, Self-Employed at 9.31% and **Farmers at 12.32%**.
- **Variable-income groups deteriorated most in the weak vintages:** Farmer +6.4 pp (16.22% vs 9.82%), Business Owner +4.5 pp, Self-Employed +4.2 pp, Contract Employee +2.3 pp.
- **Permanent Employees were almost unchanged** (2.90% vs 2.42%, +0.5 pp) and make up 37% of loans (4,823).
- Retired (52 loans) is too small to interpret.

**Recommendation:** For farmers, self-employed and business owners, use cash-flow based assessment and repayment schedules that follow their income. Permanent employees are the lowest-risk group.

---

## Conclusion
**The weak vintages hurt borrowers with unstable income and lower credit scores, and spared those with stable income.** Across four views the same picture appears: Agriculture Loan, Farmers, Self-Employed and score bands below 650 deteriorated by 3 to 7 pp, while Salary-Backed Loans, Permanent Employees and scores of 700+ stayed almost flat. Almost every region rose as well. This is consistent with a general income shock affecting vulnerable borrowers, but the data cannot prove the cause. Combined with Step 05 (no change in credit policy), the portfolio problem is not a policy error but **concentration in income-sensitive segments**.

**Next steps:** (1) delinquency migration (roll rates) to see how early the stress appears, (2) recoveries by collateral, (3) expected loss under three scenarios in Excel, with the stress applied to the segments above.

## Caveat
The data is synthetic and the weak-vintage effect was built in on purpose (disclosed in the README), so the segment pattern reflects how the data was designed. Segments are compared one at a time, so overlap is not controlled for (for example Farmers largely hold Agriculture Loans, and low credit scores overlap with variable income). Small segments (Retired, Home Loan, single regions) give unstable rates.
