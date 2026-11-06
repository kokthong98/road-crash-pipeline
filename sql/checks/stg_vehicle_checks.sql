-- checks/stg_vehicle_checks.sql
-- Run after staging/stg_vehicle.sql.
-- Expected: total_rows = distinct_keys = 369,180; year_null = 38,571 (7,184 blank + 31,386 zeros + 1);
--           damage_not_known = 27,233; occupants_null = 74.
SELECT
  COUNT(*)                                   AS total_rows,
  COUNT(DISTINCT CONCAT(accident_no, '|', vehicle_id)) AS distinct_keys,
  COUNTIF(vehicle_year_manuf IS NULL)        AS year_null,
  COUNTIF(level_of_damage_desc = 'Not known') AS damage_not_known,
  COUNTIF(total_no_occupants IS NULL)        AS occupants_null
FROM `road-crash-pipeline.crash_staging.stg_vehicle`;
