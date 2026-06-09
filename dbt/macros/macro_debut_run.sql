{#
    macro_debut_run()
  
        PRE-HOOK : appelée automatiquement avant l'exécution du run

    Objectif :
        - Génère un UUID v4 comme EXEC_ID (via la fonction Snowflake UUID_STRING())
        - Insère une ligne dans TCH.PUBLIC.T_SUIV_TRMT avec statut 'ENC' (En Cours)
        - Récupère l'EXEC_ID via la variable DBT 'invocation_id'

    Usage dans dbt_project.yml :
        +pre-hook: "{{ macro_debut_run() }}"
#}

{% macro macro_debut_run() %}
    INSERT INTO TCH.PUBLIC.T_SUIV_RUN (
        EXEC_ID,
        RUN_STRT_DTTM,
        RUN_STTS_CD
    )
    SELECT
        -- Récupère l'EXEC_ID (via la variable DBT 'invocation_id')
        '{{invocation_id}}' AS EXEC_ID,
        CURRENT_TIMESTAMP() AS RUN_STRT_DTTM,
        'ENC'               AS RUN_STTS_CD
    ;

{% endmacro %}
