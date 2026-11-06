-- analysis/crashes_per_year.sql
-- Crashes per year. Full years are about 12,000-15,800.
-- Caution: 2026 is a partial year (data ends 28 Feb 2026 and recent records are incomplete/provisional),
-- so exclude it or label it when comparing years.
SELECT EXTRACT(YEAR FROM accident_datetime) AS year, COUNT(*) AS crashes
FROM `road-crash-pipeline.crash_staging.stg_accident`
GROUP BY year
ORDER BY year DESC;
