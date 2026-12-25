-- tests/generic/unique_combination.sql
-- A reusable test: the given columns TOGETHER must identify exactly one row.
-- Example: in stg_person, the same accident_no + person_id must never appear twice.
-- Like every dbt test, it returns the bad rows: each key that appears more than once.
-- Zero rows = pass.
-- Replaces the COUNT(*) = COUNT(DISTINCT CONCAT(...)) checks in sql/assertions/keys_unique.sql.

{% test unique_combination(model, columns) %}

SELECT
  {{ columns | join(', ') }},
  COUNT(*) AS n_rows
FROM {{ model }}
GROUP BY {{ columns | join(', ') }}
HAVING COUNT(*) > 1

{% endtest %}
