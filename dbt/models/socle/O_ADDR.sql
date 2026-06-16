-- O_ADDR.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_ADDR
--
-- Source    : WRK.PUBLIC.wrk_adress (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_ADDR (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = PART_ID : si le patient existe déjà, on le met à jour (MERGE)
--   - EXEC_ID : récupération via la variable DBT 'invocation_id'
--
-- Matérialisation (définie dans dbt_project.yml) : INCREMENTAL
--   -> INSERT des nouvelles lignes seulement
--     (ou MERGE si une partie existante a été modifiée)
--
-- {{ config() }} : surcharge locale de la config dbt_project_yml

{{ config(
    unique_key = ['PART_ID', 'STRT_VALD_DTTM'],
    post_hook = [
        """
        UPDATE SOC.PUBLIC.O_ADDR AS cible
        SET cible.END_VALD_DTTM = suivante.STRT_VALD_DTTM_SUIVANTE
        FROM (
            SELECT
                PART_ID,
                STRT_VALD_DTTM,
                LEAD(STRT_VALD_DTTM) OVER (
                    PARTITION BY PART_ID
                    ORDER BY STRT_VALD_DTTM
                ) AS STRT_VALD_DTTM_SUIVANTE
            FROM SOC.PUBLIC.O_ADDR
        ) AS suivante
        WHERE cible.PART_ID        = suivante.PART_ID
          AND cible.STRT_VALD_DTTM = suivante.STRT_VALD_DTTM
          AND suivante.STRT_VALD_DTTM_SUIVANTE IS NOT NULL
          AND cible.END_VALD_DTTM != suivante.STRT_VALD_DTTM_SUIVANTE
        """
    ]
) }}

SELECT
    soc_patient.PART_ID,
    wrk_adress.STRT_NUM,
    wrk_adress.STRT_DSC,
    wrk_adress.COMP_STRT,
    wrk_adress.POST_CD,
    wrk_adress.CITY_NAME,
    wrk_adress.CNTR_NAME,
    wrk_adress.STRT_VALD_DTTM,
    wrk_adress.END_VALD_DTTM,

    -- Récupère l'EXEC_ID (via la variable DBT 'invocation_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_adress') }} AS wrk_adress

JOIN {{ ref('R_PART') }} AS soc_patient
    ON SRC_ID = wrk_adress.ID_PATIENT_TMP AND SRC_TYP = 'Patient'

WHERE PART_ID IS NOT NULL