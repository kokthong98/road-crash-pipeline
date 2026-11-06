-- checks/stg_conditions_checks.sql
-- Expected: surface 203,374 rows / 203,374 distinct keys / 202,296 crashes;
--           atmos   204,866 rows / 204,866 distinct keys / 202,297 crashes.
SELECT 'surface' AS tbl, COUNT(*) AS total_rows,
       COUNT(DISTINCT CONCAT(accident_no, '|', surface_cond_seq)) AS distinct_keys,
       COUNT(DISTINCT accident_no) AS crashes
FROM `road-crash-pipeline.crash_staging.stg_road_surface_cond`
UNION ALL
SELECT 'atmos', COUNT(*),
       COUNT(DISTINCT CONCAT(accident_no, '|', atmosph_cond_seq)),
       COUNT(DISTINCT accident_no)
FROM `road-crash-pipeline.crash_staging.stg_atmospheric_cond`;

-- Coverage: crashes in accident with no surface record. Expected: 1.
SELECT COUNT(*) AS crashes_without_surface
FROM `road-crash-pipeline.crash_staging.stg_accident` a
LEFT JOIN `road-crash-pipeline.crash_staging.stg_road_surface_cond` s
  ON a.accident_no = s.accident_no
WHERE s.accident_no IS NULL;
