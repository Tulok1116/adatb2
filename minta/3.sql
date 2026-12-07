-- Külön kivételkezelõ csomag (-20102 hibakóddal)
CREATE OR REPLACE PACKAGE PKG_RENDELES_EXC AS
    parent_not_found_exc EXCEPTION;
    PRAGMA EXCEPTION_INIT(parent_not_found_exc, -20102);
END PKG_RENDELES_EXC;
/

-- Eljárás új rendelés létrehozására és az új ID visszaadására
CREATE OR REPLACE PROCEDURE uj_rendeles_letrehozasa(
    p_cim              IN  rendeles.cim%TYPE,
    p_megjegyzes       IN  rendeles.megjegyzes%TYPE,
    p_szallitasi_datum IN  rendeles.szallitasi_datum%TYPE,
    p_uj_rendeles_id   OUT rendeles.id%TYPE
) IS
BEGIN
    INSERT INTO rendeles (cim, feladas_datuma, megjegyzes, szallitasi_datum)
    VALUES (p_cim, SYSDATE, p_megjegyzes, p_szallitasi_datum)
    RETURNING id INTO p_uj_rendeles_id;
END uj_rendeles_letrehozasa;
/

-- Eljárás étel hozzáadására a rendeléshez (hiányzó szülõ esetén parent_not_found_exc dobása)
CREATE OR REPLACE PROCEDURE etel_hozzaadasa_rendeleshez(
    p_rendeles_id IN rendeles.id%TYPE,
    p_etel_id     IN etel.id%TYPE,
    p_mennyiseg   IN rendeles_tetel.mennyiseg%TYPE
) IS
    v_letezik NUMBER;
BEGIN
    -- Rendelés létezésének ellenõrzése
    BEGIN
        SELECT id INTO v_letezik
        FROM rendeles
        WHERE id = p_rendeles_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE PKG_RENDELES_EXC.parent_not_found_exc;
    END;

    -- Étel létezésének ellenõrzése
    BEGIN
        SELECT id INTO v_letezik
        FROM etel
        WHERE id = p_etel_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE PKG_RENDELES_EXC.parent_not_found_exc;
    END;

    -- Tétel beszúrása
    INSERT INTO rendeles_tetel (etel_id, rendeles_id, mennyiseg)
    VALUES (p_etel_id, p_rendeles_id, p_mennyiseg);
END etel_hozzaadasa_rendeleshez;
/
