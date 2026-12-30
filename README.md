# Credit Card Fraud Detection & Risk Analysis

An end-to-end data analytics portfolio project using **SQL Server** and **Power BI** to explore credit card transaction patterns, quantify fraud exposure, and investigate risk indicators.

## Project overview

The project analyzes a dataset of 100,000 credit card transactions. SQL Server is used for data validation, preparation, feature derivation, and business analysis. Power BI is used to present the findings in two interactive reports.

### Key findings

| Metric | Result |
|---|---:|
| Transactions analyzed | 100,000 |
| Fraudulent transactions | 2,055 |
| Fraud rate | 2.06% |
| Total fraud loss | Approximately $279,842.20 |
| Average fraud loss per fraudulent transaction | $136.18 |

Additional patterns observed in the analysis:
- High-velocity transactions (5 or more transactions in the previous hour) had a fraud rate of 6.14%.
- Transactions occurring more than 1,000 km from home had a fraud rate of 3.43%.
- Card-not-present transactions represented the largest fraud type category in the report.

These are descriptive findings from this dataset; they indicate associations and should not be interpreted as proof of causation.

## Tools and skills

- **SQL Server / SSMS:** data validation, missing-value handling, calculated fields, views, aggregations, and business queries.
- **Power BI:** data modeling, interactive report design, KPI cards, maps, charts, slicers, and drill-down analysis.
- **DAX:** measures for transaction volume, fraud counts, fraud rate, fraud loss, and risk analysis.

## Dashboards

### 1. Credit Card Fraud — Executive Overview

Provides a high-level view of fraud volume, financial impact, transaction channels, merchant categories, time patterns, and geographic distribution.

![Credit Card Fraud Overview](Screenshots/Credit_Card_Fraud_Overview.png)

### 2. Credit Card Fraud — Risk & Behaviour Analysis

Investigates risk indicators such as transaction amount, device type, distance from home, credit score, transaction velocity, browser, authentication method, and channel/time combinations.

![Risk Investigation](Screenshots/Risk_Investigation.png)

## Repository structure

```text
Credit-Card-Fraud-Analysis/
├── Dataset/
│   └── credit_card_fraud_detection_2026.csv
├── PowerBI/
│   └── creditcard-fraud-Analysis.pbix
├── Screenshots/
│   ├── Credit_Card_Fraud_Overview.png
│   └── Risk_Investigation.png
├── SQL/
│   └── CreditcardFraud-Analysis.sql
├── .gitignore
└── README.md
```

## How to reproduce

1. Install Microsoft SQL Server and SQL Server Management Studio (SSMS).
2. Create the database by running the database setup statement at the beginning of the SQL script (remove the comment markers from `CREATE DATABASE` if needed).
3. Import `Dataset/credit_card_fraud_detection_2026.csv` into SQL Server as `dbo.FraudTransactions`. Ensure the imported column names and data types match the CSV headers and the queries in the SQL script.
4. Open `SQL/CreditcardFraud-Analysis.sql` in SSMS and execute it in sections. It includes validation queries, an analytical view (`dbo.vw_FraudAnalysis`), and business analysis queries.
5. Open `PowerBI/creditcard-fraud-Analysis.pbix` in Power BI Desktop. If prompted, update the SQL Server connection and database details, then refresh the data.

## Data preparation notes

- Empty or null browser values are standardized as `Unknown` in the analytical view.
- The weekday is derived from `transaction_datetime` rather than relying on the source weekday label, which was checked for inconsistencies.
- The SQL script contains validation checks for duplicate transaction IDs, missing values, date range, fraud labels/losses, negative amounts, and weekday mismatches.

## Notes

- The Power BI report requires Power BI Desktop to view and interact with the `.pbix` file.
- The SQL script assumes the CSV has already been imported into a table named `dbo.FraudTransactions`; it does not create that table or perform the CSV import automatically.
- Confirm that you have permission to redistribute the dataset before making the CSV publicly available. If redistribution is not permitted, remove the CSV from the repository and document where reviewers can obtain it.

## License

This project's original SQL scripts, Power BI dashboards, and documentation are licensed under the [MIT License](LICENSE).

The dataset obtained from Kaggle is distributed under the [CC0 1.0 Universal Public Domain Dedication](https://creativecommons.org/publicdomain/zero/1.0/).

The original dataset remains subject to its own license and is not relicensed under MIT.
