-- assertions/keys_unique.sql
-- Each table's key must identify exactly one row (no duplicates).
-- COUNT(*) = COUNT(DISTINCT key) is TRUE only when no key repeats.
SELECT 'stg_accident: accident_no unique' AS check_name,
  (SELECT COUNT(*) = COUNT(DISTINCT accident_no)
   FROM `road-crash-pipeline.crash_staging.stg_accident`) AS passed
UNION ALL SELECT 'stg_person: accident_no + person_id unique',
  (SELECT COUNT(*) = COUNT(DISTINCT CONCAT(accident_no, '|', person_id))
   FROM `road-crash-pipeline.crash_staging.stg_person`)
UNION ALL SELECT 'stg_vehicle: accident_no + vehicle_id unique',
  (SELECT COUNT(*) = COUNT(DISTINCT CONCAT(accident_no, '|', vehicle_id))
   FROM `road-crash-pipeline.crash_staging.stg_vehicle`)
UNION ALL SELECT 'stg_node: accident_no unique (one location per crash)',
  (SELECT COUNT(*) = COUNT(DISTINCT accident_no)
   FROM `road-crash-pipeline.crash_staging.stg_node`)
UNION ALL SELECT 'stg_road_surface_cond: accident_no + seq unique',
  (SELECT COUNT(*) = COUNT(DISTINCT CONCAT(accident_no, '|', surface_cond_seq))
   FROM `road-crash-pipeline.crash_staging.stg_road_surface_cond`)
UNION ALL SELECT 'stg_atmospheric_cond: accident_no + seq unique',
  (SELECT COUNT(*) = COUNT(DISTINCT CONCAT(accident_no, '|', atmosph_cond_seq))
   FROM `road-crash-pipeline.crash_staging.stg_atmospheric_cond`)
UNION ALL SELECT 'crash (clean): accident_no unique (one row per crash)',
  (SELECT COUNT(*) = COUNT(DISTINCT accident_no)
   FROM `road-crash-pipeline.crash_clean.crash`);
