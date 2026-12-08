# 05. What Drove the Weak Vintages? (Credit Policy Check)

**Business question:** Loans originated between July 2023 and June 2024 default more than other vintages (Step 04). Did the bank change who it lent to, what it lent, or how it priced, during that period?

**Approach:** There is no policy document in the data, so I look for evidence of a policy change in the loans themselves: borrower quality (credit score, debt-to-income ratio, risk category), product mix, pricing, loan size and approval rate, quarter by quarter. Weak vintages: 2023-Q3, 2023-Q4, 2024-Q1, 2024-Q2.

---

## Chart: default rate at MOB 12 by vintage

<img width="1278" height="773" alt="04_vintage_mob12_chart" src="https://github.com/user-attachments/assets/7e3cc345-d394-41e2-a5a8-ad2dbb74d3fb" />


The four weak vintages (2023-Q3 to 2024-Q2) stand out: about 8.7%, 8.5%, 7.2% and 7.2%, against 4.3% to 6.7% for the other eight vintages shown. (The x-axis dates are BigQuery's time axis; read the bars as consecutive quarters from 2022-Q1 to 2024-Q4.)

---

## Query 1: Origination mix by vintage

```sql
SELECT
  DATE_TRUNC(l.Loan_Origination_Date, QUARTER) AS vintage_quarter,
  COUNT(*) AS loans,
  ROUND(AVG(c.Credit_Score), 0) AS avg_credit_score,
  ROUND(AVG(a.Debt_To_Income_Ratio), 2) AS avg_dti,
  ROUND(100 * AVG(IF(a.Risk_Category IN ('High', 'Very High'), 1, 0)), 1) AS high_risk_pct,
  ROUND(AVG(l.Annual_Interest_Rate), 2) AS avg_rate_pct,
  ROUND(100 * AVG(IF(l.Loan_Product = 'Agriculture Loan', 1, 0)), 1) AS agriculture_pct,
  ROUND(100 * AVG(IF(l.Loan_Product = 'SME Working Capital Loan', 1, 0)), 1) AS sme_pct,
  ROUND(AVG(l.Original_Loan_Amount) / 1e6, 2) AS avg_loan_tzs_m
FROM `credit-risk-loan-portfolio.credit_risk.loan_accounts_clean` l
JOIN `credit-risk-loan-portfolio.credit_risk.loan_applications_clean` a
  ON l.Application_ID = a.Application_ID
JOIN `credit-risk-loan-portfolio.credit_risk.customers_clean` c
  ON l.Customer_ID = c.Customer_ID
GROUP BY vintage_quarter
ORDER BY vintage_quarter;
```
<img width="1354" height="675" alt="05_origination_mix_by_vintage" src="https://github.com/user-attachments/assets/67c7ed09-01ab-48a1-854d-f63f55616d43" />


**Insight:**
- **Borrower quality did not change.** Average credit score stays between 629 and 634 in every vintage, including the weak ones (633, 629, 629, 633). Share of High and Very High risk applicants is 28% to 34% throughout (30.3%, 34.4%, 33.7%, 30.5% in the weak vintages).
- **Debt-to-income (DTI) rose, but before the problem.** Average DTI climbed from 0.29 (2022-Q1) to 0.34 (2023-Q1), then stayed at 0.33 to 0.34 through the weak vintages and 0.34 to 0.36 afterwards. The later vintages that performed well (2024-Q3, 2024-Q4) have the same DTI of 0.34.
- **Product mix did not shift toward riskier products.** Agriculture share was actually lowest in 2023-Q3 and 2023-Q4 (7.8%), and SME share (14.1% to 16.0%) is similar to 2022 (13.3% to 15.2%).
- **Pricing was slightly higher.** Average interest rate was 18.97% to 19.36% in the weak vintages, against 18.4% to 18.9% earlier. This is a small increase of about 0.5 percentage points, and the good 2024-Q3 and 2024-Q4 vintages were priced just as high (19.18%, 19.2%), so pricing alone does not explain the defaults.
- **Loan size was stable** at about TZS 7.4M to 7.9M in the weak vintages (range over all vintages: 7.2M to 8.5M).
- **Volume grew fast.** Quarterly originations rose from 828 (2022-Q4) to 1,068 (2023-Q1) and about 1,230 to 1,385 in the weak and following vintages. But 2024-Q3 and 2024-Q4 had the highest volume (1,385 and 1,357) with low default rates, so volume alone is not the cause.

---

## Query 2: Approval rate by application quarter

```sql
SELECT
  DATE_TRUNC(Application_Date, QUARTER) AS application_quarter,
  COUNTIF(Application_Status != 'Pending') AS decided_applications,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(Application_Status = 'Approved'),
                          COUNTIF(Application_Status != 'Pending')), 1) AS approval_rate_pct
FROM `credit-risk-loan-portfolio.credit_risk.loan_applications_clean`
GROUP BY application_quarter
ORDER BY application_quarter;
```
<img width="828" height="669" alt="05_approval_rate_by_quarter" src="https://github.com/user-attachments/assets/a0a487ac-9afb-445d-b989-5a4f0a5d7173" />


**Insight:**
- **Approval rate fell steadily with no step change.** It dropped from 90.8% (2022-Q1) to about 70% (2024-Q4 onwards), roughly 20 percentage points over three years.
- **No jump at July 2023.** Approval was 76.5% in 2023-Q2, 78.6% in 2023-Q3 and 76.6% in 2023-Q4: a small 2-point uptick, within the normal quarter-to-quarter movement (for example 72.8% to 74.9% in 2024).
- **Tighter approvals came with better results.** Since 2024-Q3 approval has been at about 70% and the MOB 12 default rate returned to 4.3% to 4.8%. That is consistent with tighter underwriting helping, but the tightening was gradual, so the data cannot prove it.

---

## Conclusion
**The data shows no observable change in credit policy that explains the weak 2023-Q3 to 2024-Q2 vintages.** Borrower credit score, risk mix, product mix and loan size were stable, pricing rose only slightly, and the approval rate declined smoothly without a break in July 2023. The weak vintages are therefore not explained by the application attributes in this dataset.

**Recommendation:**
1. In a real bank, look beyond the application data: underwriting exceptions and overrides approved in that period, branch and sales-channel incentives, changes in collections capacity, and macroeconomic conditions (income shocks, inflation, agriculture seasons).
2. Run the **segment analysis next** (product, region, branch, employment type, income band) to test whether the weak vintages are concentrated in particular segments, because averages can hide a problem in one branch or product.
3. Keep **MOB 6 default rate** as the early-warning indicator, and report vintage performance together with origination mix every quarter, so a mix change is seen at approval time and not two years later.

## Caveat
The data is synthetic. The weaker 2023-H2 to 2024-H1 vintage effect was built into the generator on purpose and is disclosed in the project README, so the finding "no observable policy change" is a result of how the data was designed; the method (compare origination mix and approval rate across vintages) is the standard one. Credit score and risk category are the customer's values at first application, and averages do not show the distribution (for example, the share of customers below a score of 580 was not tested).
