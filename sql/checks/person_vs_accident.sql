-- checks/person_vs_accident.sql
-- Reconciliation: fatalities counted from person rows must equal deaths summed from accident rows.
-- Expected: both 3,642.
SELECT
  (SELECT COUNTIF(inj_level = 1) FROM `road-crash-pipeline.crash_staging.stg_person`) AS person_fatalities,
  (SELECT SUM(no_persons_killed) FROM `road-crash-pipeline.crash_staging.stg_accident`) AS accident_deaths;
