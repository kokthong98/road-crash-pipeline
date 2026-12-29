-- tests/row_counts/assert_stg_road_surface_cond_rows_equal_raw.sql
-- Replaces sql/assertions/row_counts.sql: 'stg_road_surface_cond rows = raw road_surface_cond rows'
-- Staging must keep every raw row: nothing lost, nothing doubled.
-- Returns one row (both counts) only if they differ. Zero rows = pass.

WITH counts AS (
  SELECT
    (SELECT COUNT(*) FROM {{ ref('stg_road_surface_cond') }})               AS staging_rows,
    (SELECT COUNT(*) FROM {{ source('crash_raw', 'road_surface_cond') }})   AS raw_rows
)
SELECT * FROM counts
WHERE staging_rows != raw_rows
