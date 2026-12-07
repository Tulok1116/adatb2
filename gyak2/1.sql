create table jarmu (
 id number primary key,
 rendszam varchar2(10) not null,
 tipus varchar2(50) not null,
 futott_km number not null,
 allapot varchar2(20),
 last_modified date default sysdate not null,
 created date default sysdate not null
)tablespace users;

alter table jarmu add constraint uq_rendszam unique (rendszam);
alter table jarmu add constraint ch_f_km check (futott_km >= 0);

create sequence seq_jarmu_id
 start with 200
 increment by 1
 nocache;
 
create or replace trigger trg_jarmu_id
 before insert on jarmu
 for each row
   begin
     if :New.id is null then
       :New.id := seq_jarmu_id.NEXTVAL;
     end if;
   end;
/

create table szerviz (
 id number primary key,
 jarmu_id number not null,
 leiras varchar2(200) not null,
 koltseg number(10, 2) not null,
 datum date not null,
 last_modified date default sysdate not null,
 created date default sysdate not null
) tablespace users;

alter table szerviz add constraint ck_koltseg check (koltseg > 0);
alter table szerviz add constraint fk_jarmu_id foreign key (jarmu_id) references jarmu(id);

create sequence seq_szerviz_id
 start with 1000
 increment by 1
 nocache;
 
create or replace trigger trg_szerviz_id
before insert on szerviz
for each row
  begin
    if :NEW.id is null then
      :NEW.id := seq_szerviz_id.NEXTVAL;
    end if;
  end;
/
