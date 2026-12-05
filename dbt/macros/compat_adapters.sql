{#
    Macros de compatibilité entre moteurs (adapter.dispatch).
    Le comportement Snowflake reste identique (versions "default__").
    Les versions "duckdb__" servent au mode local (target: local).
#}

{% macro set_session_timezone() %}
    {{ return(adapter.dispatch('set_session_timezone')()) }}
{% endmacro %}

{% macro default__set_session_timezone() %}ALTER SESSION SET TIMEZONE = '{{ var('timezone') }}'{% endmacro %}

{% macro duckdb__set_session_timezone() %}SET TimeZone = '{{ var('timezone') }}'{% endmacro %}


{% macro current_ts() %}
    {{ return(adapter.dispatch('current_ts')()) }}
{% endmacro %}

{% macro default__current_ts() %}CURRENT_TIMESTAMP(){% endmacro %}

{% macro duckdb__current_ts() %}now(){% endmacro %}


{% macro add_seconds(nb_seconds, ts) %}
    {{ return(adapter.dispatch('add_seconds')(nb_seconds, ts)) }}
{% endmacro %}

{% macro default__add_seconds(nb_seconds, ts) %}DATEADD(second, {{ nb_seconds }}, {{ ts }}){% endmacro %}

{% macro duckdb__add_seconds(nb_seconds, ts) %}{{ ts }} + to_seconds({{ nb_seconds }}){% endmacro %}


{# MD5_NUMBER_LOWER64 existe nativement dans Snowflake. En local, on la recrée
   (64 bits de poids faible du MD5, non signés) pour ne pas toucher aux modèles. #}
{% macro init_local_functions() %}
    {{ return(adapter.dispatch('init_local_functions')()) }}
{% endmacro %}

{% macro default__init_local_functions() %}{% endmacro %}

{% macro duckdb__init_local_functions() %}
    CREATE OR REPLACE MACRO MD5_NUMBER_LOWER64(x) AS (('0x' || right(md5(x), 16))::UBIGINT)
{% endmacro %}
