-- O_INDV.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_INDV
--
-- Source    : WRK.PUBLIC.wrk_individual_personnel (modèle dbt de la couche travail)
-- Source    : WRK.PUBLIC.wrk_individual_patient (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_INDV (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = PART_ID : si la partie existe déjà, on la met à jour (MERGE)
--   - EXEC_ID : récupération via la variable DBT 'invocation_id'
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
    soc_personnel.PART_ID,
    wrk_personnel.INDV_NAME,
    wrk_personnel.INDV_FIRS_NAME,
    wrk_personnel.INDV_STTS_CD,
    wrk_personnel.CRTN_DTTM,
    wrk_personnel.UPDT_DTTM,
    NULL AS BIRT_DT,
    NULL AS BIRT_CITY,
    NULL AS BIRT_CNTR,
    NULL AS SOCL_NUM,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_individual_personnel') }} AS wrk_personnel

JOIN {{ ref('R_PART') }} AS soc_personnel
    ON soc_personnel.SRC_ID = wrk_personnel.ID_PERSONNEL_TMP AND soc_personnel.SRC_TYP = wrk_personnel.FONCTION_PERSONNEL_TMP

WHERE soc_personnel.PART_ID IS NOT NULL

UNION

SELECT
    soc_patient.PART_ID,
    wrk_patient.INDV_NAME,
    wrk_patient.INDV_FIRS_NAME,
    wrk_patient.INDV_STTS_CD,
    wrk_patient.CRTN_DTTM,
    wrk_patient.UPDT_DTTM,
    wrk_patient.BIRT_DT,
    wrk_patient.BIRT_CITY,
    wrk_patient.BIRT_CNTR,
    wrk_patient.SOCL_NUM,

    -- Récupère l'EXEC_ID (via la variable DBT 'invocation_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_individual_patient') }} AS wrk_patient

JOIN {{ ref('R_PART') }} AS soc_patient
    ON soc_patient.SRC_ID = wrk_patient.ID_PATIENT_TMP AND soc_patient.SRC_TYP = 'Patient'

WHERE soc_patient.PART_ID IS NOT NULL
