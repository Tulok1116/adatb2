-- =====================================================================
-- Gyakorló: trigger, ütemezett feladat és a ZH-k kimaradt témái – MEGOLDÁSOK
-- RENDEZVENY_GYAK sémában. Minden feladat előtt futtasd újra
-- a setup_rendezveny.sql B részét (az eredeti adatokra vonatkoznak a tesztek).
-- A 7. feladathoz egyszer, adminként:  GRANT CREATE JOB TO rendezveny_gyak;
-- =====================================================================
SET SERVEROUTPUT ON;

-- FONTOS: a feladatok NEM egymás után futtatandók. Minden feladat előtt
-- futtasd újra a setup_rendezveny.sql B részét (az eldobja a 4 alaptáblát
-- a rajtuk lévő triggerekkel együtt), és utána csak az adott feladat részét.

-- =====================================================================
-- 1. Üres másolat tábla és szétválogatás egy utasítással
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
BEGIN
    FOR t IN (SELECT table_name FROM user_tables WHERE table_name IN ('JEGY_OLCSO', 'JEGY_DRAGA')) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
    END LOOP;
END;
/
-- 1) szerkezet másolása adatok nélkül (a WHERE 1 = 0 sosem igaz)
CREATE TABLE jegy_olcso AS SELECT * FROM jegy WHERE 1 = 0;
CREATE TABLE jegy_draga AS SELECT * FROM jegy WHERE 1 = 0;

-- 2) szétválogatás egyetlen utasítással
INSERT FIRST
    WHEN ar < 5000 THEN INTO jegy_olcso
    ELSE                INTO jegy_draga
SELECT * FROM jegy;
COMMIT;
-- Itt az INSERT ALL is ugyanezt adná, mert a két ág nem fedi egymást
-- (az ELSE csak akkor fut, ha egyik WHEN sem igaz).

SELECT COUNT(*) FROM jegy_olcso;   -- 4
SELECT COUNT(*) FROM jegy_draga;   -- 9

-- 3) több sor egyszerre
INSERT ALL
    INTO vendeg (id, nev, email) VALUES (106, 'Molnár Lili',    'lili.molnar@mail.hu')
    INTO vendeg (id, nev, email) VALUES (107, 'Horváth Bence',  'bence.horvath@mail.hu')
SELECT * FROM dual;
COMMIT;
SELECT COUNT(*) FROM vendeg;       -- 8

-- 4) A gondolkodós kérdés válasza:
--    WHEN ar < 7000 THEN INTO jegy_olcso / WHEN ar >= 6000 THEN INTO jegy_draga
--    INSERT ALL:   olcsó 9, drága 8  (a 6000-es és 6750-es jegyek MINDKÉT táblába bekerülnek)
--    INSERT FIRST: olcsó 9, drága 4  (az első igaz ág "elviszi" a sort, a 2. ág csak a 7000+ jegyeket kapja)

-- =====================================================================
-- 2. Automatikus azonosító szekvenciából
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE vendeg_seq';
EXCEPTION
    WHEN OTHERS THEN NULL;     -- ha még nem létezik, nincs mit eldobni
END;
/
CREATE SEQUENCE vendeg_seq START WITH 106 INCREMENT BY 1;

CREATE OR REPLACE TRIGGER trg_vendeg_id
    BEFORE INSERT ON vendeg
    FOR EACH ROW
    WHEN (NEW.id IS NULL)            -- a WHEN-ben kettőspont nélkül!
BEGIN
    :NEW.id := vendeg_seq.NEXTVAL;
END;
/

INSERT INTO vendeg (nev, email) VALUES ('Molnár Lili', 'lili.molnar@mail.hu');
INSERT INTO vendeg VALUES (200, 'Teszt Elek', 'teszt@mail.hu');
COMMIT;
SELECT id, nev FROM vendeg WHERE id >= 106 ORDER BY id;   -- 106 Molnár Lili, 200 Teszt Elek

-- =====================================================================
-- 3. Naplózó mezők (zh3 1. feladata alapján)
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
ALTER TABLE jegy ADD (
    letrehozva DATE,
    modositva  DATE,
    modosito   VARCHAR2(100),
    muvelet    CHAR(1),
    verzio     NUMBER
);

CREATE OR REPLACE TRIGGER trg_jegy_naplozas
    BEFORE INSERT OR UPDATE ON jegy
    FOR EACH ROW
BEGIN
    IF INSERTING THEN
        :NEW.letrehozva := SYSDATE;
        :NEW.modositva  := NULL;
        :NEW.muvelet    := 'I';
        :NEW.verzio     := 1;
    ELSIF UPDATING THEN
        :NEW.letrehozva := :OLD.letrehozva;          -- nem írható felül
        :NEW.modositva  := SYSDATE;
        :NEW.muvelet    := 'U';
        :NEW.verzio     := NVL(:OLD.verzio, 0) + 1;  -- a régi soroknál NULL volt
    END IF;
    :NEW.modosito := SYS_CONTEXT('USERENV', 'OS_USER');
END;
/

INSERT INTO jegy (rendezveny_id, vendeg_id, ar) VALUES (15, 105, 4500);   -- id 1013
UPDATE jegy SET ar = 4000 WHERE id = 1013;
UPDATE jegy SET ar = 6100 WHERE id = 1000;
UPDATE jegy SET letrehozva = DATE '2000-01-01' WHERE id = 1013;
COMMIT;

SELECT id, ar, letrehozva, modositva, modosito, muvelet, verzio
  FROM jegy WHERE id IN (1000, 1013);
-- 1013: U, verzio 3 (beszúrás 1, ármódosítás 2, a letrehozva-próbálkozás 3), letrehozva = a beszúrás napja
-- 1000: U, verzio 1

-- =====================================================================
-- 4. Törlés naplózása
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
BEGIN
    FOR t IN (SELECT table_name FROM user_tables WHERE table_name IN ('JEGY_TORLES_NAPLO')) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
    END LOOP;
END;
/
CREATE TABLE jegy_torles_naplo (
    id            NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT jegy_torles_naplo_id_pk PRIMARY KEY,
    jegy_id       NUMBER,
    rendezveny_id NUMBER,
    vendeg_id     NUMBER,
    ar            NUMBER,
    torolve       DATE DEFAULT SYSDATE NOT NULL,
    torolte       VARCHAR2(128)
);

CREATE OR REPLACE TRIGGER trg_jegy_torles
    AFTER DELETE ON jegy
    FOR EACH ROW
BEGIN
    INSERT INTO jegy_torles_naplo (jegy_id, rendezveny_id, vendeg_id, ar, torolte)
    VALUES (:OLD.id, :OLD.rendezveny_id, :OLD.vendeg_id, :OLD.ar, USER);
END;
/

DELETE FROM jegy WHERE rendezveny_id = 11;
SELECT * FROM jegy_torles_naplo;    -- 2 sor: 1003, 1004
ROLLBACK;
SELECT * FROM jegy_torles_naplo;    -- 0 sor
SELECT COUNT(*) FROM jegy WHERE rendezveny_id = 11;   -- 2, visszajöttek
-- Miért? A trigger INSERT-je ugyanannak a tranzakciónak a része, mint a DELETE,
-- ezért a ROLLBACK mindkettőt visszavonja. Ha a naplónak a visszagörgetés után is
-- meg kellene maradnia, autonóm tranzakciós eljárással kellene naplózni.

-- =====================================================================
-- 5. Üzleti szabály triggerrel
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
CREATE OR REPLACE TRIGGER trg_jegy_szabaly
    BEFORE INSERT ON jegy
    FOR EACH ROW
DECLARE
    v_kapacitas helyszin.kapacitas%TYPE;
    v_datum     rendezveny.datum%TYPE;
    v_db        NUMBER;
BEGIN
    SELECT h.kapacitas, r.datum
      INTO v_kapacitas, v_datum
      FROM rendezveny r
      JOIN helyszin h ON h.id = r.helyszin_id
     WHERE r.id = :NEW.rendezveny_id;

    IF v_datum < TRUNC(SYSDATE) THEN
        RAISE_APPLICATION_ERROR(-20101, 'A rendezvény már lezajlott.');
    END IF;

    SELECT COUNT(*) INTO v_db FROM jegy WHERE rendezveny_id = :NEW.rendezveny_id;
    IF v_db >= v_kapacitas THEN
        RAISE_APPLICATION_ERROR(-20100, 'Telt ház: nincs több szabad hely.');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        NULL;    -- nem létező rendezvény: ezt a külső kulcs úgyis jelzi
END;
/

BEGIN
    INSERT INTO jegy (rendezveny_id, vendeg_id, ar) VALUES (10, 105, 6000);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;   -- ORA-20100
/
BEGIN
    INSERT INTO jegy (rendezveny_id, vendeg_id, ar) VALUES (11, 105, 8000);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;   -- ORA-20101
/
INSERT INTO jegy (rendezveny_id, vendeg_id, ar) VALUES (15, 105, 4500);  -- sikeres
COMMIT;

-- Többsoros beszúrás: ORA-04091 (table JEGY is mutating)
BEGIN
    INSERT INTO jegy (rendezveny_id, vendeg_id, ar)
    SELECT 15, id, 4500 FROM vendeg WHERE id IN (103, 104);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;
/

-- Szorgalmi: utasításszintű trigger (FOR EACH ROW nélkül, nincs :NEW/:OLD)
-- Az egész utasítás után egyszer fut, ezért lekérdezheti a jegy táblát.
ALTER TRIGGER trg_jegy_szabaly DISABLE;      -- a soronkéntit kikapcsoljuk

CREATE OR REPLACE TRIGGER trg_jegy_kapacitas_utasitas
    AFTER INSERT ON jegy
DECLARE
    v_db NUMBER;
BEGIN
    SELECT COUNT(*)
      INTO v_db
      FROM rendezveny r
      JOIN helyszin h ON h.id = r.helyszin_id
     WHERE (SELECT COUNT(*) FROM jegy j WHERE j.rendezveny_id = r.id) > h.kapacitas;

    IF v_db > 0 THEN
        RAISE_APPLICATION_ERROR(-20100, 'Kapacitástúllépés: a beszúrás visszavonva.');
    END IF;
END;
/

INSERT INTO jegy (rendezveny_id, vendeg_id, ar)
SELECT 15, id, 4500 FROM vendeg WHERE id IN (103, 104);       -- 2 sor, sikeres
COMMIT;

BEGIN
    INSERT INTO jegy (rendezveny_id, vendeg_id, ar)
    SELECT 10, id, 6000 FROM vendeg WHERE id IN (103, 104);   -- a 10-es tele van
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END; -- ORA-20100, egyik sor sem kerül be
/

-- =====================================================================
-- 6. Nézetre írt trigger (INSTEAD OF)
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
CREATE OR REPLACE VIEW vw_jegy_lista AS
SELECT j.id    AS jegy_id,
       v.nev   AS vendeg_nev,
       r.cim   AS rendezveny_cim,
       j.ar
  FROM jegy j
  JOIN vendeg v     ON v.id = j.vendeg_id
  JOIN rendezveny r ON r.id = j.rendezveny_id;

CREATE OR REPLACE TRIGGER trg_jegy_lista
    INSTEAD OF INSERT OR DELETE ON vw_jegy_lista
    FOR EACH ROW
DECLARE
    v_vendeg_id     vendeg.id%TYPE;
    v_rendezveny_id rendezveny.id%TYPE;
    v_alapar        rendezveny.alapar%TYPE;
BEGIN
    IF INSERTING THEN
        BEGIN
            SELECT id INTO v_vendeg_id FROM vendeg WHERE nev = :NEW.vendeg_nev;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20110, 'Nincs ilyen vendég: ' || :NEW.vendeg_nev);
        END;

        BEGIN
            SELECT id, alapar INTO v_rendezveny_id, v_alapar
              FROM rendezveny WHERE cim = :NEW.rendezveny_cim;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20110, 'Nincs ilyen rendezvény: ' || :NEW.rendezveny_cim);
        END;

        INSERT INTO jegy (rendezveny_id, vendeg_id, ar)
        VALUES (v_rendezveny_id, v_vendeg_id, NVL(:NEW.ar, v_alapar));

    ELSIF DELETING THEN
        DELETE FROM jegy WHERE id = :OLD.jegy_id;
    END IF;
END;
/

INSERT INTO vw_jegy_lista (vendeg_nev, rendezveny_cim) VALUES ('Fekete Márk', 'Hamlet');
SELECT * FROM vw_jegy_lista WHERE vendeg_nev = 'Fekete Márk';   -- 1 sor, 7500 Ft
DELETE FROM vw_jegy_lista WHERE vendeg_nev = 'Fekete Márk';
SELECT * FROM vw_jegy_lista WHERE vendeg_nev = 'Fekete Márk';   -- 0 sor
COMMIT;
BEGIN
    INSERT INTO vw_jegy_lista (vendeg_nev, rendezveny_cim) VALUES ('Senki Sem', 'Hamlet');
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;   -- ORA-20110
/

-- =====================================================================
-- 7. Ütemezett feladat (DBMS_SCHEDULER)
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
ALTER TABLE rendezveny ADD statusz VARCHAR2(20) DEFAULT 'AKTIV' NOT NULL;

-- hiba_naplo létrehozása, ha még nincs
DECLARE
    v_db NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_db FROM user_tables WHERE table_name = 'HIBA_NAPLO';
    IF v_db = 0 THEN
        EXECUTE IMMEDIATE 'CREATE TABLE hiba_naplo (
            id     NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT hiba_naplo_id_pk PRIMARY KEY,
            ido    TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
            hely   VARCHAR2(4000),
            uzenet VARCHAR2(4000))';
    END IF;
END;
/

CREATE OR REPLACE PROCEDURE prc_lezajlott_jeloles IS
    v_hiba VARCHAR2(4000);
BEGIN
    UPDATE rendezveny
       SET statusz = 'LEZAJLOTT'
     WHERE datum < TRUNC(SYSDATE)
       AND statusz = 'AKTIV';
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        v_hiba := SQLERRM;
        ROLLBACK;                         -- először visszavonás...
        INSERT INTO hiba_naplo (hely, uzenet)
        VALUES ('prc_lezajlott_jeloles', v_hiba);
        COMMIT;                           -- ...aztán a naplósor véglegesítése
END;
/

-- A job létrehozása, újrafuttathatóan
DECLARE
    e_nincs_job EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_nincs_job, -27475);    -- ORA-27475: a job nem létezik
BEGIN
    BEGIN
        DBMS_SCHEDULER.DROP_JOB('JOB_LEZAJLOTT_JELOLES');
    EXCEPTION
        WHEN e_nincs_job THEN NULL;                -- csak ezt a hibát nyeljük le
    END;

    DBMS_SCHEDULER.CREATE_JOB(
        job_name        => 'JOB_LEZAJLOTT_JELOLES',
        job_type        => 'STORED_PROCEDURE',
        job_action      => 'PRC_LEZAJLOTT_JELOLES',
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY;BYHOUR=2;BYMINUTE=0;BYSECOND=0',
        enabled         => TRUE,
        comments        => 'Lezajlott rendezvények megjelölése naponta 2:00-kor'
    );
END;
/
-- Ugyanez PL/SQL blokkal (a zh3-ban így is jó):
--   job_type   => 'PLSQL_BLOCK',
--   job_action => 'BEGIN prc_lezajlott_jeloles; END;',

-- Kézi indítás teszteléshez
EXEC DBMS_SCHEDULER.RUN_JOB('JOB_LEZAJLOTT_JELOLES');

SELECT id, cim, statusz FROM rendezveny ORDER BY id;     -- a 11-es LEZAJLOTT
SELECT job_name, enabled, state, next_run_date FROM user_scheduler_jobs;
SELECT job_name, status, actual_start_date, additional_info
  FROM user_scheduler_job_run_details
 ORDER BY actual_start_date DESC;

-- =====================================================================
-- 8. Objektumtípus saját konstruktorral és metódussal
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
CREATE OR REPLACE TYPE ty_jegy_info AS OBJECT (
    vendeg_nev     VARCHAR2(100),
    rendezveny_cim VARCHAR2(100),
    ar             NUMBER,

    CONSTRUCTOR FUNCTION ty_jegy_info (p_vendeg_nev VARCHAR2) RETURN SELF AS RESULT,
    MEMBER FUNCTION leiras RETURN VARCHAR2
);
/

CREATE OR REPLACE TYPE BODY ty_jegy_info AS

    CONSTRUCTOR FUNCTION ty_jegy_info (p_vendeg_nev VARCHAR2) RETURN SELF AS RESULT IS
    BEGIN
        SELF.vendeg_nev     := p_vendeg_nev;
        SELF.rendezveny_cim := 'Nincs jegy';
        SELF.ar             := 0;
        RETURN;
    END;

    MEMBER FUNCTION leiras RETURN VARCHAR2 IS
    BEGIN
        -- a CASE ELSE nélkül NULL-t ad, a NULL hozzáfűzése pedig nem változtat a szövegen
        RETURN vendeg_nev || ': ' || rendezveny_cim
               || CASE WHEN ar > 0 THEN ' (' || ar || ' Ft)' END;
    END;

END;
/

CREATE OR REPLACE TYPE ty_jegy_info_list AS TABLE OF ty_jegy_info;
/

CREATE OR REPLACE FUNCTION fnc_vendeg_jegyei (p_vendeg_id IN NUMBER)
    RETURN ty_jegy_info_list
IS
    v_nev   vendeg.nev%TYPE;
    v_lista ty_jegy_info_list;
BEGIN
    SELECT nev INTO v_nev FROM vendeg WHERE id = p_vendeg_id;   -- nincs: NO_DATA_FOUND

    -- 3 argumentum = a beépített konstruktor
    SELECT ty_jegy_info(v.nev, r.cim, j.ar)
      BULK COLLECT INTO v_lista
      FROM jegy j
      JOIN vendeg v     ON v.id = j.vendeg_id
      JOIN rendezveny r ON r.id = j.rendezveny_id
     WHERE j.vendeg_id = p_vendeg_id
     ORDER BY r.datum;

    IF v_lista.COUNT = 0 THEN
        v_lista := ty_jegy_info_list(ty_jegy_info(v_nev));       -- 1 argumentum = a saját
    END IF;

    RETURN v_lista;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN ty_jegy_info_list(ty_jegy_info('Ismeretlen vendég'));
END;
/

DECLARE
    v_lista ty_jegy_info_list;
BEGIN
    FOR r IN (SELECT column_value AS id FROM TABLE(sys.odcinumberlist(102, 105, 999))) LOOP
        v_lista := fnc_vendeg_jegyei(r.id);
        FOR i IN 1 .. v_lista.COUNT LOOP
            DBMS_OUTPUT.PUT_LINE(v_lista(i).leiras);
        END LOOP;
    END LOOP;
END;
/
-- Szabó Réka: Jazz est (6000 Ft)
-- Szabó Réka: Hamlet (6750 Ft)
-- Fekete Márk: Nincs jegy
-- Ismeretlen vendég: Nincs jegy

SELECT VALUE(t).leiras() AS leiras FROM TABLE(fnc_vendeg_jegyei(102)) t;

-- =====================================================================
-- 9. Csomag inicializáló blokkal, beállítás táblából
-- =====================================================================
-- >>> Előtte: setup_rendezveny.sql B része <<<
BEGIN
    FOR t IN (SELECT table_name FROM user_tables WHERE table_name IN ('BEALLITAS')) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
    END LOOP;
END;
/
CREATE TABLE beallitas (
    kulcs VARCHAR2(50) CONSTRAINT beallitas_kulcs_pk PRIMARY KEY,
    ertek NUMBER NOT NULL
);
INSERT INTO beallitas VALUES ('TORZS_HATAR', 3);
INSERT INTO beallitas VALUES ('KEDVEZMENY', 10);
COMMIT;

CREATE OR REPLACE PACKAGE pkg_vendeg_elemzo IS
    FUNCTION  vendeg_tipus (p_vendeg_id IN NUMBER) RETURN VARCHAR2;
    PROCEDURE print_programja (p_vendeg_id IN NUMBER);
    PROCEDURE ujratolt;
END pkg_vendeg_elemzo;
/

CREATE OR REPLACE PACKAGE BODY pkg_vendeg_elemzo IS

    gv_torzs_hatar NUMBER;      -- privát csomagváltozók
    gv_kedvezmeny  NUMBER;

    PROCEDURE betolt IS         -- privát: nincs a specifikációban
    BEGIN
        SELECT ertek INTO gv_torzs_hatar FROM beallitas WHERE kulcs = 'TORZS_HATAR';
        SELECT ertek INTO gv_kedvezmeny  FROM beallitas WHERE kulcs = 'KEDVEZMENY';
    END betolt;

    FUNCTION vendeg_tipus (p_vendeg_id IN NUMBER) RETURN VARCHAR2 IS
        v_db NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_db FROM jegy WHERE vendeg_id = p_vendeg_id;

        IF v_db = 0 THEN
            RETURN 'Új vendég';
        ELSIF v_db >= gv_torzs_hatar THEN
            RETURN 'Törzsvendég (' || gv_kedvezmeny || '% kedvezmény)';
        ELSE
            RETURN 'Alkalmi vendég';
        END IF;
    END vendeg_tipus;

    PROCEDURE print_programja (p_vendeg_id IN NUMBER) IS
        v_db     NUMBER;
        v_szoveg VARCHAR2(4000);
    BEGIN
        SELECT COUNT(*) INTO v_db FROM jegy WHERE vendeg_id = p_vendeg_id;

        IF v_db = 0 THEN
            DBMS_OUTPUT.PUT_LINE('Nincs jegye');
        ELSIF v_db = 1 THEN
            SELECT r.cim INTO v_szoveg
              FROM jegy j
              JOIN rendezveny r ON r.id = j.rendezveny_id
             WHERE j.vendeg_id = p_vendeg_id;
            DBMS_OUTPUT.PUT_LINE('Egy rendezvény: ' || v_szoveg);
        ELSE
            SELECT LISTAGG(r.cim, ', ') WITHIN GROUP (ORDER BY r.cim)
              INTO v_szoveg
              FROM jegy j
              JOIN rendezveny r ON r.id = j.rendezveny_id
             WHERE j.vendeg_id = p_vendeg_id;
            DBMS_OUTPUT.PUT_LINE(v_db || ' rendezvény: ' || v_szoveg);
        END IF;
    END print_programja;

    PROCEDURE ujratolt IS
    BEGIN
        betolt;
        DBMS_OUTPUT.PUT_LINE('Beállítások újratöltve: határ = ' || gv_torzs_hatar
                             || ', kedvezmény = ' || gv_kedvezmeny || '%');
    END ujratolt;

BEGIN
    -- inicializáló blokk: munkamenetenként egyszer, az első használatkor fut le
    betolt;
END pkg_vendeg_elemzo;
/

BEGIN
    DBMS_OUTPUT.PUT_LINE(pkg_vendeg_elemzo.vendeg_tipus(100));   -- Törzsvendég (10% kedvezmény)
    DBMS_OUTPUT.PUT_LINE(pkg_vendeg_elemzo.vendeg_tipus(102));   -- Alkalmi vendég
    DBMS_OUTPUT.PUT_LINE(pkg_vendeg_elemzo.vendeg_tipus(105));   -- Új vendég
    pkg_vendeg_elemzo.print_programja(102);   -- 2 rendezvény: Hamlet, Jazz est
    pkg_vendeg_elemzo.print_programja(103);   -- 3 rendezvény: Kosárlabda döntő, Rock éjszaka, Vígjáték est
    pkg_vendeg_elemzo.print_programja(105);   -- Nincs jegye
END;
/

UPDATE beallitas SET ertek = 2 WHERE kulcs = 'TORZS_HATAR';
COMMIT;

BEGIN
    DBMS_OUTPUT.PUT_LINE(pkg_vendeg_elemzo.vendeg_tipus(102));   -- még mindig Alkalmi vendég
    pkg_vendeg_elemzo.ujratolt;
    DBMS_OUTPUT.PUT_LINE(pkg_vendeg_elemzo.vendeg_tipus(102));   -- Törzsvendég (10% kedvezmény)
END;
/

INSERT INTO jegy (rendezveny_id, vendeg_id, ar) VALUES (15, 105, 4500);
COMMIT;
EXEC pkg_vendeg_elemzo.print_programja(105);   -- Egy rendezvény: Akusztik délután
