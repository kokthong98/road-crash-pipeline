-- =====================================================================
-- clean/crash.sql  (version 1: location + conditions)
-- =====================================================================
-- WHAT THIS DOES
--   Builds the clean table: exactly ONE ROW PER CRASH, with the important columns of the
--   staged tables joined in. Anyone can now query this one table without writing joins.
--
-- INPUT   crash_staging.stg_accident, stg_node, stg_road_surface_cond, stg_atmospheric_cond
-- OUTPUT  crash_clean.crash    (create the dataset crash_clean first, region australia-southeast2)
--
-- THE RULE THAT PREVENTS FAN-OUT
--   Before joining a table that can have several rows per crash, reduce it to ONE row per crash.
--   Otherwise the join multiplies rows and every count doubles (we saw this with node).
--   - stg_node already has one row per crash.
--   - surface and weather can have several conditions per crash. We keep the first one
--     (sequence 0) as the "main" condition and add a flag saying if more than one was recorded.
--     (The same pair can appear in either order, e.g. Wet + Dry / Dry + Wet, so SEQ does not
--      truly mean "main"; the flag lets users handle those crashes carefully.)
--
-- LEFT JOIN everywhere, starting from stg_accident, so no crash can disappear.
--   Crashes with no location row get NULL location columns (has_location = FALSE).
--
-- EXPECTED RESULT (see checks/crash_checks.sql)
--   202,297 rows = 202,297 distinct crashes; no_location 1,294; no_surface 1; no_weather 0;
--   surface_multiple 1,073; weather_multiple 2,525.
-- =====================================================================

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_clean.crash` AS

-- Step 1: one surface condition per crash (the first), plus a flag for "more than one".
WITH surface AS (
  SELECT accident_no, surface_cond_desc AS surface_main, n_conditions > 1 AS surface_multiple
  FROM (
    SELECT accident_no, surface_cond_desc,
           -- number each crash's conditions 1, 2, 3 in sequence order
           ROW_NUMBER() OVER (PARTITION BY accident_no ORDER BY surface_cond_seq) AS rn,
           -- how many conditions this crash has (counts without collapsing the rows)
           COUNT(*)     OVER (PARTITION BY accident_no)                           AS n_conditions
    FROM `road-crash-pipeline.crash_staging.stg_road_surface_cond`
  )
  WHERE rn = 1          -- keep only the first condition of each crash
),

-- Step 2: the same for weather.
weather AS (
  SELECT accident_no, atmosph_cond_desc AS weather_main, n_conditions > 1 AS weather_multiple
  FROM (
    SELECT accident_no, atmosph_cond_desc,
           ROW_NUMBER() OVER (PARTITION BY accident_no ORDER BY atmosph_cond_seq) AS rn,
           COUNT(*)     OVER (PARTITION BY accident_no)                            AS n_conditions
    FROM `road-crash-pipeline.crash_staging.stg_atmospheric_cond`
  )
  WHERE rn = 1
)

-- Step 3: start from the crash table and attach everything else.
SELECT
  a.*,                                                  -- all columns of stg_accident
  n.lga_name, n.postcode, n.latitude, n.longitude,      -- location (use lga_name for area comparisons)
  n.deg_urban_name, n.deg_urban_conflict,               -- urban/rural label + warning flag
  n.accident_no IS NOT NULL AS has_location,            -- FALSE for the 1,294 crashes with no node row
  s.surface_main, s.surface_multiple,
  w.weather_main, w.weather_multiple
FROM `road-crash-pipeline.crash_staging.stg_accident` a
LEFT JOIN `road-crash-pipeline.crash_staging.stg_node` n ON a.accident_no = n.accident_no
LEFT JOIN surface s ON a.accident_no = s.accident_no
LEFT JOIN weather w ON a.accident_no = w.accident_no;
