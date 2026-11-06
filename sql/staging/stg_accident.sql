-- staging/stg_accident.sql
-- Staging for the main crash table (one row per crash).
-- Raw columns are all text, so SAFE_CAST converts them (NULL instead of an error if a value fails).
-- Date + time are combined into one DATETIME.
-- SPEED_ZONE: 777 (other speed limit), 888 (camping grounds, off road) and 999 (not known)
--   are special codes, not speeds. Numeric speed is NULL for them and the meaning is kept in speed_zone_note.
-- Codes for light condition and severity are translated by joining the lookup tables.

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.stg_accident` AS
SELECT
  a.ACCIDENT_NO                                        AS accident_no,
  SAFE_CAST(CONCAT(a.ACCIDENT_DATE, ' ', a.ACCIDENT_TIME) AS DATETIME) AS accident_datetime,
  a.DAY_WEEK_DESC                                      AS day_name,
  a.ACCIDENT_TYPE_DESC                                 AS accident_type_desc,
  a.DCA_DESC                                           AS dca_desc,
  a.ROAD_GEOMETRY_DESC                                 AS road_geometry_desc,
  a.RMA                                                AS road_class,
  SAFE_CAST(a.NODE_ID AS INT64)                        AS node_id,
  SAFE_CAST(a.NO_OF_VEHICLES AS INT64)                 AS no_of_vehicles,
  SAFE_CAST(a.NO_PERSONS AS INT64)                     AS no_persons,
  SAFE_CAST(a.NO_PERSONS_KILLED AS INT64)              AS no_persons_killed,
  SAFE_CAST(a.NO_PERSONS_INJ_2 AS INT64)               AS no_persons_serious_inj,
  SAFE_CAST(a.NO_PERSONS_INJ_3 AS INT64)               AS no_persons_other_inj,
  SAFE_CAST(a.NO_PERSONS_NOT_INJ AS INT64)             AS no_persons_not_inj,
  a.LIGHT_CONDITION                                    AS light_code,
  l.light_desc,
  a.SEVERITY                                           AS severity_code,
  s.severity_desc,
  CASE WHEN a.SPEED_ZONE IN ('777', '888', '999') THEN NULL
       ELSE SAFE_CAST(a.SPEED_ZONE AS INT64) END       AS speed_limit_kmh,
  CASE a.SPEED_ZONE WHEN '777' THEN 'Other speed limit'
                    WHEN '888' THEN 'Camping grounds, off road'
                    WHEN '999' THEN 'Not known' END    AS speed_zone_note
FROM `road-crash-pipeline.crash_raw.accident` a
LEFT JOIN `road-crash-pipeline.crash_staging.ref_light_condition` l
  ON a.LIGHT_CONDITION = l.light_code
LEFT JOIN `road-crash-pipeline.crash_staging.ref_severity` s
  ON a.SEVERITY = s.severity_code;
