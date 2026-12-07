select sz.id, sz.szobaszam, sz.kategoria, sz.napi_ar,
 round(AVG(sz.napi_ar) over (partition by sz.kategoria), 2) as kategoria_atlag_ar,
 rank() over (partition by sz.kategoria order by sz.napi_ar desc) as ar_rangsor,
 (select count(*) from foglalas f where f.szoba_id = sz.id) as foglalasok_szama
from szoba sz
order by sz.kategoria, ar_rangsor;
