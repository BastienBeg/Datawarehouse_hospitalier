-- O_INDV.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_INDV
--
-- Source    : WRK.PUBLIC.wrk_individual_personnel (modèle dbt de la couche travail)
-- Source    : WRK.PUBLIC.wrk_individual_patient (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_INDV (table jamais recréée, historisée)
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
    wrk_personnel.INDV_NAME,
    wrk_personnel.INDV_FIRS_NAME,
    wrk_personnel.INDV_STTS_CD,
    wrk_personnel.CRTN_DTTM,
    wrk_personnel.UPDT_DTTM,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_individual_personnel') }} AS wrk_personnel

JOIN SOC.PUBLIC.R_PART AS soc_personnel
    ON SRC_ID = wrk_personnel.ID_PERSONNEL_TMP AND SRC_TYP = FONCTION_PERSONNEL_TMP

WHERE PART_ID IS NOT NULL


UNION ALL

SELECT
    wrk_patient.INDV_NAME,
    wrk_patient.INDV_FIRS_NAME,
    wrk_patient.INDV_STTS_CD,
    wrk_patient.CRTN_DTTM,
    wrk_patient.UPDT_DTTM,
    wrk_patient.BIRT_DT,
    wrk_patient.BIRT_CITY,
    wrk_patient.BIRT_CNTR,
    wrk_patient.SOCL_NUM,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_individual_patient') }} AS wrk_patient

JOIN SOC.PUBLIC.R_PART AS soc_patient
    ON SRC_ID = wrk_patient.ID_PATIENT_TMP AND SRC_TYP = 'Patient'

WHERE PART_ID IS NOT NULL
