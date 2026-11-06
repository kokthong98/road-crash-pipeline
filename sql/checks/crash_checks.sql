-- checks/crash_checks.sql
-- Run after clean/crash.sql.

-- 1. Row counts. Expected: total_rows = crashes = 202,297; no_location 1,294; no_surface 1;
--    surface_multiple 1,073; no_weather 0; weather_multiple 2,525.
SELECT
  COUNT(*)                         AS total_rows,
  COUNT(DISTINCT accident_no)      AS crashes,
  COUNTIF(NOT has_location)        AS no_location,
  COUNTIF(surface_main IS NULL)    AS no_surface,
  COUNTIF(surface_multiple)        AS surface_multiple,
  COUNTIF(weather_main IS NULL)    AS no_weather,
  COUNTIF(weather_multiple)        AS weather_multiple
FROM `road-crash-pipeline.crash_clean.crash`;

-- 2. Duplicate finder. Expected: no rows. If it returns rows, those crashes were multiplied by a join.
SELECT accident_no, COUNT(*) AS n
FROM `road-crash-pipeline.crash_clean.crash`
GROUP BY accident_no
HAVING COUNT(*) > 1
LIMIT 10;

-- 3. Totals must still reconcile with staging. Expected: both 3,642.
SELECT
  (SELECT SUM(no_persons_killed) FROM `road-crash-pipeline.crash_clean.crash`)         AS deaths_in_clean,
  (SELECT SUM(no_persons_killed) FROM `road-crash-pipeline.crash_staging.stg_accident`) AS deaths_in_staging;
