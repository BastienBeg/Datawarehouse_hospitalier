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
    wrk_room.ROOM_NUM,
    wrk_room.ROOM_NAME,
    wrk_room.FLOR_NUM,
    wrk_room.BULD_NAME,
    wrk_room.ROOM_TYP,
    wrk_room.ROOM_DAY_RATE,
    wrk_room.CRTN_DT,

    -- Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    '{{invocation_id}}' AS EXEC_ID

FROM {{ ref('wrk_room') }} AS wrk_room