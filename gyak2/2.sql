insert all
 into jarmu (rendszam, tipus, futott_km, allapot)
 values ('RED-123', 'karkas', 1000, 'UZEMKEPES')
 into jarmu (rendszam, tipus, futott_km, allapot)
 values ('RED-124', 'karkas', 1000, 'UZEMKEPES')
 into jarmu (rendszam, tipus, futott_km, allapot)
 values ('RED-125', 'karkas', 1000, 'SELEJT')
 into jarmu (rendszam, tipus, futott_km, allapot)
 values ('RED-126', 'karkas', 1000, 'SZERVIZBEN')
select * from dual;

insert all
 into szerviz (jarmu_id, leiras, koltseg, datum)
 values (201, 'amnsavasksda askfa', 1000, trunc(sysdate))
 into szerviz (jarmu_id, leiras, koltseg, datum)
 values (201, 'amnsavasksda askfa', 1000, trunc(sysdate))
 into szerviz (jarmu_id, leiras, koltseg, datum)
 values (202, 'amnsavasksda askfa', 100000, trunc(sysdate) - 6)
 into szerviz (jarmu_id, leiras, koltseg, datum)
 values (203, 'amnsavasksda askfa', 1000, trunc(sysdate))
select * from dual;
