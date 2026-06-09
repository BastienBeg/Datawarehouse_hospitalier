-- soc_party.sql — Couche SOC : Historisation vers SOC.PUBLIC.R_PARTY
--
-- Source    : WRK.PUBLIC.wrk_party_personnel (modèle dbt de la couche travail)
-- Source    : WRK.PUBLIC.wrk_party_patient (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.R_PARTY (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = PART_ID : si la partie existe déjà, on la met à jour (MERGE)
--   - EXEC_ID : identifiant de cette exécution, récupéré depuis T_SUIV_TRMT.
--
-- Matérialisation (définie dans dbt_project.yml) : INCREMENTAL
--   -> INSERT des nouvelles lignes seulement
--     (ou MERGE si une partie existante a été modifiée)
--
-- {{ config() }} : surcharge locale de la config dbt_project_yml

{{ config(
    unique_key = 'PART_ID'
) }}

SELECT
    wrk_personnel.PART_ID,
    wrk_personnel.SRC_ID,
    wrk_personnel.SRC_TYPE,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    $current_exec_id AS EXEC_ID

FROM {{ ref('wrk_party_personnel') }} AS wrk_personnel

UNION ALL

SELECT
    wrk_patient.PART_ID,
    wrk_patient.SRC_ID,
    wrk_patient.SRC_TYPE,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_party_patient') }} AS wrk_patient
