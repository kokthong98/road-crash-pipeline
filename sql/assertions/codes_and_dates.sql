-- assertions/codes_and_dates.sql
-- Catches new or unexpected values in a future file:
--   a code that is not in our lookup tables would get NULL words,
--   a date that cannot be converted would become NULL.
SELECT 'every crash has severity words (no new severity code)' AS check_name,
  (SELECT COUNTIF(severity_desc IS NULL)
   FROM `road-crash-pipeline.crash_staging.stg_accident`) = 0 AS passed
UNION ALL SELECT 'every crash has light-condition words (no new light code)',
  (SELECT COUNTIF(light_desc IS NULL)
   FROM `road-crash-pipeline.crash_staging.stg_accident`) = 0
UNION ALL SELECT 'every crash has a valid date and time',
  (SELECT COUNTIF(accident_datetime IS NULL)
   FROM `road-crash-pipeline.crash_staging.stg_accident`) = 0;
