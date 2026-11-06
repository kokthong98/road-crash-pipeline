# src/load_raw.py
# Loads the 7 raw CSV files from data/raw/ into BigQuery (dataset crash_raw), as text.
# Steps: 1) column check  2) rewrite CSV with standard quoting, load, compare row counts
#        3) exit code 0 if every table matched, 1 otherwise (Airflow reads this).
# Run from the project folder with the .venv active:  python3 src/load_raw.py
# WRITE_TRUNCATE replaces the table's contents, so re-running never duplicates rows.
# The vehicle file has one row with broken quoting that BigQuery rejects
# (ACCIDENT_NO T20250032572). Rewriting with standard quoting keeps that row.

import csv
import sys
import tempfile
from pathlib import Path

from google.cloud import bigquery

from check_columns import TABLES, expected_columns, actual_columns

PROJECT = "road-crash-pipeline"
DATASET = "crash_raw"
LOCATION = "australia-southeast2"


def check_all_columns():
    """Stop before loading anything if a CSV's columns differ from the schema."""
    bad = [t for t in TABLES if expected_columns(t) != actual_columns(t)]
    if bad:
        print("STOP: column mismatch in", bad, "- run src/check_columns.py for details")
        sys.exit(1)
    print("Column check passed for all tables")


def normalise_csv(table, out_path):
    """Rewrite data/raw/<table>.csv with standard CSV quoting so BigQuery can read every row.
    Returns the number of data rows (header not counted)."""
    rows = 0
    with open(f"data/raw/{table}.csv", encoding="utf-8-sig", newline="") as src, \
         open(out_path, "w", encoding="utf-8", newline="") as dst:
        writer = csv.writer(dst, lineterminator="\n")
        for row in csv.reader(src):
            writer.writerow(row)
            rows += 1
    return rows - 1  # minus the header line


def load_table(client, table, tmpdir):
    """Load one table. Returns True if BigQuery ends up with the same row count as the file."""
    clean_path = Path(tmpdir) / f"{table}.csv"
    file_rows = normalise_csv(table, clean_path)

    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.CSV,
        skip_leading_rows=1,
        schema=[bigquery.SchemaField(name, "STRING") for name in expected_columns(table)],
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
        max_bad_records=0,
    )
    table_id = f"{PROJECT}.{DATASET}.{table}"
    with open(clean_path, "rb") as f:
        job = client.load_table_from_file(f, table_id, job_config=job_config, location=LOCATION)
    job.result()  # wait for the load; raises an error if it failed

    bq_rows = client.get_table(table_id).num_rows
    ok = bq_rows == file_rows
    label = "OK" if ok else "MISMATCH"
    print(f"{label:<9}{table}: file {file_rows:,} rows, BigQuery {bq_rows:,} rows")
    return ok


def main():
    check_all_columns()
    client = bigquery.Client(project=PROJECT)
    all_ok = True
    with tempfile.TemporaryDirectory() as tmpdir:
        for table in TABLES:
            all_ok = load_table(client, table, tmpdir) and all_ok
    sys.exit(0 if all_ok else 1)


if __name__ == "__main__":
    main()