# Csomagok és függvények – tananyag lépésről lépésre

Dec 14, 2026 · @bence

A ZH 7-es és 8-as feladata ugyanabból a néhány építőkockából áll. Ha ezeket külön-külön érted, bármelyik feladatszövegből össze tudod rakni a megoldást. Minden példa az autókölcsönző sémán fut.

## 1. Függvény és eljárás: a váz, a paraméterek, a hívás

A függvény (FUNCTION) kiszámol valamit, és pontosan egy értékkel tér vissza. Az eljárás (PROCEDURE) elvégez valamit (módosít, beszúr, kiír), és ha eredményt kell adnia, azt OUT paraméterben adja.

|  | Függvény | Eljárás |
| --- | --- | --- |
| Visszaad értéket? | Igen, `RETURN` kötelező | Nem, csak OUT paraméteren át |
| Hívható SELECT-ből? | Igen, ha nem módosít adatot és nincs OUT paramétere | Nem |
| Tipikus ZH-feladat | keresés, számolás, lista visszaadása | módosítás, beszúrás, kiírás |
| Hívás | `v := fnc(…);` vagy `SELECT fnc(…) FROM dual` | `prc(…);` egy blokkban |

### A váz részei

```sql
CREATE OR REPLACE FUNCTION fnc_nev (       -- 1. fejléc: név
    p_elso  IN NUMBER,                     -- 2. paraméterek
    p_masik IN VARCHAR2 DEFAULT NULL
) RETURN NUMBER                            -- 3. visszatérési típus (csak függvénynél)
IS
    v_eredmeny NUMBER := 0;                -- 4. deklarációk (változók, kurzorok, típusok)
BEGIN
    -- 5. törzs: a tényleges munka
    RETURN v_eredmeny;
EXCEPTION
    WHEN OTHERS THEN                       -- 6. hibakezelés (opcionális)
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        RAISE;
END;
/                                          -- 7. a perjel futtatja a CREATE-et
```

Az eljárás ugyanilyen, csak `PROCEDURE` a kulcsszó, és nincs `RETURN típus` a fejlécben. A törzsben `RETURN;` (érték nélkül) azonnal kilép.

### Paraméterek

- **IN** (alapértelmezett): bemenet, a törzsben nem írható.
- **OUT**: kimenet. Induláskor NULL, a törzsben töltöd ki, a hívó egy változóban kapja meg.
- **IN OUT**: mindkettő, a hívó értékét módosíthatod.
- A paraméter típusa méret nélkül írandó: `VARCHAR2`, nem `VARCHAR2(50)`. Kényelmes a `%TYPE`: `p_auto_id IN auto.id%TYPE`.
- `DEFAULT` értékkel a paraméter elhagyható híváskor.

### Hívás

```sql
SET SERVEROUTPUT ON;   -- ez kell, hogy a DBMS_OUTPUT látszódjon

DECLARE
    v_osszeg NUMBER;
    v_uzenet VARCHAR2(200);
BEGIN
    v_osszeg := fnc_nev(500);                      -- függvény: értékadásban
    prc_valami(500, v_uzenet);                     -- eljárás: OUT-hoz változó kell
    prc_valami(p_id => 500, p_uzenet => v_uzenet); -- név szerinti átadás
    DBMS_OUTPUT.PUT_LINE(v_osszeg || ' ' || v_uzenet);
END;
/
SELECT fnc_nev(500) FROM dual;                      -- függvény SQL-ből
```

Ha fordításkor „compiled with errors” üzenetet kapsz, a `SHOW ERRORS;` parancs megmutatja a hiba sorát és okát.

## 2. A belső építőkockák

Bármilyen bonyolult a feladat, a törzs ezekből az elemekből áll össze. Ha egy mondatot olvasol a feladatban, keresd meg, melyik kockára utal.

### Változók

```sql
v_db       NUMBER := 0;
v_rendszam auto.rendszam%TYPE;           -- oszlop típusát veszi át
v_auto     auto%ROWTYPE;                 -- egy teljes sor (v_auto.napidij)
c_nev      CONSTANT VARCHAR2(50) := 'pkg_x.prc_y';
```

### Egy sor lekérdezése: SELECT INTO

```sql
SELECT napidij INTO v_napidij FROM auto WHERE id = p_auto_id;
```

Pontosan egy sort vár. Ha nincs sor, `NO_DATA_FOUND`; ha több van, `TOO_MANY_ROWS` kivétel jön. Ha csak a létezés érdekel, a `SELECT COUNT(*) INTO v_db` sosem dob kivételt. Az aggregált lekérdezés (`SUM`, `COUNT`) mindig egy sort ad, ezért az sem dob.

### Több sor bejárása: háromféle kurzor

```sql
-- a) implicit kurzoros FOR ciklus: az Oracle nyit, olvas, zár
FOR r IN (SELECT rendszam, napidij FROM auto) LOOP
    DBMS_OUTPUT.PUT_LINE(r.rendszam);
END LOOP;

-- b) explicit kurzor + FOR ciklus: deklarálod, de az Oracle kezeli
CURSOR c_autok IS SELECT rendszam FROM auto;   -- a deklarációs részben
...
FOR r IN c_autok LOOP ... END LOOP;

-- c) explicit kurzor kézzel: te nyitod, olvasod, zárod
OPEN c_autok;
LOOP
    FETCH c_autok INTO v_rendszam;
    EXIT WHEN c_autok%NOTFOUND;
    ...
END LOOP;
CLOSE c_autok;
```

Ha a feladat „explicit kurzort” kér, a b) vagy a c) kell. Ha azt írja, hogy „a kurzor kezelését az Oracle végezze”, akkor a b). Paraméteres kurzor: `CURSOR c(p_id NUMBER) IS SELECT … WHERE auto_id = p_id;`, megnyitása `OPEN c(500);`.

### Sok sor egyszerre: BULK COLLECT

```sql
SELECT rendszam BULK COLLECT INTO v_tomb FROM auto;   -- v_tomb gyűjtemény típusú
```

### Elágazás

```sql
IF v_db = 0 THEN ... ELSIF v_db = 1 THEN ... ELSE ... END IF;

v_kat := CASE                         -- keresett CASE: tetszőleges feltétel
             WHEN v_ossz = 0      THEN 'Nem bérelt'
             WHEN v_ossz < 100000 THEN 'Alacsony'
             ELSE 'Magas'
         END;

v_nev := CASE p_kod WHEN 'A' THEN 'Autó' WHEN 'B' THEN 'Bicikli' END;  -- egyszerű CASE
```

Ha a feladat többágú elágazást kér, de nem IF-et, akkor CASE kell.

### Gyűjtemények (tömbök)

```sql
TYPE t_szoveg_tomb IS TABLE OF VARCHAR2(100) INDEX BY VARCHAR2(50);  -- asszociatív, szöveges index
TYPE t_szam_tomb   IS TABLE OF NUMBER       INDEX BY PLS_INTEGER;   -- asszociatív, szám index
v_t t_szoveg_tomb;

v_t('kulcs') := 'ertek';
v_k := v_t.FIRST;                     -- bejárás ritka vagy szöveges indexnél
WHILE v_k IS NOT NULL LOOP
    ... v_t(v_k) ...
    v_k := v_t.NEXT(v_k);
END LOOP;
```

Az asszociatív tömb az index szerint rendezve adja vissza az elemeket, és ugyanarra a kulcsra írva felülírja az előzőt; így lehet ismétlődést kiszűrni.

### Kivételek

```sql
DECLARE
    e_sajat EXCEPTION;                          -- saját, névvel
BEGIN
    IF ... THEN RAISE e_sajat; END IF;
    IF ... THEN RAISE_APPLICATION_ERROR(-20001, 'Szöveg'); END IF;  -- kód + üzenet a hívónak
EXCEPTION
    WHEN NO_DATA_FOUND THEN ...                 -- előre definiált
    WHEN TOO_MANY_ROWS THEN ...
    WHEN e_sajat THEN ...
    WHEN OTHERS THEN                            -- mindig az utolsó
        DBMS_OUTPUT.PUT_LINE(SQLCODE || ' ' || SQLERRM);
        RAISE;                                  -- ugyanazt a hibát továbbdobja
END;
```

- A `RAISE_APPLICATION_ERROR` kódja -20000 és -20999 között lehet.
- Kódhoz nevet a `PRAGMA EXCEPTION_INIT(e_nev, -20001);` köt; utána `WHEN e_nev` elkapja.
- Egy belső `BEGIN … EXCEPTION … END;` blokk csak a saját részét védi; a külső kód utána folytatódik.

### Tranzakció és zárolás

- `COMMIT` véglegesít, `ROLLBACK` visszavon mindent az utolsó COMMIT óta, és feloldja a zárakat.
- `LOCK TABLE t IN EXCLUSIVE MODE;` – táblaszintű zár a tranzakció végéig.
- `SELECT … FOR UPDATE;` – csak a kiválasztott sorok zárolása.
- `PRAGMA AUTONOMOUS_TRANSACTION;` – az eljárás saját tranzakcióban fut, saját COMMIT kell bele; a hívó ROLLBACK-je nem törli. Ez a hibanapló kulcsa.

## 3. Mit adhat vissza egy függvény

A visszatérési típus dönti el, mennyi előkészítés kell, és hogyan hívod meg a függvényt. A ZH-kban fentről lefelé egyre gyakoribb az utolsó sor.

| Visszatérés | Előkészítés | Kitöltés a törzsben | Hívás |
| --- | --- | --- | --- |
| Egy szám vagy szöveg | semmi | `SELECT … INTO v` | `SELECT fnc(1) FROM dual` |
| BOOLEAN | semmi | feltétel: `RETURN v_db = 0;` | csak PL/SQL-ből: `IF fnc(1) THEN` |
| Egy sor (rekord) | semmi | `SELECT * INTO v_sor` (`auto%ROWTYPE`) | csak PL/SQL-ből |
| Egy objektum | `CREATE TYPE … AS OBJECT` | `SELECT ty(a, b) INTO v_obj` | `SELECT fnc(1) FROM dual` |
| Objektumlista | objektumtípus + `CREATE TYPE … AS TABLE OF` | `BULK COLLECT INTO`, vagy EXTEND | `SELECT * FROM TABLE(fnc(1))` |
| Kurzor | semmi (`SYS_REFCURSOR`) | `OPEN v_cur FOR …` | PL/SQL-ben FETCH-csel |

### Objektum és objektumlista lépésről lépésre

```sql
-- 1) a "sor" alakja: SQL-szintű típus, a végén /
CREATE OR REPLACE TYPE ty_auto_type AS OBJECT (
    rendszam VARCHAR2(20),
    napidij  NUMBER
);
/
-- 2) a lista: ilyen objektumok táblája
CREATE OR REPLACE TYPE ty_auto_list AS TABLE OF ty_auto_type;
/
-- 3) a függvény
CREATE OR REPLACE FUNCTION fnc_olcso_autok (p_max IN NUMBER)
    RETURN ty_auto_list
IS
    v_lista ty_auto_list;
BEGIN
    SELECT ty_auto_type(rendszam, napidij)     -- minden sort a konstruktor csomagol be
      BULK COLLECT INTO v_lista
      FROM auto
     WHERE napidij <= p_max;
    RETURN v_lista;
END;
/
-- 4) hívás úgy, mintha tábla lenne
SELECT * FROM TABLE(fnc_olcso_autok(15000));
```

### A lista kézi építése ciklusban

Akkor kell, ha soronként számolsz valamit, amit egy SELECT nem tud.

```sql
v_lista := ty_auto_list();                    -- üres, de inicializált lista
FOR r IN (SELECT rendszam, napidij FROM auto) LOOP
    v_lista.EXTEND;                           -- hely egy új elemnek
    v_lista(v_lista.COUNT) := ty_auto_type(r.rendszam, r.napidij * 1.27);
END LOOP;
RETURN v_lista;
```

Inicializálás nélkül (`ty_auto_list()`) az EXTEND hibát dob. A BULK COLLECT ezt magától elintézi.

### Lista kiírása PL/SQL-ből

```sql
DECLARE
    v ty_auto_list;
BEGIN
    v := fnc_olcso_autok(15000);
    FOR i IN 1 .. v.COUNT LOOP
        DBMS_OUTPUT.PUT_LINE(v(i).rendszam || ': ' || v(i).napidij);
    END LOOP;
END;
/
```

## 4. A csomag: specifikáció, törzs, publikus és privát elemek

A csomag összetartozó függvények, eljárások, változók és kivételek dobozkája. Két részből áll, és mindkettőt külön kell létrehozni.

- **Specifikáció** (`CREATE PACKAGE`): a kirakat. Csak a fejlécek, pontosvesszővel lezárva. Ami itt szerepel, az **publikus**: kívülről `csomag.elem` formában hívható.
- **Törzs** (`CREATE PACKAGE BODY`): a műhely. Itt van minden elem teljes kódja. Ami csak itt van és a specifikációban nincs, az **privát**: csak a csomagon belül látszik.

```sql
CREATE OR REPLACE PACKAGE pkg_auto IS
    -- publikus konstans, kivétel, változó is lehet itt
    e_nincs_auto EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_nincs_auto, -20001);

    FUNCTION  get_napidij (p_auto_id IN NUMBER) RETURN NUMBER;   -- csak fejléc
    PROCEDURE set_napidij (p_auto_id IN NUMBER, p_dij IN NUMBER);
END pkg_auto;
/

CREATE OR REPLACE PACKAGE BODY pkg_auto IS
    gv_hivasok NUMBER;                       -- privát csomagváltozó

    FUNCTION letezik (p_auto_id IN NUMBER) RETURN BOOLEAN IS   -- privát segédfüggvény
        v_db NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_db FROM auto WHERE id = p_auto_id;
        RETURN v_db > 0;
    END letezik;

    FUNCTION get_napidij (p_auto_id IN NUMBER) RETURN NUMBER IS
        v_dij NUMBER;
    BEGIN
        IF NOT letezik(p_auto_id) THEN
            RAISE_APPLICATION_ERROR(-20001, 'Nincs ilyen autó: ' || p_auto_id);
        END IF;
        SELECT napidij INTO v_dij FROM auto WHERE id = p_auto_id;
        RETURN v_dij;
    END get_napidij;

    PROCEDURE set_napidij (p_auto_id IN NUMBER, p_dij IN NUMBER) IS
    BEGIN
        IF NOT letezik(p_auto_id) THEN
            RAISE_APPLICATION_ERROR(-20001, 'Nincs ilyen autó: ' || p_auto_id);
        END IF;
        UPDATE auto SET napidij = p_dij WHERE id = p_auto_id;
        gv_hivasok := gv_hivasok + 1;
        COMMIT;
    END set_napidij;

BEGIN                                        -- inicializáló blokk (opcionális)
    gv_hivasok := 0;
END pkg_auto;
/
```

### Szabályok, amelyeken a legtöbben elcsúsznak

- A fejlécnek a specifikációban és a törzsben betűre egyeznie kell (név, paraméterek, típusok, módok). Ha nem egyezik, a törzs nem fordul le.
- A törzsben a fejléc után `IS`, a specifikációban pontosvessző jön.
- Egy privát elemet a törzsben a felhasználása előtt kell megírni (fentebb), különben a fordító nem ismeri.
- A specifikációt kell előbb futtatni, utána a törzset. Ha csak a törzsben módosítasz, elég a törzset újrafuttatni.
- A csomagváltozó értéke a munkamenet végéig megmarad hívások között. Az inicializáló blokk munkamenetenként egyszer, az első híváskor fut le.
- Ugyanazzal a névvel több eljárás is lehet eltérő paraméterlistával (túlterhelés).
- A csomagból kivételt is el lehet érni: `WHEN pkg_auto.e_nincs_auto THEN …`.

### Hívás

```sql
BEGIN
    pkg_auto.set_napidij(500, 15000);
    DBMS_OUTPUT.PUT_LINE(pkg_auto.get_napidij(500));
EXCEPTION
    WHEN pkg_auto.e_nincs_auto THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/
SELECT pkg_auto.get_napidij(500) FROM dual;   -- publikus függvény SQL-ből is
-- pkg_auto.letezik(500) kívülről hibát adna: privát és BOOLEAN
```

## 5. Egy függvény öt szinten

A téma minden szinten ugyanaz: egy ügyfél kölcsönzései. Minden szint az előzőhöz ad hozzá egy új elemet; a ZH 8-as feladata nagyjából az 5. szint.

### 1. szint – egy érték visszaadása

*Feladat: add vissza az ügyfél kölcsönzéseinek összegét.*

```sql
CREATE OR REPLACE FUNCTION fnc_ugyfel_koltes (p_ugyfel_id IN NUMBER)
    RETURN NUMBER
IS
    v_ossz NUMBER;
BEGIN
    SELECT NVL(SUM(osszeg), 0) INTO v_ossz
      FROM kolcsonzes
     WHERE ugyfel_id = p_ugyfel_id;
    RETURN v_ossz;
END;
/
SELECT fnc_ugyfel_koltes(1000) FROM dual;   -- 190500
```

Új elem: SELECT INTO, RETURN. A SUM üres halmazra NULL-t ad, ezért kell az NVL.

### 2. szint – létezés-ellenőrzés és kivételkezelés

*Feladat: ha nincs ilyen ügyfél, térjen vissza -1-gyel.*

```sql
CREATE OR REPLACE FUNCTION fnc_ugyfel_koltes (p_ugyfel_id IN NUMBER)
    RETURN NUMBER
IS
    v_nev  ugyfel.nev%TYPE;
    v_ossz NUMBER;
BEGIN
    SELECT nev INTO v_nev FROM ugyfel WHERE id = p_ugyfel_id;  -- nincs sor: NO_DATA_FOUND

    SELECT NVL(SUM(osszeg), 0) INTO v_ossz
      FROM kolcsonzes WHERE ugyfel_id = p_ugyfel_id;
    RETURN v_ossz;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN -1;
END;
/
```

Új elem: a kivételkezelő ág is visszaadhat értéket.

### 3. szint – opcionális paraméter, saját hiba, továbbdobás

*Feladat: legyen egy opcionális „tól” dátum. Nem létező ügyfélnél -20001-es hibát dobjon, minden más hibánál írja ki a paramétereket, és dobja tovább a hibát.*

```sql
CREATE OR REPLACE FUNCTION fnc_ugyfel_koltes (
    p_ugyfel_id IN NUMBER,
    p_tol       IN DATE DEFAULT NULL
) RETURN NUMBER
IS
    v_db   NUMBER;
    v_ossz NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_db FROM ugyfel WHERE id = p_ugyfel_id;
    IF v_db = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Nem létező ügyfél: ' || p_ugyfel_id);
    END IF;

    SELECT NVL(SUM(osszeg), 0) INTO v_ossz
      FROM kolcsonzes
     WHERE ugyfel_id = p_ugyfel_id
       AND (p_tol IS NULL OR kezdet >= p_tol);     -- statikus opcionális szűrés
    RETURN v_ossz;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('fnc_ugyfel_koltes hiba: ' || SQLERRM
            || ' | p_ugyfel_id=' || p_ugyfel_id || ', p_tol=' || p_tol);
        RAISE;
END;
/
SELECT fnc_ugyfel_koltes(1000, DATE '2026-04-01') FROM dual;   -- 132500
```

Új elemek: DEFAULT paraméter, RAISE\_APPLICATION\_ERROR, kiírás + RAISE. A -20001 is a WHEN OTHERS ágba fut, kiíródik, és változatlanul megy tovább.

### 4. szint – lista visszaadása objektumtípusban

*Feladat: add vissza az ügyfél kölcsönzéseit (rendszám, kezdet, összeg) saját típuslistában.*

```sql
CREATE OR REPLACE TYPE ty_ugyfel_kolcs_type AS OBJECT (
    rendszam VARCHAR2(20), kezdet DATE, osszeg NUMBER
);
/
CREATE OR REPLACE TYPE ty_ugyfel_kolcs_list AS TABLE OF ty_ugyfel_kolcs_type;
/
CREATE OR REPLACE FUNCTION fnc_ugyfel_kolcsonzesei (p_ugyfel_id IN NUMBER)
    RETURN ty_ugyfel_kolcs_list
IS
    v_lista ty_ugyfel_kolcs_list;
BEGIN
    SELECT ty_ugyfel_kolcs_type(a.rendszam, k.kezdet, k.osszeg)
      BULK COLLECT INTO v_lista
      FROM kolcsonzes k
      JOIN auto a ON a.id = k.auto_id
     WHERE k.ugyfel_id = p_ugyfel_id
     ORDER BY k.kezdet;
    RETURN v_lista;
END;
/
SELECT * FROM TABLE(fnc_ugyfel_kolcsonzesei(1000));
```

Új elemek: két CREATE TYPE, konstruktor a SELECT-ben, BULK COLLECT, TABLE() hívás.

### 5. szint – dinamikus SQL kötött változókkal (ZH-szint)

*Feladat: ugyanez a lista, de az ügyfél, a minimális összeg és a kezdődátum is opcionális; csak a megadott feltételek kerüljenek az SQL-be, a paraméterek kötött változóként.*

```sql
CREATE OR REPLACE FUNCTION fnc_kolcs_kereso (
    p_ugyfel_id  IN NUMBER,
    p_min_osszeg IN NUMBER,
    p_tol        IN DATE
) RETURN ty_ugyfel_kolcs_list
IS
    v_sql   VARCHAR2(4000);
    v_lista ty_ugyfel_kolcs_list;
BEGIN
    v_sql := 'SELECT ty_ugyfel_kolcs_type(a.rendszam, k.kezdet, k.osszeg) '
          || 'FROM kolcsonzes k JOIN auto a ON a.id = k.auto_id WHERE 1 = 1';

    IF p_ugyfel_id IS NOT NULL THEN
        v_sql := v_sql || ' AND k.ugyfel_id = :ugy';
    ELSE
        v_sql := v_sql || ' AND :ugy IS NULL';     -- helykitöltő: a kötések száma állandó
    END IF;

    IF p_min_osszeg IS NOT NULL THEN
        v_sql := v_sql || ' AND k.osszeg >= :minossz';
    ELSE
        v_sql := v_sql || ' AND :minossz IS NULL';
    END IF;

    IF p_tol IS NOT NULL THEN
        v_sql := v_sql || ' AND k.kezdet >= :tol';
    ELSE
        v_sql := v_sql || ' AND :tol IS NULL';
    END IF;

    v_sql := v_sql || ' ORDER BY k.kezdet';

    EXECUTE IMMEDIATE v_sql BULK COLLECT INTO v_lista
        USING p_ugyfel_id, p_min_osszeg, p_tol;     -- sorrend = a :változók sorrendje
    RETURN v_lista;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('fnc_kolcs_kereso hiba: ' || SQLERRM
            || ' | p_ugyfel_id=' || p_ugyfel_id || ', p_min_osszeg=' || p_min_osszeg
            || ', p_tol=' || p_tol);
        RAISE;
END;
/
SELECT * FROM TABLE(fnc_kolcs_kereso(NULL, 100000, NULL));
```

Új elemek: az SQL szövegként épül, EXECUTE IMMEDIATE … BULK COLLECT … USING. A 3. szint `(p IS NULL OR …)` trükkje statikus SQL-ben jó, de a ZH a dinamikus összeállítást kéri.

### Merre lehet továbblépni?

- Hibanaplózás autonóm eljárással a WHEN OTHERS ágban (zh3).
- Rendezési szempont paraméterből: CASE-szel választott, előre ismert szöveg fűzése, mert az ORDER BY oszlopa nem köthető.
- Eljárás, amely kiírja a sorokat: `OPEN v_cur FOR v_sql USING …`, FETCH ciklus, a kurzort hibánál is lezárod.

## 6. Egy csomag öt szinten

A téma végig ugyanaz: egy autó napi díjának módosítása a pkg\_auto\_dij csomaggal. Az 1. és az 5. szint teljes kód, köztük csak a változó részt látod. A ZH 7-es feladata a 4. és 5. szint között van.

### 1. szint – a legkisebb működő csomag

```sql
CREATE OR REPLACE PACKAGE pkg_auto_dij IS
    PROCEDURE prc_dij_modosit (p_auto_id IN NUMBER, p_uj_dij IN NUMBER);
END pkg_auto_dij;
/
CREATE OR REPLACE PACKAGE BODY pkg_auto_dij IS
    PROCEDURE prc_dij_modosit (p_auto_id IN NUMBER, p_uj_dij IN NUMBER) IS
    BEGIN
        UPDATE auto SET napidij = p_uj_dij WHERE id = p_auto_id;
        COMMIT;
    END prc_dij_modosit;
END pkg_auto_dij;
/
BEGIN pkg_auto_dij.prc_dij_modosit(500, 15000); END;
/
```

### 2. szint – ellenőrzés saját kivétellel

*Új kérés: ha az autó nem létezik, vagy a díj nem pozitív, írjon ki hibaüzenetet, és ne módosítson.*

```sql
    PROCEDURE prc_dij_modosit (p_auto_id IN NUMBER, p_uj_dij IN NUMBER) IS
        e_hiba   EXCEPTION;
        v_uzenet VARCHAR2(200);
        v_db     NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_db FROM auto WHERE id = p_auto_id;
        IF v_db = 0 THEN
            v_uzenet := 'Nem létező autó.';
            RAISE e_hiba;
        END IF;
        IF p_uj_dij IS NULL OR p_uj_dij <= 0 THEN
            v_uzenet := 'A díj nem pozitív.';
            RAISE e_hiba;
        END IF;

        UPDATE auto SET napidij = p_uj_dij WHERE id = p_auto_id;
        COMMIT;
    EXCEPTION
        WHEN e_hiba THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Hiba: ' || v_uzenet);
    END prc_dij_modosit;
```

A minta: üzenet beállítása → RAISE → egyetlen kezelő ág. Így bármennyi ellenőrzést hozzáadhatsz.

### 3. szint – privát segédfüggvény, névkonstans, második publikus elem, OK-napló

*Új kérés: legyen egy get\_dij függvény is; a hibaüzenetben szerepeljen a csomag.eljárás neve és a paraméterek; siker esetén kerüljön 'OK' sor a hivas\_naplo táblába.*

```sql
-- specifikációba: új publikus elem
    FUNCTION get_dij (p_auto_id IN NUMBER) RETURN NUMBER;

-- törzs elejére: privát elemek
    c_nev CONSTANT VARCHAR2(100) := 'pkg_auto_dij.prc_dij_modosit';

    FUNCTION letezik (p_auto_id IN NUMBER) RETURN BOOLEAN IS
        v_db NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_db FROM auto WHERE id = p_auto_id;
        RETURN v_db > 0;
    END letezik;

-- az eljárásban:
        v_param VARCHAR2(200) := 'p_auto_id=' || p_auto_id || ', p_uj_dij=' || p_uj_dij;
        ...
        IF NOT letezik(p_auto_id) THEN ... RAISE e_hiba; END IF;
        ...
        UPDATE auto SET napidij = p_uj_dij WHERE id = p_auto_id;
        INSERT INTO hivas_naplo (eljaras_nev, parameterek, statusz)
        VALUES (c_nev, v_param, 'OK');
        COMMIT;
    EXCEPTION
        WHEN e_hiba THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE(c_nev || ' hiba: ' || v_uzenet || ' | ' || v_param);
```

### 4. szint – zárolás, HIBA-napló, váratlan hibák

*Új kérés: a művelet elején zárold táblaszinten a segédtáblát; a sikertelen hívás is kerüljön a naplóba 'HIBA' státusszal; minden egyéb hibát is írj ki.*

```sql
    BEGIN
        LOCK TABLE kolcsonzes_zar IN EXCLUSIVE MODE;     -- legelső utasítás
        ...
    EXCEPTION
        WHEN e_hiba THEN
            ROLLBACK;                                    -- 1. visszavonás
            DBMS_OUTPUT.PUT_LINE(c_nev || ' hiba: ' || v_uzenet || ' | ' || v_param);
            INSERT INTO hivas_naplo (eljaras_nev, parameterek, statusz)
            VALUES (c_nev, v_param, 'HIBA');             -- 2. naplózás
            COMMIT;                                      -- 3. a naplósor véglegesítése
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE(c_nev || ' váratlan hiba: ' || SQLERRM || ' | ' || v_param);
    END prc_dij_modosit;
```

A sorrend számít: ha a naplósort a ROLLBACK előtt szúrod be, a ROLLBACK azt is törli.

### 5. szint – hibakódok a hívónak, autonóm hibanapló, inicializálás (zh3-szint)

*Új kérés: a hívó kapja meg a saját hibakódot (-20001: nincs autó, -20002: rossz díj), a váratlan hibák -20000-es általános hibaként menjenek tovább; a hibák autonóm hibanaplóba kerüljenek; a maximális díjat egy privát csomagváltozó tárolja, amelyet az inicializáló blokk állít be.*

```sql
CREATE OR REPLACE PACKAGE pkg_auto_dij IS
    e_nincs_auto EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_nincs_auto, -20001);
    e_rossz_dij EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_rossz_dij, -20002);

    FUNCTION  get_dij (p_auto_id IN NUMBER) RETURN NUMBER;
    PROCEDURE prc_dij_modosit (p_auto_id IN NUMBER, p_uj_dij IN NUMBER);
END pkg_auto_dij;
/
CREATE OR REPLACE PACKAGE BODY pkg_auto_dij IS

    c_nev    CONSTANT VARCHAR2(100) := 'pkg_auto_dij.prc_dij_modosit';
    gv_max_dij NUMBER;                                   -- privát csomagváltozó

    PROCEDURE hiba_naploz (p_uzenet VARCHAR2, p_param VARCHAR2, p_hely VARCHAR2) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO hiba_naplo (hibauzenet, ertekek, hely)
        VALUES (p_uzenet, p_param, p_hely);
        COMMIT;
    END hiba_naploz;

    FUNCTION letezik (p_auto_id IN NUMBER) RETURN BOOLEAN IS
        v_db NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_db FROM auto WHERE id = p_auto_id;
        RETURN v_db > 0;
    END letezik;

    FUNCTION get_dij (p_auto_id IN NUMBER) RETURN NUMBER IS
        v_dij NUMBER;
    BEGIN
        SELECT napidij INTO v_dij FROM auto WHERE id = p_auto_id;
        RETURN v_dij;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20001, 'Nem létező autó: ' || p_auto_id);
    END get_dij;

    PROCEDURE prc_dij_modosit (p_auto_id IN NUMBER, p_uj_dij IN NUMBER) IS
        v_param VARCHAR2(200) := 'p_auto_id=' || p_auto_id || ', p_uj_dij=' || p_uj_dij;
        v_hiba  VARCHAR2(4000);
        v_hely  VARCHAR2(4000);
    BEGIN
        LOCK TABLE kolcsonzes_zar IN EXCLUSIVE MODE;

        IF NOT letezik(p_auto_id) THEN
            RAISE_APPLICATION_ERROR(-20001, 'Nem létező autó: ' || p_auto_id);
        END IF;
        IF p_uj_dij IS NULL OR p_uj_dij <= 0 OR p_uj_dij > gv_max_dij THEN
            RAISE_APPLICATION_ERROR(-20002, 'A díj 0 és ' || gv_max_dij || ' közé essen.');
        END IF;

        UPDATE auto SET napidij = p_uj_dij WHERE id = p_auto_id;
        INSERT INTO hivas_naplo (eljaras_nev, parameterek, statusz)
        VALUES (c_nev, v_param, 'OK');
        COMMIT;
    EXCEPTION
        WHEN e_nincs_auto OR e_rossz_dij THEN
            v_hiba := SQLERRM;
            v_hely := c_nev || ' ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE;
            ROLLBACK;
            hiba_naploz(v_hiba, v_param, v_hely);
            RAISE;                                       -- a saját kód megy tovább
        WHEN OTHERS THEN
            v_hiba := SQLERRM;
            v_hely := c_nev || ' ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE;
            ROLLBACK;
            hiba_naploz(v_hiba, v_param, v_hely);
            RAISE_APPLICATION_ERROR(-20000, 'Általános alkalmazáshiba: ' || v_hiba);
    END prc_dij_modosit;

BEGIN
    gv_max_dij := 100000;
END pkg_auto_dij;
/
BEGIN
    pkg_auto_dij.prc_dij_modosit(500, 0);
EXCEPTION
    WHEN pkg_auto_dij.e_rossz_dij THEN
        DBMS_OUTPUT.PUT_LINE('A hívó elkapta: ' || SQLERRM);
END;
/
```

Az 5. szinthez a hiba\_naplo tábla kell (id, naplózás ideje DEFAULT SYSTIMESTAMP, hibaüzenet, értékek, hely), ahogy a gyakorló anyag 7.5-ös feladatában.

## 7. Feladatszöveg → kódelem szótár

A ZH-k ugyanazokat a fordulatokat használják. Olvasás közben mondatonként keresd ki, mit kell írnod.

| Ha ezt olvasod a feladatban | Ezt írd |
| --- | --- |
| „kimenő paramétere van”, „kapjuk vissza az azonosítót” | `p_x OUT típus`; beszúrásnál `RETURNING id INTO p_x` |
| „térjen vissza …-val” | függvény, `RETURN …` |
| „hozz létre egy csomagot (fejléc és törzs)” | `CREATE PACKAGE` + `CREATE PACKAGE BODY` |
| „privát változó”, „csak a csomagon belül” | csak a törzsben deklarálod |
| „az inicializációs blokkban állítsd be” | `BEGIN gv_x := …; END csomag;` a törzs végén |
| „kezeld a nincs adat / túl sok sor kivételeket” | `WHEN NO_DATA_FOUND`, `WHEN TOO_MANY_ROWS` |
| „explicit kurzor” | `CURSOR c IS …` a deklarációban |
| „a kurzor kezelését az Oracle végezze” | `FOR r IN c LOOP … END LOOP;` |
| „implicit kurzorral járd be” | `FOR r IN (SELECT …) LOOP` |
| „asszociatív tömb, szöveges index” | `TABLE OF … INDEX BY VARCHAR2(n)`, bejárás FIRST/NEXT |
| „többágú elágazás, ne IF” | `CASE WHEN … END` |
| „fűzd össze … elválasztóval, név szerint rendezve” | `LISTAGG(nev, ', ') WITHIN GROUP (ORDER BY nev)` vagy ciklus |
| „objektumtípus”, „típuslista” | `CREATE TYPE … AS OBJECT` + `CREATE TYPE … AS TABLE OF` |
| „kétparaméteres konstruktor, a harmadik fixen 0” | `CONSTRUCTOR FUNCTION … RETURN SELF AS RESULT` + `TYPE BODY` |
| „saját típuslistában adja vissza” | `BULK COLLECT INTO`, hívás: `TABLE(fnc(…))` |
| „dinamikus SQL” | az SQL szövegváltozóban, `EXECUTE IMMEDIATE` |
| „paramétereket ne szövegösszefűzéssel” | `:valtozo` + `USING` |
| „csak a megadott (nem null) feltételekre szűrjön” | IF paraméterenként, NULL esetén `AND :x IS NULL` |
| „írasd ki a lekérdezett sorokat” (dinamikusan) | `OPEN v_cur FOR v_sql USING …`, FETCH ciklus |
| „nyitva maradt erőforrások lezárása” | `IF c%ISOPEN THEN CLOSE c; END IF;` a kivételkezelőben |
| „táblaszinten zárold a segédtáblát” | `LOCK TABLE t IN EXCLUSIVE MODE;` az elején |
| „a rekordot más tranzakció ne módosíthassa” | `SELECT … FOR UPDATE;` |
| „hibánál a módosítás ne történjen meg” | `ROLLBACK` a kezelőben |
| „írd ki a hibát, a csomag.eljárás nevét és a paramétereket” | konstans név + paraméterszöveg + `SQLERRM` a PUT\_LINE-ban |
| „dobd tovább a hibát” | `RAISE;` |
| „saját hiba -20xxx kóddal” | `RAISE_APPLICATION_ERROR(-20xxx, '…')` |
| „kivétel külön exception csomagban, névvel” | `e EXCEPTION; PRAGMA EXCEPTION_INIT(e, -20xxx);` a specifikációban |
| „a hívó általános alkalmazáshibát kapjon” | `WHEN OTHERS THEN … RAISE_APPLICATION_ERROR(-20000, '…' \|\| SQLERRM)` |
| „a napló akkor is maradjon meg, ha visszagörgetik” | `PRAGMA AUTONOMOUS_TRANSACTION` + COMMIT a naplózóban |
| „pontos előfordulási hely” | `DBMS_UTILITY.FORMAT_ERROR_BACKTRACE` |
| „beszúrgatás, ha még nem létezik; egyetlen utasítással” | `MERGE INTO … WHEN NOT MATCHED THEN INSERT` |

### Hogyan bontsd szét a feladatot

1. Olvasd végig, és döntsd el: függvény vagy eljárás, csomagban vagy önállóan? Milyen paraméterek vannak, melyik IN és melyik OUT?
2. Írd meg üresen a vázat (fejléc, IS, BEGIN, NULL;, END;), és fordítsd le. Ha lefordul, a szintaxis jó.
3. Mondatonként töltsd fel a törzset a fenti táblázat alapján; minden mondat után fordíts újra.
4. A kivételkezelést a végén írd meg, mert addigra tudod, milyen hibák jöhetnek.
5. Tesztelj: egy sikeres hívás, és minden ellenőrzésre egy hibás.

## 8. Tipikus hibaüzenetek és a javításuk

Ha fordításkor „compiled with errors” üzenetet kapsz, futtasd a `SHOW ERRORS;` parancsot (csomagnál: `SHOW ERRORS PACKAGE BODY pkg_nev;`). A sorszám a CREATE sorától számolódik.

| Üzenet | Mit jelent általában | Javítás |
| --- | --- | --- |
| PLS-00103: Encountered the symbol … | szintaxis: hiányzó `;`, `END IF`, `END LOOP`, `THEN` | nézd meg a jelzett sort és az előtte lévőt |
| PLS-00201: identifier must be declared | elírt név, nem deklarált változó, vagy a privát elem lejjebb van a törzsben | nevek ellenőrzése; segédfüggvény feljebb |
| PLS-00323 / PLS-00305: subprogram declared but not defined / mismatch | a specifikáció és a törzs fejléce eltér | paraméternevek, típusok, IN/OUT egyeztetése |
| PLS-00306: wrong number or types of arguments | rossz számú vagy típusú paraméterrel hívod | hívás és fejléc összevetése |
| PLS-00363: expression cannot be used as an assignment target | IN paramétert próbálsz módosítani, vagy OUT-hoz literált adtál | OUT paraméter, hívásnál változó |
| ORA-01403: no data found | a SELECT INTO nem talált sort | `WHEN NO_DATA_FOUND`, vagy COUNT(\*) |
| ORA-01422: exact fetch returns more than requested | a SELECT INTO több sort talált | szűkebb WHERE, `WHEN TOO_MANY_ROWS`, vagy kurzor |
| ORA-06502: numeric or value error | túl kicsi változó (VARCHAR2(10)-be hosszabb szöveg) vagy szöveg→szám hiba | nagyobb méret, `%TYPE` |
| ORA-06531: reference to uninitialized collection | EXTEND inicializálás nélküli listán | `v := ty_list();` előtte |
| ORA-00932: inconsistent datatypes | BULK COLLECT objektumlistába konstruktor nélkül | `SELECT ty_x(a, b) BULK COLLECT …` |
| ORA-01008: not all variables bound | több `:változó` van az SQL-ben, mint érték a USING-ban | helykitöltős trükk; ismétlődő változót többször add át |
| ORA-01006: bind variable does not exist | több érték a USING-ban, mint `:változó` | USING lista igazítása |
| ORA-00933 / ORA-00907 dinamikus SQL-ben | hiányzó szóköz az összefűzésnél (`…WHERE 1 = 1AND`) | minden fűzendő darab szóközzel kezdődjön; teszthez `PUT_LINE(v_sql)` |
| ORA-14551: cannot perform a DML operation inside a query | SELECT-ből hívott függvény módosít adatot | PL/SQL-ből hívd, vagy a DML autonóm eljárásba kerüljön |
| PLS-00231 / PLS-00382 SQL-ből | privát vagy BOOLEAN-t visszaadó függvényt hívsz SELECT-ben | publikus, SQL-típust visszaadó függvény |
| ORA-06519: active autonomous transaction detected and rolled back | az autonóm eljárásból kimaradt a COMMIT | COMMIT az autonóm blokk végére |
| ORA-04068: existing state of packages has been discarded | a csomagot újrafordítottad, a munkamenet még a régi állapotot tartja | futtasd újra a hívást |
| ORA-02303: cannot drop or replace a type with dependents | már van rá épülő lista vagy függvény | `CREATE OR REPLACE TYPE … FORCE`, vagy előbb a listát dobd el |
| ORA-01031: insufficient privileges | hiányzik pl. CREATE TYPE vagy CREATE PROCEDURE jog | a séma létrehozásakor add meg a jogot |
| ORA-20000 … -20999 | a saját RAISE\_APPLICATION\_ERROR hibád | ez a várt viselkedés; teszteld vele a hibás ágakat |

### Hibakeresési szokások

- Dinamikus SQL-nél a futtatás előtt írd ki: `DBMS_OUTPUT.PUT_LINE(v_sql);`. A kiírt szöveget közvetlenül kipróbálhatod.
- Ha nem látsz kimenetet, hiányzik a `SET SERVEROUTPUT ON;`.
- Újrafuttatható szkripthez mindenhol `CREATE OR REPLACE`, és minden PL/SQL blokk után `/`.
