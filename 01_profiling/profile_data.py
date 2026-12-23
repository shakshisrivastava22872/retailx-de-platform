import pandas as pd
import glob, json, os

raw_dir = "STUDENT_PACKAGE"
os.makedirs("01_profiling", exist_ok=True)

report = []
for path in sorted(glob.glob(f"{raw_dir}/*.csv")):
    df = pd.read_csv(path, dtype=str)
    report.append({
        "file": os.path.basename(path),
        "rows": len(df),
        "size_kb": round(os.path.getsize(path) / 1024, 2),
        "columns": list(df.columns),
        "null_rates_pct": (df.isna().mean() * 100).round(2).to_dict(),
        "exact_dups": int(df.duplicated().sum())
    })

with open("01_profiling/dq_summary.json", "w") as f:
    json.dump(report, f, indent=2)

print(f"Done! {len(report)} CSV files profiled -> 01_profiling/dq_summary.json")