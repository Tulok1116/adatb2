-- 5.1. Objektumtípus létrehozása
CREATE OR REPLACE TYPE TY_TAG_RIPORT_OBJ AS OBJECT (
    tag_nev           VARCHAR2(200),
    latogatott_orak_szama NUMBER,
    osszes_koltes     NUMBER
);
/

-- 5.2. Táblatípus létrehozása
CREATE OR REPLACE TYPE TY_TAG_RIPORT_LIST AS TABLE OF TY_TAG_RIPORT_OBJ;
/

-- 5.3. Riportfüggvény (LEFT JOIN-nal, hogy a 0 órás tagok is benne legyenek)
CREATE OR REPLACE FUNCTION get_tag_riportok
RETURN TY_TAG_RIPORT_LIST IS
    v_riport_lista TY_TAG_RIPORT_LIST := TY_TAG_RIPORT_LIST();
BEGIN
    SELECT TY_TAG_RIPORT_OBJ(
               t.nev,
               COUNT(j.ora_id),
               NVL(SUM(o.reszveteli_dij), 0)
           )
    BULK COLLECT INTO v_riport_lista
    FROM tag t
    LEFT JOIN jelentkezes j
      ON t.id = j.tag_id
    LEFT JOIN ora o
      ON j.ora_id = o.id
    GROUP BY t.id, t.nev
    ORDER BY t.nev;

    RETURN v_riport_lista;
END get_tag_riportok;
/

-- 5.4. Anonim tesztblokk a lista kiírásához
SET SERVEROUTPUT ON;

DECLARE
    v_lista TY_TAG_RIPORT_LIST;
BEGIN
    v_lista := get_tag_riportok;

    FOR i IN 1 .. v_lista.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE(
            'Tag: ' || v_lista(i).tag_nev ||
            ' | Látogatott órák: ' || v_lista(i).latogatott_orak_szama ||
            ' | Összes költés: ' || v_lista(i).osszes_koltes || ' Ft'
        );
    END LOOP;
END;
/
