# airflow/dags/road_crash_monthly.py
# The DAG: which tasks run, in what order, and when.
# Task 1 loads the raw CSVs into BigQuery (src/load_raw.py).
# Task 2 builds reference, staging and clean tables, then runs the 19 assertions (src/run_sql.py).
# Task 2 only runs if task 1 succeeded (exit code 0). A failed task is retried once, then shown red.
# The project folder is shared into the containers at /opt/airflow/project (see docker-compose.yaml).

from datetime import datetime, timedelta

from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG

PROJECT = "/opt/airflow/project"

with DAG(
    dag_id="road_crash_monthly",
    description="Load raw crash CSVs into BigQuery, then build the layers and run the checks",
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

    run_sql = BashOperator(
        task_id="run_sql",
        bash_command=f"cd {PROJECT} && python3 src/run_sql.py",
    )

    load_raw >> run_sql              # ">>" means "then": run_sql starts only after load_raw succeeds