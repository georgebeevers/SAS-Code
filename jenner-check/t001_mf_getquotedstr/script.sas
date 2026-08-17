/* georgebeevers/SAS-Code : macros/mf_getquotedstr.sas
   Their macro, unmodified: adds custom quotes/delimiters to a space-delimited
   string. This caller exercises the default (single-quote, comma-delimited)
   path plus a DLM=/QUOTE=D override, against a short list of SAS-style
   directory names -- similar to what a caller inside this repo would build
   a quoted IN-list from (e.g. for a WHERE clause).                         */

%macro mf_getquotedstr(IN_STR,DLM=%str(,),QUOTE=S,indlm=%str( )
)/*/STORE SOURCE*/;
  %if &quote=S %then %let quote=%str(%');
  %else %if &quote=D %then %let quote=%str(%");
  %else %let quote=%str();
  %local i item buffer;
  %let i=1;
  %do %while (%qscan(&IN_STR,&i,%str(&indlm)) ne %str() ) ;
    %let item=%qscan(&IN_STR,&i,%str(&indlm));
    %if %bquote(&QUOTE) ne %then %let item=&QUOTE%qtrim(&item)&QUOTE;
    %else %let item=%qtrim(&item);

    %if (&i = 1) %then %let buffer =%qtrim(&item);
    %else %let buffer =&buffer&DLM%qtrim(&item);

    %let i = %eval(&i+1);
  %end;

  %let buffer=%sysfunc(coalescec(%qtrim(&buffer),&QUOTE&QUOTE));

  &buffer

%mend;

%put NOTE: default call ->  %mf_getquotedstr(macros sascode setup data);
%put NOTE: double-quote, pipe-delimited ->  %mf_getquotedstr(macros sascode setup data,DLM=%str(|),QUOTE=D);

data work.dirlist;
  length quoted_list $200;
  quoted_list = "%mf_getquotedstr(macros sascode setup data)";
  output;
run;

proc print data=work.dirlist noobs;
run;
