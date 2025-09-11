/*****************************************************************************************************************
**  Here is a sample of a SAS code for the analysis.
**  First, create a variable to group epidemiological weeks by period of two weeks for the density sampling.
**  Create a dataset for the particular analysis of interest by selecting the comparason group and the 
**  exposure group as well as the time periods of interest
******************************************************************************************************************/




/************    Define path of the project    ***********/
%LET REP = \set_path_here\\;

LIBNAME DAT "&REP";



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

%an_density_sampling (dat_an=DAT_ANALYSIS_P1P2, exposition=Exposure_variable, issu=Response_variable, delai=time_interval,  gr_comparaison='2', start_period=26, end_period=56 );
