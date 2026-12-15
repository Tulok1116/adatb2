# Gyakorló: trigger, ütemezett feladat és a ZH-k kimaradt témái

Dec 15, 2026 · @bence

Kilenc feladat azokból a témákból, amelyek a korábbi ZH-kban szerepeltek, de a legutóbbi összpótból kimaradtak. Mindegyik a rendezvényes sémán fut, és mindegyiknél ott van a szükséges új szintaxis, így előzetes tudás nélkül is nekiállhatsz. A megoldások a trigger\_megoldasok.sql fájlban vannak.

## Előkészítés és áttekintés

A feladatok a setup\_rendezveny.sql sémáját használják. Minden feladat előtt futtasd újra a setup B részét, mert a tesztek az eredeti adatokra vonatkoznak. A táblák újralétrehozása a rajtuk lévő triggereket is törli, így a feladatok nem zavarják egymást.

A 7. feladathoz (ütemezett feladat) egy plusz jog kell. Ezt egyszer, adminisztrátorként (SYSTEM) futtasd:

```sql
GRANT CREATE JOB TO rendezveny_gyak;
```

| # | Téma | Szint | Melyik ZH-ban volt hasonló |
| --- | --- | --- | --- |
| 1 | Üres másolat tábla, szétválogatás INSERT ALL-lal | könnyű | ZH1 |
| 2 | Trigger: automatikus azonosító szekvenciából | könnyű | minta ZH |
| 3 | Trigger: naplózó mezők (I/U, verziószám, felhasználó) | közepes | zh3 |
| 4 | Trigger: törlés naplózása külön táblába | közepes | új (a zh3 D-jelzőjének folytatása) |
| 5 | Trigger: üzleti szabály kikényszerítése, „változó tábla” hiba | nehéz | új |
| 6 | Nézetre írt trigger (INSTEAD OF) | nehéz | új |
| 7 | Ütemezett feladat DBMS\_SCHEDULER-rel | közepes | zh3, próba ZH |
| 8 | Objektumtípus saját konstruktorral és metódussal | közepes | zh2, zh2 pót |
| 9 | Csomag inicializáló blokkal, beállítás táblából | nehéz | zh2, zh2 pót |

Minden feladatnál van egy „Új elem” rész a szükséges szintaxissal. Előbb azt olvasd el, aztán próbáld megoldani, és csak a végén nézd meg a megoldást.

## 1. Üres másolat tábla és szétválogatás egy utasítással (könnyű)

### Új elem

```sql
-- tábla létrehozása egy másik szerkezetével, adatok nélkül:
-- a WHERE 1 = 0 sosem igaz, így egy sor sem kerül át
CREATE TABLE uj_tabla AS SELECT * FROM regi_tabla WHERE 1 = 0;

-- több táblába egyetlen utasítással, feltétel szerint
INSERT ALL
    WHEN feltétel1 THEN INTO tabla_a
    WHEN feltétel2 THEN INTO tabla_b
    ELSE INTO tabla_c
SELECT * FROM forras;

-- több sor egyszerre, feltétel nélkül
INSERT ALL
    INTO tabla (a, b) VALUES (1, 'x')
    INTO tabla (a, b) VALUES (2, 'y')
SELECT * FROM dual;
```

- Az `INSERT ALL` minden igaz WHEN ágat végrehajt, így egy sor több táblába is kerülhet.
- Az `INSERT FIRST` csak az első igaz ágat hajtja végre.
- A másolat tábla átveszi az oszlopokat és a NOT NULL megszorításokat, de az elsődleges kulcsot, a külső kulcsot és az automatikus azonosítót nem.

### Feladat

1. Hozz létre egy jegy\_olcso és egy jegy\_draga táblát a jegy tábla szerkezetével, adatok nélkül, oszlopfelsorolás nélkül.
2. Egyetlen utasítással válogasd szét a jegyeket: az 5000 Ft alattiak a jegy\_olcso, a többiek a jegy\_draga táblába kerüljenek.
3. Egyetlen utasítással szúrj be két új vendéget: 106 Molnár Lili (lili.molnar@mail.hu) és 107 Horváth Bence (bence.horvath@mail.hu).
4. Gondold végig, és ha akarod, próbáld ki üres táblákon: ha az ágak `WHEN ar < 7000 THEN INTO jegy_olcso` és `WHEN ar >= 6000 THEN INTO jegy_draga` lennének, hány sor kerülne az egyes táblákba `INSERT ALL`-lal, és hány `INSERT FIRST`-tel?

Teszt: jegy\_olcso 4 sor (4000, 4000, 4000, 3200) · jegy\_draga 9 sor · a vendeg táblában 8 sor.

## 2–6. Triggerek

### Az alapok, egyszer

A trigger olyan PL/SQL blokk, amelyet nem te hívsz meg: az Oracle futtatja automatikusan, amikor egy táblán beszúrás, módosítás vagy törlés történik.

```sql
CREATE OR REPLACE TRIGGER trg_nev
    BEFORE INSERT OR UPDATE ON tabla      -- mikor: BEFORE / AFTER, milyen műveletre
    FOR EACH ROW                          -- minden érintett sorra lefut
DECLARE
    v_valtozo NUMBER;                     -- opcionális
BEGIN
    IF INSERTING THEN
        :NEW.oszlop := 'valami';          -- az új sor értékét módosítja (csak BEFORE)
    ELSIF UPDATING THEN
        :NEW.oszlop2 := :OLD.oszlop2;     -- :OLD = a sor módosítás előtti értéke
    END IF;
END;
/
```

|  | INSERT | UPDATE | DELETE |
| --- | --- | --- | --- |
| `:NEW.oszlop` | az új érték | az új érték | NULL |
| `:OLD.oszlop` | NULL | a régi érték | a törölt sor értéke |

- **BEFORE:** a művelet előtt fut; itt még módosíthatod a `:NEW` értékeit, vagy hibával megállíthatod a műveletet.
- **AFTER:** a művelet után fut; naplózásra való, a `:NEW` itt már nem írható.
- `FOR EACH ROW` nélkül a trigger utasításonként egyszer fut, és nincs `:NEW` / `:OLD`.
- A triggerben nem lehet COMMIT és ROLLBACK: a trigger a hívó tranzakciójának része. Ha hibát dob (`RAISE_APPLICATION_ERROR`), az egész utasítás visszavonódik.
- A `WHEN` feltételben kettőspont nélkül írod: `WHEN (NEW.id IS NULL)`.

### 2. Automatikus azonosító szekvenciából (könnyű)

*Új elem: szekvencia (`CREATE SEQUENCE s START WITH 106;`, következő érték: `s.NEXTVAL`).*

Hozz létre egy vendeg\_seq szekvenciát, amely 106-tól indul, és egy trg\_vendeg\_id triggert, amely beszúrás előtt kiosztja az azonosítót a szekvenciából, ha az üres. Ha a beszúrás megadja az azonosítót, azt ne írja felül.

Teszt: `INSERT INTO vendeg (nev, email) VALUES ('Molnár Lili', 'lili.molnar@mail.hu');` → az id 106 · `INSERT INTO vendeg VALUES (200, 'Teszt Elek', 'teszt@mail.hu');` → az id 200 marad.

### 3. Naplózó mezők (közepes, a zh3 1. feladata alapján)

*Új elem: `INSERTING` / `UPDATING`, és az operációs rendszerbeli felhasználó neve: `SYS_CONTEXT('USERENV', 'OS_USER')`.*

1. Egészítsd ki a jegy táblát ezekkel az oszlopokkal: letrehozva (dátum), modositva (dátum), modosito (szöveg), muvelet (1 karakter), verzio (szám). Ehhez `ALTER TABLE jegy ADD (…);` kell.
2. Készíts egy trg\_jegy\_naplozas triggert, amely beszúráskor és módosításkor automatikusan kitölti őket:
   - beszúráskor: letrehozva = most, muvelet = 'I', verzio = 1;
   - módosításkor: modositva = most, muvelet = 'U', verzio = a régi verzió + 1. A letrehozva értékét ne lehessen felülírni;
   - mindkét esetben: modosito = az operációs rendszerbeli felhasználó.
3. Figyelj a régi sorokra: ezeknél a verzió NULL, és a NULL + 1 is NULL. Használj `NVL`-t.

Teszt: új jegy (15, 105, 4500) → muvelet I, verzio 1 · ugyanennek az árát 4000-re módosítod → U, verzio 2 · az 1000-es jegy árát módosítod → U, verzio 1 · `UPDATE jegy SET letrehozva = DATE '2000-01-01' WHERE id = 1013` → a letrehozva nem változik.

### 4. Törlés naplózása (közepes)

*Új elem: AFTER DELETE trigger és a `:OLD` értékek.*

A törölt sorba már nem lehet írni, ezért a törlést egy külön táblába kell naplózni.

1. Hozz létre egy jegy\_torles\_naplo táblát: jegy\_id, rendezveny\_id, vendeg\_id, ar, torolve (dátum, alapértelmezetten most), torolte (a törlő adatbázis-felhasználó, `USER`).
2. Készíts egy trg\_jegy\_torles triggert, amely minden törölt jegyet rögzít ebben a táblában.

Teszt: `DELETE FROM jegy WHERE rendezveny_id = 11;` → a naplóban 2 sor (1003, 1004). Utána `ROLLBACK;` → a jegyek visszajönnek, és a naplósorok is eltűnnek. Gondold végig, miért.

### 5. Üzleti szabály triggerrel (nehéz)

*Új elem: a trigger hibával megállíthatja a műveletet; a „változó tábla” (mutating table) hiba.*

Készíts egy trg\_jegy\_szabaly triggert, amely jegy beszúrása előtt ellenőrzi:

- ha a rendezvény már lezajlott: -20101-es hiba;
- ha a rendezvényre már annyi jegy van, amennyi a helyszín kapacitása: -20100-as hiba.

Teszt: `INSERT INTO jegy (rendezveny_id, vendeg_id, ar) VALUES (10, 105, 6000);` → -20100 · (11, 105, 8000) → -20101 · (15, 105, 4500) → sikeres.

Utána próbáld ki ezt a többsoros beszúrást is:

```sql
INSERT INTO jegy (rendezveny_id, vendeg_id, ar)
SELECT 15, id, 4500 FROM vendeg WHERE id IN (103, 104);
```

Ez ORA-04091 hibát ad („table JEGY is mutating”): egy soronkénti trigger nem kérdezheti le a saját tábláját, miközben egy többsoros utasítás épp módosítja. Egysoros `INSERT … VALUES` esetén az Oracle ezt megengedi.

Szorgalmi: írd meg a kapacitás-ellenőrzést utasításszintű triggerként is (`AFTER INSERT ON jegy`, `FOR EACH ROW` nélkül). Ez az egész utasítás után egyszer fut le, ezért már lekérdezheti a jegy táblát, és a többsoros beszúrásnál is működik.

### 6. Nézetre írt trigger (nehéz)

*Új elem: `INSTEAD OF` trigger. Egy több táblás nézetbe közvetlenül nem lehet beszúrni; az INSTEAD OF trigger a beszúrás helyett lefut, és maga írja a valódi táblákat.*

```sql
CREATE OR REPLACE TRIGGER trg_nev
    INSTEAD OF INSERT OR DELETE ON nezet
    FOR EACH ROW
BEGIN
    IF INSERTING THEN ... ELSIF DELETING THEN ... END IF;
END;
/
```

1. Készíts egy vw\_jegy\_lista nézetet: jegy\_id, vendeg\_nev, rendezveny\_cim, ar (jegy, vendeg és rendezveny összekapcsolásával).
2. Készíts hozzá egy trg\_jegy\_lista triggert:
   - beszúráskor a vendég neve és a rendezvény címe alapján keresd ki az azonosítókat, és szúrj be egy jegyet. Ha nincs megadva ár, az alapár legyen az. Ha a vendég vagy a rendezvény nem található: -20110-es hiba;
   - törléskor töröld a jegyet az azonosítója alapján.

Teszt: `INSERT INTO vw_jegy_lista (vendeg_nev, rendezveny_cim) VALUES ('Fekete Márk', 'Hamlet');` → új jegy 7500 Ft-ért · `DELETE FROM vw_jegy_lista WHERE vendeg_nev = 'Fekete Márk';` → a jegy törlődik · ismeretlen névvel → -20110.

## 7. Ütemezett feladat (közepes, a zh3 és a próba ZH 5. feladata alapján)

### Új elem

Az ütemezett feladat (job) egy eljárást vagy PL/SQL blokkot futtat le automatikusan, megadott időközönként. A ZH-kban mindig ugyanaz a három rész kell: a munkát végző kód, a job létrehozása és a kézi indítás.

```sql
BEGIN
    DBMS_SCHEDULER.CREATE_JOB(
        job_name        => 'JOB_NEV',
        job_type        => 'PLSQL_BLOCK',                  -- vagy 'STORED_PROCEDURE'
        job_action      => 'BEGIN prc_valami; END;',       -- eljárásnál csak a neve
        start_date      => SYSTIMESTAMP,
        repeat_interval => 'FREQ=DAILY;BYHOUR=2;BYMINUTE=0',  -- naponta 2:00-kor
        enabled         => TRUE                            -- különben nem indul el
    );
END;
/

EXEC DBMS_SCHEDULER.RUN_JOB('JOB_NEV');     -- kézi indítás teszthez
EXEC DBMS_SCHEDULER.DROP_JOB('JOB_NEV');    -- törlés
```

További `repeat_interval` példák: `'FREQ=HOURLY'`, `'FREQ=MINUTELY;INTERVAL=5'`, `'FREQ=WEEKLY;BYDAY=MON'`.

A job a háttérben fut, ezért a `DBMS_OUTPUT` kimenete nem látszik. A hibát ezért táblába kell naplózni. A futtatások állapotát ezekből a nézetekből látod: `USER_SCHEDULER_JOBS` (állapot, következő futás) és `USER_SCHEDULER_JOB_RUN_DETAILS` (eddigi futások, hibák).

### Feladat

1. Egészítsd ki a rendezveny táblát egy statusz oszloppal (alapértelmezetten 'AKTIV', kötelező).
2. Hozz létre egy hiba\_naplo táblát (azonosító, időpont alapértelmezetten most, hely, üzenet), ha még nincs.
3. Készíts egy prc\_lezajlott\_jeloles eljárást, amely az összes már lezajlott (tegnapi vagy korábbi dátumú), AKTIV státuszú rendezvényt LEZAJLOTT státuszúra állít, majd COMMIT. Váratlan hiba esetén vonja vissza a módosítást, és írjon egy sort a hiba\_naplo táblába.
4. Hozz létre egy JOB\_LEZAJLOTT\_JELOLES nevű ütemezett feladatot, amely naponta hajnali 2-kor futtatja az eljárást. A létrehozás legyen újrafuttatható: ha a job már létezik, előbb töröld, úgy, hogy ha nem létezik, az se okozzon hibát.
5. Írd meg a kézi indítás utasítását, és ellenőrizd az eredményt.

Teszt: kézi indítás után `SELECT id, cim, statusz FROM rendezveny;` → a 11-es (Rock éjszaka) LEZAJLOTT, a többi AKTIV · `SELECT job_name, enabled, state, next_run_date FROM user_scheduler_jobs;` → a job engedélyezve van, és a következő futása holnap 2:00.

Ha a job létrehozásakor ORA-27486 vagy „insufficient privileges” hibát kapsz, hiányzik a `GRANT CREATE JOB` az előkészítésből.

## 8–9. Típus és csomag

### 8. Objektumtípus saját konstruktorral és metódussal (közepes, a zh2 és zh2 pót alapján)

*Új elem: a típusnak lehet saját konstruktora (`CONSTRUCTOR FUNCTION`) és saját függvénye (`MEMBER FUNCTION`). Ezeket a típus törzsében (`TYPE BODY`) kell megírni, a csomaghoz hasonlóan.*

```sql
CREATE OR REPLACE TYPE ty_pelda AS OBJECT (
    nev VARCHAR2(100),
    ar  NUMBER,
    CONSTRUCTOR FUNCTION ty_pelda (p_nev VARCHAR2) RETURN SELF AS RESULT,
    MEMBER FUNCTION leiras RETURN VARCHAR2
);
/
CREATE OR REPLACE TYPE BODY ty_pelda AS
    CONSTRUCTOR FUNCTION ty_pelda (p_nev VARCHAR2) RETURN SELF AS RESULT IS
    BEGIN
        SELF.nev := p_nev;     -- SELF = az épp készülő objektum
        SELF.ar  := 0;
        RETURN;                -- érték nélkül
    END;
    MEMBER FUNCTION leiras RETURN VARCHAR2 IS
    BEGIN
        RETURN nev || ': ' || ar || ' Ft';   -- az attribútumok közvetlenül elérhetők
    END;
END;
/
-- használat: v := ty_pelda('Valami');  DBMS_OUTPUT.PUT_LINE(v.leiras);
```

1. Hozz létre egy ty\_jegy\_info típust: vendeg\_nev, rendezveny\_cim, ar. Legyen egy egyparaméteres konstruktora, amely csak a vendég nevét várja, a címet 'Nincs jegy'-re, az árat 0-ra állítja. Legyen egy leiras metódusa, amely így adja vissza a szöveget: `Név: Cím (Ár Ft)`; ha az ár 0, a zárójeles rész maradjon el.
2. Hozz létre hozzá egy ty\_jegy\_info\_list listát.
3. Készíts egy fnc\_vendeg\_jegyei(p\_vendeg\_id) függvényt, amely a vendég jegyeit adja vissza ebben a listában, a rendezvény dátuma szerint:
   - ha a vendégnek nincs jegye, egyelemű listát adjon a konstruktorral;
   - ha a vendég nem létezik, szintén egyelemű listát adjon, 'Ismeretlen vendég' névvel.
4. Írj egy névtelen blokkot, amely ciklusban kiírja a lista elemeinek a leírását.

Teszt: 102 → Szabó Réka: Jazz est (6000 Ft), Szabó Réka: Hamlet (6750 Ft) · 105 → Fekete Márk: Nincs jegy · 999 → Ismeretlen vendég: Nincs jegy. SQL-ből: `SELECT VALUE(t).leiras() FROM TABLE(fnc_vendeg_jegyei(102)) t;`.

### 9. Csomag inicializáló blokkal, beállítás táblából (nehéz, a zh2 és zh2 pót alapján)

*Új elem: a csomagtörzs végén álló `BEGIN … END csomagnev;` az inicializáló blokk. Munkamenetenként egyszer, a csomag első használatakor fut le, és itt szokás beállítani a privát csomagváltozókat.*

1. Hozz létre egy beallitas táblát (kulcs szöveg, elsődleges kulcs; ertek szám), és szúrd be: ('TORZS\_HATAR', 3), ('KEDVEZMENY', 10).
2. Készíts egy pkg\_vendeg\_elemzo csomagot. Két privát csomagváltozója legyen (gv\_torzs\_hatar, gv\_kedvezmeny). Ezeket egy privát betolt eljárás tölti fel a beallitas táblából, az inicializáló blokk pedig ezt hívja meg.
3. Publikus elemek:
   - **vendeg\_tipus(p\_vendeg\_id) RETURN VARCHAR2**: 0 jegy esetén 'Új vendég'; ha legalább gv\_torzs\_hatar jegye van, 'Törzsvendég (10% kedvezmény)' a változó értékével; egyébként 'Alkalmi vendég'.
   - **print\_programja(p\_vendeg\_id)**: a zh2 mintája szerint 0 jegynél 'Nincs jegye', pontosan 1 jegynél 'Egy rendezvény: \<cím>', többnél '\<db> rendezvény: \<címek ABC-sorrendben, vesszővel>'.
   - **ujratolt**: újra beolvassa a beállításokat.

Teszt egy munkamenetben, sorban: vendeg\_tipus(100) → Törzsvendég (10% kedvezmény) · vendeg\_tipus(102) → Alkalmi vendég · vendeg\_tipus(105) → Új vendég · print\_programja(102) → 2 rendezvény: Hamlet, Jazz est · print\_programja(103) → 3 rendezvény: Kosárlabda döntő, Rock éjszaka, Vígjáték est · print\_programja(105) → Nincs jegye. Utána:

1. `UPDATE beallitas SET ertek = 2 WHERE kulcs = 'TORZS_HATAR'; COMMIT;`
2. vendeg\_tipus(102) → még mindig Alkalmi vendég. Az inicializáló blokk már lefutott, a változóban a régi érték van.
3. ujratolt → vendeg\_tipus(102) → Törzsvendég (10% kedvezmény).

Az „Egy rendezvény” ág tesztjéhez adj a 105-ös vendégnek egy jegyet: (15, 105, 4500), majd print\_programja(105) → Egy rendezvény: Akusztik délután.
