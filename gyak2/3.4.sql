select j.rendszam, j.tipus, 
       count(sz.id) as szervizek_szama,
       nvl(sum(sz.koltseg), 0) as osszesitett_koltseg,
       case
         when j.futott_km > 150000 and count(sz.id) >= 2 then 'SZUKSEGES'
         else 'RENDBEN'
       end as BONUSZ_ELLENORZES
from jarmu j
left join szerviz sz
 on j.id = sz.jarmu_id
group by j.id, j.rendszam, j.tipus, j.futott_km
order by j.rendszam;
