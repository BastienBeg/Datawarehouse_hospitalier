-- O_TELP.sql — Couche SOC : Historisation vers SOC.PUBLIC.O_TELP
--
-- Source    : WRK.PUBLIC.wrk_telephone (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.O_TELP (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles parties
--   - unique_key = PART_ID et STRT_VALD_DTTM : si le téléphone existe déjà, on le met à jour (MERGE)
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
        UPDATE SOC.PUBLIC.O_TELP AS cible
        SET cible.END_VALD_DTTM = suivante.STRT_VALD_DTTM_SUIVANTE
        FROM (
            SELECT
                PART_ID,
                STRT_VALD_DTTM,
                LEAD(STRT_VALD_DTTM) OVER (
                    PARTITION BY PART_ID
                    ORDER BY STRT_VALD_DTTM
                ) AS STRT_VALD_DTTM_SUIVANTE
            FROM SOC.PUBLIC.O_TELP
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
    wrk_telephone.CNTR_IND,
    wrk_telephone.TELP_NUM,
    wrk_telephone.STRT_VALD_DTTM,
    wrk_telephone.END_VALD_DTTM,

    -- Récupère l'EXEC_ID (via la variable DBT 'invocation_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_telephone') }} AS wrk_telephone

JOIN {{ ref('R_PART') }} AS soc_patient
    ON SRC_ID = wrk_telephone.ID_PATIENT AND SRC_TYP = 'Patient'

WHERE PART_ID IS NOT NULL