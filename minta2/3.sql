CREATE OR REPLACE VIEW v_termek_arak AS
SELECT t.megnevezes AS termek_nev,
       b.nev AS bolt_nev,
       bt.egysegar AS egysegar,
       MIN(bt.egysegar) OVER (PARTITION BY bt.termek_id) AS legkisebb_ar
FROM bolt_termek bt
JOIN bolt b
  ON bt.bolt_id = b.id
JOIN termek t
  ON bt.termek_id = t.id;
