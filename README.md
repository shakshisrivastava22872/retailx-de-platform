# RetailX Enterprise Data Engineering Platform

End-to-end Data Engineering pipeline, Star Schema Data Warehouse, and interactive Power BI Sales Dashboard built for the **RetailX Enterprise Data Engineering Challenge**.

## Architecture & Tech Stack
* **Database & Data Warehouse:** MySQL 8.0 (`retailx_dw`) — Star Schema with `fact_sales` and dimension tables (`dim_date`, `dim_store`, `dim_product`)
* **ETL & Automation:** Python 3.14, Pandas, MySQL Connector (`export_csv.py`)
* **BI & Visualization:** Power BI Desktop

## Key Metrics (Verified)
* **Total Revenue:** `₹214,422,116.98` (displayed as `2.14bn` in dashboard cards)
* **Total Transactions:** `299,453` (`299.453K`)
* **Average Order Value (AOV):** `7.16K`
* **Channel Split:** STORE (`55.17%`), WEB (`24.81%`), MOBILE (`20.01%`)

## Dataset Summary (`dashboard_data/`)
| Table | Row Count |
| :--- | :--- |
| `fact_sales.csv` | 299,453 |
| `dim_date.csv` | 31 |
| `dim_store.csv` | 31 |
| `dim_product.csv` | 1,202 |


(Architecture)

  ┌────────────────────┐
  │       Source       │ ──► (CSV, JSON)
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │    Programming     │ ──► Python (Ingestion, Automation)
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │     Profiling      │ ──► Pandas (null, duplicate)
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │   Relational DB    │ ──► MySQL 8.0 (store RDB)
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │   DB Processing    │ ──► SQL Stored Procedures (validation)
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │     Warehouse      │ ──► Star Schema, MySQL (Dim modelling)
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │  Historical Track  │ ──► SCD Type 2
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │ Semi-Structured    │ ──► PySpark
  │    Data Process    │
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │   Cloud Storage    │ ──► (S3)
  └─────────┬──────────┘
            ▼
  ┌────────────────────┐
  │      Metadata      │ ──► Glue Catalog
  └─────────┬──────────┘
            ▼
  ┌─────────────────────────────────────────┐
  │  Athena, Lambda, Step Functions,        │
  │  Power BI, CloudWatch                   │
  └─────────────────────────────────────────┘

## Dashboard Preview
![RetailX Enterprise Sales Dashboard](screenshots/05_dashboard.png)

## How to Run
1. Export clean CSVs from MySQL `retailx_dw`:
   ```bash
   python export_csv.py
