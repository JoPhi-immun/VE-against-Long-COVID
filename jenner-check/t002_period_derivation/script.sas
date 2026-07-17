/* The original script points LIBNAME DAT at a local path
   (%LET REP = \set_path_here\; LIBNAME DAT "&REP";) and reads
   DAT.DAT_ANALYSIS from it. Here LIBNAME DAT is concatenated onto WORK so
   the author's own "SET DAT.DAT_ANALYSIS;" line below runs unmodified
   against this mock dataset. Ten rows spanning several epidemiological
   weeks and both exposure levels, shaped to exercise the period-derivation
   arithmetic exactly as authored. */
libname DAT (work);

data DAT.DAT_ANALYSIS;
  input ID Exposure_variable epi_week;
  datalines;
1  1 202101
2  2 202102
3  1 202103
4  2 202104
5  1 202105
6  2 202152
7  1 202153
8  2 202201
9  1 202202
10 2 202203
;
run;

/********************************************************************
**********                Prepapre the dataset               ********
*********************************************************************/

/*********    Create PERIODE_2W: grouping of two epidemiological weeks     **********/
DATA DAT_ANALYSIS_NEW;
	SET DAT.DAT_ANALYSIS;

/* Define a variable to group the epidemiological weeks by period of two weeks */

	/* 1. Extract the year (first 4 digits) and week (last 2 digits) from epi_week */
   year = floor(epi_week / 100);  /* Extract year */
   week = mod(epi_week, 100);     /* Extract week number */

   /* 2. Calculate the total number of weeks since 202101 */
   absolute_week = (year - 2021) * 52 + week;  /* Assuming 52 weeks per year */

   /* 3. Calculate Periode_2W (grouping weeks in pairs) */
   Periode_2W = ceil(absolute_week / 2);

   /* 4. Combine the year part of epi_week with Periode_2W */
   period_full = year * 100 + Periode_2W;

RUN;



/*********************************************************************************************
***    Select the time period for the analysis and the group comparaison and exposure      ***
**********************************************************************************************/
DATA DAT_ANALYSIS_P1P2;
	SET DAT_ANALYSIS_NEW;
	IF Exposure_variable IN (1,2)  AND  26 <= PERIODE_2W <= 56;
RUN;

PROC PRINT DATA=DAT_ANALYSIS_NEW NOOBS;
RUN;

PROC PRINT DATA=DAT_ANALYSIS_P1P2 NOOBS;
RUN;

PROC FREQ DATA=DAT_ANALYSIS_P1P2;
  TABLE PERIODE_2W*Exposure_variable / MISSING NOROW NOCOL NOPERCENT;
RUN;
