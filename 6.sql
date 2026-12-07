begin
  dbms_scheduler.create_job(
    job_name => 'JOB_LEJART_FOGLALASOK',
    job_type => 'PLSQL_BLOCK',
    job_action => 'BEGIN
                       UPDATE foglalas
                       set statusz = ''Lezart''
                       where statusz = ''AKTIV''
                         and meddig < trunc(sysdate);
                       commit;
                   end;'
    start_date => systimestamp,
    repeat_interval => 'Freq=DAILY; byhour=0; byminute=5; bysecond=0',
    enabled => TRUE,
    comments => 'Lejart aktiv foglalasok napi lezarasa'
  );
end;
/

begin
  dbms_scheduler.run_job(job_name => 'JOB_LEJART_FOGLALASOK');
end;
/
