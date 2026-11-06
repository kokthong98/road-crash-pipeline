-- assertions/reconciliation.sql
-- Totals must agree between tables and between layers.
SELECT 'deaths: person fatalities = deaths summed in accident' AS check_name,
  (SELECT COUNTIF(inj_level = 1) FROM `road-crash-pipeline.crash_staging.stg_person`)
  = (SELECT SUM(no_persons_killed) FROM `road-crash-pipeline.crash_staging.stg_accident`) AS passed
UNION ALL SELECT 'deaths: clean crash = stg_accident',
  (SELECT SUM(no_persons_killed) FROM `road-crash-pipeline.crash_clean.crash`)
  = (SELECT SUM(no_persons_killed) FROM `road-crash-pipeline.crash_staging.stg_accident`);
