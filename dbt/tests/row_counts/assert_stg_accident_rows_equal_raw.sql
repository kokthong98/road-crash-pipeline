-- tests/row_counts/assert_stg_accident_rows_equal_raw.sql
-- Replaces sql/assertions/row_counts.sql: 'stg_accident rows = raw accident rows'
-- Staging must keep every raw row: nothing lost, nothing doubled.
-- Returns one row (both counts) only if they differ. Zero rows = pass.

WITH counts AS (
  SELECT
    (SELECT COUNT(*) FROM {{ ref('stg_accident') }})               AS staging_rows,
    (SELECT COUNT(*) FROM {{ source('crash_raw', 'accident') }})   AS raw_rows
)
SELECT * FROM counts
WHERE staging_rows != raw_rows
