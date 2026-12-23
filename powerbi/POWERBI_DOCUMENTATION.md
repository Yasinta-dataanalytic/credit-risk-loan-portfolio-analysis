# Power BI Dashboard: Credit Risk and Loan Portfolio

Interactive 5-page dashboard built in Power BI Desktop on top of the BigQuery mart tables (`credit_risk_mart`).
File: [`Credit_Risk_Dashboard.pbix`](Credit_Risk_Dashboard.pbix) (download and open in Power BI Desktop).

> **Important:** all data is **synthetic (simulated)** for portfolio demonstration. Expected Loss (EL) is an **indicative PD x LGD x EAD estimate, not an IFRS 9 provision**. The Stage 1/2/3 view is indicative only.

- Reporting date: **31 December 2025**
- Portfolio: 12,500 customers, 17,804 loans, 296,100 loan-month snapshots
- Currency: TZS (Bn = billion, M = million)

---

## 1. Data model (star schema)

| Type | Table | Purpose |
|---|---|---|
| Fact | `fact_snapshot` | One row per loan per month: balance, Days_Past_Due (DPD), DPD bucket, Months_On_Book, default and write-off flags |
| Fact | `fact_recovery` | Recoveries after default: amount, cost, net recovery, method, date |
| Dimension | `dim_loan` | Loan attributes: product, status, collateral, vintage, tenure band, EAD at default |
| Dimension | `dim_customer` | Customer attributes: credit score, score band, segment, income |
| Dimension | `dim_branch` | Branch and Region |
| Dimension | `dim_date` | Calendar |
| Dimension | `dim_dpd_bucket` | Current, 1-29, 30-59, 60-89, 90+ |
| Assumptions | `assump_pd_product`, `assump_pd_bucket`, `assump_lgd_collateral`, `assump_scenario` | PD, LGD and scenario multipliers used for Expected Loss |

Relationships are many-to-one, filtering from dimensions to facts:

- `dim_loan` to `dim_branch`, `dim_customer` and the assumption tables
- `fact_snapshot` to `dim_loan`, `dim_date` and `dim_dpd_bucket`
- `fact_recovery` to `dim_loan`

`fact_recovery` is not connected to `dim_date`; date filtering for recoveries is done inside the measures.

All measures live in a dedicated `_Measures` table. A hidden `Model Checks` page is kept for reconciliation tests.

---

## 2. Key definitions and measures

| Measure | Definition |
|---|---|
| **NPL Ratio** | Balance of loans 90+ days past due divided by total outstanding balance (31 Dec 2025: 4.21% = TZS 3,050.4M / 72,500.5M) |
| **PAR30** | Balance of loans 30+ days past due divided by total outstanding balance (5.35%) |
| **Total Balance** | Sum of `Total_Outstanding_Balance` at the selected snapshot date |
| **Open Loans** | Loans with balance greater than zero (10,282) |
| **Delinquent Loans (30+ DPD)** | Distinct loans with DPD >= 30 and balance > 0 (917 = 85 + 41 + 791) |
| **Expected Loss (EL)** | PD x LGD x EAD, with scenario multipliers on PD and LGD |
| **EL Coverage** | EL divided by total balance (Base: 5.09%) |
| **Recovery Rate** | Net recovered amount divided by EAD at default (24.5%) |
| **Ever Defaulted (%)** | Loans with `Ever_Default_Flag = 1` divided by loans originated (6.7% = 1,186 / 17,804) |

Example: NPL Ratio by months on book (used for the vintage line chart):

```DAX
NPL Ratio by MOB =
ROUND(
    DIVIDE(
        CALCULATE(
            SUM( fact_snapshot[Total_Outstanding_Balance] ),
            fact_snapshot[Days_Past_Due] >= 90
        ),
        SUM( fact_snapshot[Total_Outstanding_Balance] )
    ) * 100,
    1
)
```

Month-on-month (MoM) deltas on the KPI cards use a "previous month" measure, a text measure (arrow and value) and a colour measure (green for improvement, red for deterioration).

**Scenario slicer:** Optimistic, Base and Conservative change PD and LGD multipliers. The scenario affects **Expected Loss only** (Pages 1 and 5). NPL, PAR30, balances and recoveries are observed data and do not change.

**Sync slicers:** Month and Region are synced across all pages. Scenario is synced across all pages but visible only on Pages 1 and 5.

---

## 3. Dashboard pages

### Page 1: Executive Credit Risk Dashboard
Question answered: *How healthy is the loan book today?*

<img width="676" height="380" alt="dashboard_1_executive" src="https://github.com/user-attachments/assets/c606941a-10d0-441d-b75f-cf62cec91d38" />


- NPL ratio is 4.21% (TZS 3.05 Bn of 72.5 Bn), down 0.08 pp month on month.
- NPL rose as the portfolio matured and has stabilised around 4.2% to 4.6% since 2025.
- Highest risk products: Agriculture 11.4%, Personal 10.9%, SME 9.2%.
- Base-case Expected Loss is TZS 3.7 Bn (5.1% of the book); range 3.1 Bn (Optimistic) to 4.5 Bn (Conservative).

### Page 2: Loan Portfolio Performance
Question answered: *Where is the money lent, and how fast is it growing?*

<img width="676" height="373" alt="dashboard_2_portfolio" src="https://github.com/user-attachments/assets/ade4c07d-13fc-4e3c-8ce1-96b860fa3092" />

- Home Loan, Asset Finance and Salary-Backed Loan hold 67% of the TZS 72.5 Bn balance.
- Dar es Salaam alone holds 27% of the balance.
- 65% of the balance sits in loans longer than 36 months, so portfolio risk will build slowly.
- New lending grew from about TZS 1.5 Bn to 3-4 Bn per month; 395 loans (TZS 1.7 Bn) were written off.

### Page 3: Vintage and Cohort Analysis
Question answered: *Do loans from different origination years perform differently at the same age?*

<img width="671" height="373" alt="dashboard_3_vintage" src="https://github.com/user-attachments/assets/bc01cf6a-151d-41a6-b2d0-657c93b93230" />


- At the same age (13-24 months), the 2023 vintage has the highest NPL at 8.0%, against 6.0% for 2022 and 6.9% for 2024.
- Every vintage peaks at around 7-10% NPL between months 20 and 26, then falls as defaulted loans leave the book through write-off.
- The 2025 vintage looks clean (0.8% NPL) only because its loans are young; it is too early to judge.
- 6.7% of all loans originated (1,186 of 17,804) have ever defaulted.

### Page 4: Repayment and Delinquency Analysis
Question answered: *How much is overdue, and how much do we get back?*

<img width="670" height="371" alt="dashboard_4_delinquency" src="https://github.com/user-attachments/assets/1ebc214d-d793-46a3-90ce-ea56ab268f55" />


- 917 loans (TZS 3.9 Bn) are 30+ days past due; about 80% of that balance is already 90+ days past due.
- Agriculture (12.9%), Personal (12.4%) and SME Working Capital (11.6%) have the highest PAR30, against 1.4% for Home Loans.
- Collateral sales bring in 63% of net recoveries (TZS 866 M of 1.4 Bn).
- Recovery Rate is 24.5% of exposure at default, so about three quarters of it is not recovered.

### Page 5: Risk Segmentation
Question answered: *Which segments drive the risk?*

<img width="678" height="369" alt="dashboard_5_segmentation" src="https://github.com/user-attachments/assets/ce524692-ed7d-4ad8-9901-b00d54520dfb" />


- Borrowers scoring under 500 have an NPL ratio of 14.7%, about 3.5 times the portfolio average of 4.21%.
- Education Loans (67%) and Asset Finance (35%) in the under-500 band are the worst segments, though these groups may be small.
- Morogoro (7.3%), Mtwara (6.2%) and Kilimanjaro (5.4%) have the highest regional NPL, while Dar es Salaam, the largest region by balance, is at 3.9%.
- Personal and SME Working Capital loans make up about 60% of Base-scenario Expected Loss (TZS 2.3 Bn of 3.7 Bn).

---

## 4. Design choices

- Layout: KPI row on top, four charts in a 2 x 2 grid, "Key insights" panel on the right of every page.
- Colours: navy `#0B2545` and `#13315C`, blue `#1F6FB2`, green `#2E8B57` (improvement), red `#C8102E` (deterioration), grey `#5B6B7F` (neutral).
- Heatmaps use a two-colour gradient from white to red.
- Page navigator buttons use navy fill with white text in all states (hover, press and selected).

## 5. Limitations

- Data is simulated; patterns reflect the simulation rules, not a real bank.
- Expected Loss is indicative and not an IFRS 9 provision.
- Small segments (for example Education Loans under score 500) can produce extreme ratios from few loans.
- Young vintages (2025) cannot be judged yet.
