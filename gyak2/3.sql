update szerviz sz
set sz.koltseg = sz.koltseg * 1.15
where sz.datum >= trunc(sysdate) - 30 AND sz.datum <= SYSDATE
 and sz.jarmu_id in (
  select j.id
  from jarmu j
  where j.allapot = 'SZERVIZBEN'
 );
