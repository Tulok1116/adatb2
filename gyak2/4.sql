-- 4.1. Kivételkezelõ csomag (csak specifikációra van szükség)
CREATE OR REPLACE PACKAGE PKG_FITNESZ_EXC AS
    parent_not_found_exc EXCEPTION;
    PRAGMA EXCEPTION_INIT(parent_not_found_exc, -20102);

    nincs_eleg_egyenleg_exc EXCEPTION;
    PRAGMA EXCEPTION_INIT(nincs_eleg_egyenleg_exc, -20103);

    mar_jelentkezett_exc EXCEPTION;
    PRAGMA EXCEPTION_INIT(mar_jelentkezett_exc, -20104);
END PKG_FITNESZ_EXC;
/

-- 4.2. Üzleti csomag specifikációja
CREATE OR REPLACE PACKAGE PKG_FITNESZ_KEZELO AS
    PROCEDURE uj_tag_regisztracio(
        p_nev           IN  tag.nev%TYPE,
        p_email         IN  tag.email%TYPE,
        p_kezdo_egyenleg IN  tag.egyenleg%TYPE,
        p_uj_id         OUT tag.id%TYPE
    );

    PROCEDURE orara_jelentkeztetes(
        p_tag_id IN tag.id%TYPE,
        p_ora_id IN ora.id%TYPE
    );

    FUNCTION get_tag_koltes(
        p_tag_id IN tag.id%TYPE
    ) RETURN NUMBER;
END PKG_FITNESZ_KEZELO;
/

-- 4.2. Üzleti csomag törzse
CREATE OR REPLACE PACKAGE BODY PKG_FITNESZ_KEZELO AS

    PROCEDURE uj_tag_regisztracio(
        p_nev            IN  tag.nev%TYPE,
        p_email          IN  tag.email%TYPE,
        p_kezdo_egyenleg IN  tag.egyenleg%TYPE,
        p_uj_id          OUT tag.id%TYPE
    ) IS
    BEGIN
        INSERT INTO tag (nev, email, egyenleg)
        VALUES (p_nev, p_email, p_kezdo_egyenleg)
        RETURNING id INTO p_uj_id;
    END uj_tag_regisztracio;

    PROCEDURE orara_jelentkeztetes(
        p_tag_id IN tag.id%TYPE,
        p_ora_id IN ora.id%TYPE
    ) IS
        v_egyenleg tag.egyenleg%TYPE;
        v_dij      ora.reszveteli_dij%TYPE;
    BEGIN
        -- 1. Tag rekordjának zárolása és létezésének ellenõrzése
        BEGIN
            SELECT egyenleg
            INTO v_egyenleg
            FROM tag
            WHERE id = p_tag_id
            FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE PKG_FITNESZ_EXC.parent_not_found_exc;
        END;

        -- 2. Óra létezésének ellenõrzése és részvételi díj lekérése
        BEGIN
            SELECT reszveteli_dij
            INTO v_dij
            FROM ora
            WHERE id = p_ora_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE PKG_FITNESZ_EXC.parent_not_found_exc;
        END;

        -- 3. Egyenleg ellenõrzése
        IF v_egyenleg < v_dij THEN
            RAISE PKG_FITNESZ_EXC.nincs_eleg_egyenleg_exc;
        END IF;

        -- 4. Jelentkezés beszúrása (duplikáció elkapása)
        BEGIN
            INSERT INTO jelentkezes (tag_id, ora_id, statusz)
            VALUES (p_tag_id, p_ora_id, 'AKTIV');
        EXCEPTION
            WHEN DUP_VAL_ON_INDEX THEN
                RAISE PKG_FITNESZ_EXC.mar_jelentkezett_exc;
        END;

        -- 5. Részvételi díj levonása a tag egyenlegébõl
        UPDATE tag
        SET egyenleg = egyenleg - v_dij
        WHERE id = p_tag_id;

    END orara_jelentkeztetes;

    FUNCTION get_tag_koltes(
        p_tag_id IN tag.id%TYPE
    ) RETURN NUMBER IS
        v_letezik     NUMBER;
        v_ossz_koltes NUMBER := 0;
    BEGIN
        -- Tag létezésének ellenõrzése
        BEGIN
            SELECT id
            INTO v_letezik
            FROM tag
            WHERE id = p_tag_id;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE PKG_FITNESZ_EXC.parent_not_found_exc;
        END;

        -- Aktív jelentkezésekre fordított összeg kiszámítása
        SELECT NVL(SUM(o.reszveteli_dij), 0)
        INTO v_ossz_koltes
        FROM jelentkezes j
        JOIN ora o
          ON j.ora_id = o.id
        WHERE j.tag_id = p_tag_id
          AND j.statusz = 'AKTIV';

        RETURN v_ossz_koltes;
    END get_tag_koltes;

END PKG_FITNESZ_KEZELO;
/
