create view V_SZOBA_STATISZTIKA as
select sz.kategoria, count(f.id) as foglalasok_szama, listagg(f.vendeg_nev, '; ') within group (order by f.vendeg_nev asc) as vendegek
from szoba sz
 join foglalas f
  on sz.id = f.szoba_id
group by sz.kategoria
having count(f.id) >= 1;
