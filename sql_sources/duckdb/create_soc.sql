-- Variante DuckDB (mode local) de ../create_soc.sql
-- Différences avec la version Snowflake : pas de USE, BYTEINT -> TINYINT, INTEGER -> HUGEINT
-- (INTEGER vaut NUMBER(38,0) sous Snowflake), CURRENT_TIMESTAMP sans parenthèses,
-- schéma 'public' en minuscules et pas de clés étrangères (DuckDB les applique, Snowflake non).

-- Utilisation de la base de données SOC et du schéma PUBLIC

-- Création de la table R_ROOM
CREATE TABLE IF NOT EXISTS SOC.public.R_ROOM (
    ROOM_NUM      HUGEINT     NOT NULL, -- PK
    ROOM_NAME     VARCHAR(20) NOT NULL,
    FLOR_NUM      TINYINT     NOT NULL,
    BULD_NAME     VARCHAR(20) NOT NULL,
    ROOM_TYP      VARCHAR(10),
    ROOM_DAY_RATE SMALLINT    NOT NULL,
    CRTN_DT       DATE        NOT NULL,
    EXEC_ID       CHAR(36)    NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_R_ROOM PRIMARY KEY (ROOM_NUM)
);

-- Création de la table R_MEDC
CREATE TABLE IF NOT EXISTS SOC.public.R_MEDC (
    MEDC_ID    HUGEINT      NOT NULL, -- PK 
    MEDC_CD    VARCHAR(10)  NOT NULL,
    MEDC_NAME  VARCHAR(250) NOT NULL,
    MEDC_COND  VARCHAR(100) NOT NULL,
    MEDC_CATG  VARCHAR(100) NOT NULL,
    MANF_BRND  VARCHAR(100) NOT NULL,
    EXEC_ID    CHAR(36)     NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_R_MEDC PRIMARY KEY (MEDC_ID)
);

-- ---------------------------------------------------------------------------------------
-- R_PART — Table de référence des tiers (patients et personnel)
-- Source : STG.PATIENT + STG.PERSONNEL (fusion)
-- Surrogate key manuelle (MAX(PART_ID) + ROW_NUMBER, pas IDENTITY)
-- SRC_TYP = 'Patient' pour les patients,
--            valeur de FONCTION_PERSONNEL pour le personnel
-- Objectif de la table : centraliser les informations communes aux patients et personnel
-- ---------------------------------------------------------------------------------------

-- Création de la table R_PART
CREATE TABLE IF NOT EXISTS SOC.public.R_PART (
    PART_ID  HUGEINT       NOT NULL, -- PK (surrogate key manuelle)
    SRC_ID   HUGEINT       NOT NULL, -- ID source (ID_PATIENT ou ID_PERSONNEL), peut ne pas être unique
    SRC_TYP  VARCHAR(50)   NOT NULL, -- 'Patient' ou valeur de FONCTION_PERSONNEL
    CONSTRAINT PK_SOC_R_PART PRIMARY KEY (PART_ID)
);

-- Création de la table O_INDV
CREATE TABLE IF NOT EXISTS SOC.public.O_INDV (
    PART_ID         HUGEINT          NOT NULL, -- PK (même valeur que SOC.PUBLIC.R_PART(PART_ID))
    INDV_NAME       VARCHAR(100)     NOT NULL, 
    INDV_FIRS_NAME  VARCHAR(100)     NOT NULL, 
    INDV_STTS_CD    VARCHAR(10)      NOT NULL, 
    CRTN_DTTM       TIMESTAMP(0)     NOT NULL, 
    UPDT_DTTM       TIMESTAMP(0)     NOT NULL, 
    BIRT_DT         DATE, 
    BIRT_CITY       VARCHAR(100), 
    BIRT_CNTR       VARCHAR(100), 
    SOCL_NUM        VARCHAR(15), 
    EXEC_ID         CHAR(36)         NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_O_INDV PRIMARY KEY (PART_ID)
);

-- Création de la table O_STFF
CREATE TABLE IF NOT EXISTS SOC.public.O_STFF (
    PART_ID         HUGEINT          NOT NULL, -- PK (même valeur que SOC.PUBLIC.R_PART(PART_ID))
    WORK_STRT_DTTM  TIMESTAMP(0)     NOT NULL, 
    WORK_END_DTTM   TIMESTAMP(0),     
    WORK_END_RESN   VARCHAR(100), 
    EXEC_ID         CHAR(36)         NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_O_STFF PRIMARY KEY (PART_ID)
);

-- Création de la table O_TELP (Téléphone des patients uniquement)
CREATE TABLE IF NOT EXISTS SOC.public.O_TELP (
    PART_ID          HUGEINT       NOT NULL, -- PK composite (même valeur que SOC.PUBLIC.R_PART(PART_ID)) (récup avec jointure entre SOC.PUBLIC.R_PART et STG.PATIENT ?)
    CNTR_IND         VARCHAR(5), 
    TELP_NUM         VARCHAR(20)   NOT NULL, 
    STRT_VALD_DTTM   TIMESTAMP(0)  NOT NULL, -- PK composite
    END_VALD_DTTM    TIMESTAMP(0)  NOT NULL, 
    EXEC_ID          CHAR(36)      NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_O_TELP PRIMARY KEY (PART_ID, STRT_VALD_DTTM) -- Clé composite entre PART_ID et STRT_VALD_DTTM
);

-- Création de la table O_ADDR (Adresse des patients uniquement)
CREATE TABLE IF NOT EXISTS SOC.public.O_ADDR (
    PART_ID         HUGEINT         NOT NULL, -- PK composite (même valeur que SOC.PUBLIC.R_PART(PART_ID)) (récup avec jointure entre SOC.PUBLIC.R_PART et STG.PATIENT ?)
    STRT_NUM        VARCHAR(10)     NOT NULL,
    STRT_DSC        VARCHAR(250)    NOT NULL,
    COMP_STRT       VARCHAR(250),
    POST_CD         VARCHAR(10)     NOT NULL,
    CITY_NAME       VARCHAR(100),
    CNTR_NAME       VARCHAR(100),
    STRT_VALD_DTTM  TIMESTAMP(0)    NOT NULL, -- PK composite 
    END_VALD_DTTM   TIMESTAMP(0)    NOT NULL,
    EXEC_ID         CHAR(36)        NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_O_ADDR PRIMARY KEY (PART_ID, STRT_VALD_DTTM) -- Clé composite entre PART_ID et STRT_VALD_DTTM
);

-- Création de la table O_TRET
CREATE TABLE IF NOT EXISTS SOC.public.O_TRET (
    TRET_ID        HUGEINT          NOT NULL,  -- PK 
    MEDC_ID        HUGEINT,                    -- FK -> SOC.PUBLIC.R_MEDC(MEDC_ID), peut être NULL si pas de médicament prescrit
    MEDC_QTY       SMALLINT, 
    DOSG_DSC       VARCHAR(100)     NOT NULL, 
    CONS_ID        HUGEINT          NOT NULL,  -- FK -> SOC.PUBLIC.O_CONS(CONS_ID)
    TRET_CRTN_DTTM TIMESTAMP(0)     NOT NULL, 
    EXEC_ID        CHAR(36)         NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_O_TRET PRIMARY KEY (TRET_ID)
);

-- Création de la table O_CONS
CREATE TABLE IF NOT EXISTS SOC.public.O_CONS (
    CONS_ID           HUGEINT          NOT NULL, -- PK
    STFF_ID           HUGEINT          NOT NULL, -- FK -> SOC.PUBLIC.O_STFF(PART_ID)
    PATN_ID           HUGEINT          NOT NULL, -- FK -> SOC.PUBLIC.O_INDV(PART_ID)
    CONS_STRT_DTTM    TIMESTAMP(0)     NOT NULL, 
    CONS_END_DTTM     TIMESTAMP(0)     NOT NULL, 
    PATN_WEGH         HUGEINT          NOT NULL, 
    PATN_TEMP         HUGEINT, 
    TEMP_UNIT         VARCHAR(15), 
    BLD_PRSS          HUGEINT, 
    PATH_DSC          VARCHAR(250), 
    DIBT_IND          TINYINT, 
    TRET_ID           HUGEINT,                   -- FK -> SOC.PUBLIC.O_TRET(TRET_ID), peut être NULL si pas de traitement prescrit
    HOSP_IND          TINYINT, 
    EXEC_ID           CHAR(36)         NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_O_CONS PRIMARY KEY (CONS_ID)
);

-- Création de la table O_HOSP
CREATE TABLE IF NOT EXISTS SOC.public.O_HOSP (
    HOSP_ID           HUGEINT          NOT NULL, -- PK
    CONS_ID           HUGEINT          NOT NULL, -- FK -> SOC.PUBLIC.O_CONS(CONS_ID)
    ROOM_NUM          SMALLINT         NOT NULL, -- FK -> SOC.PUBLIC.R_ROOM(ROOM_NUM)
    HOSP_STRT_DTTM    TIMESTAMP(0)     NOT NULL, 
    HOSP_END_DTTM     TIMESTAMP(0)     NOT NULL,     
    HOSP_FINL_RATE    HUGEINT          NOT NULL, 
    STFF_ID           HUGEINT          NOT NULL, -- FK -> SOC.PUBLIC.O_STFF(PART_ID)
    EXEC_ID           CHAR(36)         NOT NULL, -- FK -> TCH.PUBLIC.T_SUIV_TRMT(EXEC_ID) OU TCH.PUBLIC.T_SUIV_RUN(EXEC_ID)
    CONSTRAINT PK_SOC_O_HOSP PRIMARY KEY (HOSP_ID)
);
