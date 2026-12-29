-- tests/reconciliation/assert_deaths_person_equal_accident.sql
-- Replaces sql/assertions/reconciliation.sql: 'deaths: person fatalities = deaths summed in accident'
-- Two independent sources must agree on the number of deaths:
--   people with injury level 1 (killed) in the person table, and
--   NO_PERSONS_KILLED added up over all crashes in the accident table.
-- Returns one row (both totals) only if they differ. Zero rows = pass.

WITH totals AS (
  SELECT
    (SELECT COUNTIF(inj_level = 1)   FROM {{ ref('stg_person') }})   AS person_fatalities,
    (SELECT SUM(no_persons_killed)   FROM {{ ref('stg_accident') }}) AS accident_deaths
)
SELECT * FROM totals
WHERE person_fatalities IS DISTINCT FROM accident_deaths
