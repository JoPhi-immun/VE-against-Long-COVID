README


# SAS Data Analysis Project

This repository contains SAS code used for analyzing COVID-19 vaccine effectiveness and prior infections. It includes macros used for statistical analysis as well as a sample code.


##  Project Overview

Title: Effectiveness of COVID-19 vaccination and prior infections to reduce long COVID risk during the pre-Omicron and Omicron periods.


**SAS Code Authors:**

| Name                  | Email                          |
|-----------------------|--------------------------------|
| Jonathan Phimmasone   | jonathan.phimasone@inspq.qc.ca |
| Sara Carazo Perez     | sara.carazo@inspq.qc.ca        |

---


The goal of this project is to evaluate protection against long COVID provided by booster doses of ARNm vaccins.

The code is written in SAS and designed to run in a [Base SAS / SAS Enterprise Guide ] environment.

---


- SAS version 9.4
- Input data format: [ SAS datasets]


Here are samples of SAS codes for the analysis of EV:
	-  1_Macro_sample_and_combine (Density sampling).sas
	-  2_macro_an_density_sampling.sas
	-  3_SAS_code_sample.sas


Start by running the SAS codes in the order intended. 

1_Macro_sample_and_combine (Density sampling).sas contains the code required for the sampling.
2_macro_an_density_sampling.sas contains the code for density sampling (calculate required number of controls per number of cases) and the statistical analysis.
3_SAS_code_sample.sas contains an example of a code of an application of these macros.



Dataset for analysis should contain (each observation is a test):
	- ID for each subjects
	- Date of vaccination
	- Date of the test
	- Test result (positive or negative)
	- Categorical variable for the exposure variable (vaccination status)
	- Categorical variable (1:case or 0:control) for the outcome variable 
	- Adjustment variables of interest for the study (all which were categorical variables) used were: AGE_TEST SX REG QuintMat QuintSoc  N_COMORB  PROFESSION str 


