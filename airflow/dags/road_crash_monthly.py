# airflow/dags/road_crash_monthly.py
# The DAG: which tasks run, in what order, and when.
# Task 1 loads the raw CSVs into BigQuery (src/load_raw.py).
# Task 2 runs dbt (dbt build --target prod): it loads the lookup tables, builds the staging and
#   clean tables in dependency order, and runs the 22 tests right after the table each one checks.
#   If a test fails, dbt skips the tables built from that table and exits with code 1.
# Task 2 only runs if task 1 succeeded (exit code 0). A failed task is retried once, then shown red.
# The project folder is shared into the containers at /opt/airflow/project (see docker-compose.yaml).
# It is read-only, so dbt is told to write its working files to /tmp instead.

from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

PROJECT = "/opt/airflow/project"
DBT = "/opt/dbt-venv/bin/dbt"         # dbt's own Python environment, built into the image (airflow/Dockerfile)
DBT_DIR = f"{PROJECT}/dbt"            # where dbt_project.yml and profiles.yml live

with DAG(
    dag_id="road_crash_monthly",
    description="Load raw crash CSVs into BigQuery, then build the layers and run the tests with dbt",
    schedule="0 3 1 * *",            # minute 0, hour 3, day 1, every month (times are UTC)
    start_date=datetime(2026, 11, 1),
    catchup=False,                   # do not run months that were missed in the past
    max_active_runs=1,               # never let two runs overlap
    default_args={"retries": 1, "retry_delay": timedelta(minutes=5)},
    tags=["road-crash"],
) as dag:

    load_raw = BashOperator(
        task_id="load_raw",
        bash_command=f"cd {PROJECT} && python3 src/load_raw.py",
    )

    dbt_build = BashOperator(
        task_id="dbt_build",
        bash_command=f"{DBT} build --target prod --project-dir {DBT_DIR} --profiles-dir {DBT_DIR}",
        env={
            "DBT_TARGET_PATH": "/tmp/dbt/target",           # compiled SQL goes here, not into the read-only project
            "DBT_LOG_PATH": "/tmp/dbt/logs",                # dbt.log goes here
            "DBT_SEND_ANONYMOUS_USAGE_STATS": "false",      # no usage stats, so dbt doesn't try to write .user.yml
        },
        append_env=True,             # keep the container's other settings, e.g. GOOGLE_APPLICATION_CREDENTIALS
    )

    load_raw >> dbt_build            # ">>" means "then": dbt_build starts only after load_raw succeeds
