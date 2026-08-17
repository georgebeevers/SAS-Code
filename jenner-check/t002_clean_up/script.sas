/* georgebeevers/SAS-Code : macros/clean_up.sas
   Their macro, unmodified: a one-line wrapper around PROC DELETE used
   throughout this repo's larger macros (get_arm_log_stats.sas references
   it directly) to tidy up work tables once they're no longer needed. This
   caller builds a small scratch table, confirms it exists, cleans it up
   with their macro, then confirms it's gone.                              */

%macro clean_up(ds);
proc delete data=&ds.;
run;
%mend;

data work.scratch_table;
  do i = 1 to 5;
    output;
  end;
run;

%put NOTE: scratch_table exists before cleanup = %sysfunc(exist(work.scratch_table));
%clean_up(work.scratch_table);
%put NOTE: scratch_table exists after cleanup = %sysfunc(exist(work.scratch_table));
