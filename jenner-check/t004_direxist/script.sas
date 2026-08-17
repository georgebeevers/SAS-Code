/* georgebeevers/SAS-Code : macros/direxist.sas
   Their macros, unmodified: DIREXIST checks whether a directory exists via
   FILENAME/FEXIST, and DIR_MESSAGE (also theirs, defined right below it in
   the same file) wraps that check with a NOTE and an early exit branch.
   Their own usage examples hardcode Windows paths -- this caller keeps the
   same two-call pattern (one existing path, one missing path) but points
   at a directory that exists in this run (the current working directory)
   and one that doesn't, so both branches of dir_message fire.             */

%macro DirExist(dir) ;
   %LOCAL rc fileref return;
   %let rc = %sysfunc(filename(fileref,&dir)) ;
   %if %sysfunc(fexist(&fileref))  %then %let return=1;
   %else %let return=0;
   &return
%mend DirExist;

/* Usage */
%macro dir_message(config_location=);
%if %DirExist(&config_location.) =1 %then
%do;
%put NOTE:Directory Exists...Proceeding;
%end;
%if %DirExist(&config_location.) =0 %then
%do;
%put NOTE: Directory does not exist;
%put NOTE: Exit now;
%goto exit_now_no_obs;
%end;
%exit_now_no_obs:
%mend;

%dir_message(config_location=%sysfunc(pathname(work)));
%dir_message(config_location=/definitely/not/a/real/path/xyz);
