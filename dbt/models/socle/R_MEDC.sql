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
    wrk_medecine.MEDC_ID,
    wrk_medecine.MEDC_CD,
    wrk_medecine.MEDC_NAME,
    wrk_medecine.MEDC_COND,
    wrk_medecine.MEDC_CATG,
    wrk_medecine.MANF_BRND,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_medecine') }} AS wrk_medecine