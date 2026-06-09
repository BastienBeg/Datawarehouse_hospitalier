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

    -- !! [Pas réussi] => Récupère l'EXEC_ID (via la variable de session 'current_exec_id')
    -- ~~ [Solution alternative] => Récupère l'EXEC_ID étant la dernière exécution lancée.
    -- ~~ [Solution alternative] => Cela suppose qu'une même exécution ne tourne pas en parallèle avec lui-même
    (
        -- Sous-requête pour cibler la ligne la plus récente.
        SELECT EXEC_ID
        FROM TCH.PUBLIC.T_SUIV_RUN
        ORDER BY RUN_STRT_DTTM DESC
        LIMIT 1
    ) AS EXEC_ID

FROM {{ ref('wrk_room') }} AS wrk