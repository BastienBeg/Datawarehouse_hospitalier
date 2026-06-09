-- soc_room.sql — Couche SOC : Historisation vers SOC.PUBLIC.R_ROOM
--
-- Source    : WRK.PUBLIC.wrk_room (modèle dbt de la couche travail)
-- Cible     : SOC.PUBLIC.R_ROOM (table jamais recréée, historisée)
-- Règles    :
--   - Matérialisation INCREMENTAL : on n'insère que les nouvelles chambres
--   - unique_key = ROOM_NUM : si la chambre existe déjà, on la met à jour (MERGE)
--   - EXEC_ID : identifiant de cette exécution, récupéré depuis T_SUIV_TRMT.
--
-- Matérialisation (définie dans dbt_project.yml) : INCREMENTAL
--   -> INSERT des nouvelles lignes seulement
--     (ou MERGE si une chambre existante a été modifiée)
--
-- {{ config() }} : surcharge locale de la config dbt_project_yml

{{ config(
    unique_key = 'ROOM_NUM'
) }}

SELECT
    wrk.ROOM_NUM,
    wrk.ROOM_NAME,
    wrk.FLOR_NUM,
    wrk.BULD_NAME,
    wrk.ROOM_TYP,
    wrk.ROOM_DAY_RATE,
    wrk.CRTN_DT,

    -- EXEC_ID : on récupère l'EXEC_ID de la ligne "ENC" (en cours) de ce modèle
    -- C'est la ligne insérée par le pre-hook macro_debut_traitement('soc_room')
    -- Cela relie chaque ligne SOC à son exécution dans T_SUIV_TRMT
    (
        SELECT EXEC_ID
        FROM TCH.PUBLIC.T_SUIV_TRMT
        WHERE SCRPT_NAME   = '{{ this.name }}'
          AND EXEC_STTS_CD = 'ENC'
        ORDER BY EXEC_STRT_DTTM DESC
        LIMIT 1
    ) AS EXEC_ID

FROM {{ ref('wrk_room') }} AS wrk