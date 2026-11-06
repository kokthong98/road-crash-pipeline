-- staging/stg_node.sql
-- Staging for the crash location table.
-- Problem: raw node has ~2 rows per crash (407,410 rows for 201,003 crashes).
--   Most are exact copies; ~3,150 crashes still had 2-3 rows that differ only in DEG_URBAN_NAME.
-- Fix: GROUP BY crash -> one row per crash. MIN() picks one value in a repeatable way
--   (alphabetically first). deg_urban_conflict flags crashes that had more than one label.
-- Result: 201,003 rows, 3,148 flagged. Use lga_name (no conflicts) for area comparisons.
-- 1,294 crashes have no node row at all; they come back via LEFT JOIN from accident.

CREATE OR REPLACE TABLE `road-crash-pipeline.crash_staging.stg_node` AS
SELECT
  ACCIDENT_NO                          AS accident_no,
  MIN(SAFE_CAST(NODE_ID AS INT64))     AS node_id,
  MIN(NODE_TYPE)                       AS node_type,
  MIN(LGA_NAME)                        AS lga_name,
  MIN(SAFE_CAST(LATITUDE AS FLOAT64))  AS latitude,
  MIN(SAFE_CAST(LONGITUDE AS FLOAT64)) AS longitude,
  MIN(POSTCODE_CRASH)                  AS postcode,
  MIN(DEG_URBAN_NAME)                  AS deg_urban_name,
  COUNT(DISTINCT DEG_URBAN_NAME) > 1   AS deg_urban_conflict
FROM `road-crash-pipeline.crash_raw.node`
GROUP BY ACCIDENT_NO;
