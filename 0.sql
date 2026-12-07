declare
  cursor cur is
    select 'alter system kill session ''' || sid || ',' || serial# || '''' as command
      from v$session
     where username = 'hotel_sys';
begin
  for c in cur loop
    EXECUTE IMMEDIATE c.command;
  end loop;
end;
/

DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM dba_users t WHERE t.username='hotel_sys';
  IF v_count = 1 THEN 
    EXECUTE IMMEDIATE 'DROP USER hotel_sys CASCADE';
  END IF;
END;
/

create user hotel_sys
 identified by hotelPass2026
 default tablespace users
 quota unlimited on users;

grant create session to hotel_sys;
grant create table to hotel_sys;
grant create view to hotel_sys;
grant create sequence to hotel_sys;
grant create procedure to hotel_sys;
GRANT CREATE TRIGGER TO hotel_sys;
grant create type to hotel_sys;
