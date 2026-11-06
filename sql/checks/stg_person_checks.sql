-- checks/stg_person_checks.sql
-- Expected: total_rows = distinct_keys = 472,364; no_vehicle = 18,926 (pedestrians);
-- no_inj_level = 0; belt_not_known = 130,821; sex_not_known = 16,979.
SELECT
  COUNT(*)                                   AS total_rows,
  COUNT(DISTINCT CONCAT(accident_no, '|', person_id)) AS distinct_keys,
  COUNTIF(vehicle_id IS NULL)                AS no_vehicle,
  COUNTIF(inj_level IS NULL)                 AS no_inj_level,
  COUNTIF(helmet_belt_desc = 'Not known')    AS belt_not_known,
  COUNTIF(sex_desc = 'Not known')            AS sex_not_known
FROM `road-crash-pipeline.crash_staging.stg_person`;
