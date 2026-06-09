-- O_TRET.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_TRET
--
-- Source    : WRK.PUBLIC.wrk_traitement (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_TRET (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = TRET_ID : si le traitement existe déjà, on le met à jour (MERGE)
--   - EXEC_ID : identifiant de cette exécution, récupéré depuis T_SUIV_TRMT.
--
-- Matérialisation (définie dans dbt_project.yml) : INCREMENTAL
--   -> INSERT des nouvelles lignes seulement
--     (ou MERGE si une partie existante a été modifiée)
--
-- {{ config() }} : surcharge locale de la config dbt_project_yml

{{ config(
    unique_key = 'TRET_ID'
) }}

SELECT
    wrk_traitement.TRET_ID,
    soc_medecine.MEDC_ID,
    wrk_traitement.MEDC_QTY,
    wrk_traitement.DOSG_DSC,
    wrk_traitement.CONS_ID,
    wrk_traitement.TRET_CRTN_DTTM,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_traitement') }} AS wrk_traitement

JOIN SOC.PUBLIC.R_MEDC AS soc_medecine
    ON soc_medecine.CD_MEDICAMENT = wrk_traitement.CD_MEDICAMENT AND soc_medecine.CATG_MEDICAMENT = wrk_traitement.CATG_MEDICAMENT AND soc_medecine.MARQUE_FABRI = soc_medecine.CATG_MEDICAMENT
