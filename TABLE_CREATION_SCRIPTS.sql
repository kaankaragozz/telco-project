-- =============================================================
--  TABLE_CREATION_SCRIPTS.sql
--  Project  : Telco Project — i2i Systems
--  Database : Oracle XE 21c
--  Author   : <your-name>
--
--  Tables created (in dependency order):
--    1. TARIFFS         — tariff plans catalogue
--    2. CUSTOMERS       — subscriber master data
--    3. MONTHLY_STATS   — monthly usage & payment records
--
--  Run order matters: CUSTOMERS references TARIFFS via FK,
--  MONTHLY_STATS references CUSTOMERS via FK.
-- =============================================================


-- =============================================================
--  CLEAN-UP  (safe drop — ignores ORA-00942 if table missing)
-- =============================================================

BEGIN EXECUTE IMMEDIATE 'DROP TABLE MONTHLY_STATS CASCADE CONSTRAINTS PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE CUSTOMERS    CASCADE CONSTRAINTS PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP TABLE TARIFFS      CASCADE CONSTRAINTS PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/


-- =============================================================
--  1.  TARIFFS
--      Source: TARIFFS.csv
--      Columns: TARIFF_ID, NAME, MONTHLY_FEE,
--               DATA_LIMIT, MINUTE_LIMIT, SMS_LIMIT
-- =============================================================

CREATE TABLE TARIFFS (
    TARIFF_ID    NUMBER(5)       NOT NULL,
    NAME         VARCHAR2(100)   NOT NULL,
    -- Monthly fee in TRY (Turkish Lira). Stored as NUMBER(10,2)
    -- to support future decimal pricing.
    MONTHLY_FEE  NUMBER(10, 2)   NOT NULL,
    -- Limits are stored in their natural units:
    --   DATA_LIMIT   → Megabytes  (0 = unlimited for that resource)
    --   MINUTE_LIMIT → Minutes
    --   SMS_LIMIT    → SMS count
    DATA_LIMIT   NUMBER(10)      DEFAULT 0 NOT NULL,
    MINUTE_LIMIT NUMBER(10)      DEFAULT 0 NOT NULL,
    SMS_LIMIT    NUMBER(10)      DEFAULT 0 NOT NULL,

    -- ── Constraints ────────────────────────────────────────
    CONSTRAINT PK_TARIFFS        PRIMARY KEY (TARIFF_ID),
    CONSTRAINT UQ_TARIFFS_NAME   UNIQUE      (NAME),
    CONSTRAINT CK_TARIFFS_FEE    CHECK       (MONTHLY_FEE >= 0),
    CONSTRAINT CK_TARIFFS_DATA   CHECK       (DATA_LIMIT  >= 0),
    CONSTRAINT CK_TARIFFS_MIN    CHECK       (MINUTE_LIMIT >= 0),
    CONSTRAINT CK_TARIFFS_SMS    CHECK       (SMS_LIMIT   >= 0)
);

COMMENT ON TABLE  TARIFFS             IS 'Catalogue of available subscription tariff plans.';
COMMENT ON COLUMN TARIFFS.TARIFF_ID   IS 'Surrogate primary key.';
COMMENT ON COLUMN TARIFFS.NAME        IS 'Commercial name of the tariff plan.';
COMMENT ON COLUMN TARIFFS.MONTHLY_FEE IS 'Monthly subscription fee in TRY.';
COMMENT ON COLUMN TARIFFS.DATA_LIMIT  IS 'Included data allowance in MB. 0 = not included.';
COMMENT ON COLUMN TARIFFS.MINUTE_LIMIT IS 'Included voice minutes. 0 = not included.';
COMMENT ON COLUMN TARIFFS.SMS_LIMIT   IS 'Included SMS count. 0 = not included.';


-- =============================================================
--  2.  CUSTOMERS
--      Source: CUSTOMERS.csv
--      Columns: CUSTOMER_ID, NAME, CITY, SIGNUP_DATE, TARIFF_ID
-- =============================================================

CREATE TABLE CUSTOMERS (
    CUSTOMER_ID  NUMBER(10)      NOT NULL,
    NAME         VARCHAR2(100)   NOT NULL,
    CITY         VARCHAR2(100)   NOT NULL,
    -- Stored as DATE; CSV format is DD/MM/YYYY
    SIGNUP_DATE  DATE            NOT NULL,
    -- Foreign key to TARIFFS — every customer must have a tariff
    TARIFF_ID    NUMBER(5)       NOT NULL,

    -- ── Constraints ────────────────────────────────────────
    CONSTRAINT PK_CUSTOMERS          PRIMARY KEY (CUSTOMER_ID),
    CONSTRAINT FK_CUSTOMERS_TARIFF   FOREIGN KEY (TARIFF_ID)
        REFERENCES TARIFFS (TARIFF_ID)
        ON DELETE RESTRICT,
    CONSTRAINT CK_CUSTOMERS_DATE     CHECK (SIGNUP_DATE <= SYSDATE)
);

COMMENT ON TABLE  CUSTOMERS              IS 'Telecom subscriber master records.';
COMMENT ON COLUMN CUSTOMERS.CUSTOMER_ID  IS 'Surrogate primary key; matches CSV CUSTOMER_ID.';
COMMENT ON COLUMN CUSTOMERS.NAME         IS 'First name of the subscriber.';
COMMENT ON COLUMN CUSTOMERS.CITY         IS 'City of residence (uppercase Turkish city name).';
COMMENT ON COLUMN CUSTOMERS.SIGNUP_DATE  IS 'Date the customer subscribed (DD/MM/YYYY in CSV).';
COMMENT ON COLUMN CUSTOMERS.TARIFF_ID    IS 'FK to TARIFFS — the customers active tariff plan.';

-- ── Indexes ────────────────────────────────────────────────
-- Speed up tariff-distribution and city-distribution queries
CREATE INDEX IDX_CUSTOMERS_TARIFF    ON CUSTOMERS (TARIFF_ID);
CREATE INDEX IDX_CUSTOMERS_CITY      ON CUSTOMERS (CITY);
CREATE INDEX IDX_CUSTOMERS_SIGNUP    ON CUSTOMERS (SIGNUP_DATE);


-- =============================================================
--  3.  MONTHLY_STATS
--      Source: MONTHLY_STATS.csv
--      Columns: ID, CUSTOMER_ID, DATA_USAGE, MINUTE_USAGE,
--               SMS_USAGE, PAYMENT_STATUS
-- =============================================================

CREATE TABLE MONTHLY_STATS (
    ID             NUMBER(10)     NOT NULL,
    CUSTOMER_ID    NUMBER(10)     NOT NULL,
    -- Usage values match the unit of the corresponding TARIFFS limit:
    --   DATA_USAGE   → MB  (NUMBER with 2 decimal places for precision)
    --   MINUTE_USAGE → Minutes (integer)
    --   SMS_USAGE    → SMS count (integer)
    DATA_USAGE     NUMBER(12, 2)  DEFAULT 0 NOT NULL,
    MINUTE_USAGE   NUMBER(10)     DEFAULT 0 NOT NULL,
    SMS_USAGE      NUMBER(10)     DEFAULT 0 NOT NULL,
    -- Payment status: PAID | UNPAID
    PAYMENT_STATUS VARCHAR2(20)   NOT NULL,

    -- ── Constraints ────────────────────────────────────────
    CONSTRAINT PK_MONTHLY_STATS         PRIMARY KEY (ID),
    CONSTRAINT FK_STATS_CUSTOMER        FOREIGN KEY (CUSTOMER_ID)
        REFERENCES CUSTOMERS (CUSTOMER_ID)
        ON DELETE CASCADE,
    CONSTRAINT UQ_STATS_CUSTOMER        UNIQUE (CUSTOMER_ID),   -- one record per customer per month
    CONSTRAINT CK_STATS_DATA_USAGE      CHECK (DATA_USAGE   >= 0),
    CONSTRAINT CK_STATS_MINUTE_USAGE    CHECK (MINUTE_USAGE >= 0),
    CONSTRAINT CK_STATS_SMS_USAGE       CHECK (SMS_USAGE    >= 0),
    CONSTRAINT CK_STATS_PAYMENT_STATUS  CHECK (PAYMENT_STATUS IN ('PAID', 'UNPAID'))
);

COMMENT ON TABLE  MONTHLY_STATS                IS 'Current-month usage and payment records per customer.';
COMMENT ON COLUMN MONTHLY_STATS.ID             IS 'Surrogate primary key.';
COMMENT ON COLUMN MONTHLY_STATS.CUSTOMER_ID    IS 'FK to CUSTOMERS — the subscriber this record belongs to.';
COMMENT ON COLUMN MONTHLY_STATS.DATA_USAGE     IS 'Data consumed this month in MB.';
COMMENT ON COLUMN MONTHLY_STATS.MINUTE_USAGE   IS 'Voice minutes consumed this month.';
COMMENT ON COLUMN MONTHLY_STATS.SMS_USAGE      IS 'SMS messages sent this month.';
COMMENT ON COLUMN MONTHLY_STATS.PAYMENT_STATUS IS 'Whether the monthly fee has been paid (PAID | UNPAID).';

-- ── Indexes ────────────────────────────────────────────────
-- Speed up payment-status distribution and usage-threshold queries
CREATE INDEX IDX_STATS_PAYMENT  ON MONTHLY_STATS (PAYMENT_STATUS);
CREATE INDEX IDX_STATS_CUSTOMER ON MONTHLY_STATS (CUSTOMER_ID);


-- =============================================================
--  VERIFICATION  — quick sanity check after creation
-- =============================================================

SELECT
    table_name,
    num_rows
FROM
    user_tables
WHERE
    table_name IN ('TARIFFS', 'CUSTOMERS', 'MONTHLY_STATS')
ORDER BY
    table_name;
