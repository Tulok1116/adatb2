-- 1. Objektumtípus
CREATE OR REPLACE TYPE ty_bolt_statisztika AS OBJECT (
    bolt_nev                 VARCHAR2(250),
    forgalmazott_termek_szam NUMBER,
    raktarkeszlet_ertek      NUMBER
);
/

-- 2. Táblatípus
CREATE OR REPLACE TYPE ty_bolt_statisztika_l AS TABLE OF ty_bolt_statisztika;
/

-- 3. Riportfüggvény
CREATE OR REPLACE FUNCTION get_bolt_statisztika
RETURN ty_bolt_statisztika_l IS
    v_lista ty_bolt_statisztika_l := ty_bolt_statisztika_l();
BEGIN
    SELECT ty_bolt_statisztika(
               b.nev,
               COUNT(bt.termek_id),
               NVL(SUM(bt.egysegar * bt.keszlet), 0)
           )
    BULK COLLECT INTO v_lista
    FROM bolt b
    LEFT JOIN bolt_termek bt
      ON b.id = bt.bolt_id
    GROUP BY b.id, b.nev
    ORDER BY b.nev;

    RETURN v_lista;
END get_bolt_statisztika;
/

-- 4. Anonim PL/SQL blokk az eredmények kiírására
SET SERVEROUTPUT ON;

DECLARE
    v_statisztika ty_bolt_statisztika_l;
BEGIN
    v_statisztika := get_bolt_statisztika;

    FOR i IN 1 .. v_statisztika.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE(
            'Bolt: ' || v_statisztika(i).bolt_nev ||
            ' | Forgalmazott termékek: ' || v_statisztika(i).forgalmazott_termek_szam || ' db' ||
            ' | Raktárkészlet értéke: ' || v_statisztika(i).raktarkeszlet_ertek || ' Ft'
        );
    END LOOP;
END;
/
