# Gyakorló feladatsor: csomagok, függvények, eljárások

Dec 14, 2026 · @bence

12 feladat egy új témán (rendezvények és jegyek), négy nehézségi szinten. Minden feladat más technikát gyakoroltat, így a végére a ZH-kban előforduló összes feladattípust és néhány újat is megoldottál. A séma a setup\_rendezveny.sql fájllal áll fel, a megoldások a rendezveny\_megoldasok.sql fájlban vannak.

## A séma és az áttekintés

A RENDEZVENY\_GYAK sémában négy tábla van. A setup\_rendezveny.sql első részét adminként futtasd (séma), a másodikat a séma felhasználójaként (táblák és adatok). A második rész újrafuttatható: visszaállítja az eredeti adatokat. A tesztek várt eredményei erre az állapotra vonatkoznak, ezért minden feladat előtt futtasd újra.

| Tábla | Oszlopok | Megjegyzés |
| --- | --- | --- |
| helyszin | id, nev, varos, kapacitas | 1 Kis Klub (3 hely), 2 Városi Színház (5), 3 Sportcsarnok (10), 4 Szabadtéri Színpad (50) |
| rendezveny | id, cim, helyszin\_id, datum, kategoria, alapar | 10–15; a 11-es (Rock éjszaka) már lezajlott, a 10-es (Jazz est) telt házas, a 15-ösre nincs jegy |
| vendeg | id, nev, email | 100–105; a 105-ösnek (Fekete Márk) nincs jegye |
| jegy | id, rendezveny\_id, vendeg\_id, ar, vasarlas\_ideje | 1000–1012; egy vendég egy rendezvényre csak egy jegyet vehet; az új jegyek azonosítója automatikusan 1013-tól jön |

A dátumokat 2026 decemberi nézőpontból állítottam be: a 11-es rendezvény múltbeli, a többi 2027-es. Ha 2027 februárja után gyakorolsz, néhány teszt eredménye megváltozik.

### A 12 feladat

| # | Szint | Típus | Mit gyakorol először |
| --- | --- | --- | --- |
| F1 | Alap | függvény | szám visszaadása, NULL nem létező adatra |
| F2 | Alap | eljárás | több OUT paraméter, %ROWTYPE rekord |
| F3 | Közepes | 2 függvény | BOOLEAN visszatérés, és miért nem megy SQL-ből |
| F4 | Közepes | eljárás | paraméteres explicit kurzor, formázott kiírás |
| F5 | Közepes | függvény | szöveg összeállítása 0 / 1 / több esetre |
| F6 | Közepes | eljárás | beszúrás, hat ellenőrzés, DEFAULT paraméter, RETURNING INTO |
| F7 | Haladó | csomag | csomagszintű állapot (kosár), túlterhelés, minden-vagy-semmi tranzakció |
| F8 | Haladó | függvény | objektumlista kézi építése ciklusban, számított oszlopok |
| F9 | Haladó | függvény | dinamikus tábla- és oszlopnév biztonságosan |
| F10 | Haladó | függvény | SYS\_REFCURSOR visszaadása, szűrés és rendezés paraméterből |
| F11 | Nehéz | csomag | BULK COLLECT + FORALL tömeges módosítás, gyorsítótár csomagváltozóban |
| F12 | Nehéz | csomag | FOR UPDATE NOWAIT, foglaltsági hiba elkapása, napló, hibakódok |

Minden feladatnál előbb próbáld megoldani a megoldásfájl nélkül; ha elakadsz, a tananyag megfelelő fejezetét nézd meg, és csak utána a megoldást.

## 1. szint – alapok

### F1 – Szabad helyek száma (függvény)

Készíts egy fnc\_szabad\_helyek(p\_rendezveny\_id) függvényt, amely visszaadja, hány jegy kapható még a rendezvényre: a helyszín kapacitása mínusz az eladott jegyek száma.

- Ha a rendezvény nem létezik, NULL-lal térjen vissza (ne dobjon hibát).
- Hívható legyen SELECT-ből is.

Teszt: 10 → 0 · 12 → 2 · 15 → 3 · 99 → NULL. Szorgalmi: egyetlen lekérdezésben listázd ki az összes rendezvény címét a szabad helyek számával, a függvény használatával.

*Tipp: két SELECT INTO kell, vagy egy JOIN-os. Gondold végig, melyik dob NO\_DATA\_FOUND-ot, és melyik nem.*

### F2 – Rendezvény adatlapja (eljárás, több OUT paraméter)

Készíts egy prc\_rendezveny\_adatok(p\_id, p\_cim OUT, p\_helyszin OUT, p\_datum OUT, p\_eladott OUT) eljárást.

- A rendezvény sorát egy `rendezveny%ROWTYPE` típusú rekordváltozóba kérdezd le, és abból töltsd a címet és a dátumot.
- A helyszín nevét és az eladott jegyek számát külön lekérdezéssel kapd meg.
- Ha a rendezvény nem létezik, minden OUT paraméter legyen NULL, és írd ki: 'Nincs ilyen rendezvény: \<id>'.
- Írj egy névtelen blokkot, amely meghívja, és egy sorban kiírja az eredményt `YYYY.MM.DD.` dátumformátummal.

Teszt: 12 → Hamlet | Városi Színház | 2027.03.15. | 3 · 99 → 'Nincs ilyen rendezvény: 99'.

## 2. szint – közepes

### F3 – Van-e jegye? (BOOLEAN függvény és SQL-barát párja)

Készíts egy fnc\_van\_jegye(p\_vendeg\_id, p\_rendezveny\_id) RETURN BOOLEAN függvényt, és egy fnc\_van\_jegye\_szoveg függvényt ugyanezekkel a paraméterekkel, amely 'IGEN' vagy 'NEM' szöveget ad vissza.

- A szöveges változat a BOOLEAN-t hívja, és egy CASE vagy IF alakítja szöveggé; ne írd meg kétszer a lekérdezést.
- Egy névtelen blokkban IF-fel használd a BOOLEAN változatot.
- Egy lekérdezésben listázd az összes vendéget azzal, hogy van-e jegye a 12-es rendezvényre.
- Próbáld ki a BOOLEAN-t is SELECT-ből, és jegyezd fel, milyen hibát kapsz.

Teszt: a 12-es rendezvényre IGEN: Nagy Péter, Szabó Réka, Varga Zsófia; a többieknél NEM.

### F4 – Vendéglista (paraméteres explicit kurzor, formázott kiírás)

Készíts egy prc\_vendeglista(p\_rendezveny\_id) eljárást, amely ilyen formában írja ki egy rendezvény vendégeit:

```
Hamlet – 2027.03.15.
  1. Nagy Péter (7500 Ft)
  2. Szabó Réka (6750 Ft)
  3. Varga Zsófia (7500 Ft)
Összesen: 3 jegy, 21750 Ft
```

- A vendégeket egy paraméteres explicit kurzorral járd be (`CURSOR c_vendegek(p_id NUMBER) IS …`), név szerint rendezve.
- A sorszámot, a darabszámot és az összeget a ciklusban számold, ne külön lekérdezéssel.
- Ha nincs jegy, a fejléc után ez álljon: 'Még nincs eladott jegy.'. Ha a rendezvény nem létezik: 'Nincs ilyen rendezvény: \<id>'.

Teszt: 12 → a fenti kimenet · 15 → 'Akusztik délután – 2027.06.12.' és 'Még nincs eladott jegy.' · 99 → 'Nincs ilyen rendezvény: 99'.

### F5 – Helyszín programja (szöveg összeállítása 0 / 1 / több esetre)

Készíts egy fnc\_helyszin\_program(p\_helyszin\_id) RETURN VARCHAR2 függvényt, amely a helyszín közelgő (ma vagy később tartott) rendezvényeit foglalja össze egy mondatban.

- 0 rendezvény → 'Nincs közelgő program'.
- Pontosan 1 → 'Egy program: \<cím> (\<YYYY.MM.DD.>)'.
- Több → '\<darab> program: \<cím1>, \<cím2>, …' dátum szerinti sorrendben.
- Először számold meg a rendezvényeket, és a három esetet CASE-szel válaszd szét. A 3. esetben LISTAGG-gel fűzz.

Teszt: 1 → '2 program: Jazz est, Akusztik délután' · 2 → '2 program: Hamlet, Vígjáték est' · 3 → 'Egy program: Kosárlabda döntő (2027.05.30.)' · 4 → 'Nincs közelgő program'.

### F6 – Jegyvásárlás (beszúrás, hat ellenőrzés, hibakódok)

Készíts egy prc\_jegy\_vasarlas(p\_rendezveny\_id, p\_vendeg\_id, p\_kedvezmeny DEFAULT 0, p\_jegy\_id OUT) eljárást. A p\_kedvezmeny százalékban értendő; a jegy ára az alapár ennyivel csökkentett, egészre kerekített értéke.

Az ellenőrzések ebben a sorrendben, mindegyik `RAISE_APPLICATION_ERROR`-ral:

1. a rendezvény létezik (-20001),
2. a vendég létezik (-20002),
3. a rendezvény még nem zajlott le (-20003),
4. van szabad hely – használd az F1 függvényt (-20004),
5. a vendégnek még nincs jegye erre a rendezvényre (-20005),
6. a kedvezmény 0 és 50 között van (-20006).

Siker esetén szúrd be a jegyet a mai dátummal, a `RETURNING id INTO` adja vissza az azonosítót, és COMMIT. Hiba esetén ROLLBACK, és a hiba menjen tovább a hívónak.

Teszt (külön blokkokban): (99, 100) → -20001 · (12, 999) → -20002 · (11, 105) → -20003 · (10, 105) → -20004 · (12, 101) → -20005 · (13, 105, 60) → -20006 · (13, 105, 20) → OK, jegy 1013, ár 4000. Figyelem: ha a kedvezményt kihagyod, az OUT paramétert név szerint kell átadni: prc\_jegy\_vasarlas(13, 105, p\_jegy\_id => v\_id).

## 3. szint – haladó

### F7 – Kosár csomag (csomagszintű állapot, túlterhelés, minden-vagy-semmi)

Készíts egy pkg\_kosar csomagot, amely egy munkameneten belüli bevásárlókosarat kezel. A kosarat egy privát, csomagszintű asszociatív tömb tárolja: az index a rendezvény azonosítója, az érték az alapár. A tömb a hívások között is megmarad.

Publikus elemek:

- **hozzaad(p\_rendezveny\_id NUMBER)** és **hozzaad(p\_cim VARCHAR2)** – ugyanaz a név kétféle paraméterrel. A címes változat kikeresi az azonosítót, és a számos változatot hívja. Nem kerül be, és üzenetet ír ki: nem létező rendezvény, lezajlott rendezvény, már a kosárban lévő tétel.
- **torol(p\_rendezveny\_id)**, **urit**, **osszeg RETURN NUMBER**, **kiir** (soronként cím és ár, a végén összeg).
- **veglegesit(p\_vendeg\_id)** – a kosár minden tételére jegyet szúr be a vendégnek. Minden-vagy-semmi: ha bármelyik tétel nem vásárolható meg (nincs hely, vagy már van jegye), egyik jegy se maradjon meg, írd ki az okát, és a kosár maradjon változatlan. Siker esetén egyetlen COMMIT, a kosár kiürül, és kiírod, hány jegy készült.

A ritka indexű tömböt FIRST/NEXT-tel kell bejárni, nem 1..COUNT ciklussal.

Teszt egy munkamenetben, sorban: urit → hozzaad(13) → hozzaad('Akusztik délután') → hozzaad(13) (már benne) → hozzaad(11) (lezajlott) → hozzaad('Nincs ilyen') → osszeg = 9500 → veglegesit(104) → 2 jegy, a kosár üres. Utána: hozzaad(12) → hozzaad(14) → veglegesit(100) → hiba (a 14-esre már van jegye). A 12-esre készült jegy is visszavonódik, a 100-as vendégnek továbbra is 3 jegye van, és a kosárban 2 tétel maradt.

### F8 – Kihasználtsági jelentés (objektumlista kézi építése)

Hozz létre egy ty\_kihasznaltsag\_type típust (cim, kapacitas, eladott, szazalek, allapot) és hozzá egy ty\_kihasznaltsag\_list listát. A fnc\_kihasznaltsag függvény paraméter nélkül, dátum szerint rendezve adja vissza az összes rendezvényt.

- Most ne BULK COLLECT-tel töltsd a listát: egy kurzoros ciklusban számold ki soronként a százalékot (egy tizedesre kerekítve) és az állapotot, majd EXTEND-del add hozzá az elemet.
- Állapot PL/SQL CASE-szel: múltbeli rendezvény → 'Lezajlott'; 100% → 'Telt ház'; legalább 60% → 'Jól fogy'; 0%-nál több → 'Lassan fogy'; 0% → 'Nincs eladás'.

Teszt: `SELECT * FROM TABLE(fnc_kihasznaltsag)` → Rock éjszaka 3/2/66,7 Lezajlott · Jazz est 3/3/100 Telt ház · Hamlet 5/3/60 Jól fogy · Vígjáték est 5/1/20 Lassan fogy · Kosárlabda döntő 10/4/40 Lassan fogy · Akusztik délután 3/0/0 Nincs eladás.

### F9 – Sorszámláló bármely táblára (dinamikus azonosítók biztonságosan)

Készíts egy fnc\_sorok\_szama(p\_tabla, p\_oszlop DEFAULT NULL, p\_ertek DEFAULT NULL) RETURN NUMBER függvényt, amely megszámolja egy tetszőleges tábla sorait; ha oszlop és érték is meg van adva, csak azokat, ahol az oszlop = érték.

- Tábla- és oszlopnév nem lehet kötött változó, ezért be kell fűzni. Előtte ellenőrizd a USER\_TABLES, illetve a USER\_TAB\_COLUMNS nézetben, hogy létezik-e (kis- és nagybetűtől függetlenül). Ha nem: -20010 (tábla), illetve -20011 (oszlop).
- A befoglaláshoz használd a `DBMS_ASSERT.ENQUOTE_NAME` függvényt.
- Az érték viszont mindig kötött változó legyen.

Teszt: ('jegy') → 13 · ('JEGY', 'rendezveny\_id', '14') → 4 · ('nemletezo') → -20010 · ('jegy', 'rossz\_oszlop', '1') → -20011 · ('jegy; DROP TABLE jegy') → -20010, a tábla megmarad.

### F10 – Rendezvénykereső kurzorral (SYS\_REFCURSOR visszaadása)

Készíts egy fnc\_rendezveny\_kereso(p\_kategoria, p\_varos, p\_max\_ar, p\_rendezes) RETURN SYS\_REFCURSOR függvényt. A kurzor oszlopai: cím, helyszín neve, város, dátum, alapár.

- Az első három paraméter opcionális szűrő, dinamikus SQL-lel és kötött változókkal. A kategóriát és a várost kis- és nagybetűtől függetlenül hasonlítsd.
- p\_rendezes: 'DATUM', 'AR' vagy 'CIM'; NULL esetén dátum. Más értékre -20020.
- A függvény nyitott kurzort ad vissza; a bezárás a hívó dolga. Írj egy hívó blokkot, amely FETCH-csel kiírja a sorokat, és lezárja a kurzort.

Teszt: ('koncert', NULL, NULL, 'AR') → Akusztik délután 4500, Jazz est 6000, Rock éjszaka 8000 · (NULL, 'Szeged', 6000, NULL) → Vígjáték est · (NULL, NULL, NULL, 'ROSSZ') → -20020.

## 4. szint – nehéz

### F11 – Árazás csomag (tömeges módosítás FORALL-lal, gyorsítótár)

Készíts egy pkg\_arazas csomagot három publikus elemmel.

- **prc\_aremeles(p\_kategoria, p\_szazalek)**: a megadott kategóriájú, még nem lezajlott rendezvények alapárát emeli (vagy csökkenti) a százalékkal, egészre kerekítve.
  - A százalék -50 és 100 közé essen, különben -20030.
  - Az érintett rendezvények azonosítóját, címét és régi árát egyetlen BULK COLLECT-tel gyűjtsd három gyűjteménybe. A módosítást egyetlen FORALL utasítás végezze, ne ciklusbeli UPDATE.
  - Írd ki az érintett sorok számát (SQL%ROWCOUNT), és soronként: cím, régi ár → új ár. Ha nincs érintett rendezvény: 'Nincs érintett rendezvény'.
- **get\_ar(p\_rendezveny\_id, p\_vendeg\_id) RETURN NUMBER**: a vendégnek szóló ár. Törzsvendég (összesen legalább 3 jegye van) 10% kedvezményt kap, egészre kerekítve. Nem létező rendezvénynél -20031.
  - A vendégek jegyszámát egy privát, csomagszintű asszociatív tömb tárolja (gyorsítótár). Ha a vendég már benne van, ne kérdezd le újra. Kiírással jelezd: 'cache: lekérdezés' vagy 'cache: találat'.
- **cache\_urites**: kiüríti a gyorsítótárat.

Teszt: get\_ar(12, 100) → 6750 (lekérdezés) · újra get\_ar(12, 100) → 6750 (találat) · get\_ar(12, 105) → 7500 · prc\_aremeles('szinhaz', 10) → 2 sor: Hamlet 7500 → 8250, Vígjáték est 5000 → 5500 · get\_ar(12, 100) → 7425 · prc\_aremeles('KONCERT', 200) → -20030 · prc\_aremeles('OPERA', 10) → 'Nincs érintett rendezvény' · get\_ar(99, 100) → -20031.

Gondolkodós kérdés: ha a 105-ös vendég most vesz három jegyet, a get\_ar miért adja neki továbbra is a teljes árat? Mire való a cache\_urites?

### F12 – Jegyátadás (NOWAIT zárolás, foglaltság kezelése, naplók, hibakódok)

Készíts egy jegy\_atadas\_naplo táblát (azonosító, jegy, régi vendég, új vendég, átadás ideje alapértelmezetten most) és egy hiba\_naplo táblát (azonosító, időpont, hely, üzenet, paraméterek). Ezután készíts egy pkg\_jegy\_szerviz csomagot, benne a prc\_jegy\_atadas(p\_jegy\_id, p\_uj\_vendeg\_id) eljárással, amely egy jegyet átad egy másik vendégnek.

- A csomag specifikációjában legyenek nevesített kivételek: nem létező jegy (-20040), nem létező vendég (-20041), lezajlott rendezvény (-20042), a jegyet épp más módosítja (-20043), az új vendégnek már van jegye erre a rendezvényre (-20044).
- A jegy sorát `FOR UPDATE NOWAIT`-tel zárold. Ha más munkamenet tartja zárolva, az Oracle ORA-00054-et dob. Ezt egy `PRAGMA EXCEPTION_INIT(…, -54)` kivétellel kapd el, és fordítsd -20043-ra.
- Siker: a jegy vendégének átírása, egy sor a jegy\_atadas\_naplo táblába, COMMIT.
- A saját hibáknál ROLLBACK, naplózás a hiba\_naplo táblába autonóm tranzakcióban (hely + pontos sor), majd a hiba menjen tovább. Minden más hibánál ugyanígy naplózz, de a hívó -20000-es általános hibát kapjon.

Teszt: (9999, 100) → -20040 · (1005, 999) → -20041 · (1003, 105) → -20042 · (1005, 104) → -20044 · (1005, 101) → -20044 (önmagának) · (1005, 105) → OK, a jegy 105-é, és van naplósor. Zárolási teszt két munkamenetben: az elsőben `SELECT * FROM jegy WHERE id = 1006 FOR UPDATE;` (COMMIT nélkül), a másodikban (1006, 105) → azonnal -20043, nem várakozik.

Gondolkodós kérdés: miért kell a zárolás az ellenőrzések elé? Mi történhetne, ha a jegyet csak az ellenőrzések után zárolnád?
