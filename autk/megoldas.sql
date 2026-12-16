-- =====================================================================
-- Adatbázis 2 gyakorló ZH – Autókölcsönző – MINTAMEGOLDÁS (Oracle 12c+)
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Séma létrehozása (SYSTEM / admin felhasználóként futtatva)
-- ---------------------------------------------------------------------
DECLARE
    v_db NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_db FROM dba_users WHERE username = 'AUTOKOLCSONZO';
    IF v_db > 0 THEN
        EXECUTE IMMEDIATE 'DROP USER autokolcsonzo CASCADE';
    END IF;
END;
/

CREATE USER autokolcsonzo IDENTIFIED BY autoJelszo
    DEFAULT TABLESPACE users
    QUOTA UNLIMITED ON users;

GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE PROCEDURE,
      CREATE SEQUENCE, CREATE TYPE, CREATE TRIGGER
   TO autokolcsonzo;

-- Innentől AUTOKOLCSONZO felhasználóként (új kapcsolattal) dolgozz!
-- (Alternatíva: ALTER SESSION SET CURRENT_SCHEMA = autokolcsonzo;)

SET SERVEROUTPUT ON;

-- ---------------------------------------------------------------------
-- 2. Táblák és megszorítások
-- ---------------------------------------------------------------------
CREATE TABLE auto (
    id           NUMBER,
    rendszam     VARCHAR2(20)  NOT NULL,
    marka        VARCHAR2(50)  NOT NULL,
    kategoria    CHAR(1)       NOT NULL,
    napidij      NUMBER(7,2)   NOT NULL,
    gyartasi_ev  NUMBER(4)     NOT NULL
);

CREATE TABLE ugyfel (
    id                 NUMBER,
    nev                VARCHAR2(100) NOT NULL,
    email              VARCHAR2(150) NOT NULL,
    varos              VARCHAR2(60)  NOT NULL,
    jogositvany_kelte  DATE          NOT NULL
);

CREATE TABLE kolcsonzes (
    id          NUMBER,
    auto_id     NUMBER         NOT NULL,
    ugyfel_id   NUMBER         NOT NULL,
    kezdet      DATE           NOT NULL,
    veg         DATE           NOT NULL,
    megjegyzes  VARCHAR2(500),
    osszeg      NUMBER(10,2)   NOT NULL
);

-- Elsődleges kulcsok
ALTER TABLE auto       ADD CONSTRAINT auto_id_pk       PRIMARY KEY (id);
ALTER TABLE ugyfel     ADD CONSTRAINT ugyfel_id_pk     PRIMARY KEY (id);
ALTER TABLE kolcsonzes ADD CONSTRAINT kolcsonzes_id_pk PRIMARY KEY (id);

-- Külső kulcsok
ALTER TABLE kolcsonzes ADD CONSTRAINT kolcsonzes_auto_id_fk
    FOREIGN KEY (auto_id) REFERENCES auto (id);
ALTER TABLE kolcsonzes ADD CONSTRAINT kolcsonzes_ugyfel_id_fk
    FOREIGN KEY (ugyfel_id) REFERENCES ugyfel (id);

-- Egyediség
ALTER TABLE auto   ADD CONSTRAINT auto_rendszam_uk UNIQUE (rendszam);
ALTER TABLE ugyfel ADD CONSTRAINT ugyfel_email_uk  UNIQUE (email);

-- Ellenőrzések
ALTER TABLE auto ADD CONSTRAINT auto_kategoria_ck   CHECK (kategoria IN ('S', 'M', 'L'));
ALTER TABLE auto ADD CONSTRAINT auto_napidij_ck     CHECK (napidij > 0);
ALTER TABLE auto ADD CONSTRAINT auto_gyartasi_ev_ck CHECK (gyartasi_ev BETWEEN 1990 AND 2030);
ALTER TABLE ugyfel ADD CONSTRAINT ugyfel_email_ck   CHECK (email LIKE '%@%.%');
ALTER TABLE kolcsonzes ADD CONSTRAINT kolcsonzes_osszeg_ck CHECK (osszeg >= 0);
ALTER TABLE kolcsonzes ADD CONSTRAINT kolcsonzes_veg_kezdet_ck CHECK (veg > kezdet);

-- ---------------------------------------------------------------------
-- 3. Automatikus azonosítók + feltöltés
--    (szekvencia + DEFAULT; alternatíva: GENERATED ... AS IDENTITY)
-- ---------------------------------------------------------------------
CREATE SEQUENCE auto_seq       START WITH 500  INCREMENT BY 1;
CREATE SEQUENCE ugyfel_seq     START WITH 1000 INCREMENT BY 10;
CREATE SEQUENCE kolcsonzes_seq START WITH 1    INCREMENT BY 1;

ALTER TABLE auto       MODIFY (id DEFAULT auto_seq.NEXTVAL);
ALTER TABLE ugyfel     MODIFY (id DEFAULT ugyfel_seq.NEXTVAL);
ALTER TABLE kolcsonzes MODIFY (id DEFAULT kolcsonzes_seq.NEXTVAL);

-- Identity-s alternatíva (a táblák létrehozásakor):
--   id NUMBER GENERATED ALWAYS AS IDENTITY (START WITH 1000 INCREMENT BY 10)

@insert.sql
-- (vagy nyisd meg és futtasd az insert.sql-t F5-tel)

-- ---------------------------------------------------------------------
-- 4. Nézet
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_auto_kihasznaltsag AS
SELECT a.rendszam,
       a.marka,
       NVL(u.nev, 'Nincs bérlő')                         AS berlo_nev,
       NVL(k.veg - k.kezdet, 0)                          AS berelt_napok,
       NVL(SUM(k.osszeg) OVER (PARTITION BY a.marka), 0) AS marka_bevetel,
       ROW_NUMBER() OVER (PARTITION BY a.id ORDER BY k.kezdet) AS kolcsonzes_sorszam
  FROM auto a
  LEFT JOIN kolcsonzes k ON k.auto_id = a.id
  LEFT JOIN ugyfel     u ON u.id      = k.ugyfel_id;

-- Ellenőrzés: TQW-087 és NBC-640 'Nincs bérlő'-vel; BMW bevétel 440000, Toyota 199500
SELECT * FROM vw_auto_kihasznaltsag ORDER BY marka, rendszam, kolcsonzes_sorszam;

-- ---------------------------------------------------------------------
-- 5. Statisztika tábla + MERGE-es eljárás
-- ---------------------------------------------------------------------
CREATE TABLE ugyfel_statisztika (
    ugyfel_id           NUMBER        CONSTRAINT ugyfel_stat_ugyfel_id_pk PRIMARY KEY,
    kolcsonzesek_szama  NUMBER        NOT NULL,
    ossz_koltes         NUMBER(12,2)  NOT NULL,
    utolso_frissites    DATE          NOT NULL
);

CREATE OR REPLACE PROCEDURE prc_ugyfel_stat_frissit IS
BEGIN
    MERGE INTO ugyfel_statisztika c
    USING (SELECT ugyfel_id,
                  COUNT(*)    AS db,
                  SUM(osszeg) AS ossz
             FROM kolcsonzes
            GROUP BY ugyfel_id) s
       ON (c.ugyfel_id = s.ugyfel_id)
    WHEN MATCHED THEN
        UPDATE SET c.kolcsonzesek_szama = s.db,
                   c.ossz_koltes        = s.ossz,
                   c.utolso_frissites   = SYSDATE
    WHEN NOT MATCHED THEN
        INSERT (ugyfel_id, kolcsonzesek_szama, ossz_koltes, utolso_frissites)
        VALUES (s.ugyfel_id, s.db, s.ossz, SYSDATE);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('prc_ugyfel_stat_frissit hiba: ' || SQLERRM);
END;
/

-- Teszt: kétszer futtatva sem hibázik; Kovács Bence: 3 db, 190500
BEGIN prc_ugyfel_stat_frissit; END;
/
BEGIN prc_ugyfel_stat_frissit; END;
/
SELECT * FROM ugyfel_statisztika ORDER BY ugyfel_id;

-- ---------------------------------------------------------------------
-- 6. Autó előzményei – explicit kurzor + asszociatív tömb + CASE
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE prc_auto_elozmeny (
    p_auto_id    IN  auto.id%TYPE,
    p_berlok     OUT VARCHAR2,
    p_kategoria  OUT VARCHAR2
) IS
    CURSOR c_kolcsonzes IS
        SELECT u.email, u.nev, k.osszeg
          FROM kolcsonzes k
          JOIN ugyfel u ON u.id = k.ugyfel_id
         WHERE k.auto_id = p_auto_id;

    TYPE t_berlo_tomb IS TABLE OF ugyfel.nev%TYPE INDEX BY VARCHAR2(150);

    v_berlok  t_berlo_tomb;
    v_sor     c_kolcsonzes%ROWTYPE;
    v_kulcs   VARCHAR2(150);
    v_osszeg  NUMBER := 0;
BEGIN
    OPEN c_kolcsonzes;
    LOOP
        FETCH c_kolcsonzes INTO v_sor;
        EXIT WHEN c_kolcsonzes%NOTFOUND;
        v_berlok(v_sor.email) := v_sor.nev;   -- azonos e-mail felülírja: minden bérlő egyszer
        v_osszeg := v_osszeg + v_sor.osszeg;
    END LOOP;
    CLOSE c_kolcsonzes;

    v_kulcs := v_berlok.FIRST;
    WHILE v_kulcs IS NOT NULL LOOP
        IF p_berlok IS NOT NULL THEN
            p_berlok := p_berlok || ', ';
        END IF;
        p_berlok := p_berlok || v_berlok(v_kulcs);
        v_kulcs  := v_berlok.NEXT(v_kulcs);
    END LOOP;
    p_berlok := NVL(p_berlok, '-');

    p_kategoria := CASE
                       WHEN v_osszeg = 0      THEN 'Nem bérelt'
                       WHEN v_osszeg < 100000 THEN 'Alacsony'
                       WHEN v_osszeg < 200000 THEN 'Közepes'
                       ELSE                        'Kiemelt'
                   END;
EXCEPTION
    WHEN OTHERS THEN
        IF c_kolcsonzes%ISOPEN THEN
            CLOSE c_kolcsonzes;
        END IF;
        DBMS_OUTPUT.PUT_LINE('prc_auto_elozmeny hiba: ' || SQLERRM
                             || ' | p_auto_id=' || p_auto_id);
END;
/

-- Teszt – várt eredmény:
--   500: Kovács Bence, Szabó Eszter | Közepes   (188500)
--   502: Nagy Lilla, Tóth Márton    | Kiemelt   (320000)
--   503: Horváth Ádám               | Alacsony  (11000)
--   506: -                          | Nem bérelt
DECLARE
    v_berlok VARCHAR2(4000);
    v_kat    VARCHAR2(30);
BEGIN
    FOR r IN (SELECT column_value AS id FROM TABLE(sys.odcinumberlist(500, 502, 503, 506))) LOOP
        prc_auto_elozmeny(r.id, v_berlok, v_kat);
        DBMS_OUTPUT.PUT_LINE(r.id || ': ' || v_berlok || ' | ' || v_kat);
    END LOOP;
END;
/

-- ---------------------------------------------------------------------
-- 7. Csomag: kölcsönzés meghosszabbítása
-- ---------------------------------------------------------------------
CREATE TABLE hivas_naplo (
    id           NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT hivas_naplo_id_pk PRIMARY KEY,
    hivas_ideje  TIMESTAMP      DEFAULT SYSTIMESTAMP NOT NULL,
    eljaras_nev  VARCHAR2(100)  NOT NULL,
    parameterek  VARCHAR2(4000) NOT NULL,
    statusz      VARCHAR2(20)   NOT NULL
);

CREATE TABLE kolcsonzes_zar (
    id NUMBER
);

CREATE OR REPLACE PACKAGE pkg_kolcsonzes_kezelo IS
    PROCEDURE prc_kolcsonzes_hosszabbit (
        p_kolcsonzes_id IN kolcsonzes.id%TYPE,
        p_uj_veg        IN DATE
    );
END pkg_kolcsonzes_kezelo;
/

CREATE OR REPLACE PACKAGE BODY pkg_kolcsonzes_kezelo IS

    c_eljaras CONSTANT VARCHAR2(100) := 'pkg_kolcsonzes_kezelo.prc_kolcsonzes_hosszabbit';

    PROCEDURE naploz (p_param IN VARCHAR2, p_statusz IN VARCHAR2) IS
    BEGIN
        INSERT INTO hivas_naplo (eljaras_nev, parameterek, statusz)
        VALUES (c_eljaras, p_param, p_statusz);
    END naploz;

    PROCEDURE prc_kolcsonzes_hosszabbit (
        p_kolcsonzes_id IN kolcsonzes.id%TYPE,
        p_uj_veg        IN DATE
    ) IS
        e_ellenorzes EXCEPTION;
        v_param   VARCHAR2(200) := 'p_kolcsonzes_id=' || p_kolcsonzes_id
                                   || ', p_uj_veg=' || TO_CHAR(p_uj_veg, 'YYYY-MM-DD');
        v_uzenet  VARCHAR2(400);
        v_kezdet  kolcsonzes.kezdet%TYPE;
        v_veg     kolcsonzes.veg%TYPE;
        v_auto_id kolcsonzes.auto_id%TYPE;
        v_napidij auto.napidij%TYPE;
        v_db      NUMBER;
    BEGIN
        LOCK TABLE kolcsonzes_zar IN EXCLUSIVE MODE;

        -- 1) létezik-e a kölcsönzés
        BEGIN
            SELECT k.kezdet, k.veg, k.auto_id, a.napidij
              INTO v_kezdet, v_veg, v_auto_id, v_napidij
              FROM kolcsonzes k
              JOIN auto a ON a.id = k.auto_id
             WHERE k.id = p_kolcsonzes_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                v_uzenet := 'Nem létezik ilyen azonosítójú kölcsönzés.';
                RAISE e_ellenorzes;
        END;

        -- 2) az új vég későbbi-e
        IF p_uj_veg IS NULL OR p_uj_veg <= v_veg THEN
            v_uzenet := 'Az új végdátumnak később kell lennie a jelenleginél ('
                        || TO_CHAR(v_veg, 'YYYY-MM-DD') || ').';
            RAISE e_ellenorzes;
        END IF;

        -- 3) átfedés a meghosszabbított időszakban [v_veg, p_uj_veg)
        SELECT COUNT(*)
          INTO v_db
          FROM kolcsonzes
         WHERE auto_id = v_auto_id
           AND id     <> p_kolcsonzes_id
           AND kezdet <  p_uj_veg
           AND veg    >  v_veg;

        IF v_db > 0 THEN
            v_uzenet := 'Az autó a meghosszabbított időszakban már foglalt.';
            RAISE e_ellenorzes;
        END IF;

        UPDATE kolcsonzes
           SET veg    = p_uj_veg,
               osszeg = v_napidij * (p_uj_veg - kezdet)
         WHERE id = p_kolcsonzes_id;

        naploz(v_param, 'OK');
        COMMIT;
        DBMS_OUTPUT.PUT_LINE(c_eljaras || ': sikeres meghosszabbítás | ' || v_param);
    EXCEPTION
        WHEN e_ellenorzes THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE(c_eljaras || ' hiba: ' || v_uzenet || ' | ' || v_param);
            naploz(v_param, 'HIBA');
            COMMIT;
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE(c_eljaras || ' váratlan hiba: ' || SQLERRM || ' | ' || v_param);
    END prc_kolcsonzes_hosszabbit;

END pkg_kolcsonzes_kezelo;
/

-- Tesztek
BEGIN
    pkg_kolcsonzes_kezelo.prc_kolcsonzes_hosszabbit(99, DATE '2026-03-10');  -- nem létezik
    pkg_kolcsonzes_kezelo.prc_kolcsonzes_hosszabbit(1,  DATE '2026-03-04');  -- korábbi dátum
    pkg_kolcsonzes_kezelo.prc_kolcsonzes_hosszabbit(8,  DATE '2026-05-21');  -- ütközik a 11-essel
    pkg_kolcsonzes_kezelo.prc_kolcsonzes_hosszabbit(9,  DATE '2026-06-05');  -- ütközik a 12-essel
    pkg_kolcsonzes_kezelo.prc_kolcsonzes_hosszabbit(8,  DATE '2026-05-18');  -- OK, új összeg: 201500
END;
/
SELECT * FROM hivas_naplo ORDER BY id;
SELECT id, kezdet, veg, osszeg FROM kolcsonzes WHERE id = 8;

-- ---------------------------------------------------------------------
-- 8. Kereső függvény dinamikus SQL-lel
-- ---------------------------------------------------------------------
CREATE OR REPLACE TYPE ty_auto_talalat_type AS OBJECT (
    auto_id             NUMBER,
    rendszam            VARCHAR2(20),
    marka               VARCHAR2(50),
    napidij             NUMBER(7,2),
    kolcsonzesek_szama  NUMBER
);
/

CREATE OR REPLACE TYPE ty_auto_talalat_list AS TABLE OF ty_auto_talalat_type;
/

CREATE OR REPLACE FUNCTION fnc_auto_kereso (
    p_kategoria    IN VARCHAR2,
    p_max_napidij  IN NUMBER
) RETURN ty_auto_talalat_list IS
    v_sql       VARCHAR2(2000);
    v_eredmeny  ty_auto_talalat_list;
BEGIN
    v_sql := 'SELECT ty_auto_talalat_type(a.id, a.rendszam, a.marka, a.napidij, '
          || '(SELECT COUNT(*) FROM kolcsonzes k WHERE k.auto_id = a.id)) '
          || 'FROM auto a WHERE 1 = 1';

    -- Mindig ugyanannyi kötött változó legyen, így egyetlen USING elég:
    -- a meg nem adott feltétel helyére egy mindig igaz ":x IS NULL" kerül.
    IF p_kategoria IS NOT NULL THEN
        v_sql := v_sql || ' AND a.kategoria = :kat';
    ELSE
        v_sql := v_sql || ' AND :kat IS NULL';
    END IF;

    IF p_max_napidij IS NOT NULL THEN
        v_sql := v_sql || ' AND a.napidij <= :maxdij';
    ELSE
        v_sql := v_sql || ' AND :maxdij IS NULL';
    END IF;

    v_sql := v_sql || ' ORDER BY a.napidij';

    EXECUTE IMMEDIATE v_sql
        BULK COLLECT INTO v_eredmeny
        USING p_kategoria, p_max_napidij;

    RETURN v_eredmeny;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('fnc_auto_kereso hiba: ' || SQLERRM
                             || ' | p_kategoria=' || p_kategoria
                             || ', p_max_napidij=' || p_max_napidij);
        RAISE;
END;
/

-- Tesztek
SELECT * FROM TABLE(fnc_auto_kereso('M', 15000));   -- NBC-640 (0 db), MNB-412 (3 db)
SELECT * FROM TABLE(fnc_auto_kereso(NULL, 12000));  -- KRT-905, HGF-771
SELECT * FROM TABLE(fnc_auto_kereso('L', NULL));    -- TQW-087, PLX-338
SELECT * FROM TABLE(fnc_auto_kereso(NULL, NULL));   -- mind a 8 autó
