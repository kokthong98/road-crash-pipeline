-- analysis/crashes_by_severity.sql
-- Crashes per severity. Expected: Other injury 126,480; Serious injury 72,427; Fatal 3,386; Non-injury 4.
SELECT severity_desc, COUNT(*) AS crashes
FROM `road-crash-pipeline.crash_staging.stg_accident`
GROUP BY severity_desc
ORDER BY crashes DESC;
