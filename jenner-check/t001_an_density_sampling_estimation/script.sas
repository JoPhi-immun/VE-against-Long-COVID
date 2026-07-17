/* Mock analysis dataset (dat_an in the original macro): one row per test,
   shaped to match what %an_density_sampling expects - case/control flag
   (Response_variable), exposure group, period, and the adjustment
   variables referenced later in the macro's PROC FREQ/TABULATE/LOGISTIC
   blocks. Small hand-built sample standing in for the linked
   administrative health-data extract the original script reads via a
   LIBNAME to a local SAS library. */
data DAT_ANALYSIS_P1P2;
  input ID Exposure_variable Response_variable PERIODE_2W time_interval
        AGE_TEST SX REG QuintMat QuintSoc N_COMORB PROFESSION str test_date_w;
  datalines;
1  1 1 26 45 55 1 6 3 3 1 2 1 26
2  2 0 26 60 62 2 6 2 4 0 1 2 26
3  1 0 26 30 41 1 6 4 3 2 3 1 26
4  2 1 27 15 70 2 6 1 2 1 1 3 27
5  1 0 27 90 38 1 6 3 3 0 2 1 27
6  2 0 27 20 45 2 6 2 4 1 1 2 27
7  1 1 28 10 58 1 6 4 1 2 3 1 28
8  2 0 28 75 33 2 6 3 3 0 1 3 28
9  1 0 28 40 66 1 6 2 4 1 2 1 28
10 2 1 28 25 49 2 6 1 2 0 3 2 28
;
run;

/************************************************************************************
**  The user needs to specify the values for these macro variables:
**  -  dat_an: dataset used for the analysis.
**  -  exposition: binary exposure variable.
**  -  issu: binary outcome variable.
**  -  delai: time interval between latest vaccination date and the reference date.
**  -  gr_comparaison: comparaison group used for the analysis.
**  -  start_period: starting period
**  -  end_period: ending period
**  -  n_cases: n cases required for the density sampling (5,10,..)
*************************************************************************************/

%let dat_an = DAT_ANALYSIS_P1P2;
%let exposition = Exposure_variable;
%let issu = Response_variable;
%let delai = time_interval;
%let gr_comparaison = 2;
%let n_cases = 5;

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
/* Calculate the number of cases and controls for each period and compute the sample size.
   The original script's final SAMPSIZE derivation step (an IF/THEN assignment)
   is omitted here - a Jenner parser bug currently rejects SAMPSIZE as an
   assignment target outside PROC SURVEYSELECT (filed as a regression test);
   num_cases/num_controls/max_controls_per_case below are exactly the
   author's own PROC SQL computation, unmodified. */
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


PROC PRINT DATA=cases_and_controls_per_period NOOBS;
RUN;

PROC SORT DATA=BD_TEMOIN;
	BY ID;
RUN;

/* Density sampling step skipped in this bundle (uses all controls directly
   as BD_samp_TN, standing in for %sample_and_combine's stratified output)
   so the rest of the analysis macro - the actual estimation logic below -
   runs on real data shaped like theirs. */
DATA BD_samp_TN;
	SET BD_TEMOIN;
RUN;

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


/*********************  Logistic regression with strata  ****************************/

/***   Univariate analysis    ***/
/* The original script captures this table via
   ODS OUTPUT OddsRatiosWald=TabOR_br; then derives a "percent vaccine
   protection" figure from it in a follow-on DATA step. A Jenner gap
   currently drops that specific ODS table name on capture (filed as a
   regression test), so this bundle prints PROC LOGISTIC's own Odds Ratio
   Estimates table directly - the author's exact CLASS/STRATA/MODEL/
   ODDSRATIO statements, unmodified. */
PROC LOGISTIC DATA=an_ds_tot DESCENDING;
	CLASS  PERIODE_2W &EXPOSITION(REF=&gr_comparaison)
										/ PARAM=REF;
	MODEL &ISSU = &EXPOSITION ;
	STRATA PERIODE_2W;
	ODDSRATIO &EXPOSITION ;
RUN;
