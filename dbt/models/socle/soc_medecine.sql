-- soc_medecine.sql — Couche SOC : Historisation vers SOC.PUBLIC.R_MEDICINE
--
-- Source    : WRK.PUBLIC.wrk_medecine (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.R_MEDICINE (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = MEDC_ID : si le médicament existe déjà, on le met à jour (MERGE)
--   - EXEC_ID : identifiant de cette exécution, récupéré depuis T_SUIV_TRMT.
--
-- Matérialisation (définie dans dbt_project.yml) : INCREMENTAL
--   -> INSERT des nouvelles lignes seulement
--     (ou MERGE si une partie existante a été modifiée)
--
-- {{ config() }} : surcharge locale de la config dbt_project_yml

{{ config(
    unique_key = 'MEDC_ID'
) }}

SELECT
    wrk.MEDC_ID,
    wrk.MEDC_CD,
    wrk.MEDC_NAME,
    wrk.MEDC_COND,
    wrk.MEDC_CATG,
    wrk.MANF_BRND

    --EXEC_ID en attente 

FROM {{ ref('wrk_medecine') }} AS wrk