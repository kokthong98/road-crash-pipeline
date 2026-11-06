-- exploration/node_investigation.sql
-- How the node (location) duplicates were investigated, step by step.

-- 1. Raw node has far more rows than crashes. Joining it to accident doubles the rows (fan-out).
-- Result: rows_after_join 408,704; crashes 202,297; rows_with_no_node 1,294.
SELECT
  COUNT(*) AS rows_after_join,
  COUNT(DISTINCT a.accident_no) AS crashes,
  COUNTIF(n.accident_no IS NULL) AS rows_with_no_node
FROM `road-crash-pipeline.crash_raw.accident` a
LEFT JOIN `road-crash-pipeline.crash_raw.node` n
  ON a.accident_no = n.accident_no;

-- 2. Remove exact copies. Result: 204,160 rows for 201,003 crashes (407,410 raw rows).
SELECT COUNT(*) AS rows_after_distinct, COUNT(DISTINCT ACCIDENT_NO) AS crashes
FROM (SELECT DISTINCT * FROM `road-crash-pipeline.crash_raw.node`);

-- 3. How many rows per crash remain after removing copies? (1, 2 or 3)
SELECT n_rows, COUNT(*) AS crashes
FROM (
  SELECT ACCIDENT_NO, COUNT(*) AS n_rows
  FROM (SELECT DISTINCT * FROM `road-crash-pipeline.crash_raw.node`)
  GROUP BY ACCIDENT_NO
)
GROUP BY n_rows ORDER BY n_rows;

-- 4. Look at the remaining multi-row crashes: they differ only in DEG_URBAN_NAME
--    (e.g. MELBOURNE_CBD vs MELB_URBAN; RURAL_VICTORIA vs TOWNS).
WITH d AS (SELECT DISTINCT * FROM `road-crash-pipeline.crash_raw.node`)
SELECT *
FROM d
WHERE ACCIDENT_NO IN (SELECT ACCIDENT_NO FROM d GROUP BY ACCIDENT_NO HAVING COUNT(*) > 1)
ORDER BY ACCIDENT_NO
LIMIT 12;

-- 5. Confirm nothing else differs. Result: 0 crashes, so only DEG_URBAN_NAME conflicts.
SELECT COUNT(*) AS crashes_with_other_differences
FROM (
  SELECT ACCIDENT_NO
  FROM (
    SELECT DISTINCT ACCIDENT_NO, NODE_ID, NODE_TYPE, LGA_NAME, LATITUDE, LONGITUDE, POSTCODE_CRASH
    FROM `road-crash-pipeline.crash_raw.node`
  )
  GROUP BY ACCIDENT_NO
  HAVING COUNT(*) > 1
);
