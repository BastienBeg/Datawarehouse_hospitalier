{#
    macro_debut_traitement(script_name)
  
    PRE-HOOK : appelée automatiquement avant l'exécution de chaque modèle

    Objectif :
        - Récupère l'EXEC_ID via la variable DBT 'invocation_id'
        - Insère une ligne dans TCH.PUBLIC.T_SUIV_TRMT avec statut 'ENC' (En Cours)

    Paramètres :
        script_name (str) : nom du modèle dbt (ex: 'wrk_room', 'soc_room')

    Usage dans dbt_project.yml :
        +pre-hook: "{{ macro_debut_traitement(this.name) }}"
#}

{% macro macro_debut_traitement(script_name) %}

    {# On utilise UUID_STRING() de Snowflake pour générer un EXEC_ID unique #}
    INSERT INTO TCH.PUBLIC.T_SUIV_TRMT (
        EXEC_ID,
        SCRPT_NAME,
        EXEC_STRT_DTTM,
        EXEC_STTS_CD
    )
    SELECT
        -- Récupère l'EXEC_ID (via la variable DBT 'invocation_id')
        '{{invocation_id}}'             AS EXEC_ID,
        '{{ script_name }}'             AS SCRPT_NAME,
        CURRENT_TIMESTAMP()             AS EXEC_STRT_DTTM,
        'ENC'                           AS EXEC_STTS_CD
    ;

{% endmacro %}
