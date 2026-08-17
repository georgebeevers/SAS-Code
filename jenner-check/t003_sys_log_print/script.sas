/* georgebeevers/SAS-Code : macros/sys_log_print.sas
   Their macro, unmodified: prints an arbitrary dataset to the log as an
   aligned, delimited table (dashes/header/data/dashes), sizing each column
   to the wider of its header or its widest value. It's used elsewhere in
   this repo to echo small control/lookup tables to the log for eyeballing.
   This caller feeds it a small mock "business unit" control table --
   the kind of lookup this repo's audit macros (business_units.csv, per
   data/sas_files.txt) would build -- and prints only two of its columns.  */

%macro sys_log_print(in_ref=, in_keep=_all_) /
			des = 'Print a dataset to the log in a readable format (max 256 characters).';
	options linesize=256 nomlogic nomprint nonotes pagesize=1024 nosymbolgen;
	%local y z;
	%if %sysfunc(exist(&in_ref.)) = 1 %then
		%do;
			proc contents noprint  data = &in_ref. (keep=&in_keep.)       out = work._sys_log_print_contents_;
			run;
			proc sort        data = work._sys_log_print_contents_;
				by varnum;
			run;
			proc sql noprint;
				select count(*)
			into :sys_log_count
			from work._sys_log_print_contents_;
			quit;
			%let sys_log_count = %sysfunc(strip(&sys_log_count.));
			%if &sys_log_count. > 0 %then
				%do;
					proc sql noprint;
						select
							name,
							type
						into
							:sys_log_name_1-:sys_log_name_&sys_log_count.,
							:sys_log_type_1-:sys_log_type_&sys_log_count.
						from work._sys_log_print_contents_;
					quit;
					proc sql;
						create table work._sys_log_max_ as          select
							%do y=1 %to &sys_log_count.;
								%if &y. > 1 %then
									%do;
										,
									%end;
								%if &&sys_log_type_&y.. = 1 %then
									%do;
										max(lengthn(compress(put(&&sys_log_name_&y..,32.)))) as sys_log_len&y.
									%end;
								%else %if &&sys_log_type_&y.. = 2 %then
									%do;
										max(lengthn(&&sys_log_name_&y..)) as sys_log_len&y.
									%end;
							%end;
						from &in_ref. (keep=&in_keep.);
					quit;
					proc sql noprint;
						select
							%do y=1 %to &sys_log_count.;
								%if &y. > 1 %then
									%do;
										,
									%end;
								max(sys_log_len&y.,length(cats(upcase("&&sys_log_name_&y.."),':'))) as sys_log_len&y.
							%end;
						into
							%do y=1 %to &sys_log_count.;
								%if &y. > 1 %then
									%do;
										,
									%end;
								:sys_log_len&y.
							%end;
						from work._sys_log_max_;
					quit;
					%do y=1 %to &sys_log_count.;
						%let sys_log_len&y. = %sysfunc(strip(&&sys_log_len&y..));
					%end;
					%let sys_log_row=0;
					%do y=1 %to &sys_log_count.;
						%let sys_log_row = %eval(&sys_log_row. + &&sys_log_len&y.. + 3);
					%end;
					%let sys_log_row = %sysfunc(strip(&sys_log_row.));
					%do y=1 %to &sys_log_count.;
						%let sys_log_dash&y.=;
						%do z=1 %to &&sys_log_len&y..;
							%let sys_log_dash&y.=&&sys_log_dash&y..-;
						%end;
					%end;
					data work._sys_log_dashes_ (keep=_line_);
						length
							_line_ $&sys_log_row.
							%do y=1 %to &sys_log_count.;
						&&sys_log_name_&y.. $&&sys_log_len&y..
				%end;
			;
			%do y=1 %to &sys_log_count.;
				&&sys_log_name_&y.. = "&&sys_log_dash&y..";
			%end;
			_line_ = cat(           %do y=1 %to &sys_log_count.;             %if &y. > 1 %then
				%do;
					," | ",
				%end;
			&&sys_log_name_&y..
		%end;
	);
					run;
					data work._sys_log_header_ (keep=_line_);
						length            _line_ $&sys_log_row.
							%do y=1 %to &sys_log_count.;
						&&sys_log_name_&y.. $&&sys_log_len&y..
						%end;
						;
						%do y=1 %to &sys_log_count.;
							&&sys_log_name_&y.. = upcase("&&sys_log_name_&y..:");
						%end;
						_line_ = cat(
							%do y=1 %to &sys_log_count.;
							%if &y. > 1 %then
							%do;
								," | ",
							%end;
						&&sys_log_name_&y..
						%end;
						);
					run;
					data work._sys_log_data_ /*(keep=_line_)*/;
						length            _line_ $&sys_log_row.
							%do y=1 %to &sys_log_count.;
						sys_temp_&y. $&&sys_log_len&y..
						%end;
						;
						set &in_ref. (keep=&in_keep.);
						%do y=1 %to &sys_log_count.;
							%if &&sys_log_type_&y.. = 1 %then
								%do;
									sys_temp_&y. = compress(put(&&sys_log_name_&y..,32.));
								%end;
							%else %if &&sys_log_type_&y.. = 2 %then
								%do;
									sys_temp_&y. = &&sys_log_name_&y..;
								%end;
						%end;
						_line_ = cat(           %do y=1 %to &sys_log_count.;
							%if &y. > 1 %then
							%do;
								," | ",
							%end;
						sys_temp_&y.
						%end;
						);
					run;
					%put;
					data _null_;
						set work._sys_log_dashes_;
						put _line_;
					run;
					data _null_;
						set work._sys_log_header_;
						put _line_;
					run;
					data _null_;
						set work._sys_log_dashes_;
						put _line_;
					run;
					data _null_;
						set work._sys_log_data_;
						put _line_;
					run;
					data _null_;
						set work._sys_log_dashes_;
						put _line_;
					run;
					%put;
%end;
					proc datasets lib=work nolist;
						delete
							_sys_log_print_contents_
							_sys_log_max_
							_sys_log_dashes_
							_sys_log_header_
							_sys_log_data_;
					run;
					quit;
%end;
%mend sys_log_print;

/* mock business-unit control table, same shape as the business_units.csv
   this repo's audit process reads from data/sas_files.txt */
data work.business_units;
  length unit_code $8 unit_name $40 active $1;
  infile datalines dlm='|' dsd;
  input unit_code $ unit_name $ active $;
  datalines;
AUD01|Internal Audit|Y
RSK02|Risk Management|Y
FIN03|Finance|N
OPS04|Operations|Y
;
run;

%sys_log_print(in_ref=work.business_units, in_keep=unit_code unit_name active);
