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
The transformations and checks are a dbt project (dbt-bigquery) in `dbt/`.

## What it powers

The clean table feeds a second project, an AI assistant that answers
questions about the data in plain English using text-to-SQL and RAG:
[road-crash-ai-assistant](https://github.com/kokthong98/road-crash-ai-assistant)


## Architecture

```
CSV files ──► column check ──► crash_raw ──► crash_staging ──► crash_clean.crash
 (7 tables)   (names + order)   as received    typed, tidy,      one row per crash
                                (all text)     words for codes
             └──────── src/load_raw.py ───────┘└────────────── dbt build ──────────────┘
                                                seeds → staging → clean, with 22 tests
                                                run right after the table each checks
```

| Layer | Dataset | What it holds |
|---|---|---|
| Raw | `crash_raw` | the CSVs exactly as received, all columns as text |
| Staging | `crash_staging` | one table per source table: proper types, tidy names, special values set to NULL, code lookups; plus the lookup tables `ref_severity` and `ref_light_condition` (dbt seeds) |
| Clean | `crash_clean` | `crash`: one row per crash with location, road surface, weather and person/vehicle summaries joined in |

## Data source

Dataset: Victoria road crash data  
Publisher: Department of Transport and Planning  
Source: https://opendata.transport.vic.gov.au/dataset/victoria-road-crash-data  
Licence: Creative Commons Attribution 4.0 International (CC BY 4.0),
https://creativecommons.org/licenses/by/4.0/

The CSV files are not included in this repository. This project cleans and joins the data
(see Data quality findings); the results are my own and are not endorsed by the publisher.

## How to run

Prerequisites: Python 3.13, a Google Cloud project with BigQuery, and the dataset `crash_raw`
created in region `australia-southeast2` (dbt creates the others if they are missing).
The project ID and region are set at the top of each script and in `dbt/profiles.yml`.

```
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
gcloud auth application-default login        # one-time login, no keys in the code
# put the CSV files in data/raw/
python3 src/load_raw.py
cd dbt
dbt build --profiles-dir . --target dev      # try-out: writes to crash_staging_dbt / crash_clean_dbt
dbt build --profiles-dir . --target prod     # the real tables
```

If `pip install` stops with `CERTIFICATE_VERIFY_FAILED` (python.org Python on macOS), run
"Install Certificates.command" in the Python folder once, or prefix the command with
`SSL_CERT_FILE=$(python3 -c 'import certifi; print(certifi.where())')`.

- `src/check_columns.py` compares each CSV's column names and order with `schemas/`.
  BigQuery loads columns by position, so a renamed or reordered column would otherwise load silently wrong.
- `src/load_raw.py` runs the column check, loads the tables, and compares row counts (file vs BigQuery).
- `dbt/` holds the transformations: lookup tables as seeds, one staging model per source table,
  `models/clean/crash.sql`, and the 22 tests (`models/*/_*.yml` and `tests/`). `dbt build` works out
  the order from `ref()`, runs each table's tests right after building it, and skips the tables built
  from a table that failed a test.
- Two targets: `dev` (the default) writes to datasets ending in `_dbt`; `prod` writes to `crash_staging`
  and `crash_clean` (see `dbt/macros/generate_schema_name.sql`).
- `load_raw.py` and dbt both exit with code 1 on failure, so a scheduler can stop and alert.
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
The image is built from `airflow/Dockerfile`: the official image plus `google-cloud-bigquery` (for `load_raw.py`) and
dbt in its own virtual environment (`/opt/dbt-venv`), so dbt's packages cannot clash with Airflow's.
Leave `_PIP_ADDITIONAL_REQUIREMENTS` empty in `airflow/.env`.
The DAG `airflow/dags/road_crash_monthly.py` runs `load_raw.py`, then `dbt build --target prod`, at 03:00 UTC on the
1st of every month. A failed task is retried once, only one run is allowed at a time, and the second task does not start
if the first fails (exit code 1 means failure). Because the project folder is read-only inside the containers, dbt writes
its working files to `/tmp`.

```
cd airflow
docker compose build               # builds road-crash-airflow:3.2.0-dbt
docker compose up airflow-init     # first time only
docker compose up -d
# web page: http://localhost:8080 (local only)
```

Known limits of this learning setup: the containers use my own Google login (a production pipeline would use a service
account with minimal permissions); the CSV files are placed in `data/raw/` by hand.

## Design decisions

- Raw is loaded as text and never edited, so any layer can be rebuilt from it.
- Staging does tidying only. Joins happen in the clean layer, after every child table is reduced to one row per crash,
  to avoid row multiplication.
- Where a crash has several road-surface or weather records, the first is kept as the main one and a flag
  records that more than one existed.
- Tests compare layers with each other (no hard-coded totals), so they still work when the data grows.
- Each table is tested right after it is built. If a test fails, the tables built from it are skipped,
  so a bad staging table can't flow into the clean table.
- `WRITE_TRUNCATE` on load, so re-running never duplicates rows.

## Project structure

```
src/        Python scripts (column check, raw load)
dbt/        dbt project: seeds/  models/staging/  models/clean/  tests/  macros/
sql/        exploration/  analysis/   (ad-hoc queries, not part of the build)
airflow/    Docker Compose setup, Dockerfile, and the monthly DAG
schemas/    expected columns for each raw table
docs/       data notes and findings
```

## Roadmap

- [x] Airflow DAG (in Docker) runs the load and the SQL monthly
- [x] Transformations and checks in dbt, run by Airflow (custom image)
- [ ] Failure alerts (for example email) and automatic download of the monthly CSVs
- [x] Person and vehicle summaries per crash in the clean layer
- [ ] Dashboard (crashes by year, severity, conditions; Geelong vs Victoria)
- [x] `requirements.txt`, and retire the old manual check files in `sql/checks/`
