-- assertions/row_counts.sql
-- Nothing lost, nothing doubled: each staging table must have as many rows as its raw table,
-- and the clean table must have one row per staged crash.
-- Returns one row per check: check_name, passed (TRUE = good). No hard-coded numbers,
-- so it still works when next month's data has a different size.
SELECT 'stg_accident rows = raw accident rows' AS check_name,
  (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_accident`)
  = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_raw.accident`) AS passed
UNION ALL SELECT 'stg_person rows = raw person rows',
  (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_person`)
  = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_raw.person`)
UNION ALL SELECT 'stg_vehicle rows = raw vehicle rows',
  (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_vehicle`)
  = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_raw.vehicle`)
UNION ALL SELECT 'stg_road_surface_cond rows = raw road_surface_cond rows',
  (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_road_surface_cond`)
  = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_raw.road_surface_cond`)
UNION ALL SELECT 'stg_atmospheric_cond rows = raw atmospheric_cond rows',
  (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_atmospheric_cond`)
  = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_raw.atmospheric_cond`)
UNION ALL SELECT 'stg_node rows = distinct crashes in raw node',
  (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_node`)
  = (SELECT COUNT(DISTINCT ACCIDENT_NO) FROM `road-crash-pipeline.crash_raw.node`)
UNION ALL SELECT 'clean crash rows = stg_accident rows',
  (SELECT COUNT(*) FROM `road-crash-pipeline.crash_clean.crash`)
  = (SELECT COUNT(*) FROM `road-crash-pipeline.crash_staging.stg_accident`);
