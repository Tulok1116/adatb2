-- 1. TAG tábla
CREATE TABLE tag (
    id       NUMBER       NOT NULL,
    nev      VARCHAR2(200) NOT NULL,
    email    VARCHAR2(250) NOT NULL,
    egyenleg NUMBER(10,2)  NOT NULL,
    CONSTRAINT pk_tag PRIMARY KEY (id),
    CONSTRAINT uq_tag_email UNIQUE (email),
    CONSTRAINT ck_tag_egyenleg CHECK (egyenleg >= 0)
);

-- 2. CSOPORTOS_ORA tábla
CREATE TABLE csoportos_ora (
    id             NUMBER        NOT NULL,
    megnevezes     VARCHAR2(250)  NOT NULL,
    leiras         VARCHAR2(2000),
    reszveteli_dij NUMBER(10,2)   NOT NULL,
    idopont        DATE           NOT NULL,
    CONSTRAINT pk_csoportos_ora PRIMARY KEY (id),
    CONSTRAINT ck_ora_dij CHECK (reszveteli_dij > 0)
);

-- 3. ORA_JELENTKEZES kapcsolótábla
CREATE TABLE ora_jelentkezes (
    id                 NUMBER       NOT NULL,
    tag_id             NUMBER       NOT NULL,
    ora_id             NUMBER       NOT NULL,
    jelentkezes_datuma DATE         NOT NULL,
    statusz            VARCHAR2(30) DEFAULT 'AKTIV' NOT NULL,
    CONSTRAINT pk_ora_jelentkezes PRIMARY KEY (id),
    CONSTRAINT fk_jelentkezes_tag FOREIGN KEY (tag_id) REFERENCES tag(id),
    CONSTRAINT fk_jelentkezes_ora FOREIGN KEY (ora_id) REFERENCES csoportos_ora(id),
    CONSTRAINT uq_tag_ora_par UNIQUE (tag_id, ora_id)
);

-- Triggerek az automatikus ID generáláshoz (IS NULL feltétellel!)
CREATE OR REPLACE TRIGGER trg_tag_id
    BEFORE INSERT ON tag
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := tag_seq.NEXTVAL;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_ora_id
    BEFORE INSERT ON csoportos_ora
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := ora_seq.NEXTVAL;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_jelentkezes_id
    BEFORE INSERT ON ora_jelentkezes
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := jelentkezes_seq.NEXTVAL;
    END IF;
END;
/
