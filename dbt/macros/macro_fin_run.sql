{#
    macro_fin_run()
  
    POST-HOOK : appelée automatiquement après l'exécution du run

    Objectif :
        - Met à jour la ligne dans TCH.PUBLIC.T_SUIV_TRMT correspondant au run qui vient de se terminer
        - Remplit RUN_END_DTTM avec l'heure de fin
        - Change RUN_STTS_CD de 'ENC' vers 'OK' (succès) ou 'KO' (erreur)
        - Met à jour 'EXEC_STTS_CD' de 'ENC' vers 'OK' (succès) ou 'KO' (erreur)

    Pour identifier la bonne ligne à mettre à jour :
        - On cible la ligne avec l'EXEC_ID via la variable DBT 'invocation_id'

    Paramètres :
        statut      (str) : 'OK' si succès, 'KO' si erreur

    Usage dans dbt_project.yml :
        +post-hook: "{{ macro_fin_run('OK') }}"

    Note : en cas d'erreur, dbt n'exécute pas le post-hook par défaut.
    Pour logger les KO, il faudrait utiliser une autre méthode. (on-run-end avec exception handling ?).
#}


-- Le code est fancy mais c'est pour avoir une seule requête qui update tout plutôt que d'en avoir 22 séparées => on passe de 6 secondes à 1 seconde.
{% macro macro_fin_run(results) %}
    {% if execute %}
        
        {% set has_global_error = false %}
        {% set lines = [] %}

        -- 1. On prépare les données de chaque modèle en mémoire Jinja
        {% for res in results %}
            {% set model_name = res.node.name %}
            {% set final_status = 'OK' if res.status == 'success' else 'KO' %}
            
            {% if res.status == 'error' %}
                {% set has_global_error = true %}
            {% endif %}

            -- On crée une ligne SQL pour chaque modèle
            {% set line %}
                SELECT 
                    '{{ model_name }}' AS SCRPT_NAME, 
                    {{ res.execution_time }}::FLOAT AS DURATION, 
                    '{{ final_status }}' AS F_STATUS
            {% endset %}
            
            {% do lines.append(line) %}
        {% endfor %}

        -- 2. On rassemble toutes les lignes avec des UNION ALL
        {% set bulk_data = lines | join('\n UNION ALL \n') %}

        {% if not lines %}
          {{ exceptions.raise_compiler_error("Aucun modèle à updater dans TCH.PUBLIC.T_SUIV_TRMT.") }}
        {% endif %}

        -- 3. ON ENVOIE UNE SEULE REQUÊTE DE MISE À JOUR GLOBAL (BULK UPDATE)
        {% set query_bulk_update_trmt %}
            MERGE INTO TCH.PUBLIC.T_SUIV_TRMT T
            USING (
                {{ bulk_data }}
            ) SOURCE
            ON T.EXEC_ID = '{{ invocation_id }}'
           AND T.SCRPT_NAME = SOURCE.SCRPT_NAME
            WHEN MATCHED THEN
            UPDATE SET 
                EXEC_END_DTTM     = {{ add_seconds("SOURCE.DURATION", "T.EXEC_STRT_DTTM") }},
                EXEC_STTS_CD      = SOURCE.F_STATUS;
        {% endset %}

        {% do run_query(query_bulk_update_trmt) %}

        -- 4. On ferme le run global (Deuxième et dernière requête)
        {% set global_status = 'KO' if has_global_error else 'OK' %}
        {% set query_update_run %}
            UPDATE TCH.PUBLIC.T_SUIV_RUN
            SET 
                RUN_END_DTTM = {{ current_ts() }},
                RUN_STTS_CD  = '{{ global_status }}'
            WHERE EXEC_ID = '{{ invocation_id }}';
        {% endset %}
        
        {% do run_query(query_update_run) %}

    {% endif %}
{% endmacro %}
