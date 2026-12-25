-- tests/person_vehicle_summary/assert_persons_listed_total_equal_stg_person.sql
-- Replaces sql/assertions/person_vehicle_summary.sql: 'person_summary_total_matches_stg_person'
-- persons_listed in the clean table counts the person rows of each crash.
-- Added up over all crashes, it must equal the number of rows in stg_person
-- (no person lost or counted twice by the summary and join).
-- Returns one row (both totals) only if they differ. Zero rows = pass.

WITH totals AS (
  SELECT
    (SELECT SUM(persons_listed) FROM {{ ref('crash') }})      AS persons_listed_total,
    (SELECT COUNT(*)            FROM {{ ref('stg_person') }}) AS stg_person_rows
)
SELECT * FROM totals
WHERE persons_listed_total IS DISTINCT FROM stg_person_rows
