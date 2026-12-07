create or replace type TY_VENDEG_FOGLALAS_OBJ as object
(
 szobaszam varchar2,
 mettol date,
 fizetendo_osszeg number,
 constructor function TY_VENDEG_FOGLALAS_OBJ(p_szobaszam varchar2, p_mettol date) return self as result
);
/

create or replace type body TY_VENDEG_FOGLALAS_OBJ as
 constructor function TY_VENDEG_FOGLALAS_OBJ(p_szobaszam varchar2, p_mettol date) return self as result is
 begin
   self.szobaszam := p_szobaszam;
   self.mettol := p_mettol;
   SELF.fizetendo_osszeg := 0;
   return;
 end;
end;
/

create or replace type TY_VENDEG_FOGLALAS_LIST as table of TY_VENDEG_FOGLALAS_OBJ;

create or replace function get_vendeg_foglalasok(p_vendeg_nev foglalas.vendeg_nev%TYPE
) return TY_VENDEG_FOGLALAS_LIST is 
    v_lista TY_VENDEG_FOGLALAS_LIST := TY_VENDEG_FOGLALAS_LIST();
begin
 select TY_VENDEG_FOGLALAS_OBJ(sz.szobaszam, f.mettol, f.fizetendo_osszeg)
 bulk collect into v_lista
 from szoba sz
  join foglalas f
   on sz.id = f.szoba_id
 where f.vendeg_nev = p_vendeg_nev;
 
 if v_lista.count = 0 then
   v_lista.extend;
   v_lista(1) := TY_VENDEG_FOGLALAS_OBJ('nincs', trunc(sysdate));
 end if;
 
 return v_lista;
end get_vendeg_foglalasok;
/



