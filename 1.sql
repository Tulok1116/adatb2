SET SERVEROUTPUT ON;

declare
 v_a number := 7;
 v_b number := 3;
begin
  dbms_output.put_line('Összeg: ' || (v_a + v_b));
  dbsm_output.put_line('Szorzat: ' || (v_a * v_b));
  dbsm_output.put_line('A nagyobb: ' || greatest(v_a, v_b));
end;
/

declare
 v_nev vendeg.nev%type;
 v_email vendeg.email%type;
 v_jegyekszama number;
begin
  select nev, email, (select count(*) from jegy where vendeg_id = 101) as jegyekszama
  into v_nev, v_email, v_jegyekszama
  from vendeg
  where id = 101;
  
  dbms_output.put_line(v_nev || ' (' || v_email || ') - ' || v_jegyekszama || ' jegy');
end;
/

DECLARE
    v_db      NUMBER := 0;
    v_szoveg  VARCHAR2(20);
BEGIN
    FOR r IN (SELECT cim, alapar FROM rendezveny ORDER BY datum) LOOP
        IF r.alapar >= 7000 THEN
            v_szoveg := 'drága';
            v_db := v_db + 1;
        ELSIF r.alapar >= 5000 THEN
            v_szoveg := 'közepes';
        ELSE
            v_szoveg := 'olcsó';
        END IF;
        DBMS_OUTPUT.PUT_LINE(r.cim || ' - ' || r.alapar || ' Ft - ' || v_szoveg);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Drága rendezvények: ' || v_db);
END;
/

create or replace procedure prc_arkategoriak
is 
   v_db      NUMBER := 0;
   v_szoveg  VARCHAR2(20);
begin
  FOR r IN (SELECT cim, alapar FROM rendezveny ORDER BY datum) LOOP
        IF r.alapar >= 7000 THEN
            v_szoveg := 'drága';
            v_db := v_db + 1;
        ELSIF r.alapar >= 5000 THEN
            v_szoveg := 'közepes';
        ELSE
            v_szoveg := 'olcsó';
        END IF;
        DBMS_OUTPUT.PUT_LINE(r.cim || ' - ' || r.alapar || ' Ft - ' || v_szoveg);
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Drága rendezvények: ' || v_db);
end;
/

create or replace procedure prc_arkategoriak (
 p_kategoria in varchar2,
 p_dragak out number
) is 
   v_db      NUMBER := 0;
   v_szoveg  VARCHAR2(20);
begin
  FOR r IN (SELECT cim, alapar FROM rendezveny where kategoria = p_kategoria ORDER BY datum) LOOP
        IF r.alapar >= 7000 THEN
            v_szoveg := 'drága';
            v_db := v_db + 1;
        ELSIF r.alapar >= 5000 THEN
            v_szoveg := 'közepes';
        ELSE
            v_szoveg := 'olcsó';
        END IF;
        DBMS_OUTPUT.PUT_LINE(r.cim || ' - ' || r.alapar || ' Ft - ' || v_szoveg);
    END LOOP;
    p_dragak := v_db;
end;
/

declare
 v_dragak number;
begin
  prc_arkategoriak('KONCERT', v_dragak);
  DBMS_OUTPUT.PUT_LINE('Drága rendezvények: ' || v_dragak);
end;
/

create or replace function fnc_arkategoria(p_ar number)
 return varchar2
is 
 v_szoveg varchar2(20);
begin 
  IF p.ar >= 7000 THEN
      v_szoveg := 'drága';
  ELSIF p.ar >= 5000 THEN
      v_szoveg := 'közepes';
  ELSE
      v_szoveg := 'olcsó';
  END IF;
  return v_szoveg;
end;
/

create or replace procedure prc_arkategoriak (
 p_kategoria in varchar2,
 p_dragak out number
) is 
   v_db      NUMBER := 0;
   v_szoveg  VARCHAR2(20);
begin
  FOR r IN (SELECT cim, alapar FROM rendezveny where kategoria = p_kategoria ORDER BY datum) LOOP
        v_szoveg := fnc_arkategoria(r.alapar);
        IF v_szoveg = 'drága' THEN v_db := v_db + 1;  
        END IF;
        DBMS_OUTPUT.PUT_LINE(r.cim || ' - ' || r.alapar || ' Ft - ' || v_szoveg);
    END LOOP;
    p_dragak := v_db;
end;
/

CREATE OR REPLACE PROCEDURE prc_ar_modosit (
    p_id    IN NUMBER,
    p_uj_ar IN NUMBER
) IS
BEGIN
    -- 1) ellenõrzés a módosítás elõtt
    IF p_uj_ar IS NULL OR p_uj_ar <= 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Az árnak pozitívnak kell lennie.');
    END IF;

    -- 2) módosítás
    UPDATE rendezveny SET alapar = p_uj_ar WHERE id = p_id;

    -- 3) azonnal utána: talált-e sort?
    IF SQL%ROWCOUNT = 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Nincs ilyen rendezvény: ' || p_id);
    END IF;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Az ár módosítva: ' || p_id || ' -> ' || p_uj_ar);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
/

EXEC prc_ar_modosit(12, 8000);   -- Az ár módosítva: 12 -> 8000
EXEC prc_ar_modosit(12, -5);     -- ORA-20001
EXEC prc_ar_modosit(99, 8000);   -- ORA-20002

declare
 v_sikeres number := 0;
 v_sikertelen number := 0;
begin
  begin
    prc_ar_modosit(12, 8000);
    v_sikeres := v_sikeres + 1;
  exception
    when others then
      dbms_output.put_line('sikertelen: ' || sqlerrm);
      v_sikertelen := v_sikertelen + 1;
  end;
  /
  begin
    prc_ar_modosit(12, -5);
    v_sikeres := v_sikeres + 1;
  exception
    when others then
      dbms_output.put_line('sikertelen: ' || sqlerrm);
      v_sikertelen := v_sikertelen + 1;
  end;
  /
  begin
    prc_ar_modosit(99, 8000);
    v_sikeres := v_sikeres + 1;
  exception
    when others then
      dbms_output.put_line('sikertelen: ' || sqlerrm);
      v_sikertelen := v_sikertelen + 1;
  end;
  /
  dbms_output.put_line('Sikeres: ' || v_sikeres || ', sikertelen: ' || v_sikertelen);
end;
/

create or replace package pkg_rendezveny is
 function fnc_arkategoria(p_ar number) return varchar2;
 procedure prc_ar_modosit (p_id    IN NUMBER, p_uj_ar IN NUMBER);
end pkg_rendezveny;
/

create or replace package body pkg_rendezveny is

 function fnc_arkategoria(p_ar number)
  return varchar2
 is 
  v_szoveg varchar2(20);
 begin 
   IF p_ar >= 7000 THEN
       v_szoveg := 'drága';
   ELSIF p_ar >= 5000 THEN
       v_szoveg := 'közepes';
   ELSE
       v_szoveg := 'olcsó';
   END IF;
   return v_szoveg;
 end fnc_arkategoria;

 PROCEDURE prc_ar_modosit (
     p_id    IN NUMBER,
     p_uj_ar IN NUMBER
 ) IS
 BEGIN
    
     IF p_uj_ar IS NULL OR p_uj_ar <= 0 THEN
         RAISE_APPLICATION_ERROR(-20001, 'Az árnak pozitívnak kell lennie.');
     END IF;

     UPDATE rendezveny SET alapar = p_uj_ar WHERE id = p_id;

     IF SQL%ROWCOUNT = 0 THEN
         RAISE_APPLICATION_ERROR(-20002, 'Nincs ilyen rendezvény: ' || p_id);
     END IF;

     COMMIT;
     DBMS_OUTPUT.PUT_LINE('Az ár módosítva: ' || p_id || ' -> ' || p_uj_ar);
 EXCEPTION
     WHEN OTHERS THEN
         ROLLBACK;
         RAISE;
 END prc_ar_modosit;

end pkg_rendezveny;
/

SELECT cim, pkg_rendezveny.fnc_arkategoria(alapar) FROM rendezveny;

EXEC pkg_rendezveny.prc_ar_modosit(13, 5500);
