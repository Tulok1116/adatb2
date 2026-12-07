-- Ételek feltöltése (ID-k: 143000, 143001, 143002, 143003)
INSERT INTO etel (megnevezes, leiras, ar)
VALUES ('Margherita Pizza', 'Paradicsomszósz, mozzarella, friss bazsalikom, 32 cm', 2890);

INSERT INTO etel (megnevezes, leiras, ar)
VALUES ('Bolognai Spagetti', 'Hagyományos olasz marharaguval és parmezánnal', 3290);

INSERT INTO etel (megnevezes, leiras, ar)
VALUES ('Cézár Saláta', 'Római saláta, grillezett csirkemell, kruton, parmezán öntet', 2690);

INSERT INTO etel (megnevezes, leiras, ar)
VALUES ('Somlói Galuska', 'Házi piskóta dióval, mazsolával, csokoládéöntettel és tejszínhabbal', 1690);

-- Rendelések feltöltése (ID-k: 89001, 89002, 89003, 89004)
INSERT INTO rendeles (cim, feladas_datuma, megjegyzes, szallitasi_datum)
VALUES ('7621 Pécs, Király utca 12.', SYSDATE - 2, 'Kapucsengõ: 14', SYSDATE - 2 + INTERVAL '45' MINUTE);

INSERT INTO rendeles (cim, feladas_datuma, megjegyzes, szallitasi_datum)
VALUES ('7624 Pécs, Boszorkány út 2.', SYSDATE - 1, NULL, NULL);

INSERT INTO rendeles (cim, feladas_datuma, megjegyzes, szallitasi_datum)
VALUES ('7632 Pécs, Siklósi út 44.', SYSDATE, 'Kérjük a portán hagyni', SYSDATE + INTERVAL '1' HOUR);

INSERT INTO rendeles (cim, feladas_datuma, megjegyzes, szallitasi_datum)
VALUES ('7622 Pécs, Rákóczi út 80.', SYSDATE, 'Üres teszt rendelés', NULL);

-- Kapcsolótábla feltöltése (ID-k: 110000-tõl)
INSERT INTO rendeles_tetel (etel_id, rendeles_id, mennyiseg) VALUES (143000, 89001, 2);
INSERT INTO rendeles_tetel (etel_id, rendeles_id, mennyiseg) VALUES (143001, 89001, 1);
INSERT INTO rendeles_tetel (etel_id, rendeles_id, mennyiseg) VALUES (143000, 89002, 1);
INSERT INTO rendeles_tetel (etel_id, rendeles_id, mennyiseg) VALUES (143002, 89003, 3);

COMMIT;

-- Nézet: rendelés idõpontja, szállítás idõpontja (ha NULL, SYSDATE), tételek összértéke
CREATE OR REPLACE VIEW V_RENDELES_OSSZESITO AS
SELECT r.feladas_datuma AS rendeles_idopontja,
       NVL(r.szallitasi_datum, SYSDATE) AS szallitas_idopontja,
       NVL(SUM(rt.mennyiseg * e.ar), 0) AS osszertek
FROM rendeles r
LEFT JOIN rendeles_tetel rt
  ON r.id = rt.rendeles_id
LEFT JOIN etel e
  ON rt.etel_id = e.id
GROUP BY r.id,
         r.feladas_datuma,
         r.szallitasi_datum;
