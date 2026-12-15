"""Independent check of the dbt marts.

Recomputes the headline numbers with pandas straight from the raw CSV and compares them with the
tables dbt built in bank_loan.duckdb. If the SQL models and this script agree, the models are
doing what they claim. Run after `dbt build`:

    python scripts/verify_with_pandas.py            # compare with the warehouse
    python scripts/verify_with_pandas.py --expected # only print what pandas computes
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
CSV = ROOT / "dataset" / "financial_loan.csv"
DB = ROOT / "bank_loan.duckdb"

GOOD = ["Fully Paid", "Current"]
BAD = ["Charged Off"]


def kpis(df: pd.DataFrame) -> dict:
    return {
        "total_applications": len(df),
        "total_funded_amount": int(df["loan_amount"].sum()),
        "total_amount_received": int(df["total_payment"].sum()),
        "avg_interest_rate_pct": round(df["int_rate"].mean() * 100, 2),
        "avg_dti_pct": round(df["dti"].mean() * 100, 2),
        "good_loan_pct": round(100 * df["loan_status"].isin(GOOD).mean(), 2),
        "bad_loan_pct": round(100 * df["loan_status"].isin(BAD).mean(), 2),
    }


def load_raw() -> pd.DataFrame:
    df = pd.read_csv(CSV)
    df["issue_month"] = pd.to_datetime(df["issue_date"], format="%d-%m-%Y").dt.to_period("M").dt.to_timestamp()
    df["term_months"] = df["term"].str.strip().str.split(" ").str[0].astype(int)
    return df


def compare(label: str, expected: dict, actual: dict, failures: list[str]) -> None:
    for key, want in expected.items():
        got = float(actual[key])
        # percentages are rounded to 2 decimals in both places; allow one unit in the last place
        tolerance = 0.011 if key.endswith("_pct") else 0
        ok = abs(got - float(want)) <= tolerance
        if not ok:
            failures.append(f"{label}: {key} expected {want}, dbt produced {got}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument("--expected", action="store_true", help="only print the pandas numbers")
    args = parser.parse_args()

    raw = load_raw()
    overall = kpis(raw)
    if args.expected:
        for key, value in overall.items():
            print(f"{key:<24}{value}")
        print()
        for month, part in raw.groupby("issue_month"):
            k = kpis(part)
            print(f"{month:%Y-%m}  applications={k['total_applications']:>5}  funded={k['total_funded_amount']:>10}")
        return 0

    import duckdb  # installed together with dbt-duckdb

    con = duckdb.connect(str(DB), read_only=True)
    failures: list[str] = []
    checked = 0

    portfolio = con.execute("select * from mart_portfolio_kpis where portfolio_slice = 'All loans'").df()
    compare("portfolio", overall, portfolio.iloc[0].to_dict(), failures)
    checked += 1

    monthly = con.execute("select * from mart_monthly_kpis").df().set_index("issue_month")
    for month, part in raw.groupby("issue_month"):
        compare(f"month {month:%Y-%m}", kpis(part), monthly.loc[month].to_dict(), failures)
        checked += 1
    if len(monthly) != raw["issue_month"].nunique():
        failures.append(f"monthly mart has {len(monthly)} rows, expected {raw['issue_month'].nunique()}")

    segments = con.execute("select * from mart_segment_performance").df()
    for dimension in ["purpose", "grade", "address_state", "term_months"]:
        name = "state_code" if dimension == "address_state" else dimension
        for value, part in raw.groupby(dimension):
            row = segments[(segments.segment_type == name) & (segments.segment_value == str(value))]
            if len(row) != 1:
                failures.append(f"segment {name}={value}: expected one row, found {len(row)}")
                continue
            compare(f"segment {name}={value}", kpis(part), row.iloc[0].to_dict(), failures)
            checked += 1

    print(f"compared {checked} groups of KPIs against the dbt marts")
    if failures:
        print(f"{len(failures)} mismatch(es):")
        print("\n".join(f"  {f}" for f in failures[:25]))
        return 1
    print("all numbers match")
    return 0


if __name__ == "__main__":
    sys.exit(main())
