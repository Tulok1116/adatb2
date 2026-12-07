declare
  cursor cur is
    select 'alter system kill session ''' || sid || ',' || serial# || '''' as command
      from v$session
     where username = 'flotta_db';
begin
  for c in cur loop
    EXECUTE IMMEDIATE c.command;
  end loop;
end;
/

DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count FROM dba_users t WHERE t.username='flotta_db';
  IF v_count = 1 THEN 
    EXECUTE IMMEDIATE 'DROP USER flotta_db CASCADE';
  END IF;
END;
/

create user flotta_db
 identified by flottaTitok99
 default tablespace users
 quota unlimited on users;

grant create session to flotta_db;
grant create table to flotta_db;
grant create view to flotta_db;
grant create sequence to flotta_db;
grant create procedure to flotta_db;
grant create trigger to flotta_db;
grant create type to flotta_db;
grant create job to flotta_db;
