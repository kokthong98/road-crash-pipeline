-- staging/stg_road_surface_cond.sql
-- Staging for road surface conditions (Dry, Wet, ...).
-- One row = one surface condition recorded for a crash. Key = accident_no + surface_cond_seq.
-- Most crashes have 1 row; ~1,070 crashes have 2. The extra rows are DIFFERENT conditions (not copies),
-- so all rows are kept here. Choosing one condition per crash is a decision for the clean layer.
-- The raw file already has the words (SURFACE_COND_DESC), so no lookup table is needed.
-- SURFACE_COND_SEQ is the order of the conditions within a crash (0 = first); text -> number.
-- Expected: 203,374 rows = 203,374 distinct keys, covering 202,296 crashes
-- (one crash in accident has no surface record; it is kept later via LEFT JOIN).

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.stg_road_surface_cond` AS
SELECT
  ACCIDENT_NO                          AS accident_no,
  SURFACE_COND                         AS surface_cond_code,
  SURFACE_COND_DESC                    AS surface_cond_desc,
  SAFE_CAST(SURFACE_COND_SEQ AS INT64) AS surface_cond_seq
FROM `road-crash-pipeline.crash_raw.road_surface_cond`;
