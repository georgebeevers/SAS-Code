/* georgebeevers/SAS-Code : macros/get_obscnt.sas
   Their macro, unmodified: opens a dataset with the OPEN/ATTRN/CLOSE
   function trio and returns its observation count as an open-code macro
   call. It's used inside this repo's ad_query.sas to drive a %do loop
   over an LDAP group table (%get_obscnt(all_groups)); this caller applies
   it the same way, but against a small mock group table instead of a
   live Active Directory extract, then loops that many times.              */

%macro get_obscnt(dsn);
%local nobs dsnid;
%let nobs=.;

%let dsnid = %sysfunc(open(&dsn));

%if &dsnid %then %do;
     %let nobs=%sysfunc(attrn(&dsnid,nlobs));
     %let rc  =%sysfunc(close(&dsnid));
%end;
%else %do;
     %put Unable to open &dsn - %sysfunc(sysmsg());
%end;

&nobs
%mend get_obscnt;

/* mock group table, standing in for the LDAP group extract ad_query.sas
   builds before looping %get_obscnt(all_groups) times */
data work.all_groups;
  length memberof $60;
  input memberof & $60.;
  datalines;
CN=SAS_Admins,OU=Groups,DC=example,DC=com
CN=SAS_ReadOnly,OU=Groups,DC=example,DC=com
CN=SAS_Audit,OU=Groups,DC=example,DC=com
;
run;

%put NOTE: work.all_groups has %get_obscnt(work.all_groups) rows;

%macro loop_over_groups();
  %local n i;
  %let n=%get_obscnt(work.all_groups);
  %do i=1 %to &n.;
    %put NOTE: processing group &i. of &n.;
  %end;
%mend;
%loop_over_groups();
