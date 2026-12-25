-- tests/person_vehicle_summary/assert_listed_counts_close_to_claimed.sql
-- Replaces sql/assertions/person_vehicle_summary.sql: 'listed_counts_close_to_claimed_counts'
-- The accident table says how many people and vehicles each crash had (no_persons, no_of_vehicles).
-- The clean table also counts the person and vehicle rows actually listed (persons_listed, vehicles_listed).
-- They should agree. A few crashes differ in the source data itself (10 known), so up to 0.1%
-- of crashes may differ; more than that means something went wrong.
-- Returns one row (the counts and the share) only if the share is above 0.1%. Zero rows = pass.

WITH summary AS (
  SELECT
    COUNTIF(persons_listed != no_persons OR vehicles_listed != no_of_vehicles) AS crashes_differing,
    COUNT(*)                                                                   AS total_crashes,
    SAFE_DIVIDE(
      COUNTIF(persons_listed != no_persons OR vehicles_listed != no_of_vehicles),
      COUNT(*))                                                                AS share_differing
  FROM {{ ref('crash') }}
)
SELECT * FROM summary
WHERE share_differing IS NULL      -- empty table: cannot check, so fail
   OR share_differing > 0.001
