# src/check_columns.py
# Checks that each raw CSV has exactly the columns we expect, in the same order.
# Expected columns come from schemas/<table>.json.
# BigQuery loads columns by POSITION, so a renamed, added or reordered column in the
# source would put values under the wrong names with no error. This check stops that.
# Exit code: 0 = all OK, 1 = a problem (Airflow reads this to know a step failed).

import csv
import json
import sys
from pathlib import Path

TABLES = [
    "accident", "person", "vehicle", "node",
    "accident_event", "road_surface_cond", "atmospheric_cond",
]


def expected_columns(table):
    """Column names from the schema file."""
    schema = json.loads(Path(f"schemas/{table}.json").read_text())
    return [col["name"] for col in schema]


def actual_columns(table):
    """Column names from the first line of the CSV, cleaned the same way as the schema."""
    with open(f"data/raw/{table}.csv", encoding="utf-8-sig", newline="") as f:
        header = next(csv.reader(f))
    return [name.strip().replace(" ", "_") for name in header]


def main():
    problems = 0
    for table in TABLES:
        expected = expected_columns(table)
        actual = actual_columns(table)

        if expected == actual:
            print(f"OK    {table}: {len(actual)} columns match")
            continue

        problems += 1
        print(f"FAIL  {table}: columns differ")
        print("   missing:", [c for c in expected if c not in actual])
        print("   extra:  ", [c for c in actual if c not in expected])
        if set(expected) == set(actual):
            print("   same columns, but in a different ORDER")

    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()