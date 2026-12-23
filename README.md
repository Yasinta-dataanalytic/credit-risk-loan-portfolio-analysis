# Credit Risk & Loan Portfolio Performance Analysis

End-to-end analysis of a **synthetic** Tanzanian commercial-bank loan book (TZS, Jan 2022 - Dec 2025) using **BigQuery SQL**, **Excel financial modeling** and **Power BI**.

> All data is simulated for portfolio demonstration. Expected Loss is an indicative PD x LGD x EAD estimate, **not an IFRS 9 provision**.

<img width="676" height="380" alt="dashboard_1_executive" src="https://github.com/user-attachments/assets/2faa08c4-d351-40d6-83a2-8f657e89e792" />

<img width="960" height="531" alt="dashboard_demo" src="https://github.com/user-attachments/assets/fc0821e3-2da9-44d5-abe3-ee380cc2ba6f" />



## Business questions

1. How healthy is the loan book? (PAR30, PAR90, NPL ratio and their trend)
2. Which products, regions, branches and borrower segments drive defaults?
3. Which origination vintages perform worst, and how fast do loans deteriorate?
4. How much is recovered after default, and what is the illustrative expected loss (PD x LGD x EAD)?

## Data

Synthetic relational dataset: 12,500 customers, 23,826 applications, 17,804 loans, 257,549 repayments, 1,964 recoveries, 30 branches and 296,100 monthly loan snapshots.

The CSV files are not stored in this repository because of size.

Headline figures at 31 December 2025:

| Metric | Value |
|---|---|
| Total outstanding balance | TZS 72.5 Bn |
| NPL ratio (90+ days past due) | 4.21% |
| PAR30 | 5.35% |
| Expected Loss, Base scenario | TZS 3.7 Bn (5.1% of balance) |

> Small differences between stages (for example PAR30 5.25% in the SQL reconciliation and 5.35% in Power BI) come from the measurement basis: principal outstanding versus total outstanding balance.

## Tools and workflow

| Stage | Tool | What was done |
|---|---|---|
| 1. Data analysis | BigQuery SQL | Data checks, delinquency (DPD) buckets, PAR and NPL, vintage analysis, recoveries, default drivers, PD validation |
| 2. Financial model | Excel | Expected Loss = PD x LGD x EAD, three scenarios (Optimistic, Base, Conservative), indicative Stage 1/2/3 view |
| 3. Dashboard | Power BI | Star schema, DAX measures, 5-page interactive dashboard with synced slicers |

## Repository structure

```
sql/        BigQuery SQL scripts (including 11_powerbi_tables.sql, the mart views used by Power BI)
findings/   Written findings per analysis step, with query results
excel/      Credit_Risk_Financial_Model.xlsx
powerbi/    Credit_Risk_Dashboard.pbix, documentation and screenshots
```

## Key findings

- **Portfolio health:** NPL ratio is 4.21% (TZS 3.05 Bn of 72.5 Bn). It rose as the portfolio matured and has stabilised around 4.2% to 4.6% since 2025.
- **Product risk:** Agriculture (11.4%), Personal (10.9%) and SME Working Capital (9.2%) loans have the highest NPL; Home Loans are at 0.8%.
- **Credit score matters:** borrowers scoring under 500 have an NPL ratio of 14.7%, about 3.5 times the portfolio average.
- **Vintages:** at the same age (13-24 months) the 2023 vintage has the highest NPL (8.0%, against 6.0% for 2022 and 6.9% for 2024). The 2025 vintage looks clean only because its loans are young.
- **Delinquency and recoveries:** 917 loans (TZS 3.9 Bn) are 30+ days past due. Recovery Rate is 24.5% of exposure at default; collateral sales provide 63% of net recoveries.
- **Expected Loss:** TZS 3.1 Bn (Optimistic), 3.7 Bn (Base), 4.5 Bn (Conservative). Personal and SME Working Capital loans make up about 60% of Base-scenario Expected Loss.

## Power BI dashboard

Five pages: Executive Credit Risk, Loan Portfolio Performance, Vintage and Cohort Analysis, Repayment and Delinquency Analysis, Risk Segmentation.


|<img width="676" height="373" alt="dashboard_2_portfolio" src="https://github.com/user-attachments/assets/94896a7e-2e41-4e60-b3b6-2dcdde29e878" /> 
| <img width="671" height="373" alt="dashboard_3_vintage" src="https://github.com/user-attachments/assets/6b41e91d-a7c1-44dc-b216-bf55f65aa183" />
| <img width="670" height="371" alt="dashboard_4_delinquency" src="https://github.com/user-attachments/assets/504c9ee8-6330-4ca8-8b68-10a1825ae245" />
| <img width="678" height="369" alt="dashboard_5_segmentation" src="https://github.com/user-attachments/assets/90f03ba8-bd1f-43e6-ac00-f6ca503b6997" />
 

Full description of the data model, DAX measures and each page: [`powerbi/POWERBI_DOCUMENTATION.md`](powerbi/POWERBI_DOCUMENTATION.md).
To explore it, download `powerbi/Credit_Risk_Dashboard.pbix` and open it in Power BI Desktop.

## Limitations

- Data is synthetic; patterns reflect the simulation rules, not a real bank.
- Expected Loss is indicative and does not follow the full IFRS 9 methodology.
- Small segments can show extreme ratios because of few loans (for example Education Loans with a score under 500).
- Young vintages (2025) cannot be judged yet.

## Author

**Yasinta**, Dar es Salaam, Tanzania. Finance and Banking graduate moving into data analytics.
Other projects: Retail Sales and Budget Variance Analysis; Airtel Customer Churn Analysis (simulated data).
