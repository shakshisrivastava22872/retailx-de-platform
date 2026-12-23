import os
import mysql.connector
import pandas as pd

os.makedirs("dashboard_data", exist_ok=True)

conn = mysql.connector.connect(
    host=os.getenv("MYSQL_HOST", "127.0.0.1"),
    user=os.getenv("MYSQL_USER", "root"),
    password=os.getenv("MYSQL_PASSWORD", "YOUR_MYSQL_PASSWORD"),
    database=os.getenv("MYSQL_DATABASE", "retailx_dw")
)

tables = ["fact_sales", "dim_date", "dim_store", "dim_product"]
for t in tables:
    print(f"Exporting {t}...")
    df = pd.read_sql(f"SELECT * FROM {t}", conn)
    df.to_csv(f"dashboard_data/{t}.csv", index=False)
    print(f"Done: dashboard_data/{t}.csv ({len(df)} rows)")

conn.close()