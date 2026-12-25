-- tests/reconciliation/assert_deaths_crash_equal_stg_accident.sql
-- Replaces sql/assertions/reconciliation.sql: 'deaths: clean crash = stg_accident'
-- Building the clean table must not change the death total (no lost or doubled crashes).
-- Returns one row (both totals) only if they differ. Zero rows = pass.

WITH totals AS (
  SELECT
    (SELECT SUM(no_persons_killed) FROM {{ ref('crash') }})        AS clean_deaths,
    (SELECT SUM(no_persons_killed) FROM {{ ref('stg_accident') }}) AS staging_deaths
)
SELECT * FROM totals
WHERE clean_deaths IS DISTINCT FROM staging_deaths
