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
    wrk.PART_ID,
    wrk.SRC_ID,
    wrk.SRC_TYPE,

    -- EXEC_ID a rajouter en fonction de yann

FROM {{ ref('wrk_party_personnel') }} AS wrk_personnel

UNION ALL

SELECT
    wrk.PART_ID,
    wrk.SRC_ID,
    wrk.SRC_TYPE,

    -- EXEC_ID a rajouter en fonction de yann

FROM {{ ref('wrk_party_patient') }} AS wrk_patient
