-- =====================================================================
-- Gyakorló feladatsor: csomagok, függvények, eljárások – MEGOLDÁSOK
-- RENDEZVENY_GYAK sémában. Minden feladat tesztje elõtt futtasd újra
-- a setup_rendezveny.sql B részét (az eredeti adatokra vonatkoznak).
-- =====================================================================
SET SERVEROUTPUT ON;

-- =====================================================================
-- F1 – Szabad helyek száma (függvény, NULL nem létezõ adatra)
-- =====================================================================
CREATE OR REPLACE FUNCTION fnc_szabad_helyek (p_rendezveny_id IN NUMBER)
    RETURN NUMBER
IS
    v_kapacitas helyszin.kapacitas%TYPE;
    v_eladott   NUMBER;
BEGIN
    -- ez dobhat NO_DATA_FOUND-ot (nincs ilyen rendezvény)
    SELECT h.kapacitas
      INTO v_kapacitas
      FROM rendezveny r
      JOIN helyszin h ON h.id = r.helyszin_id
     WHERE r.id = p_rendezveny_id;

    -- a COUNT(*) sosem dob kivételt, legfeljebb 0
    SELECT COUNT(*) INTO v_eladott FROM jegy WHERE rendezveny_id = p_rendezveny_id;

    RETURN v_kapacitas - v_eladott;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END;
/

SELECT fnc_szabad_helyek(10) AS r10,   -- 0
       fnc_szabad_helyek(12) AS r12,   -- 2
       fnc_szabad_helyek(15) AS r15,   -- 3
       fnc_szabad_helyek(99) AS r99    -- NULL
  FROM dual;

-- szorgalmi
SELECT cim, fnc_szabad_helyek(id) AS szabad FROM rendezveny ORDER BY datum;

-- =====================================================================
-- F2 – Rendezvény adatlapja (több OUT paraméter, %ROWTYPE)
-- =====================================================================
CREATE OR REPLACE PROCEDURE prc_rendezveny_adatok (
    p_id       IN  NUMBER,
    p_cim      OUT VARCHAR2,
    p_helyszin OUT VARCHAR2,
    p_datum    OUT DATE,
    p_eladott  OUT NUMBER
) IS
    v_r rendezveny%ROWTYPE;
BEGIN
    SELECT * INTO v_r FROM rendezveny WHERE id = p_id;

    p_cim   := v_r.cim;
    p_datum := v_r.datum;

    SELECT nev INTO p_helyszin FROM helyszin WHERE id = v_r.helyszin_id;
    SELECT COUNT(*) INTO p_eladott FROM jegy WHERE rendezveny_id = p_id;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        p_cim      := NULL;
        p_helyszin := NULL;
        p_datum    := NULL;
        p_eladott  := NULL;
        DBMS_OUTPUT.PUT_LINE('Nincs ilyen rendezvény: ' || p_id);
END;
/

DECLARE
    v_cim   rendezveny.cim%TYPE;
    v_hely  helyszin.nev%TYPE;
    v_datum DATE;
    v_db    NUMBER;
BEGIN
    prc_rendezveny_adatok(12, v_cim, v_hely, v_datum, v_db);
    IF v_cim IS NOT NULL THEN
        DBMS_OUTPUT.PUT_LINE(v_cim || ' | ' || v_hely || ' | '
                             || TO_CHAR(v_datum, 'YYYY.MM.DD.') || ' | ' || v_db);
    END IF;
    -- Hamlet | Városi Színház | 2027.03.15. | 3

    prc_rendezveny_adatok(99, v_cim, v_hely, v_datum, v_db);   -- Nincs ilyen rendezvény: 99
END;
/

-- =====================================================================
-- F3 – BOOLEAN függvény és SQL-bõl hívható párja
-- =====================================================================
CREATE OR REPLACE FUNCTION fnc_van_jegye (
    p_vendeg_id     IN NUMBER,
    p_rendezveny_id IN NUMBER
) RETURN BOOLEAN
IS
    v_db NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_db
      FROM jegy
     WHERE vendeg_id = p_vendeg_id
       AND rendezveny_id = p_rendezveny_id;
    RETURN v_db > 0;     -- a feltétel maga a BOOLEAN érték
END;
/

CREATE OR REPLACE FUNCTION fnc_van_jegye_szoveg (
    p_vendeg_id     IN NUMBER,
    p_rendezveny_id IN NUMBER
) RETURN VARCHAR2
IS
BEGIN
    IF fnc_van_jegye(p_vendeg_id, p_rendezveny_id) THEN
        RETURN 'IGEN';
    ELSE
        RETURN 'NEM';
    END IF;
END;
/

BEGIN
    IF fnc_van_jegye(101, 12) THEN
        DBMS_OUTPUT.PUT_LINE('Nagy Péternek van jegye a Hamletre.');
    END IF;
    IF NOT fnc_van_jegye(105, 12) THEN
        DBMS_OUTPUT.PUT_LINE('Fekete Márknak nincs jegye a Hamletre.');
    END IF;
END;
/

SELECT nev, fnc_van_jegye_szoveg(id, 12) AS hamlet FROM vendeg ORDER BY nev;
-- IGEN: Nagy Péter, Szabó Réka, Varga Zsófia

-- Ez Oracle 19c-ig hibát ad (ORA-00902 / ORA-06553 PLS-382: a BOOLEAN nem SQL-típus).
-- Oracle 23ai-tól a BOOLEAN már SQL-típus, ott lefut.
-- SELECT nev, fnc_van_jegye(id, 12) FROM vendeg;

-- =====================================================================
-- F4 – Vendéglista (paraméteres explicit kurzor, formázott kiírás)
-- =====================================================================
CREATE OR REPLACE PROCEDURE prc_vendeglista (p_rendezveny_id IN NUMBER) IS
    CURSOR c_vendegek (p_id NUMBER) IS
        SELECT v.nev, j.ar
          FROM jegy j
          JOIN vendeg v ON v.id = j.vendeg_id
         WHERE j.rendezveny_id = p_id
         ORDER BY v.nev;

    v_cim     rendezveny.cim%TYPE;
    v_datum   rendezveny.datum%TYPE;
    v_sorszam NUMBER := 0;
    v_osszeg  NUMBER := 0;
BEGIN
    SELECT cim, datum INTO v_cim, v_datum FROM rendezveny WHERE id = p_rendezveny_id;
    DBMS_OUTPUT.PUT_LINE(v_cim || ' – ' || TO_CHAR(v_datum, 'YYYY.MM.DD.'));

    FOR r IN c_vendegek(p_rendezveny_id) LOOP
        v_sorszam := v_sorszam + 1;
        v_osszeg  := v_osszeg + r.ar;
        DBMS_OUTPUT.PUT_LINE('  ' || v_sorszam || '. ' || r.nev || ' (' || r.ar || ' Ft)');
    END LOOP;

    IF v_sorszam = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Még nincs eladott jegy.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('Összesen: ' || v_sorszam || ' jegy, ' || v_osszeg || ' Ft');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Nincs ilyen rendezvény: ' || p_rendezveny_id);
END;
/

BEGIN
    prc_vendeglista(12);
    prc_vendeglista(15);
    prc_vendeglista(99);
END;
/

-- =====================================================================
-- F5 – Helyszín programja (0 / 1 / több eset)
-- =====================================================================
CREATE OR REPLACE FUNCTION fnc_helyszin_program (p_helyszin_id IN NUMBER)
    RETURN VARCHAR2
IS
    v_db       NUMBER;
    v_eredmeny VARCHAR2(4000);
BEGIN
    SELECT COUNT(*) INTO v_db
      FROM rendezveny
     WHERE helyszin_id = p_helyszin_id
       AND datum >= TRUNC(SYSDATE);

    CASE
        WHEN v_db = 0 THEN
            v_eredmeny := 'Nincs közelgõ program';
        WHEN v_db = 1 THEN
            SELECT 'Egy program: ' || cim || ' (' || TO_CHAR(datum, 'YYYY.MM.DD.') || ')'
              INTO v_eredmeny
              FROM rendezveny
             WHERE helyszin_id = p_helyszin_id
               AND datum >= TRUNC(SYSDATE);
        ELSE
            SELECT v_db || ' program: ' || LISTAGG(cim, ', ') WITHIN GROUP (ORDER BY datum)
              INTO v_eredmeny
              FROM rendezveny
             WHERE helyszin_id = p_helyszin_id
               AND datum >= TRUNC(SYSDATE);
    END CASE;

    RETURN v_eredmeny;
END;
/

SELECT id, fnc_helyszin_program(id) AS program FROM helyszin ORDER BY id;
-- 1: 2 program: Jazz est, Akusztik délután
-- 2: 2 program: Hamlet, Vígjáték est
-- 3: Egy program: Kosárlabda döntõ (2027.05.30.)
-- 4: Nincs közelgõ program

-- =====================================================================
-- F6 – Jegyvásárlás (hat ellenõrzés, DEFAULT, RETURNING INTO)
-- =====================================================================
CREATE OR REPLACE PROCEDURE prc_jegy_vasarlas (
    p_rendezveny_id IN  NUMBER,
    p_vendeg_id     IN  NUMBER,
    p_kedvezmeny    IN  NUMBER DEFAULT 0,
    p_jegy_id       OUT NUMBER
) IS
    v_r  rendezveny%ROWTYPE;
    v_db NUMBER;
BEGIN
    BEGIN
        SELECT * INTO v_r FROM rendezveny WHERE id = p_rendezveny_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20001, 'Nem létezõ rendezvény: ' || p_rendezveny_id);
    END;

    SELECT COUNT(*) INTO v_db FROM vendeg WHERE id = p_vendeg_id;
    IF v_db = 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Nem létezõ vendég: ' || p_vendeg_id);
    END IF;

    IF v_r.datum < TRUNC(SYSDATE) THEN
        RAISE_APPLICATION_ERROR(-20003, 'A rendezvény már lezajlott.');
    END IF;

    IF fnc_szabad_helyek(p_rendezveny_id) <= 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Nincs szabad hely.');
    END IF;

    SELECT COUNT(*) INTO v_db
      FROM jegy
     WHERE rendezveny_id = p_rendezveny_id
       AND vendeg_id = p_vendeg_id;
    IF v_db > 0 THEN
        RAISE_APPLICATION_ERROR(-20005, 'A vendégnek már van jegye erre a rendezvényre.');
    END IF;

    IF p_kedvezmeny IS NULL OR p_kedvezmeny < 0 OR p_kedvezmeny > 50 THEN
        RAISE_APPLICATION_ERROR(-20006, 'A kedvezmény 0 és 50 százalék között lehet.');
    END IF;

    INSERT INTO jegy (rendezveny_id, vendeg_id, ar, vasarlas_ideje)
    VALUES (p_rendezveny_id, p_vendeg_id,
            ROUND(v_r.alapar * (1 - p_kedvezmeny / 100)), TRUNC(SYSDATE))
    RETURNING id INTO p_jegy_id;

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        p_jegy_id := NULL;
        RAISE;
END;
/

DECLARE
    v_id NUMBER;
    PROCEDURE teszt (p_r NUMBER, p_v NUMBER, p_k NUMBER) IS
    BEGIN
        prc_jegy_vasarlas(p_r, p_v, p_k, v_id);
        DBMS_OUTPUT.PUT_LINE('OK, jegy: ' || v_id);
    EXCEPTION
        WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
    END;
BEGIN
    teszt(99, 100, 0);    -- ORA-20001
    teszt(12, 999, 0);    -- ORA-20002
    teszt(11, 105, 0);    -- ORA-20003
    teszt(10, 105, 0);    -- ORA-20004
    teszt(12, 101, 0);    -- ORA-20005
    teszt(13, 105, 60);   -- ORA-20006
    teszt(13, 105, 20);   -- OK, jegy: 1013
END;
/
SELECT * FROM jegy WHERE id = 1013;   -- ár 4000

-- A DEFAULT paraméter kihagyásakor az OUT-ot név szerint kell átadni:
--   prc_jegy_vasarlas(13, 105, p_jegy_id => v_id);

-- =====================================================================
-- F7 – Kosár csomag (állapot, túlterhelés, minden-vagy-semmi)
-- =====================================================================
CREATE OR REPLACE PACKAGE pkg_kosar IS
    PROCEDURE hozzaad (p_rendezveny_id IN NUMBER);
    PROCEDURE hozzaad (p_cim IN VARCHAR2);          -- túlterhelés
    PROCEDURE torol (p_rendezveny_id IN NUMBER);
    PROCEDURE urit;
    FUNCTION  osszeg RETURN NUMBER;
    PROCEDURE kiir;
    PROCEDURE veglegesit (p_vendeg_id IN NUMBER);
END pkg_kosar;
/

CREATE OR REPLACE PACKAGE BODY pkg_kosar IS

    -- index = rendezvény azonosító, érték = ár; a munkamenet végéig megmarad
    TYPE t_kosar IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    gv_kosar t_kosar;

    PROCEDURE hozzaad (p_rendezveny_id IN NUMBER) IS
        v_datum rendezveny.datum%TYPE;
        v_ar    rendezveny.alapar%TYPE;
    BEGIN
        IF gv_kosar.EXISTS(p_rendezveny_id) THEN
            DBMS_OUTPUT.PUT_LINE('Már a kosárban van: ' || p_rendezveny_id);
            RETURN;
        END IF;

        SELECT datum, alapar INTO v_datum, v_ar FROM rendezveny WHERE id = p_rendezveny_id;

        IF v_datum < TRUNC(SYSDATE) THEN
            DBMS_OUTPUT.PUT_LINE('Lezajlott rendezvény, nem tehetõ kosárba: ' || p_rendezveny_id);
            RETURN;
        END IF;

        gv_kosar(p_rendezveny_id) := v_ar;
        DBMS_OUTPUT.PUT_LINE('Kosárba téve: ' || p_rendezveny_id || ' (' || v_ar || ' Ft)');
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('Nem létezõ rendezvény: ' || p_rendezveny_id);
    END hozzaad;

    PROCEDURE hozzaad (p_cim IN VARCHAR2) IS
        v_id rendezveny.id%TYPE;
    BEGIN
        SELECT id INTO v_id FROM rendezveny WHERE UPPER(cim) = UPPER(p_cim);
        hozzaad(v_id);                     -- a NUMBER-es változat hívódik
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('Nincs ilyen címû rendezvény: ' || p_cim);
        WHEN TOO_MANY_ROWS THEN
            DBMS_OUTPUT.PUT_LINE('Több rendezvény is ilyen címû: ' || p_cim);
    END hozzaad;

    PROCEDURE torol (p_rendezveny_id IN NUMBER) IS
    BEGIN
        IF gv_kosar.EXISTS(p_rendezveny_id) THEN
            gv_kosar.DELETE(p_rendezveny_id);
            DBMS_OUTPUT.PUT_LINE('Törölve a kosárból: ' || p_rendezveny_id);
        ELSE
            DBMS_OUTPUT.PUT_LINE('Nincs a kosárban: ' || p_rendezveny_id);
        END IF;
    END torol;

    PROCEDURE urit IS
    BEGIN
        gv_kosar.DELETE;
    END urit;

    FUNCTION osszeg RETURN NUMBER IS
        v_i    PLS_INTEGER := gv_kosar.FIRST;
        v_ossz NUMBER := 0;
    BEGIN
        WHILE v_i IS NOT NULL LOOP
            v_ossz := v_ossz + gv_kosar(v_i);
            v_i := gv_kosar.NEXT(v_i);
        END LOOP;
        RETURN v_ossz;
    END osszeg;

    PROCEDURE kiir IS
        v_i   PLS_INTEGER := gv_kosar.FIRST;
        v_cim rendezveny.cim%TYPE;
    BEGIN
        IF v_i IS NULL THEN
            DBMS_OUTPUT.PUT_LINE('A kosár üres.');
            RETURN;
        END IF;
        WHILE v_i IS NOT NULL LOOP
            SELECT cim INTO v_cim FROM rendezveny WHERE id = v_i;
            DBMS_OUTPUT.PUT_LINE('  ' || v_cim || ': ' || gv_kosar(v_i) || ' Ft');
            v_i := gv_kosar.NEXT(v_i);
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('Összesen: ' || osszeg || ' Ft');
    END kiir;

    PROCEDURE veglegesit (p_vendeg_id IN NUMBER) IS
        v_i     PLS_INTEGER;
        v_db    NUMBER;
        v_darab NUMBER := 0;
    BEGIN
        IF gv_kosar.COUNT = 0 THEN
            DBMS_OUTPUT.PUT_LINE('A kosár üres.');
            RETURN;
        END IF;

        SELECT COUNT(*) INTO v_db FROM vendeg WHERE id = p_vendeg_id;
        IF v_db = 0 THEN
            RAISE_APPLICATION_ERROR(-20050, 'Nem létezõ vendég: ' || p_vendeg_id);
        END IF;

        v_i := gv_kosar.FIRST;
        WHILE v_i IS NOT NULL LOOP
            IF fnc_szabad_helyek(v_i) <= 0 THEN
                RAISE_APPLICATION_ERROR(-20051, 'Nincs szabad hely: ' || v_i);
            END IF;

            SELECT COUNT(*) INTO v_db
              FROM jegy
             WHERE rendezveny_id = v_i AND vendeg_id = p_vendeg_id;
            IF v_db > 0 THEN
                RAISE_APPLICATION_ERROR(-20052, 'Már van jegye erre: ' || v_i);
            END IF;

            INSERT INTO jegy (rendezveny_id, vendeg_id, ar, vasarlas_ideje)
            VALUES (v_i, p_vendeg_id, gv_kosar(v_i), TRUNC(SYSDATE));
            v_darab := v_darab + 1;

            v_i := gv_kosar.NEXT(v_i);
        END LOOP;

        COMMIT;              -- csak ha minden tétel sikerült
        gv_kosar.DELETE;
        DBMS_OUTPUT.PUT_LINE('Sikeres vásárlás: ' || v_darab || ' jegy.');
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;        -- az eddig beszúrt jegyek is visszavonódnak; a kosár marad
            DBMS_OUTPUT.PUT_LINE('A vásárlás meghiúsult, egy jegy sem készült: ' || SQLERRM);
    END veglegesit;

END pkg_kosar;
/

BEGIN
    pkg_kosar.urit;
    pkg_kosar.hozzaad(13);
    pkg_kosar.hozzaad('Akusztik délután');
    pkg_kosar.hozzaad(13);                 -- Már a kosárban van
    pkg_kosar.hozzaad(11);                 -- Lezajlott
    pkg_kosar.hozzaad('Nincs ilyen');      -- Nincs ilyen címû
    DBMS_OUTPUT.PUT_LINE('Összeg: ' || pkg_kosar.osszeg);   -- 9500
    pkg_kosar.kiir;
    pkg_kosar.veglegesit(104);             -- Sikeres vásárlás: 2 jegy.
    pkg_kosar.kiir;                        -- A kosár üres.
END;
/

BEGIN
    pkg_kosar.hozzaad(12);
    pkg_kosar.hozzaad(14);
    pkg_kosar.veglegesit(100);             -- meghiúsult: -20052 (a 14-esre már van jegye)
    pkg_kosar.kiir;                        -- a 2 tétel maradt
END;
/
SELECT COUNT(*) FROM jegy WHERE vendeg_id = 100;   -- 3 (a 12-es jegy visszavonódott)

-- =====================================================================
-- F8 – Kihasználtsági jelentés (lista kézi építése EXTEND-del)
-- =====================================================================
CREATE OR REPLACE TYPE ty_kihasznaltsag_type AS OBJECT (
    cim       VARCHAR2(100),
    kapacitas NUMBER,
    eladott   NUMBER,
    szazalek  NUMBER(5,1),
    allapot   VARCHAR2(20)
);
/
CREATE OR REPLACE TYPE ty_kihasznaltsag_list AS TABLE OF ty_kihasznaltsag_type;
/

CREATE OR REPLACE FUNCTION fnc_kihasznaltsag
    RETURN ty_kihasznaltsag_list
IS
    v_lista    ty_kihasznaltsag_list := ty_kihasznaltsag_list();   -- inicializálás!
    v_szazalek NUMBER;
    v_allapot  VARCHAR2(20);
BEGIN
    FOR s IN (SELECT r.cim, r.datum, h.kapacitas,
                     (SELECT COUNT(*) FROM jegy j WHERE j.rendezveny_id = r.id) AS eladott
                FROM rendezveny r
                JOIN helyszin h ON h.id = r.helyszin_id
               ORDER BY r.datum) LOOP

        v_szazalek := ROUND(s.eladott / s.kapacitas * 100, 1);

        v_allapot := CASE
                         WHEN s.datum < TRUNC(SYSDATE) THEN 'Lezajlott'
                         WHEN v_szazalek >= 100        THEN 'Telt ház'
                         WHEN v_szazalek >= 60         THEN 'Jól fogy'
                         WHEN v_szazalek > 0           THEN 'Lassan fogy'
                         ELSE                               'Nincs eladás'
                     END;

        v_lista.EXTEND;
        v_lista(v_lista.COUNT) :=
            ty_kihasznaltsag_type(s.cim, s.kapacitas, s.eladott, v_szazalek, v_allapot);
    END LOOP;

    RETURN v_lista;
END;
/

SELECT * FROM TABLE(fnc_kihasznaltsag());

-- =====================================================================
-- F9 – Sorszámláló bármely táblára (dinamikus azonosítók biztonságosan)
-- =====================================================================
CREATE OR REPLACE FUNCTION fnc_sorok_szama (
    p_tabla  IN VARCHAR2,
    p_oszlop IN VARCHAR2 DEFAULT NULL,
    p_ertek  IN VARCHAR2 DEFAULT NULL
) RETURN NUMBER
IS
    v_tabla  user_tables.table_name%TYPE;
    v_oszlop user_tab_columns.column_name%TYPE;
    v_sql    VARCHAR2(1000);
    v_db     NUMBER;
BEGIN
    -- 1) a táblanév csak létezõ táblára mutathat (fehérlista az adatszótárból)
    BEGIN
        SELECT table_name INTO v_tabla
          FROM user_tables
         WHERE table_name = UPPER(TRIM(p_tabla));
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20010, 'Nem létezõ tábla: ' || p_tabla);
    END;

    v_sql := 'SELECT COUNT(*) FROM ' || DBMS_ASSERT.ENQUOTE_NAME(v_tabla, FALSE);

    IF p_oszlop IS NOT NULL THEN
        -- 2) az oszlopnév is csak a tábla létezõ oszlopa lehet
        BEGIN
            SELECT column_name INTO v_oszlop
              FROM user_tab_columns
             WHERE table_name = v_tabla
               AND column_name = UPPER(TRIM(p_oszlop));
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20011, 'Nem létezõ oszlop: ' || p_oszlop);
        END;

        -- 3) az érték viszont kötött változó
        v_sql := v_sql || ' WHERE ' || DBMS_ASSERT.ENQUOTE_NAME(v_oszlop, FALSE) || ' = :ertek';
        EXECUTE IMMEDIATE v_sql INTO v_db USING p_ertek;
    ELSE
        EXECUTE IMMEDIATE v_sql INTO v_db;
    END IF;

    RETURN v_db;
END;
/

SELECT fnc_sorok_szama('jegy') FROM dual;                         -- 13
SELECT fnc_sorok_szama('JEGY', 'rendezveny_id', '14') FROM dual;  -- 4
BEGIN
    DBMS_OUTPUT.PUT_LINE(fnc_sorok_szama('nemletezo'));
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;    -- ORA-20010
/
BEGIN
    DBMS_OUTPUT.PUT_LINE(fnc_sorok_szama('jegy', 'rossz_oszlop', '1'));
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;    -- ORA-20011
/
BEGIN
    DBMS_OUTPUT.PUT_LINE(fnc_sorok_szama('jegy; DROP TABLE jegy'));
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;    -- ORA-20010, a tábla megmarad
/

-- =====================================================================
-- F10 – Rendezvénykeresõ SYS_REFCURSOR-ral
-- =====================================================================
CREATE OR REPLACE FUNCTION fnc_rendezveny_kereso (
    p_kategoria IN VARCHAR2,
    p_varos     IN VARCHAR2,
    p_max_ar    IN NUMBER,
    p_rendezes  IN VARCHAR2
) RETURN SYS_REFCURSOR
IS
    v_cur   SYS_REFCURSOR;
    v_sql   VARCHAR2(4000);
    v_order VARCHAR2(30);
BEGIN
    v_order := CASE UPPER(NVL(p_rendezes, 'DATUM'))
                   WHEN 'DATUM' THEN 'r.datum'
                   WHEN 'AR'    THEN 'r.alapar'
                   WHEN 'CIM'   THEN 'r.cim'
               END;
    IF v_order IS NULL THEN
        RAISE_APPLICATION_ERROR(-20020, 'Ismeretlen rendezés: ' || p_rendezes);
    END IF;

    v_sql := 'SELECT r.cim, h.nev, h.varos, r.datum, r.alapar '
          || 'FROM rendezveny r JOIN helyszin h ON h.id = r.helyszin_id '
          || 'WHERE 1 = 1';

    IF p_kategoria IS NOT NULL THEN
        v_sql := v_sql || ' AND UPPER(r.kategoria) = UPPER(:kat)';
    ELSE
        v_sql := v_sql || ' AND :kat IS NULL';
    END IF;

    IF p_varos IS NOT NULL THEN
        v_sql := v_sql || ' AND UPPER(h.varos) = UPPER(:varos)';
    ELSE
        v_sql := v_sql || ' AND :varos IS NULL';
    END IF;

    IF p_max_ar IS NOT NULL THEN
        v_sql := v_sql || ' AND r.alapar <= :maxar';
    ELSE
        v_sql := v_sql || ' AND :maxar IS NULL';
    END IF;

    v_sql := v_sql || ' ORDER BY ' || v_order;

    OPEN v_cur FOR v_sql USING p_kategoria, p_varos, p_max_ar;
    RETURN v_cur;                    -- nyitva adjuk vissza; a hívó zárja
EXCEPTION
    WHEN OTHERS THEN
        IF v_cur%ISOPEN THEN
            CLOSE v_cur;
        END IF;
        DBMS_OUTPUT.PUT_LINE('fnc_rendezveny_kereso hiba: ' || SQLERRM);
        RAISE;
END;
/

DECLARE
    v_cur SYS_REFCURSOR;

    PROCEDURE kiir (p_cur IN OUT SYS_REFCURSOR) IS
        v_cim   rendezveny.cim%TYPE;
        v_hely  helyszin.nev%TYPE;
        v_varos helyszin.varos%TYPE;
        v_datum DATE;
        v_ar    NUMBER;
    BEGIN
        LOOP
            FETCH p_cur INTO v_cim, v_hely, v_varos, v_datum, v_ar;
            EXIT WHEN p_cur%NOTFOUND;
            DBMS_OUTPUT.PUT_LINE(v_cim || ' | ' || v_hely || ' (' || v_varos || ') | '
                                 || TO_CHAR(v_datum, 'YYYY.MM.DD.') || ' | ' || v_ar);
        END LOOP;
        CLOSE p_cur;
    END;
BEGIN
    DBMS_OUTPUT.PUT_LINE('--- koncert, ár szerint');
    v_cur := fnc_rendezveny_kereso('koncert', NULL, NULL, 'AR');
    kiir(v_cur);                               -- Akusztik 4500, Jazz 6000, Rock 8000

    DBMS_OUTPUT.PUT_LINE('--- Szeged, max 6000');
    v_cur := fnc_rendezveny_kereso(NULL, 'Szeged', 6000, NULL);
    kiir(v_cur);                               -- Vígjáték est

    DBMS_OUTPUT.PUT_LINE('--- rossz rendezés');
    v_cur := fnc_rendezveny_kereso(NULL, NULL, NULL, 'ROSSZ');   -- ORA-20020
EXCEPTION
    WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

-- SQL Developerben kurzort így is meg lehet nézni:
--   VARIABLE rc REFCURSOR
--   EXEC :rc := fnc_rendezveny_kereso('sport', NULL, NULL, NULL);
--   PRINT rc

-- =====================================================================
-- F11 – Árazás csomag (BULK COLLECT + FORALL, gyorsítótár)
-- =====================================================================
CREATE OR REPLACE PACKAGE pkg_arazas IS
    PROCEDURE prc_aremeles (p_kategoria IN VARCHAR2, p_szazalek IN NUMBER);
    FUNCTION  get_ar (p_rendezveny_id IN NUMBER, p_vendeg_id IN NUMBER) RETURN NUMBER;
    PROCEDURE cache_urites;
END pkg_arazas;
/

CREATE OR REPLACE PACKAGE BODY pkg_arazas IS

    -- gyorsítótár: vendég azonosító -> jegyek száma
    TYPE t_szam_tomb IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    gv_jegyszam t_szam_tomb;

    PROCEDURE prc_aremeles (p_kategoria IN VARCHAR2, p_szazalek IN NUMBER) IS
        TYPE t_id_tomb  IS TABLE OF rendezveny.id%TYPE     INDEX BY PLS_INTEGER;
        TYPE t_cim_tomb IS TABLE OF rendezveny.cim%TYPE    INDEX BY PLS_INTEGER;
        TYPE t_ar_tomb  IS TABLE OF rendezveny.alapar%TYPE INDEX BY PLS_INTEGER;
        v_idk   t_id_tomb;
        v_cimek t_cim_tomb;
        v_arak  t_ar_tomb;
    BEGIN
        IF p_szazalek IS NULL OR p_szazalek < -50 OR p_szazalek > 100 THEN
            RAISE_APPLICATION_ERROR(-20030, 'A százalék -50 és 100 között lehet.');
        END IF;

        SELECT id, cim, alapar
          BULK COLLECT INTO v_idk, v_cimek, v_arak
          FROM rendezveny
         WHERE UPPER(kategoria) = UPPER(p_kategoria)
           AND datum >= TRUNC(SYSDATE)
         ORDER BY datum;

        IF v_idk.COUNT = 0 THEN
            DBMS_OUTPUT.PUT_LINE('Nincs érintett rendezvény');
            RETURN;
        END IF;

        -- egyetlen utasítás az összes sorra (nem ciklusbeli UPDATE)
        FORALL i IN 1 .. v_idk.COUNT
            UPDATE rendezveny
               SET alapar = ROUND(alapar * (1 + p_szazalek / 100))
             WHERE id = v_idk(i);

        DBMS_OUTPUT.PUT_LINE('Módosított sorok: ' || SQL%ROWCOUNT);
        FOR i IN 1 .. v_idk.COUNT LOOP
            DBMS_OUTPUT.PUT_LINE('  ' || v_cimek(i) || ': ' || v_arak(i) || ' -> '
                                 || ROUND(v_arak(i) * (1 + p_szazalek / 100)));
        END LOOP;

        COMMIT;
    END prc_aremeles;

    FUNCTION get_ar (p_rendezveny_id IN NUMBER, p_vendeg_id IN NUMBER) RETURN NUMBER IS
        v_alapar rendezveny.alapar%TYPE;
        v_db     NUMBER;
    BEGIN
        BEGIN
            SELECT alapar INTO v_alapar FROM rendezveny WHERE id = p_rendezveny_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20031, 'Nem létezõ rendezvény: ' || p_rendezveny_id);
        END;

        IF gv_jegyszam.EXISTS(p_vendeg_id) THEN
            DBMS_OUTPUT.PUT_LINE('cache: találat');
        ELSE
            SELECT COUNT(*) INTO v_db FROM jegy WHERE vendeg_id = p_vendeg_id;
            gv_jegyszam(p_vendeg_id) := v_db;
            DBMS_OUTPUT.PUT_LINE('cache: lekérdezés');
        END IF;

        IF gv_jegyszam(p_vendeg_id) >= 3 THEN
            RETURN ROUND(v_alapar * 0.9);     -- törzsvendég
        ELSE
            RETURN v_alapar;
        END IF;
    END get_ar;

    PROCEDURE cache_urites IS
    BEGIN
        gv_jegyszam.DELETE;
        DBMS_OUTPUT.PUT_LINE('Gyorsítótár kiürítve.');
    END cache_urites;

END pkg_arazas;
/

BEGIN
    pkg_arazas.cache_urites;
    DBMS_OUTPUT.PUT_LINE(pkg_arazas.get_ar(12, 100));   -- cache: lekérdezés, 6750
    DBMS_OUTPUT.PUT_LINE(pkg_arazas.get_ar(12, 100));   -- cache: találat, 6750
    DBMS_OUTPUT.PUT_LINE(pkg_arazas.get_ar(12, 105));   -- cache: lekérdezés, 7500
    pkg_arazas.prc_aremeles('szinhaz', 10);             -- 2 sor: 7500->8250, 5000->5500
    DBMS_OUTPUT.PUT_LINE(pkg_arazas.get_ar(12, 100));   -- cache: találat, 7425
    pkg_arazas.prc_aremeles('OPERA', 10);               -- Nincs érintett rendezvény
    BEGIN
        pkg_arazas.prc_aremeles('KONCERT', 200);
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;  -- ORA-20030
    BEGIN
        DBMS_OUTPUT.PUT_LINE(pkg_arazas.get_ar(99, 100));
    EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM); END;  -- ORA-20031
END;
/
-- Gondolkodós kérdés válasza: a 105-ös vendég jegyszáma (0) a gyorsítótárban
-- maradt, ezért új vásárlás után is 0-nak látszik, amíg ki nem ürítjük
-- (cache_urites) vagy új munkamenetet nem nyitunk.

-- =====================================================================
-- F12 – Jegyátadás (FOR UPDATE NOWAIT, ORA-00054, naplók, hibakódok)
-- =====================================================================
BEGIN
    FOR t IN (SELECT table_name FROM user_tables
               WHERE table_name IN ('JEGY_ATADAS_NAPLO', 'HIBA_NAPLO')) LOOP
        EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
    END LOOP;
END;
/

CREATE TABLE jegy_atadas_naplo (
    id             NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT jegy_atadas_naplo_id_pk PRIMARY KEY,
    jegy_id        NUMBER NOT NULL,
    regi_vendeg_id NUMBER NOT NULL,
    uj_vendeg_id   NUMBER NOT NULL,
    atadas_ideje   DATE   DEFAULT SYSDATE NOT NULL
);

CREATE TABLE hiba_naplo (
    id          NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT hiba_naplo_id_pk PRIMARY KEY,
    ido         TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    hely        VARCHAR2(4000),
    uzenet      VARCHAR2(4000),
    parameterek VARCHAR2(4000)
);

CREATE OR REPLACE PACKAGE pkg_jegy_szerviz IS
    e_nincs_jegy EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_nincs_jegy, -20040);
    e_nincs_vendeg EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_nincs_vendeg, -20041);
    e_lezajlott EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_lezajlott, -20042);
    e_zarolt EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_zarolt, -20043);
    e_mar_van_jegye EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_mar_van_jegye, -20044);

    PROCEDURE prc_jegy_atadas (p_jegy_id IN NUMBER, p_uj_vendeg_id IN NUMBER);
END pkg_jegy_szerviz;
/

CREATE OR REPLACE PACKAGE BODY pkg_jegy_szerviz IS

    c_nev CONSTANT VARCHAR2(100) := 'pkg_jegy_szerviz.prc_jegy_atadas';

    -- ORA-00054: resource busy and acquire with NOWAIT specified
    e_foglalt_sor EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_foglalt_sor, -54);

    PROCEDURE hiba_naploz (p_hely IN VARCHAR2, p_uzenet IN VARCHAR2, p_param IN VARCHAR2) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO hiba_naplo (hely, uzenet, parameterek)
        VALUES (p_hely, p_uzenet, p_param);
        COMMIT;
    END hiba_naploz;

    PROCEDURE prc_jegy_atadas (p_jegy_id IN NUMBER, p_uj_vendeg_id IN NUMBER) IS
        v_param         VARCHAR2(200) := 'p_jegy_id=' || p_jegy_id
                                         || ', p_uj_vendeg_id=' || p_uj_vendeg_id;
        v_rendezveny_id jegy.rendezveny_id%TYPE;
        v_regi_vendeg   jegy.vendeg_id%TYPE;
        v_datum         rendezveny.datum%TYPE;
        v_db            NUMBER;
        v_hiba          VARCHAR2(4000);
        v_hely          VARCHAR2(4000);
    BEGIN
        -- 1) zárolás legelõször: az ellenõrzések után már senki nem változtathatja meg
        BEGIN
            SELECT rendezveny_id, vendeg_id
              INTO v_rendezveny_id, v_regi_vendeg
              FROM jegy
             WHERE id = p_jegy_id
               FOR UPDATE NOWAIT;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20040, 'Nem létezõ jegy: ' || p_jegy_id);
            WHEN e_foglalt_sor THEN
                RAISE_APPLICATION_ERROR(-20043, 'A jegyet épp más módosítja: ' || p_jegy_id);
        END;

        -- 2) ellenõrzések
        SELECT COUNT(*) INTO v_db FROM vendeg WHERE id = p_uj_vendeg_id;
        IF v_db = 0 THEN
            RAISE_APPLICATION_ERROR(-20041, 'Nem létezõ vendég: ' || p_uj_vendeg_id);
        END IF;

        SELECT datum INTO v_datum FROM rendezveny WHERE id = v_rendezveny_id;
        IF v_datum < TRUNC(SYSDATE) THEN
            RAISE_APPLICATION_ERROR(-20042, 'A rendezvény már lezajlott.');
        END IF;

        SELECT COUNT(*) INTO v_db
          FROM jegy
         WHERE rendezveny_id = v_rendezveny_id
           AND vendeg_id = p_uj_vendeg_id;
        IF v_db > 0 THEN
            RAISE_APPLICATION_ERROR(-20044, 'Az új vendégnek már van jegye erre a rendezvényre.');
        END IF;

        -- 3) a mûvelet
        UPDATE jegy SET vendeg_id = p_uj_vendeg_id WHERE id = p_jegy_id;

        INSERT INTO jegy_atadas_naplo (jegy_id, regi_vendeg_id, uj_vendeg_id)
        VALUES (p_jegy_id, v_regi_vendeg, p_uj_vendeg_id);

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Sikeres átadás: ' || v_param);
    EXCEPTION
        WHEN e_nincs_jegy OR e_nincs_vendeg OR e_lezajlott OR e_zarolt OR e_mar_van_jegye THEN
            v_hiba := SQLERRM;
            v_hely := c_nev || ' ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE;
            ROLLBACK;
            hiba_naploz(v_hely, v_hiba, v_param);
            RAISE;
        WHEN OTHERS THEN
            v_hiba := SQLERRM;
            v_hely := c_nev || ' ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE;
            ROLLBACK;
            hiba_naploz(v_hely, v_hiba, v_param);
            RAISE_APPLICATION_ERROR(-20000, 'Általános alkalmazáshiba: ' || v_hiba);
    END prc_jegy_atadas;

END pkg_jegy_szerviz;
/

DECLARE
    PROCEDURE teszt (p_jegy NUMBER, p_vendeg NUMBER) IS
    BEGIN
        pkg_jegy_szerviz.prc_jegy_atadas(p_jegy, p_vendeg);
    EXCEPTION
        WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
    END;
BEGIN
    teszt(9999, 100);   -- ORA-20040
    teszt(1005, 999);   -- ORA-20041
    teszt(1003, 105);   -- ORA-20042 (Rock éjszaka lezajlott)
    teszt(1005, 104);   -- ORA-20044
    teszt(1005, 101);   -- ORA-20044 (önmagának)
    teszt(1005, 105);   -- Sikeres átadás
END;
/
SELECT * FROM jegy WHERE id = 1005;            -- vendeg_id = 105
SELECT * FROM jegy_atadas_naplo;               -- 1 sor
SELECT * FROM hiba_naplo ORDER BY id;          -- 5 sor

-- Zárolási teszt két munkamenetben (SQL Developer: Unshared SQL Worksheet, Ctrl+Shift+N):
--   1. munkamenet:  SELECT * FROM jegy WHERE id = 1006 FOR UPDATE;      (nincs COMMIT)
--   2. munkamenet:  EXEC pkg_jegy_szerviz.prc_jegy_atadas(1006, 105);  -> azonnal ORA-20043
--   1. munkamenet:  ROLLBACK;
