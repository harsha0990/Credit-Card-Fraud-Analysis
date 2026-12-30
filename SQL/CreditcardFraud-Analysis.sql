---CREATE DATABASE CreditCardFraudDB;
--GO

USE CreditCardFraudDB;
GO

--verify
SELECT COUNT(*) AS total_rows
FROM dbo.FraudTransactions;

SELECT TOP 10 *
FROM dbo.FraudTransactions;

---1: Check duplicate transaction IDs
SELECT
    transaction_id,
    COUNT(*) AS duplicate_count
FROM dbo.FraudTransactions
GROUP BY transaction_id
HAVING COUNT(*) > 1;

---2: Check missing values
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN browser IS NULL
             OR browser = '' THEN 1 ELSE 0 END)
        AS missing_browser,
    SUM(CASE WHEN customer_id IS NULL
             THEN 1 ELSE 0 END) AS missing_customer,
    SUM(CASE WHEN transaction_amount IS NULL
             THEN 1 ELSE 0 END) AS missing_amount,
    SUM(CASE WHEN is_fraud IS NULL
             THEN 1 ELSE 0 END) AS missing_fraud_flag
FROM dbo.FraudTransactions;

---3:Check transaction date range
SELECT
    MIN(transaction_datetime) AS start_date,
    MAX(transaction_datetime) AS end_date
FROM dbo.FraudTransactions;

---4: Validate fraud labels and losses
SELECT
    is_fraud,
    COUNT(*) AS transaction_count,
    ROUND(SUM(transaction_amount), 2) AS transaction_value,
    ROUND(SUM(fraud_amount_lost), 2) AS fraud_loss
FROM dbo.FraudTransactions
GROUP BY is_fraud;

---5: Check negative transaction amounts
SELECT *
FROM dbo.FraudTransactions
WHERE transaction_amount < 0
   OR fraud_amount_lost < 0;

---6: Check incorrect weekday labels
SELECT
    COUNT(*) AS incorrect_weekday_rows
FROM dbo.FraudTransactions
WHERE transaction_day_of_week <>
      DATENAME(WEEKDAY, transaction_datetime);

---7: Create the analytical SQL view
GO
CREATE OR ALTER VIEW dbo.vw_FraudAnalysis
As
SELECT
    transaction_id,
    customer_id,
    card_id,
    merchant_id,

    transaction_datetime,

    CAST(transaction_datetime AS DATE)
        AS transaction_date,

    YEAR(transaction_datetime)
        AS transaction_year,

    MONTH(transaction_datetime)
        AS transaction_month,

    DATENAME(MONTH, transaction_datetime)
        AS month_name,

    transaction_hour,

    DATENAME(WEEKDAY, transaction_datetime)
        AS weekday_name,

    CASE
        WHEN DATEDIFF(
            DAY,
            '19000101',
            CAST(transaction_datetime AS DATE)
        ) % 7 IN (5, 6)
        THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type,

    transaction_amount,
    fraud_amount_lost,

    is_fraud,

    CASE
        WHEN is_fraud = 1 THEN 'Fraud'
        ELSE 'Legitimate'
    END AS transaction_status,

    fraud_type,
    merchant_category,
    merchant_country,
    customer_state,
    customer_age,
    customer_gender,
    credit_score,

    transaction_channel,
    device_type,

    COALESCE(NULLIF(browser, ''), 'Unknown')
        AS browser,

    card_present,
    international_transaction,
    high_risk_country,
    used_chip,
    used_pin,

    transactions_last_1h,
    transactions_last_24h,
    amount_vs_avg_ratio,
    distance_from_home_km,

    CASE
        WHEN transaction_hour BETWEEN 0 AND 5
            THEN 'Night'
        WHEN transaction_hour BETWEEN 6 AND 11
            THEN 'Morning'
        WHEN transaction_hour BETWEEN 12 AND 17
            THEN 'Afternoon'
        ELSE 'Evening'
    END AS time_period,

    CASE
        WHEN amount_vs_avg_ratio >= 3
            THEN 'Very High'
        WHEN amount_vs_avg_ratio >= 2
            THEN 'High'
        WHEN amount_vs_avg_ratio >= 1
            THEN 'Medium'
        ELSE 'Low'
    END AS amount_risk_group,

    CASE
        WHEN distance_from_home_km >= 1000
            THEN '1000+ km'
        WHEN distance_from_home_km >= 100
            THEN '100-999 km'
        WHEN distance_from_home_km >= 10
            THEN '10-99 km'
        ELSE 'Below 10 km'
    END AS distance_group,

    CASE
        WHEN transactions_last_1h >= 5
            THEN '5+ transactions'
        WHEN transactions_last_1h >= 3
            THEN '3-4 transactions'
        WHEN transactions_last_1h >= 1
            THEN '1-2 transactions'
        ELSE '0 transactions'
    END AS velocity_group,

    CASE
        WHEN credit_score < 580 THEN 'Poor'
        WHEN credit_score < 670 THEN 'Fair'
        WHEN credit_score < 740 THEN 'Good'
        WHEN credit_score < 800 THEN 'Very Good'
        ELSE 'Excellent'
    END AS credit_score_group

FROM dbo.FraudTransactions;
GO

---8: Overall fraud KPIs
SELECT
    COUNT(*) AS total_transactions,

    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    COUNT(*) - SUM(CAST(is_fraud AS INT)) 
        AS legitimate_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*), 
        2
    ) AS fraud_rate,

    ROUND(SUM(transaction_amount), 2)
        AS total_transaction_value,

    ROUND(SUM(fraud_amount_lost), 2)
        AS total_fraud_loss,

    COUNT(DISTINCT customer_id)
        AS total_customers

FROM dbo.vw_FraudAnalysis;

---9: Monthly fraud trend
SELECT
    transaction_year,
    transaction_month,
    month_name,

    COUNT(*) AS total_transactions,

    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate,

    ROUND(SUM(fraud_amount_lost), 2)
        AS fraud_loss

FROM dbo.vw_FraudAnalysis
GROUP BY
    transaction_year,
    transaction_month,
    month_name
ORDER BY
    transaction_year,
    transaction_month;

---10: Fraud by transaction channel
SELECT
    transaction_channel,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate,

    ROUND(SUM(fraud_amount_lost), 2)
        AS fraud_loss

FROM dbo.vw_FraudAnalysis
GROUP BY transaction_channel
ORDER BY fraud_loss DESC;

---11: Fraud type analysis
SELECT
    fraud_type,
    COUNT(*) AS fraud_transactions,
    ROUND(SUM(fraud_amount_lost), 2)
        AS fraud_loss
FROM dbo.vw_FraudAnalysis
WHERE is_fraud = 1
GROUP BY fraud_type
ORDER BY fraud_loss DESC;

---Merchant category risk
SELECT
    merchant_category,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate,

    ROUND(SUM(fraud_amount_lost), 2)
        AS fraud_loss

FROM dbo.vw_FraudAnalysis
GROUP BY merchant_category
ORDER BY fraud_loss DESC;

---13: Country-wise fraud analysis
SELECT
    merchant_country,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate,

    ROUND(SUM(fraud_amount_lost), 2)
        AS fraud_loss

FROM dbo.vw_FraudAnalysis
GROUP BY merchant_country
ORDER BY fraud_loss DESC;

---14: Hourly fraud analysis
SELECT
    transaction_hour,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY transaction_hour
ORDER BY transaction_hour;

---15:Fraud by time period
SELECT
    time_period,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY time_period
ORDER BY fraud_rate DESC;

---16: Weekday versus weekend
SELECT
    day_type,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate,

    ROUND(SUM(fraud_amount_lost), 2)
        AS fraud_loss

FROM dbo.vw_FraudAnalysis
GROUP BY day_type;

---17: High-risk country comparison
SELECT
    CASE
        WHEN high_risk_country = 1
            THEN 'High Risk Country'
        ELSE 'Other Country'
    END AS country_risk,

    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY high_risk_country;

---18: International versus domestic fraud
SELECT
    CASE
        WHEN international_transaction = 1
            THEN 'International'
        ELSE 'Domestic'
    END AS transaction_type,

    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY international_transaction;

---19: Amount risk group
SELECT
    amount_risk_group,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate,

    ROUND(SUM(fraud_amount_lost), 2)
        AS fraud_loss

FROM dbo.vw_FraudAnalysis
GROUP BY amount_risk_group
ORDER BY fraud_rate DESC;

---20: Distance from home
SELECT
    distance_group,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY distance_group
ORDER BY fraud_rate DESC;

---21: Transaction velocity analysis
SELECT
    velocity_group,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY velocity_group
ORDER BY fraud_rate DESC;

---22: Card-present versus card-not-present
SELECT
    CASE
        WHEN card_present = 1
            THEN 'Card Present'
        ELSE 'Card Not Present'
    END AS card_type,

    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY card_present;


---23: Customer credit score risk
SELECT
    credit_score_group,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY credit_score_group
ORDER BY fraud_rate DESC;

---24: Device-wise fraud
SELECT
    device_type,
    COUNT(*) AS total_transactions,
    SUM(CAST(is_fraud AS INT)) AS fraud_transactions,

    ROUND(
        100.0 * SUM(CAST(is_fraud AS INT)) / COUNT(*),
        2
    ) AS fraud_rate

FROM dbo.vw_FraudAnalysis
GROUP BY device_type
ORDER BY fraud_rate DESC;

---25: Suspicious transaction investigation
SELECT
    transaction_id,
    customer_id,
    transaction_datetime,
    transaction_amount,
    transaction_channel,
    merchant_country,
    fraud_type,
    fraud_amount_lost,
    is_fraud

FROM dbo.vw_FraudAnalysis
WHERE is_fraud = 1
ORDER BY fraud_amount_lost DESC;

---













---

