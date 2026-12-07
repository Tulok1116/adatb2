-- Aktív munkamenetek leállítása, ha már létezik a felhasználó
DECLARE
    CURSOR cur IS
        SELECT 'ALTER SYSTEM KILL SESSION ''' || sid || ',' || serial# || ''' IMMEDIATE' AS cmd
        FROM v$session
        WHERE username = 'ETEL_RENDELES';
BEGIN
    FOR c IN cur LOOP
        EXECUTE IMMEDIATE c.cmd;
    END LOOP;
END;
/

-- Séma törlése, ha már létezik
DECLARE
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM dba_users WHERE username = 'ETEL_RENDELES';
    IF v_count = 1 THEN
        EXECUTE IMMEDIATE 'DROP USER ETEL_RENDELES CASCADE';
    END IF;
END;
/

-- Séma létrehozása és jogosultságok megadása
CREATE USER ETEL_RENDELES
    IDENTIFIED BY komolyJelszo
    DEFAULT TABLESPACE users
    QUOTA UNLIMITED ON users;

GRANT CREATE SESSION TO ETEL_RENDELES;
GRANT CREATE TABLE TO ETEL_RENDELES;
GRANT CREATE VIEW TO ETEL_RENDELES;
GRANT CREATE SEQUENCE TO ETEL_RENDELES;
GRANT CREATE PROCEDURE TO ETEL_RENDELES;
GRANT CREATE TRIGGER TO ETEL_RENDELES;
GRANT CREATE TYPE TO ETEL_RENDELES;
