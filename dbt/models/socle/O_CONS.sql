-- O_CONS.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_CONS
--
-- Source    : WRK.PUBLIC.wrk_consultation (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_CONS (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = PART_ID et STRT_VALD_DTTM : si le téléphone existe déjà, on le met à jour (MERGE)
--   - EXEC_ID : identifiant de cette exécution, récupéré depuis T_SUIV_TRMT.
--
-- Matérialisation (définie dans dbt_project.yml) : INCREMENTAL
--   -> INSERT des nouvelles lignes seulement
--     (ou MERGE si une partie existante a été modifiée)
--
-- {{ config() }} : surcharge locale de la config dbt_project_yml

{{ config(
    unique_key = 'CONS_ID'
) }}

SELECT
    wrk_consultation.CONS_ID,
    soc_staff.PART_ID AS STFF_ID,
    soc_patient.PART_ID AS PATN_ID,
    wrk_consultation.CONS_STRT_DTTM,
    wrk_consultation.CONS_END_DTTM,
    wrk_consultation.PATN_WEGH,
    wrk_consultation.PATN_TEMP,
    wrk_consultation.TEMP_UNIT,
    wrk_consultation.BLD_PRSS,
    wrk_consultation.PATH_DSC,
    wrk_consultation.DIBT_IND,
    wrk_consultation.TRET_ID,
    wrk_consultation.HOSP_IND,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_consultation') }} AS wrk_consultation

JOIN SOC.PUBLIC.R_PART AS soc_patient
    ON soc_patient.SRC_ID = wrk_consultation.ID_PATIENT AND soc_patient.SRC_TYP = 'Patient'

JOIN SOC.PUBLIC.R_PART AS soc_staff
    ON soc_staff.SRC_ID = wrk_consultation.ID_PERSONNEL  AND soc_staff.SRC_TYP NOT IN ('Patient')

WHERE soc_staff.PART_ID NOT NULL AND soc_patient.PART_ID NOT NULL