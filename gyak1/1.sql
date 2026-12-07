create table szoba (
 id number primary key,
 szobaszam varchar2(10) not null,
 kategoria varchar2(3) not null,
 napi_ar number(8, 2) not null,
 last_modified date default sysdate not null,
 created date default sysdate not null
) tablespace users;

alter table szoba add constraint uq_szob_szam unique (szobaszam);
alter table szoba add constraint ck_kateg check (length(kategoria) = 3);
alter table szoba add constraint ck_ar check (napi_ar > 0);

create sequence seq_szoba_id
 start with 100
 increment by 1
 nocache;

create or replace trigger trg_szoba_id
before insert on szoba
for each row
begin
  if :New.id is null then
      :NEW.id := seq_szoba_id.NEXTVAL;
  end if;
end;
/

create table foglalas (
 id number primary key,
 szoba_id number not null,
 vendeg_nev varchar2(100) not null,
 mettol date not null,
 meddig date not null,
 statusz varchar2(20) default 'AKTIV',
 last_modified date default sysdate not null,
 created date default sysdate not null
) tablespace users;

alter table foglalas add constraint nev_ch check (length(vendeg_nev) >= 6);
alter table foglalas add constraint date_ch check (meddig > mettol);
alter table foglalas add constraint fk_szoba_id foreign key (szoba_id) references szoba(id);

create sequence seq_fog_id
 start with 5000
 increment by 1
 nocache;

create or replace trigger trg_fog_id
before insert on foglalas
for each row
begin
  if :New.id is null then
      :NEW.id := seq_fog_id.NEXTVAL;
  end if;
end;
/

