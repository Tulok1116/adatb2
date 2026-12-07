create or replace package PKG_HOTEL_KEZELO as
 e_ervenytelen_ar exception;
 pragma EXCEPTION_INIT(e_ervenytelen_ar, -20201);
 
 e_szoba_nem_talalhato exception;
 pragma exception_init(e_szoba_nem_talalhato, -20202);
 
 procedure ar_modositas(
   p_szoba_id in szoba.id%type,
   p_uj_ar in szoba.napi_ar%type
 );
 
 procedure keres_szabad_szobak(
   p_kategoria in szoba.kategoria%type,
   p_max_ar in szoba.napi_ar%type
 );
end PKG_HOTEL_KEZELO;
/

create or replace package body PKG_HOTEL_KEZELO as
 gv_min_ar szoba.napi_ar%type;
 
 procedure ar_modositas(
   p_szoba_id in szoba.id%type,
   p_uj_ar in szoba.napi_ar%type
 ) is v_id szoba.id%type;
 begin
   if p_uj_ar < gv_min_ar then
     raise e_ervenytelen_ar;
   end if;
   
   select id
   into v_id
   from szoba
   where id = p_szoba_id
   for update;
   
   update szoba
   set napi_ar = p_uj_ar
   where id = p_szoba_id;

 exception
  when no_data_found then
    DBMS_OUTPUT.put_line('Hiba: A megadott szoba nem létezik! (ID: ' || p_szoba_id || ', Kivant uj ar: ' || p_uj_ar || ')');
    raise e_szoba_nem_talalhato;
  end ar_modositas;
  
  procedure keres_szabad_szobak(
    p_kategoria in szoba.kategoria%type,
    p_max_ar in szoba.napi_ar%type
  ) is
      v_cur sys_refcursor;
      v_sql varchar2(500);
      v_szobaszam szoba.szobaszam%type;
      v_napi_ar szoba.napi_ar%type;
  begin
    v_sql := 'select szobaszam, napi_ar from szoba where kategoria = :kat and napi_ar <= :max_ar';
    
    open v_cur for v_sql using p_kategoria, p_max_ar;
    
    loop
      fetch v_cur into v_szobaszam, v_napi_ar;
      exit when v_cur%notfound;
      
      DBMS_OUTPUT.PUT_LINE('Szobaszam: ' || v_szobaszam || ' | Napi ar: ' || v_napi_ar || ' Ft');
    end loop;
    
    close v_cur;
 
 exception
   when others then
     if v_cur%ISOPEN then
       close v_cur;
     end if;
     dbms_output.put_line('Váratlan hiba a keresés során: ' || SQLERRM);
     raise;
 end keres_szabad_szobak;

begin
  gv_min_ar := 10000;
end PKG_HOTEL_KEZELO;
/
