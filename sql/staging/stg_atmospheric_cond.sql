-- staging/stg_atmospheric_cond.sql
-- Staging for weather (atmospheric) conditions (Clear, Raining, ...).
-- One row = one weather condition recorded for a crash. Key = accident_no + atmosph_cond_seq.
-- Most crashes have 1 row; ~2,500 crashes have 2 or more. The extra rows are different conditions,
-- so all rows are kept here; the clean layer decides how to summarise them per crash.
-- The raw file already has the words (ATMOSPH_COND_DESC), so no lookup table is needed.
-- Expected: 204,866 rows = 204,866 distinct keys, covering all 202,297 crashes.

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.stg_atmospheric_cond` AS
SELECT
  ACCIDENT_NO                          AS accident_no,
  ATMOSPH_COND                         AS atmosph_cond_code,
  ATMOSPH_COND_DESC                    AS atmosph_cond_desc,
  SAFE_CAST(ATMOSPH_COND_SEQ AS INT64) AS atmosph_cond_seq
FROM `road-crash-pipeline.crash_raw.atmospheric_cond`;
