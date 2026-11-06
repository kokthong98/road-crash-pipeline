-- checks/stg_node_checks.sql
-- Expected: total_rows = crashes = 201,003; conflicts = 3,148.
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT accident_no) AS crashes,
  COUNTIF(deg_urban_conflict) AS conflicts
FROM `road-crash-pipeline.crash_staging.stg_node`;

-- Fan-out check: joining accident to the staged node table must keep 202,297 rows.
-- Expected: rows_after_join = 202,297; no_node = 1,294.
SELECT
  COUNT(*) AS rows_after_join,
  COUNTIF(n.accident_no IS NULL) AS no_node
FROM `road-crash-pipeline.crash_staging.stg_accident` a
LEFT JOIN `road-crash-pipeline.crash_staging.stg_node` n
  ON a.accident_no = n.accident_no;
