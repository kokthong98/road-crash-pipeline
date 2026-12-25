-- tests/row_counts/assert_stg_node_rows_equal_raw_crashes.sql
-- Replaces sql/assertions/row_counts.sql: 'stg_node rows = distinct crashes in raw node'
-- Raw node has ~2 rows per crash; staging keeps exactly one per crash,
-- so staging rows must equal the number of distinct crashes in raw node.
-- Returns one row (both counts) only if they differ. Zero rows = pass.

WITH counts AS (
  SELECT
    (SELECT COUNT(*) FROM {{ ref('stg_node') }})                                AS staging_rows,
    (SELECT COUNT(DISTINCT ACCIDENT_NO) FROM {{ source('crash_raw', 'node') }}) AS raw_distinct_crashes
)
SELECT * FROM counts
WHERE staging_rows != raw_distinct_crashes
