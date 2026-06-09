{#
  macro_fin_traitement(script_name, statut)
  
  POST-HOOK : appelée automatiquement après l'exécution de chaque modèle.

  Objectif :
    - Met à jour la ligne dans TCH.PUBLIC.T_SUIV_TRMT correspondant
       au modèle qui vient de se terminer
    - Remplit EXEC_END_DTTM avec l'heure de fin
    - Change EXEC_STTS_CD de 'ENC' vers 'OK' (succès) ou 'KO' (erreur)

  Pour identifier la bonne ligne à mettre à jour :
    - On cible la ligne avec SCRPT_NAME = script_name ET EXEC_STTS_CD = 'ENC'
      la plus récemment insérée (MAX de EXEC_STRT_DTTM).
    - Cela suppose qu'un même modèle ne tourne pas en parallèle avec lui-même
      (normalement c'est good dans dbt).

  Paramètres :
    script_name (str) : nom du modèle dbt (ex: 'wrk_room', 'soc_room')
    statut      (str) : 'OK' si succès, 'KO' si erreur

  Usage dans dbt_project.yml :
    +post-hook: "{{ macro_fin_traitement(this.name, 'OK') }}"

  Note : en cas d'erreur, dbt n'exécute pas le post-hook par défaut.
  Pour logger les KO, il faudrait utiliser une autre méthode. (on-run-end avec exception handling ?).
#}

{% macro macro_fin_traitement(script_name, statut) %}

    UPDATE TCH.PUBLIC.T_SUIV_TRMT
    SET
        EXEC_END_DTTM  = CURRENT_TIMESTAMP(),
        EXEC_STTS_CD   = '{{ statut }}'
    WHERE
        SCRPT_NAME   = '{{ script_name }}'
        AND EXEC_STTS_CD = 'ENC'
        AND EXEC_STRT_DTTM = (
            -- Sous-requête pour cibler la ligne la plus récente encore "En Cours"
            SELECT MAX(EXEC_STRT_DTTM)
            FROM TCH.PUBLIC.T_SUIV_TRMT
            WHERE SCRPT_NAME   = '{{ script_name }}'
              AND EXEC_STTS_CD = 'ENC'
        )
    ;

{% endmacro %}
