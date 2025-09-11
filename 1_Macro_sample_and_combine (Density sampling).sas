/************************************************************************************ 
**  The user needs to specify the values for theses macro variables:              
**  -  dat: dataset used for the analysis.
**  -  dat_out: dataset for the output.
**  -  start_period: start of the period for the analysis.
**  -  end_period: end of the period for the analysis                                        
**************************************************************************************/

%macro sample_and_combine(dat= , dat_out=, start_period=, end_period=);

    /* Step 1: set the number of periods total, defaulted to 56 */
    %let n_periods = &end_period; /* Set n_periods to the user-defined end_period */

    /* Step 2: Loop through periods and perform sampling */
    data _null_;
        set &dat;
        
        /* Only proceed if there are cases for the period */
        if num_cases > 0 then do;
            /* Generate PROC SURVEYSELECT for each period dynamically */
            call execute('
                /* 1. Select 1 control per person */
                proc surveyselect data=BD_TEMOIN
                    method=srs
                    sampsize=1
                    seed=25645
                    out=SELECTED_CONTROLS_' || strip(put(PERIODE_2W, 8.)) || ';
                    where PERIODE_2W = ' || strip(put(PERIODE_2W, 8.)) || ';
                    strata ID;
                run;

                /* 2. Select ' || strip(put(sampsize, 8.)) || ' controls for this period */
                proc surveyselect data=SELECTED_CONTROLS_' || strip(put(PERIODE_2W, 8.)) || '
                    method=srs
                    sampsize=' || strip(put(sampsize, 8.)) || '
                    seed=25645
                    out=periode_' || strip(put(PERIODE_2W, 8.)) || ';
                run;
            ');
        end;
    run;

    /* Step 3: Combine all the period datasets into one final dataset */
    data &dat_out;
        set 
            %do i = &start_period %to &n_periods;
                /* Dynamically check if the period dataset exists */
                %let dataset = periode_&i.;
                %if %sysfunc(exist(&dataset)) %then &dataset;
            %end;
        ;
    run;

    /* Step 4: Delete intermediate datasets to free space */
    %do i = 1 %to &n_periods;
        %let selected_controls = SELECTED_CONTROLS_&i.;
        %let periode = periode_&i.;

        /* Only delete if the datasets exist */
        %if %sysfunc(exist(&selected_controls)) %then %do;
            proc datasets lib=work nolist;
                delete &selected_controls;
            quit;
        %end;

        %if %sysfunc(exist(&periode)) %then %do;
            proc datasets lib=work nolist;
                delete &periode;
            quit;
        %end;
    %end;

%mend sample_and_combine;