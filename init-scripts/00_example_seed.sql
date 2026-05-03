-- =============================================================
--  init-scripts/00_example_seed.sql
--
--  This file is executed automatically by the Oracle container
--  on first startup (via /opt/oracle/scripts/startup mount).
--
--  Naming convention: prefix files with NN_ to control execution order.
--    00_schema.sql   → table creation / DDL
--    01_data.sql     → seed data / DML
--    02_indexes.sql  → indexes & constraints
--
--  Replace this placeholder with your actual TABLE_CREATION_SCRIPTS.sql
--  and data-import statements.
-- =============================================================

-- Example: create a simple test table to verify the seed mechanism works.
BEGIN
  EXECUTE IMMEDIATE 'CREATE TABLE seed_test (id NUMBER, label VARCHAR2(100))';
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE != -955 THEN   -- ORA-00955: name already used
      RAISE;
    END IF;
END;
/

INSERT INTO seed_test (id, label) VALUES (1, 'Seed executed successfully');
COMMIT;
