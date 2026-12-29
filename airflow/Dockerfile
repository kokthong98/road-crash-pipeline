# airflow/Dockerfile
# The Airflow image for this project: the official image plus what our two tasks need.
# Built by `docker compose build` (see the build: line in docker-compose.yaml).
#
# 1. google-cloud-bigquery for src/load_raw.py, installed into Airflow's own Python.
#    (Before, this was installed at EVERY container start via _PIP_ADDITIONAL_REQUIREMENTS.)
# 2. dbt in its OWN virtual environment, /opt/dbt-venv, so dbt's pinned packages can never
#    clash with Airflow's. The DAG calls it as /opt/dbt-venv/bin/dbt.
# Versions match requirements.txt.

FROM apache/airflow:3.2.0

# 1. BigQuery client for the load task (as the airflow user, the way the Airflow docs recommend).
RUN pip install --no-cache-dir "apache-airflow==3.2.0" "google-cloud-bigquery==3.47.0"

# 2. dbt in a separate virtual environment (needs root to create a folder in /opt).
USER root
RUN python -m venv /opt/dbt-venv \
 && /opt/dbt-venv/bin/pip install --no-cache-dir "dbt-core==1.12.8" "dbt-bigquery==1.12.5" \
 && /opt/dbt-venv/bin/dbt --version
USER airflow
