-- =====================================================================
-- clean/crash.sql  (version 2: location + conditions + person/vehicle summaries)
-- =====================================================================
-- WHAT THIS DOES
--   Builds the clean table: exactly ONE ROW PER CRASH, with the important columns of the
--   staged tables joined in. Anyone can now query this one table without writing joins.
--
-- INPUT   crash_staging.stg_accident, stg_node, stg_road_surface_cond, stg_atmospheric_cond,
--         stg_person, stg_vehicle
-- OUTPUT  crash_clean.crash    (create the dataset crash_clean first, region australia-southeast2)
--
-- THE RULE THAT PREVENTS FAN-OUT
--   Before joining a table that can have several rows per crash, reduce it to ONE row per crash.
--   Otherwise the join multiplies rows and every count doubles (we saw this with node).
--   - stg_node already has one row per crash.
--   - surface and weather can have several conditions per crash. We keep the first one
--     (sequence 0) as the "main" condition and add a flag saying if more than one was recorded.
--   - person and vehicle have many rows per crash, so they are summarised with GROUP BY
--     (counts and yes/no flags) before joining.
--
-- LEFT JOIN everywhere, starting from stg_accident, so no crash can disappear.
--   Crashes with no person/vehicle rows get NULL for the *_involved flags (= unknown),
--   and 0 for persons_listed / vehicles_listed.
-- =====================================================================

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_clean.crash` AS

-- Step 1: one surface condition per crash (the first), plus a flag for "more than one".
WITH surface AS (
  SELECT accident_no, surface_cond_desc AS surface_main, n_conditions > 1 AS surface_multiple
  FROM (
    SELECT accident_no, surface_cond_desc,
           ROW_NUMBER() OVER (PARTITION BY accident_no ORDER BY surface_cond_seq) AS rn,
           COUNT(*)     OVER (PARTITION BY accident_no)                           AS n_conditions
    FROM `road-crash-pipeline.crash_staging.stg_road_surface_cond`
  )
  WHERE rn = 1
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
),

-- Step 3: one row per crash from the person table.
-- Codes: 1 pedestrian, 6 cyclist, 4/5 motorcyclist (rider/pillion), 16 e-scooter.
person_summary AS (
  SELECT accident_no,
         COUNT(*) AS persons_listed,
         COUNTIF(road_user_type_code = '1') > 0 AS pedestrian_involved,
         COUNTIF(road_user_type_code = '6') > 0 AS cyclist_involved,
         COUNTIF(road_user_type_code IN ('4','5')) > 0 AS motorcyclist_involved,
         COUNTIF(road_user_type_code = '16') > 0 AS e_scooter_involved
  FROM `road-crash-pipeline.crash_staging.stg_person`
  GROUP BY accident_no
),

-- Step 4: one row per crash from the vehicle table.
-- Codes: 10/12 motorcycle; heavy = 72 plus prime movers 60, 61, 62, 63, 06.
vehicle_summary AS (
  SELECT accident_no,
         COUNT(*) AS vehicles_listed,
         COUNTIF(vehicle_type_code IN ('10','12')) > 0 AS motorcycle_involved,
         COUNTIF(vehicle_type_code IN ('60','61','62','63','06','72')) > 0 AS heavy_vehicle_involved
  FROM `road-crash-pipeline.crash_staging.stg_vehicle`
  GROUP BY accident_no
)

-- Step 5: start from the crash table and attach everything else.
SELECT
  a.*,
  n.lga_name, n.postcode, n.latitude, n.longitude,
  n.deg_urban_name, n.deg_urban_conflict,
  n.accident_no IS NOT NULL AS has_location,
  s.surface_main, s.surface_multiple,
  w.weather_main, w.weather_multiple,
  COALESCE(p.persons_listed, 0)  AS persons_listed,
  p.pedestrian_involved, p.cyclist_involved,
  p.motorcyclist_involved, p.e_scooter_involved,
  COALESCE(v.vehicles_listed, 0) AS vehicles_listed,
  v.motorcycle_involved, v.heavy_vehicle_involved
FROM `road-crash-pipeline.crash_staging.stg_accident` a
LEFT JOIN `road-crash-pipeline.crash_staging.stg_node` n ON a.accident_no = n.accident_no
LEFT JOIN surface s ON a.accident_no = s.accident_no
LEFT JOIN weather w ON a.accident_no = w.accident_no
LEFT JOIN person_summary p ON a.accident_no = p.accident_no
LEFT JOIN vehicle_summary v ON a.accident_no = v.accident_no;