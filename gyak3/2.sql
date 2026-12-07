-- Tagok (ID-k: 21000, 21001, 21002, 21003)
INSERT INTO tag (nev, email, egyenleg) VALUES ('Kovács Anna', 'anna@pelda.hu', 25000);
INSERT INTO tag (nev, email, egyenleg) VALUES ('Nagy Péter', 'peter@pelda.hu', 12000);
INSERT INTO tag (nev, email, egyenleg) VALUES ('Szabó Eszter', 'eszter@pelda.hu', 5000);
INSERT INTO tag (nev, email, egyenleg) VALUES ('Tóth Gábor', 'gabor@pelda.hu', 1500);

-- Csoportos órák (ID-k: 4500, 4501, 4502, 4503)
INSERT INTO csoportos_ora (megnevezes, leiras, reszveteli_dij, idopont)
VALUES ('Reggeli Jóga', 'Átmozgató hatha jóga', 3500, SYSDATE + 1);

INSERT INTO csoportos_ora (megnevezes, leiras, reszveteli_dij, idopont)
VALUES ('CrossFit Alapozó', 'Magas intenzitású köredzés', 5000, SYSDATE + 2);

INSERT INTO csoportos_ora (megnevezes, leiras, reszveteli_dij, idopont)
VALUES ('Spinning', 'Zenés teremkerékpár edzés', 4000, SYSDATE + 3);

INSERT INTO csoportos_ora (megnevezes, leiras, reszveteli_dij, idopont)
VALUES ('Pilates', NULL, 3000, SYSDATE + 4);

-- Jelentkezések (4503-as órára szándékosan nem jelentkezik senki, hogy teszteljük a 0-t!)
INSERT INTO ora_jelentkezes (tag_id, ora_id, jelentkezes_datuma) VALUES (21000, 4500, SYSDATE);
INSERT INTO ora_jelentkezes (tag_id, ora_id, jelentkezes_datuma) VALUES (21000, 4501, SYSDATE);
INSERT INTO ora_jelentkezes (tag_id, ora_id, jelentkezes_datuma) VALUES (21001, 4501, SYSDATE);
INSERT INTO ora_jelentkezes (tag_id, ora_id, jelentkezes_datuma) VALUES (21002, 4502, SYSDATE);

COMMIT;

-- Nézet analitikus MAX függvénnyel és LEFT JOIN-nal
CREATE OR REPLACE VIEW V_ORA_STATISZTIKA AS
SELECT o.megnevezes AS ora_nev,
       o.reszveteli_dij,
       COUNT(j.id) AS resztvevok_szama,
       MAX(o.reszveteli_dij) OVER () AS legdragabb_ora_dij
FROM csoportos_ora o
LEFT JOIN ora_jelentkezes j
  ON o.id = j.ora_id
GROUP BY o.id, o.megnevezes, o.reszveteli_dij;
