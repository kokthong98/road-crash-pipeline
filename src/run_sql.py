# =====================================================================
# src/run_sql.py
# =====================================================================
# WHAT THIS DOES
#   1. BUILD: runs the SQL files in order: reference -> staging -> clean.
#      (the order of folders matters; files inside a folder do not depend on each other)
#   2. TEST:  runs every file in sql/assertions/. Each returns rows of
#      (check_name, passed). Any passed = FALSE means the pipeline FAILED.
#   3. Exit code 0 if everything passed, 1 otherwise (Airflow reads this).
#
# HOW TO RUN  (from the project folder, with the .venv active)
#   python3 src/run_sql.py
#
# COST SAFETY
#   maximum_bytes_billed makes any query that would process more than 1 GB fail
#   instead of costing money. Our whole dataset is about 0.3 GB.
# =====================================================================

import sys
from pathlib import Path

from google.cloud import bigquery

PROJECT = "road-crash-pipeline"
LOCATION = "australia-southeast2"
MAX_BYTES = 1_000_000_000  # 1 GB

BUILD_FOLDERS = ["reference", "staging", "clean"]  # order matters
ASSERT_FOLDER = "assertions"


def run_file(client, path):
    """Run one SQL file in BigQuery and return its result rows.
    A file can hold several statements (BigQuery runs them as a script)."""
    config = bigquery.QueryJobConfig(maximum_bytes_billed=MAX_BYTES)
    job = client.query(path.read_text(), job_config=config, location=LOCATION)
    return list(job.result())  # waits for the job; raises an error if the SQL failed


def build(client):
    """Run the build files in order. Stop at the first error."""
    for folder in BUILD_FOLDERS:
        for path in sorted(Path("sql", folder).glob("*.sql")):
            try:
                run_file(client, path)
            except Exception as error:
                print(f"ERROR  {folder}/{path.name}: {error}")
                sys.exit(1)
            print(f"BUILT  {folder}/{path.name}")


def run_assertions(client):
    """Run every assertion file. Returns the number of failed checks."""
    failed = 0
    files = sorted(Path("sql", ASSERT_FOLDER).glob("*.sql"))
    if not files:
        print("WARNING: no assertion files found")
    for path in files:
        for row in run_file(client, path):
            passed = bool(row["passed"])
            failed += 0 if passed else 1
            print(f"{'PASS' if passed else 'FAIL'}   {path.name}: {row['check_name']}")
    return failed


def main():
    client = bigquery.Client(project=PROJECT)
    build(client)
    failed = run_assertions(client)
    if failed:
        print(f"\n{failed} check(s) FAILED")
        sys.exit(1)
    print("\nAll checks passed")
    sys.exit(0)


if __name__ == "__main__":
    main()
