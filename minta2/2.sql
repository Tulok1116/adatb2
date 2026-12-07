-- 1. BOLT tábla
CREATE TABLE bolt (
    id  NUMBER        NOT NULL,
    nev VARCHAR2(250) NOT NULL,
    cim VARCHAR2(500) NOT NULL,
    CONSTRAINT pk_bolt PRIMARY KEY (id)
);

-- 2. TERMEK tábla
CREATE TABLE termek (
    id         NUMBER         NOT NULL,
    megnevezes VARCHAR2(250)  NOT NULL,
    reszletek  VARCHAR2(2000),
    CONSTRAINT pk_termek PRIMARY KEY (id)
);

-- 3. BOLT_TERMEK kapcsolótábla
CREATE TABLE bolt_termek (
    id        NUMBER       NOT NULL,
    bolt_id   NUMBER       NOT NULL,
    termek_id NUMBER       NOT NULL,
    egysegar  NUMBER(10,2) NOT NULL,
    keszlet   NUMBER       NOT NULL,
    CONSTRAINT pk_bolt_termek PRIMARY KEY (id),
    CONSTRAINT fk_bt_bolt FOREIGN KEY (bolt_id) REFERENCES bolt(id),
    CONSTRAINT fk_bt_termek FOREIGN KEY (termek_id) REFERENCES termek(id),
    CONSTRAINT uq_bolt_termek UNIQUE (bolt_id, termek_id)
);

-- Automatikus ID-töltõ triggerek
CREATE OR REPLACE TRIGGER trg_bolt_id
    BEFORE INSERT ON bolt
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := bolt_seq.NEXTVAL;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_termek_id
    BEFORE INSERT ON termek
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := termek_seq.NEXTVAL;
    END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_bolt_termek_id
    BEFORE INSERT ON bolt_termek
    FOR EACH ROW
BEGIN
    IF :NEW.id IS NULL THEN
        :NEW.id := bolt_termek_seq.NEXTVAL;
    END IF;
END;
/

-- Tesztadatok a kipróbáláshoz
INSERT INTO bolt (nev, cim) VALUES ('Pécs Centrum Áruház', '7621 Pécs, Rákóczi út 1.');
INSERT INTO bolt (nev, cim) VALUES ('Uránvárosi Szaküzlet', '7633 Pécs, Esztergár Lajos u. 5.');

INSERT INTO termek (megnevezes, reszletek) VALUES ('Vezeték nélküli egér', '2.4 GHz optikai egér, fekete');
INSERT INTO termek (megnevezes, reszletek) VALUES ('Mechanikus billentyûzet', 'Magyar kiosztás, háttérvilágítás');

INSERT INTO bolt_termek (bolt_id, termek_id, egysegar, keszlet) VALUES (12300, 9000, 5990, 15);
INSERT INTO bolt_termek (bolt_id, termek_id, egysegar, keszlet) VALUES (12301, 9000, 5490, 8);
INSERT INTO bolt_termek (bolt_id, termek_id, egysegar, keszlet) VALUES (12300, 9001, 18990, 5);

COMMIT;
