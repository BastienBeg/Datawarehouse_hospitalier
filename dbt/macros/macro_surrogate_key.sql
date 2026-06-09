{#
  macro_surrogate_key(source_query, id_column, soc_table)
  
  Calcule des surrogate keys manuelles incrémentales sans utiliser IDENTITY.
  (comme précisé dans le sujet)
  On donc une incrémentation fonctionnelle mais manuelle.

  Pourquoi pas IDENTITY ?
    Les tables SOC ne sont JAMAIS recréées (CREATE IF NOT EXISTS).
    Si on recréait la table avec IDENTITY, les IDs recommenceraient à 1
    On aurait donc des conflits de PK avec les données déjà existantes.

  Objectif :
    1. On récupère le MAX de l'ID actuel dans la table SOC cible
       (si la table est vide, COALESCE(..., 0) retourne 0)
    2. On ajoute ROW_NUMBER() OVER (ORDER BY src_id)
       
  Paramètres :
    id_column  (str) : nom de la colonne ID dans la table SOC (ex: 'PART_ID')
    soc_table  (str) : nom complet de la table SOC (ex: 'SOC.PUBLIC.R_PART')
    order_by   (str) : colonne source pour ordonner l'attribution des IDs

  Usage dans un modèle WRK :
    SELECT
        {{ macro_surrogate_key('PART_ID', 'SOC.PUBLIC.R_PART', 'SRC_ID') }} AS PART_ID,
        ...

  Ce que ça génère en SQL :
    COALESCE((SELECT MAX(PART_ID) FROM SOC.PUBLIC.R_PART), 0)
      + ROW_NUMBER() OVER (ORDER BY SRC_ID) AS PART_ID
#}

{% macro macro_surrogate_key(id_column, soc_table, order_by) %}
    (
        COALESCE(
            (SELECT MAX({{ id_column }}) FROM {{ soc_table }}),
            0
        )
        + ROW_NUMBER() OVER (ORDER BY {{ order_by }})
    )
{% endmacro %}
