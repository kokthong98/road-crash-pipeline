-- dbt/macros/generate_schema_name.sql
-- Decides which BigQuery dataset each model (and seed) is written to.
-- dbt calls this macro by itself for every model; nothing needs to call it directly.
--
-- Why it exists: by default dbt glues the profile's dataset and the folder's +schema together
-- (for example crash_staging + crash_clean = crash_staging_crash_clean). We want simple names instead:
--
--   target   +schema in dbt_project.yml   ->  dataset used
--   prod     crash_staging                ->  crash_staging        (the real tables)
--   prod     crash_clean                  ->  crash_clean
--   dev      crash_staging                ->  crash_staging_dbt    (safe copies for trying things out)
--   dev      crash_clean                  ->  crash_clean_dbt
--   any      (no +schema set)             ->  the profile's dataset (profiles.yml)
--
-- Any target that is not "prod" gets the _dbt ending, so only an explicit --target prod
-- can ever overwrite the real tables.

{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- elif target.name == 'prod' -%}
        {{ custom_schema_name | trim }}
    {%- else -%}
        {{ custom_schema_name | trim }}_dbt
    {%- endif -%}
{%- endmacro %}
