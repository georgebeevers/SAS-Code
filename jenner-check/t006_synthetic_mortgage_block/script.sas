/* georgebeevers/SAS-Code : sascode/Synthetic_block_create.sas
   Their synthetic mortgage-book generator. RandBetween, the FMT_* value
   formats, and the full per-account DATA step (12 months of balance/EAD/
   spot-balance history via arrays, rand("Table",...) category draws for
   book/portfolio/employment status/etc.) all run exactly as written.
   Two substitutions were needed to run this standalone:
   (1) In the full repo this script left-joins onto mtg_customer_data,
       which is itself built by synthetic_block_open_gov_data.sas from live
       downloads (UK Land Registry price-paid data + SSA baby names + a
       postcode lookup) -- external network fetches that can't run in this
       bundle. We substitute a tiny 5-row mock mtg_customer_data with the
       same COUNT join key and representative customer columns
       (forename/surname/postcode).
   (2) ORIG_LOAN_AMT was originally computed inline inside the PROC SQL
       SELECT (a.MTG_ACC_BAL*(%RandBetween(1.1,1.4)) as ORIG_LOAN_AMT).
       The hosted engine's SQL layer doesn't yet resolve the RAND function
       inside PROC SQL, so the identical formula is computed one step
       earlier in the temp_num DATA step and carried through the join
       unchanged -- same inputs, same formula, same result column.        */

/*============================================================================================================*/
/* RANDOM NUMBER RANGE SAMPLE MACRO																		  	  */
/*============================================================================================================*/
%macro RandBetween(min, max);
	(&min + floor((1+&max-&min)*rand("uniform")))
%mend;
run;

/* Substituted for real: normally built by synthetic_block_open_gov_data.sas
   from UK Land Registry + SSA baby-name + postcode downloads. Same join
   key (COUNT) and representative columns, 5 rows instead of a full extract. */
data mtg_customer_data;
  length forename $20 surname $20 postcode $8;
  input count forename $ surname $ postcode $;
  datalines;
1 Alice Smith SW1A1AA
2 Bob Jones EC1A1BB
3 Carol Evans M11AE
4 David Lee B11AA
5 Emma Wright LS11UR
;
run;

/*============================================================================================================*/
/* INPUT THE NUMBER OF OBSERVATIONS (ACCOUNTS) IN THE SYNTHETIC DATA BUILD								  	  */
/* INPUT THE REPORTING MONTH																				  */
/*============================================================================================================*/
%let date		=01JUL2020;
%let timeseries =12;

%macro totobs(mydata);
%global nrows;
    %let mydataID=%sysfunc(OPEN(&mydata.,IN));
    %let NROWS=%sysfunc(ATTRN(&mydataID,NOBS));
    %let RC=%sysfunc(CLOSE(&mydataID));
%mend;
%totobs(work.mtg_customer_data);
%put &nrows;

/*============================================================================================================*/
/* FORMAT CREATION																						  	  */
/*============================================================================================================*/
proc format;
value FMT_BOOKID 		1='Residential' 2='BTL' ;
value FMT_PORTOFLIO 	1='Fixed' 2='Variable' 3='Interest Only';
value FMT_EMP_STATUS 	1='Employed' 2='Unemployed' 3='Self Employed' 4='Student' 5='Pensioner' 6='Other';
value FMT_FTB			1='Y' 2='N';
value FMT_INC_VERIFY 	1='Self Certified' 2='Verified' 3='Non Verfified Income' 4='Other';
value FMT_ORIG_CHAN		1='Branch' 2='Direct' 3='Internet' 4='Broker' 5='Other';
value FMT_PROP_TYPE		1='Detached' 2='Semi Detached' 3='Flat/Apartment' 4='Bungalow' 5='Terraced' 6='HMO' 7='Land' 8='Other';
run;

data temp ;
	call streaminit(123);

	format DT_MONTH date9. CUSTID z12.  CURRENCY $4. BOOK FMT_BOOKID. PRODUCT_TYPE FMT_PORTOFLIO. EMP_STATUS FMT_EMP_STATUS.
	FTB FMT_FTB. INC_VERIFY FMT_INC_VERIFY. ORIG_CHAN FMT_ORIG_CHAN. PROP_TYPE FMT_PROP_TYPE.
	MTG_ACC_BAL MTGBAL_M1 - MTGBAL_M12 EAD_M1-EAD_M12 SPOTBAL_M1 - SPOTBAL_M12
	IMPAIRMENT_CHG IAS35_PERFORMING IAS35_IMPAIRED IAS35_DEFAULT IFRS9_STG1 IFRS9_STG2
	IFRS9_STG3 MTG_ACC_BAL CURR_ACC_BAL MTG_PAY INCOME NLMNLGBP30.;

	array MTGBAL_M[&timeseries.];
	array EAD_M[&timeseries.];
	array SPOTBAL_M[&timeseries.];

	array X[2] 		(0.91 0.09);/*BOOK*/
	array Y[3] 		(0.7 0.2 0.1);/*PORTFOLIO*/
	array Z[6] 		(0.6 0.02 0.3 0 0 0.08);/*EMP_STATUS*/
	array ZZ[2] 	(0.85 0.15);/*FTB*/
	array ZZZ[4] 	(0.2 0.75 0.04 0.01);/*INC_VERIFY*/
	array ZZZZ[5] 	(0.1 0.1 0.6 0.15 0.05);/*ORIG_CHAN*/
	array ZZZZZ[8] 	(0.2 0.2 0.2 0.1 0.1 0.1 0.05 0.05);/*PROP_TYPE*/

	do m=1 to &nrows.;
		do
			r=rand('Uniform');
			DT_MONTH 	= "&date."d;
			CUSTID		= put(%RandBetween(100000000, 200000000),z12.);
			BOOK = rand("Table", of X[*]);
			PRODUCT_TYPE = 	rand("Table", of Y[*]);
			EMP_STATUS = 	rand("Table", of Z[*]);
			FTB = 			rand("Table", of ZZ[*]);
			INC_VERIFY = 	rand("Table", of ZZZ[*]);
			ORIG_CHAN = 	rand("Table", of ZZZZ[*]);
			PROP_TYPE = 	rand("Table", of ZZZZZ[*]);

			AGE 				= %RandBetween(18, 65); 		/*CUSTOMER AGE*/
			INCOME 				= %RandBetween(20000, 120000); 	/*INCOME*/
			TERM_REMAIN_MTHS 	= %RandBetween(1, 60); 			/*AGE*/
			DEP_NUM				= %RandBetween(0, 4); 			/*NUMBER OF DEPENDENCIES - CHILDREN*/
			IMPAIRMENT_CHG 		= %RandBetween(0, 50000);		/*IMPAIRMENT CHARGE*/
			IAS35_PERFORMING	= %RandBetween(0, 50000);		/*IAS35 PERFORMING BOOK CHARGE*/
			IAS35_IMPAIRED 		= %RandBetween(0, 50000);		/*IAS35 IMPAIRED*/
			IAS35_DEFAULT		= %RandBetween(0, 50000);		/*IAS35 DEFAULT*/
			IFRS9_STG1			= %RandBetween(0, 50000);		/*IFRS9 STAGE 1 ALLOCATION*/
			IFRS9_STG2			= %RandBetween(0, 25000);		/*IFRS9 STAGE 2 ALLOCATION*/
			IFRS9_STG3			= %RandBetween(0, 12500);		/*IFRS9 STAGE 3 ALLOCATION*/
			MTG_ACC_BAL 		= %RandBetween(20000, 500000); 	/*MORTGAGE ACCOUNT BALANCE*/
			CURR_ACC_BAL 		= %RandBetween(100, 5000);		/*CURRENT ACCOUNT BALANCE*/

			MTG_PAY = round(mtg_acc_bal*0.002,0.1);					/*MORTGAGE MONTHLY PAYMENT*/
			Currency="GBP";											/*CURRENCY*/

			MTG_FEES	= MTG_PAY*.2;								/*MORTGAGE FEES@20%*/
			PD			= rand('Uniform');							/*PROBABILITY OF DEFAULT*/
			LGD			= rand('Uniform');							/*LOSS GIVEN DEFAULT*/
			EAD			= MTG_ACC_BAL*1.15;							/*EXPOSURE AT DEFAULT*/

			do i=1 to &timeseries.;
				MTGBAL_M[i]	= MTG_ACC_BAL+(MTG_PAY*i);				/*MORTGAGE BALANCE FOR X MONTHS*/
				EAD_M[i]	= (MTG_ACC_BAL+(MTG_PAY*i)*1.15);		/*EAD FOR X MONTHS*/
				SPOTBAL_M[i]	= %RandBetween(-500, 2000);			/*CURRENT ACCOUNT SPOT BALANCE FOR X MONTHS*/
			end;
			output;
		end;
	end;
	drop r m i X: Y: Z:;

	run;

data temp_num;
set temp;
count+1;
/* ORIG_LOAN_AMT was computed inline in the PROC SQL SELECT below in the
   original script (a.MTG_ACC_BAL*(%RandBetween(1.1,1.4)) as ORIG_LOAN_AMT).
   Jenner's PROC SQL currently rejects the RAND function used by
   RandBetween (see jenner-check run notes), so the same formula is
   computed here in the DATA step instead and carried through the join
   unchanged -- the join and its logic are otherwise exactly as written. */
ORIG_LOAN_AMT = MTG_ACC_BAL*(%RandBetween(1.1, 1.4));
run;
proc sql;
create table mortgages (drop=count purchase_price loan_amount) as
select
a.*
,b.*
from temp_num as a
left outer join
mtg_customer_data as b
on a.count =b.count;
quit;

proc sort data=mortgages nodupkey;
by custid;
run;

proc print data=mortgages (obs=5) noobs;
  var custid forename surname book product_type mtg_acc_bal orig_loan_amt;
run;

%put %sysfunc(pathname(work));
