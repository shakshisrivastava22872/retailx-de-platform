import os
import glob
import pandas as pd
import mysql.connector

conn = mysql.connector.connect(
    host=os.getenv("MYSQL_HOST", "127.0.0.1"),
    user=os.getenv("MYSQL_USER", "root"),
    password=os.getenv("MYSQL_PASSWORD", ""),
    database="retailx_dw"
)
cursor = conn.cursor()

raw_dir = "STUDENT_PACKAGE"
batch_count = 0

insert_sql = """
INSERT INTO raw_sales (
    batch_id, source_filename, transaction_id, transaction_ts, store_id,
    customer_id, product_id, quantity, unit_price, discount_pct,
    payment_method, channel, gross_amount, net_amount
) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)
"""

for path in sorted(glob.glob(f"{raw_dir}/*.csv")):
    df_head = pd.read_csv(path, nrows=1, dtype=str)
    if "transaction_id" not in df_head.columns:
        continue

    batch_count += 1
    batch_id = f"BATCH_{batch_count:02d}"
    fname = os.path.basename(path)

    df = pd.read_csv(path, dtype=str).fillna("")
    rows = [
        (
            batch_id, fname,
            r.get("transaction_id", ""), r.get("transaction_ts", ""),
            r.get("store_id", ""), r.get("customer_id", ""),
            r.get("product_id", ""), r.get("quantity", ""),
            r.get("unit_price", ""), r.get("discount_pct", ""),
            r.get("payment_method", ""), r.get("channel", ""),
            r.get("gross_amount", ""), r.get("net_amount", "")
        )
        for _, r in df.iterrows()
    ]

    cursor.executemany(insert_sql, rows)
    conn.commit()

    cursor.callproc("sp_validate_sales", [batch_id])
    conn.commit()
    print(f"Loaded & validated {fname} -> {batch_id} ({len(rows)} rows)")

cursor.close()
conn.close()
print(f"\nDONE! Total {batch_count} sales files loaded into MySQL.")
