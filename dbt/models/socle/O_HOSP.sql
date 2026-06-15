-- O_HOSP.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_HOSP
--
-- Source    : WRK.PUBLIC.wrk_hospitalisation (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_HOSP (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = HOSP_ID : si le médicament existe déjà, on le met à jour (MERGE)
--   - EXEC_ID : récupération via la variable DBT 'invocation_id'
--
-- Matérialisation (définie dans dbt_project.yml) : INCREMENTAL
--   -> INSERT des nouvelles lignes seulement
--     (ou MERGE si une partie existante a été modifiée)
--
-- {{ config() }} : surcharge locale de la config dbt_project_yml

{{ config(
    unique_key = 'HOSP_ID'
) }}

SELECT
    wrk_hospitalisation.HOSP_ID,
    wrk_hospitalisation.CONS_ID,
    wrk_hospitalisation.ROOM_NUM,
    wrk_hospitalisation.HOSP_STRT_DTTM,
    wrk_hospitalisation.HOSP_END_DTTM,
    wrk_hospitalisation.HOSP_FINL_RATE,

    -- On récupère le part_id du personnel avec une jointure sur la table R_PART
    soc_staff.PART_ID AS STFF_ID,

    -- Récupère l'EXEC_ID (via la variable DBT 'invocation_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_hospitalisation') }} AS wrk_hospitalisation

-- On spécifie != "Patient" pour viser uniquement le personnel
JOIN {{ ref('R_PART') }} AS soc_staff
    ON soc_staff.SRC_ID  = wrk_hospitalisation.STFF_ID
    AND soc_staff.SRC_TYP != 'Patient'