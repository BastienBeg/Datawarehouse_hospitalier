{#
    macro_fin_run()
  
    POST-HOOK : appelée automatiquement après l'exécution du run

    Objectif :
        - Met à jour la ligne dans TCH.PUBLIC.T_SUIV_TRMT correspondant au run qui vient de se terminer
        - Remplit RUN_END_DTTM avec l'heure de fin
        - Change RUN_STTS_CD de 'ENC' vers 'OK' (succès) ou 'KO' (erreur)

    Pour identifier la bonne ligne à mettre à jour :
        - On cible la ligne avec l'EXEC_ID via la variable DBT 'invocation_id'

    Paramètres :
        statut      (str) : 'OK' si succès, 'KO' si erreur

    Usage dans dbt_project.yml :
        +post-hook: "{{ macro_fin_run('OK') }}"

    Note : en cas d'erreur, dbt n'exécute pas le post-hook par défaut.
    Pour logger les KO, il faudrait utiliser une autre méthode. (on-run-end avec exception handling ?).
#}

{% macro macro_fin_run(statut) %}

    UPDATE TCH.PUBLIC.T_SUIV_RUN
    SET
        RUN_END_DTTM  = CURRENT_TIMESTAMP(),
        RUN_STTS_CD   = '{{ statut }}'
    WHERE
        -- Récupère l'EXEC_ID (via la variable DBT 'invocation_id')
        EXEC_ID = '{{invocation_id}}'
    ;

{% endmacro %}
