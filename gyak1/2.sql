insert all
 into szoba (szobaszam, kategoria, napi_ar)
 values ('101', 'STB', 30000)
 into szoba (szobaszam, kategoria, napi_ar)
 values ('102', 'STP', 5000)
 into szoba (szobaszam, kategoria, napi_ar)
 values ('103', 'FTB', 20000)
 into szoba (szobaszam, kategoria, napi_ar)
 values ('104', 'HTB', 10000)
select * from dual;

insert all
 into foglalas (szoba_id, vendeg_nev, mettol, meddig)
 values (108, 'Sándor Peti', trunc(sysdate), trunc(sysdate) + 3)
 into foglalas (szoba_id, vendeg_nev, mettol, meddig, statusz)
 values (109, 'Kovács Béla', TRUNC(SYSDATE) - 10, TRUNC(SYSDATE) - 7, 'LEZART')
 into foglalas (szoba_id, vendeg_nev, mettol, meddig)
 values (110, 'Sándor Beti', trunc(sysdate) + 4, trunc(sysdate) + 5)
 into foglalas (szoba_id, vendeg_nev, mettol, meddig)
 values (111, 'Sándor Leti', ADD_MONTHS(TRUNC(SYSDATE), 1), ADD_MONTHS(TRUNC(SYSDATE), 1) + 4)
select * from dual;


