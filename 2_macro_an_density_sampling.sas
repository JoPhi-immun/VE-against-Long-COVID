/******************************************************************************************************
The user needs to specify the values for these macro variables:                                   
-   dat_an: dataset used for the analysis.
-   exposition: binary exposure variable.
-   issu: binary outcome variable.
-   delai: time interval between latest vaccination date and the reference date.
-   gr_comparaison: comparaison group used for the analysis.
-   start_period: starting period
-   end_period: ending period
-   n_cases: n cases required for the density sampling (5,10,..)

*******************************************************************************************************/

%macro an_density_sampling (dat_an=, exposition=, issu=,  delai=, gr_comparaison=, start_period=, end_period=, n_cases= );


/***  	Define datasets for cases and controls  ***/
DATA BD_CAS;
	SET &dat_an;
	IF &issu=1 ;
RUN;


DATA BD_TEMOIN;
	SET &dat_an;
	IF &issu=0 ;
RUN;


/* Table for N cases, N controls, control sampling sizes per cases */
/* Calculate the number of cases and controls for each period and compute the sample size */
proc sql;
    create table cases_and_controls_per_period as
    select PERIODE_2W,                                 										/* Select the period (2-week interval) */
           count(distinct case when &issu = 1 then ID end) as num_cases,  					/* Count distinct NAMs for cases */
           count(distinct case when &issu = 0 then ID end) as num_controls,  				/* Count distinct NAMs for controls */
           FLOOR(calculated num_controls/calculated num_cases) as max_controls_per_case     /* Calculate sample size as num_cases * 4 */
    from &dat_an                                  											/* Use the dataset containing both cases and controls */
    where PERIODE_2W is not null                        									/* Ensure the period is not missing */
    group by PERIODE_2W;                                									/* Group by period (PERIODE_2W) */
quit;


DATA cases_and_controls_per_period;
	SET cases_and_controls_per_period;
	IF MAX_CONTROLS_PER_CASE <= &n_cases THEN SAMPSIZE=NUM_CASES*MAX_CONTROLS_PER_CASE; 
	ELSE 							   SAMPSIZE=NUM_CASES*&n_cases;
	IF SAMPSIZE=0 THEN SAMPSIZE=NUM_CONTROLS;
RUN;

PROC PRINT DATA=cases_and_controls_per_period NOOBS;
RUN;

PROC PRINT DATA=cases_and_controls_per_period NOOBS;
	FORMAT PERIODE_2W EPI2W.;
RUN;


PROC SORT DATA=BD_TEMOIN;
	BY ID;
RUN;

/* Density sampling Macro */
%sample_and_combine(dat_out=BD_samp_TN, start_period=&start_period, end_period=&end_period); 

/* Add cases to controls dataset */
DATA an_ds_tot;
	SET BD_CAS 
		BD_samp_TN;
RUN; 

PROC FREQ DATA=an_ds_tot;
	TABLE &exposition*&issu / MISSING NOROW NOCOL NOPERCENT;
RUN;



/* Descriptive statistics - Time since last vaccination or last event */
PROC SORT DATA=an_ds_tot
		  OUT=ORDRE;
	BY &issu;
RUN;

PROC TABULATE DATA=ORDRE ;
	class &exposition;
	VAR  &delai;
	TABLES &exposition, N (&delai)*( MEDIAN Q1 Q3 mean std);
RUN;


PROC TABULATE DATA=ORDRE ;
	by &issu;
	class &exposition;
	VAR  &delai;
	TABLES &exposition, N (&delai)*(  MEDIAN Q1 Q3 mean std );
RUN;



/* Distribution of adjustment variables*/
PROC FREQ DATA=an_ds_tot ;
	TABLE ( test_date_w)*&issu / MISSING NOCOL NOROW NOPERCENT;
	TABLE ( test_date_w)*&exposition / MISSING NOCOL NOROW NOPERCENT;

RUN;

/* */

PROC FREQ DATA=an_ds_tot ;
	TABLE (AGE SX REG QuintMat QuintSoc  N_COMORB  PROFESSION str)*&issu 
			/ MISSING NOCOL NOROW NOPERCENT;
	FORMAT AGE FGRAGE. REG FREGION_M. 
		   QuintMat QuintSoc FINDICE_DEFAV_M.
		   N_COMORB FCOMORB.  PROFESSION profession_3categ. str FETABL_4CATEG.
		   ; 
RUN;

PROC FREQ DATA=an_ds_tot;
	TABLE (AGE  SX REG QuintMat QuintSoc  N_COMORB  PROFESSION str)*&exposition 
			/ MISSING NOCOL NOROW NOPERCENT;
	FORMAT AGE FGRAGE. REG FREGION_M. 
		   QuintMat QuintSoc FINDICE_DEFAV_M.
		   N_COMORB FCOMORB.  PROFESSION profession_3categ. str FETABL_4CATEG.
		  ; 
RUN;


/*********************  Logistic regression with strata  ****************************/

/***   Univariate analysis    ***/
ODS OUTPUT OddsRatiosWald=TabOR_br;
PROC LOGISTIC DATA=an_ds_tot DESCENDING;
	CLASS  PERIODE_2W &EXPOSITION(REF=&gr_comparaison) 
										/ PARAM=REF;
	MODEL &ISSU = &EXPOSITION ;
	STRATA PERIODE_2W;
	ODDSRATIO &EXPOSITION ;
RUN;

DATA tabOR_B;
	set TabOR_br
		  (RENAME=(OddsRatioEst = OR_B 
		   						LowerCl = LCI_B
						        UpperCl = UCI_B )
			DROP=UNIT);
	FORMAT OR_B LCI_B UCI_B ProtVacc_B LCI_ProtVacc_B UCI_ProtVacc_B commax10.3;

	/* Protection vaccin */
	ProtVacc_B = (1-OR_B)*100;
	LCI_ProtVacc_B = (1-UCI_B)*100;
	UCI_ProtVacc_B = (1-LCI_B)*100;

RUN;


/***   Multivariate analysis  ***/

ODS OUTPUT OddsRatiosWald=TabOR_ar;
PROC LOGISTIC DATA=an_ds_tot DESCENDING ;
 	CLASS PERIODE_2W &EXPOSITION (REF=&gr_comparaison)
		  AGE_TEST SX REG QuintMat QuintSoc  N_COMORB  PROFESSION str 
																				/ PARAM=REF ;
  	MODEL &ISSU = &EXPOSITION  
				  AGE_TEST SX REG QuintMat QuintSoc N_COMORB PROFESSION str  ;
	STRATA PERIODE_2W; 
	ODDSRATIO &EXPOSITION ;
	FORMAT AGE_TEST FGRAGE_TEST. REG FREGION_M. 
		   QuintMat QuintSoc FINDICE_DEFAV_M.
		   N_COMORB FCOMORB.  PROFESSION profession_3categ. str FETABL_4CATEG.
		    ; 
RUN;


DATA tabOR_a;
	set TabOR_ar
		  (RENAME=(OddsRatioEst = OR_a 
		   						LowerCl = LCI_a
						        UpperCl = UCI_a )
			DROP=UNIT);
	FORMAT OR_a LCI_a UCI_a ProtVacc_a LCI_ProtVacc_a UCI_ProtVacc_a commax10.3;
	/* Protection vaccin */
	ProtVacc_a = (1-OR_a)*100;
	LCI_ProtVacc_a = (1-UCI_a)*100;
	UCI_ProtVacc_a = (1-LCI_a)*100;

RUN;

/* combine both previous tables */
PROC SORT DATA=tabOR_B;
	BY EFFECT;
RUN;

PROC SORT DATA=tabOR_A;
	BY EFFECT;
RUN;

DATA TAB_OR_T12;
	MERGE tabOR_B tabOR_a;
	BY EFFECT;
RUN;


/* Table output */
PROC PRINT DATA=TAB_OR_T12 NOOBS;
RUN;


%mend an_density_sampling;