-- tests/person_vehicle_summary/assert_vehicles_listed_total_equal_stg_vehicle.sql
-- Replaces sql/assertions/person_vehicle_summary.sql: 'vehicle_summary_total_matches_stg_vehicle'
-- vehicles_listed in the clean table counts the vehicle rows of each crash.
-- Added up over all crashes, it must equal the number of rows in stg_vehicle
-- (no vehicle lost or counted twice by the summary and join).
-- Returns one row (both totals) only if they differ. Zero rows = pass.

WITH totals AS (
  SELECT
    (SELECT SUM(vehicles_listed) FROM {{ ref('crash') }})       AS vehicles_listed_total,
    (SELECT COUNT(*)             FROM {{ ref('stg_vehicle') }}) AS stg_vehicle_rows
)
SELECT * FROM totals
WHERE vehicles_listed_total IS DISTINCT FROM stg_vehicle_rows
