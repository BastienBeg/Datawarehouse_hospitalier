-- O_STAFF.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_STFF
--
-- Source    : WRK.PUBLIC.wrk_staff (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_STFF (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = PART_ID : si le médicament existe déjà, on le met à jour (MERGE)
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
    wrk_staff.WORK_STRT_DTTM,
    wrk_staff.WORK_END_DTTM,
    wrk_staff.WORK_END_RESN,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_staff') }} AS wrk_staff

JOIN SOC.PUBLIC.R_PART AS soc_personnel
    ON SRC_ID = wrk_staff.ID_PERSONNEL_TMP AND SRC_TYP = FONCTION_PERSONNEL_TMP

WHERE PART_ID IS NOT NULL