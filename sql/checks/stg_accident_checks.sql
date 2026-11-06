-- checks/stg_accident_checks.sql
-- Expected: total_rows = crashes = 202,297; no_datetime = 0; no_light_words = 0; no_severity_words = 0.
-- no_speed = 15,169 = 13,411 (999) + 1,354 (888) + 404 (777), all from special codes.
SELECT
  COUNT(*)                                AS total_rows,
  COUNT(DISTINCT accident_no)             AS crashes,
  COUNTIF(accident_datetime IS NULL)      AS no_datetime,
  COUNTIF(speed_limit_kmh IS NULL)        AS no_speed,
  COUNTIF(light_desc IS NULL)             AS no_light_words,
  COUNTIF(severity_desc IS NULL)          AS no_severity_words
FROM `road-crash-pipeline.crash_staging.stg_accident`;
