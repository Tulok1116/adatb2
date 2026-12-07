create table OLCSO_SZERVIZ as select * from szerviz where 1=0;
create table DRAGA_SZERVIZ as select * from szerviz where 1=0;

insert all 
 when koltseg >= 50000 then
   into DRAGA_SZERVIZ (id, jarmu_id, leiras, koltseg, datum, last_modified, created)
   values (id, jarmu_id, leiras, koltseg, datum, last_modified, created)
 else 
   into OLCSO_SZERVIZ (id, jarmu_id, leiras, koltseg, datum, last_modified, created)
   values (id, jarmu_id, leiras, koltseg, datum, last_modified, created)
select id, jarmu_id, leiras, koltseg, datum, last_modified, created
from szerviz sz;
