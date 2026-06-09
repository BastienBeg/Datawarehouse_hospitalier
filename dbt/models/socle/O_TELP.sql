-- O_TELP.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_TELP
--
-- Source    : WRK.PUBLIC.wrk_telephone (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_TELP (table jamais recréée, historisée)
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
    unique_key = ['PART_ID', 'STRT_VALD_DTTM']
) }}

SELECT
    soc_patient.PART_ID,
    wrk_telephone.CNTR_IND,
    wrk_telephone.TELP_NUM,
    wrk_telephone.STRT_VALD_DTTM,
    wrk_telephone.END_VALD_DTTM,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_telephone') }} AS wrk_telephone

JOIN SOC.PUBLIC.R_PART AS soc_patient
    ON SRC_ID = wrk_telephone.ID_PATIENT AND SRC_TYP = 'Patient'

WHERE PART_ID IS NOT NULL