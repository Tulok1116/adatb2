create table szoba_archiv as select * from szoba where 1=0;

merge into szoba_archiv a
using (
 select *
 from szoba
 where napi_ar >= 30000
) b
on (a.id = b.id)
when matched then 
  update set
   a.napi_ar =b.napi_ar,
   a.last_modified = sysdate
when not matched then
  insert (id, szobaszam, kategoria, napi_ar, last_modified, created)
  values (b.id, b.szobaszam, b.kategoria, b.napi_ar, b.last_modified, b.created);
