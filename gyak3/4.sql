-- 5.1. Objektumtípus
CREATE OR REPLACE TYPE TY_TAG_RIPORT_OBJ AS OBJECT (
    tag_nev               VARCHAR2(200),
    latogatott_orak_szama NUMBER,
    osszes_koltes         NUMBER
);
/

-- 5.2. Táblatípus
CREATE OR REPLACE TYPE TY_TAG_RIPORT_LIST AS TABLE OF TY_TAG_RIPORT_OBJ;
/

-- 5.3. Riportfüggvény
CREATE OR REPLACE FUNCTION get_tag_riportok
RETURN TY_TAG_RIPORT_LIST IS
    v_lista TY_TAG_RIPORT_LIST := TY_TAG_RIPORT_LIST();
BEGIN
    SELECT TY_TAG_RIPORT_OBJ(
               t.nev,
               COUNT(j.id),
               NVL(SUM(o.reszveteli_dij), 0)
           )
    BULK COLLECT INTO v_lista
    FROM tag t
    LEFT JOIN ora_jelentkezes j
      ON t.id = j.tag_id
    LEFT JOIN csoportos_ora o
      ON j.ora_id = o.id
    GROUP BY t.id, t.nev
    ORDER BY t.nev;

    RETURN v_lista;
END get_tag_riportok;
/

-- 5.4. Anonim PL/SQL tesztblokk
SET SERVEROUTPUT ON;

DECLARE
    v_riportok TY_TAG_RIPORT_LIST;
BEGIN
    v_riportok := get_tag_riportok;

    FOR i IN 1 .. v_riportok.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE(
            'Név: ' || v_riportok(i).tag_nev ||
            ' | Órák száma: ' || v_riportok(i).latogatott_orak_szama ||
            ' | Összes költés: ' || v_riportok(i).osszes_koltes || ' Ft'
        );
    END LOOP;
END;
/
