-- Csomag specifikáció
CREATE OR REPLACE PACKAGE pkg_keszlet AS
    termek_nem_forgalmazott_exc EXCEPTION;
    PRAGMA EXCEPTION_INIT(termek_nem_forgalmazott_exc, -20100);

    hibas_adat_exc EXCEPTION;
    PRAGMA EXCEPTION_INIT(hibas_adat_exc, -20101);

    FUNCTION get_keszlet(
        p_termek_id IN termek.id%TYPE,
        p_bolt_id   IN bolt.id%TYPE
    ) RETURN bolt_termek.keszlet%TYPE;

    PROCEDURE keszlet_feltoltes(
        p_bolt_id   IN bolt.id%TYPE,
        p_termek_id IN termek.id%TYPE,
        p_keszlet   IN bolt_termek.keszlet%TYPE,
        p_egysegar  IN bolt_termek.egysegar%TYPE DEFAULT 0
    );
END pkg_keszlet;
/

-- Csomag törzs
CREATE OR REPLACE PACKAGE BODY pkg_keszlet AS

    FUNCTION get_keszlet(
        p_termek_id IN termek.id%TYPE,
        p_bolt_id   IN bolt.id%TYPE
    ) RETURN bolt_termek.keszlet%TYPE IS
        v_keszlet bolt_termek.keszlet%TYPE;
    BEGIN
        SELECT keszlet
        INTO v_keszlet
        FROM bolt_termek
        WHERE termek_id = p_termek_id
          AND bolt_id = p_bolt_id;

        RETURN v_keszlet;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE termek_nem_forgalmazott_exc;
    END get_keszlet;

    PROCEDURE keszlet_feltoltes(
        p_bolt_id   IN bolt.id%TYPE,
        p_termek_id IN termek.id%TYPE,
        p_keszlet   IN bolt_termek.keszlet%TYPE,
        p_egysegar  IN bolt_termek.egysegar%TYPE DEFAULT 0
    ) IS
    BEGIN
        IF p_keszlet IS NULL OR p_keszlet <= 0 THEN
            RAISE hibas_adat_exc;
        END IF;

        -- Ha a bolt már forgalmazza a terméket, megnöveljük a készletet
        UPDATE bolt_termek
        SET keszlet = keszlet + p_keszlet
        WHERE bolt_id = p_bolt_id
          AND termek_id = p_termek_id;

        -- Ha nem történt frissítés (még nem forgalmazza), újként felvesszük
        IF SQL%ROWCOUNT = 0 THEN
            INSERT INTO bolt_termek (bolt_id, termek_id, egysegar, keszlet)
            VALUES (p_bolt_id, p_termek_id, p_egysegar, p_keszlet);
        END IF;
    END keszlet_feltoltes;

END pkg_keszlet;
/
