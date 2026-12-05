-- Variante DuckDB (mode local) de ../create_tch.sql
-- Différences avec la version Snowflake : pas de USE, BYTEINT -> TINYINT, INTEGER -> HUGEINT
-- (INTEGER vaut NUMBER(38,0) sous Snowflake), CURRENT_TIMESTAMP sans parenthèses,
-- schéma 'public' en minuscules et pas de clés étrangères (DuckDB les applique, Snowflake non).


-- Create SUIV_RUN
CREATE TABLE IF NOT EXISTS TCH.public.T_SUIV_RUN (
    EXEC_ID         CHAR(36)        NOT NULL,                               -- PK (UUID_STRING) identifiant de l'éxécution du code
    RUN_STRT_DTTM   TIMESTAMP(0)    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    RUN_END_DTTM    TIMESTAMP(0),
    RUN_STTS_CD     VARCHAR(10)     NOT NULL DEFAULT 'ENC',                 -- ENC, OK, KO (enc etant le code par default)
    CONSTRAINT PK_T_SUIV_RUN PRIMARY KEY (EXEC_ID)
);

-- Create SUIV_TRMT
CREATE TABLE IF NOT EXISTS TCH.public.T_SUIV_TRMT (
    EXEC_ID         CHAR(36)         NOT NULL,                              -- PK (UUID_STRING) identifiant de l'éxécution du code
    SCRPT_NAME      VARCHAR(250)     NOT NULL,                              -- PK nom du script (model) exécuté
    EXEC_STRT_DTTM  TIMESTAMP(0)     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    EXEC_END_DTTM   TIMESTAMP(0),
    EXEC_STTS_CD    VARCHAR(10)      NOT NULL DEFAULT 'ENC',                -- ENC, OK, KO (enc etant le code par default)
    CONSTRAINT PK_T_SUIV_TRMT PRIMARY KEY (EXEC_ID, SCRPT_NAME)
);
