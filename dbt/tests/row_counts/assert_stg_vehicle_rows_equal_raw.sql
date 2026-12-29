-- tests/row_counts/assert_stg_vehicle_rows_equal_raw.sql
-- Replaces sql/assertions/row_counts.sql: 'stg_vehicle rows = raw vehicle rows'
-- Staging must keep every raw row: nothing lost, nothing doubled.
-- Returns one row (both counts) only if they differ. Zero rows = pass.

WITH counts AS (
  SELECT
    (SELECT COUNT(*) FROM {{ ref('stg_vehicle') }})               AS staging_rows,
    (SELECT COUNT(*) FROM {{ source('crash_raw', 'vehicle') }})   AS raw_rows
)
SELECT * FROM counts
WHERE staging_rows != raw_rows
