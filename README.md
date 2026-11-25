# Victorian Road Crash Pipeline

A data pipeline on Google BigQuery for Victorian road crash open data (about 202,000 crashes,
2012-01-01 to 2026-02-28). Seven CSV tables are loaded untouched into a raw layer, cleaned
table by table in a staging layer, joined into one row per crash, and tested at every step.

## Status

**Complete.** The pipeline loads raw Victorian road crash data into BigQuery,
maps codes to meanings in reference tables, builds staging tables, and
produces one clean table for analysis. 22 automated checks (row counts,
unique keys, reconciliation, code and date checks, person and vehicle
checks) run on every build, and Airflow in Docker schedules the whole thing
monthly.

## What it powers

The clean table feeds a second project, an AI assistant that answers
questions about the data in plain English using text-to-SQL and RAG:
[road-crash-ai-assistant](https://github.com/kokthong98/road-crash-ai-assistant)


## Architecture

```
CSV files ──► column check ──► crash_raw ──► crash_staging ──► crash_clean.crash ──► assertions
 (7 tables)   (names + order)   as received    typed, tidy,      one row per crash    19 pass/fail
                                (all text)     words for codes                        checks
                      src/load_raw.py                src/run_sql.py
```

| Layer | Dataset | What it holds |
|---|---|---|
| Raw | `crash_raw` | the CSVs exactly as received, all columns as text |
| Staging | `crash_staging` | one table per source table: proper types, tidy names, special values set to NULL, code lookups |
| Clean | `crash_clean` | `crash`: one row per crash with location, road surface and weather joined in |

## Data source

Victoria road crash data, Victorian Government open data (Transport Victoria):
https://opendata.transport.vic.gov.au/dataset/victoria-road-crash-data

Licensed under Creative Commons Attribution (CC BY 4.0); check the dataset page for the exact
attribution wording. The CSV files are not included in this repository.

## How to run

Prerequisites: Python 3.13, a Google Cloud project with BigQuery, and the datasets `crash_raw`,
`crash_staging` and `crash_clean` created in region `australia-southeast2`.
The project ID and region are set at the top of each script.

```
python3 -m venv .venv && source .venv/bin/activate
pip install google-cloud-bigquery requests
gcloud auth application-default login        # one-time login, no keys in the code
# put the CSV files in data/raw/
python3 src/load_raw.py && python3 src/run_sql.py
```

- `src/check_columns.py` compares each CSV's column names and order with `schemas/`.
  BigQuery loads columns by position, so a renamed or reordered column would otherwise load silently wrong.
- `src/load_raw.py` runs the column check, loads the tables, and compares row counts (file vs BigQuery).
- `src/run_sql.py` builds `reference`, `staging` and `clean` in order, then runs the assertions.
  Each script exits with code 1 on failure, so a scheduler can stop and alert.
- Queries are capped at 1 GB billed, so a mistake fails instead of costing money.

## Data quality findings

- **Duplicated locations:** the location table (`node`) has about two rows per crash, mostly exact copies.
  About 3,150 crashes had labels that conflicted only in the urban/rural field. Staging keeps one row per crash
  and flags the conflicts. 1,294 crashes have no location row (kept with a `has_location` flag).
- **Malformed CSV row:** one vehicle row has broken quote escaping that BigQuery rejects. The loader rewrites
  every file with standard CSV quoting, so the row is kept instead of dropped.
- **Special codes that look like real values:** speed zones 777, 888 and 999 are not speeds; vehicle year has
  31,386 zeros and one 3001. These become NULL, with the meaning kept in a note column where one exists.
- **Codes without words:** light condition, severity and others are translated through lookup tables
  built from the data dictionary.
- **Partial year:** 2026 holds only 228 crashes because recent records are incomplete, so it should be excluded
  or labelled in any year-by-year comparison.
- **Reconciliation:** 3,642 fatalities counted from the person table equal the deaths summed in the crash table.

## Scheduling with Airflow (Docker)

`airflow/` holds Airflow's official Docker Compose setup (version 3.2.0), edited to share this project folder and the
Google login read-only, to switch off the example DAGs, and to open the web page on localhost only.
The DAG `airflow/dags/road_crash_monthly.py` runs `load_raw.py`, then `run_sql.py`, at 03:00 UTC on the 1st of every month.
A failed task is retried once, only one run is allowed at a time, and the second task does not start if the first fails
(a script that exits with code 1 means failure).

```
cd airflow
docker compose up airflow-init     # first time only
docker compose up -d
# web page: http://localhost:8080 (local only)
```

Known limits of this learning setup: the BigQuery package is installed when the containers start (a custom image is the
proper way); the containers use my own Google login (a production pipeline would use a service account with minimal
permissions); the CSV files are placed in `data/raw/` by hand.

## Design decisions

- Raw is loaded as text and never edited, so any layer can be rebuilt from it.
- Staging does tidying only. Joins happen in the clean layer, after every child table is reduced to one row per crash,
  to avoid row multiplication.
- Where a crash has several road-surface or weather records, the first is kept as the main one and a flag
  records that more than one existed.
- Assertions compare layers with each other (no hard-coded totals), so they still work when the data grows.
- `WRITE_TRUNCATE` on load, so re-running never duplicates rows.

## Project structure

```
src/        Python scripts (column check, raw load, SQL runner)
sql/        reference/  staging/  clean/  assertions/  checks/  exploration/  analysis/
schemas/    expected columns for each raw table
docs/       data notes and findings
```

## Roadmap

- [x] Airflow DAG (in Docker) runs the load and the SQL monthly
- [ ] Failure alerts (for example email) and automatic download of the monthly CSVs
- [ ] Person and vehicle summaries per crash in the clean layer
- [ ] Dashboard (crashes by year, severity, conditions; Geelong vs Victoria)
- [ ] `requirements.txt`, and retire the old manual check files in `sql/checks/`
