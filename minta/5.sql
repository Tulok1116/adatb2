-- Objektumtípus a megadott mezõnevekkel
CREATE OR REPLACE TYPE TY_ETEL_ELADAS_OBJ AS OBJECT (
    etelnev      VARCHAR2(200),
    eladott_adag NUMBER,
    ertek        NUMBER
);
/

-- Táblatípus (lista)
CREATE OR REPLACE TYPE TY_ETEL_ELADAS_LIST AS TABLE OF TY_ETEL_ELADAS_OBJ;
/

-- Függvény az eladott adagok és összesített pénzbeli érték lekérdezésére
CREATE OR REPLACE FUNCTION get_etel_eladasok
RETURN TY_ETEL_ELADAS_LIST IS
    v_lista TY_ETEL_ELADAS_LIST := TY_ETEL_ELADAS_LIST();
BEGIN
    SELECT TY_ETEL_ELADAS_OBJ(
               e.megnevezes,
               NVL(SUM(rt.mennyiseg), 0),
               NVL(SUM(rt.mennyiseg * e.ar), 0)
           )
    BULK COLLECT INTO v_lista
    FROM etel e
    LEFT JOIN rendeles_tetel rt
      ON e.id = rt.etel_id
    GROUP BY e.id, e.megnevezes
    ORDER BY e.megnevezes;

    RETURN v_lista;
END get_etel_eladasok;
/

-- Anonim PL/SQL blokk a lista értékeinek kiírására
SET SERVEROUTPUT ON;

DECLARE
    v_eladasok TY_ETEL_ELADAS_LIST;
BEGIN
    v_eladasok := get_etel_eladasok;

    FOR i IN 1 .. v_eladasok.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE(
            'Étel: ' || v_eladasok(i).etelnev ||
            ' | Eladott adag: ' || v_eladasok(i).eladott_adag || ' db' ||
            ' | Összérték: ' || v_eladasok(i).ertek || ' Ft'
        );
    END LOOP;
END;
/
