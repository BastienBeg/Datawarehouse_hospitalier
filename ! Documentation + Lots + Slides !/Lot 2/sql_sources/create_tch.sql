USE DATABASE TCH;
USE SCHEMA PUBLIC;

-- Create SUIV_RUN
CREATE TABLE IF NOT EXISTS TCH.PUBLIC.T_SUIV_RUN (
    EXEC_ID         CHAR(36)        NOT NULL,                               -- PK (UUID_STRING) identifiant de l'éxécution du code
    RUN_STRT_DTTM   TIMESTAMP(0)    NOT NULL DEFAULT CURRENT_TIMESTAMP(0),
    RUN_END_DTTM    TIMESTAMP(0),
    RUN_STTS_CD     VARCHAR(10)     NOT NULL DEFAULT 'ENC',                 -- ENC, OK, KO (enc etant le code par default)
    CONSTRAINT PK_T_SUIV_RUN PRIMARY KEY (EXEC_ID)
);

-- Create SUIV_TRMT
CREATE TABLE IF NOT EXISTS TCH.PUBLIC.T_SUIV_TRMT (
    EXEC_ID         CHAR(36)         NOT NULL,                              -- PK (UUID_STRING) identifiant de l'éxécution du code
    SCRPT_NAME      VARCHAR(250)     NOT NULL,                              -- PK nom du script (model) exécuté
    EXEC_STRT_DTTM  TIMESTAMP(0)     NOT NULL DEFAULT CURRENT_TIMESTAMP(0),
    EXEC_END_DTTM   TIMESTAMP(0),
    EXEC_STTS_CD    VARCHAR(10)      NOT NULL DEFAULT 'ENC',                -- ENC, OK, KO (enc etant le code par default)
    CONSTRAINT PK_T_SUIV_TRMT PRIMARY KEY (EXEC_ID, SCRPT_NAME)
);
