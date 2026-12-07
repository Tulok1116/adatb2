-- 1. ETEL tábla
CREATE TABLE etel (
    id         NUMBER         NOT NULL,
    megnevezes VARCHAR2(200)  NOT NULL,
    leiras     VARCHAR2(2000) NOT NULL,
    ar         NUMBER(10,2)   NOT NULL,
    CONSTRAINT pk_etel PRIMARY KEY (id),
    CONSTRAINT ck_etel_ar CHECK (ar > 0)
);

-- 2. RENDELES tábla
CREATE TABLE rendeles (
    id               NUMBER        NOT NULL,
    cim              VARCHAR2(300) NOT NULL,
    feladas_datuma   DATE          NOT NULL,
    megjegyzes       VARCHAR2(1000),
    szallitasi_datum DATE,
    CONSTRAINT pk_rendeles PRIMARY KEY (id)
);

-- 3. RENDELES_TETEL (kapcsolótábla)
CREATE TABLE rendeles_tetel (
    id          NUMBER NOT NULL,
    etel_id     NUMBER NOT NULL,
    rendeles_id NUMBER NOT NULL,
    mennyiseg   NUMBER NOT NULL,
    CONSTRAINT pk_rendeles_tetel PRIMARY KEY (id),
    CONSTRAINT fk_tetel_etel FOREIGN KEY (etel_id) REFERENCES etel(id),
    CONSTRAINT fk_tetel_rendeles FOREIGN KEY (rendeles_id) REFERENCES rendeles(id),
    CONSTRAINT uq_etel_rendeles UNIQUE (etel_id, rendeles_id),
    CONSTRAINT ck_tetel_mennyiseg CHECK (mennyiseg > 0)
);

-- Szekvenciák a megadott kezdõértékekkel
CREATE SEQUENCE seq_etel_id START WITH 143000 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_rendeles_id START WITH 89001 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_rendeles_tetel_id START WITH 110000 INCREMENT BY 1 NOCACHE;

-- Automatikus ID-töltõ triggerek
CREATE OR REPLACE TRIGGER trg_etel_id
    BEFORE INSERT ON etel
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := seq_etel_id.NEXTVAL;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_rendeles_id
    BEFORE INSERT ON rendeles
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := seq_rendeles_id.NEXTVAL;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_rendeles_tetel_id
    BEFORE INSERT ON rendeles_tetel
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := seq_rendeles_tetel_id.NEXTVAL;
    END IF;
END;
/
