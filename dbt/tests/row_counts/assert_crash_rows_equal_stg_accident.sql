-- tests/row_counts/assert_crash_rows_equal_stg_accident.sql
-- Replaces sql/assertions/row_counts.sql: 'clean crash rows = stg_accident rows'
-- The clean table must have exactly one row per staged crash: the LEFT JOINs
-- must not lose crashes, and the per-crash summaries must not multiply rows.
-- Returns one row (both counts) only if they differ. Zero rows = pass.

WITH counts AS (
  SELECT
    (SELECT COUNT(*) FROM {{ ref('crash') }})          AS clean_rows,
    (SELECT COUNT(*) FROM {{ ref('stg_accident') }})   AS staging_rows
)
SELECT * FROM counts
WHERE clean_rows != staging_rows
