/******************************************************************************
*** 00_run_all.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Full reproducibility run. Sets the paths once and runs scripts
***           01 to 13 in order. Each script writes its complete log
***           (<script>.log) and its CSV outputs to &outdir.
***           After the run, r/figures.R draws the figures from those CSVs.
*** Software: SAS 9.4M5 or later (SAS/STAT, SAS/IML)
******************************************************************************/

/* Set these four paths before running */
%let rawdir  = /path/to/nvss/files;     /* raw NVSS .txt files                 */
%let datadir = /path/to/your/data;      /* SAS datasets (ana library)          */
%let outdir  = /path/to/your/output;    /* logs and CSV outputs                */
%let codedir = /path/to/repo/sas;       /* this folder                         */

/* Create the data and output folders if they do not exist yet
   (dlcreatedir makes one level only: their parent folder must exist) */
options dlcreatedir;
libname _mkdat "&datadir";
libname _mkdat clear;
libname _mkout "&outdir";
libname _mkout clear;

%include "&codedir/01_build_analytic_file.sas";
%include "&codedir/02_risks_by_bmi.sas";
%include "&codedir/03_risk_matched_bmi.sas";
%include "&codedir/04_classification_auc.sas";
%include "&codedir/05_adjusted_and_subgroups.sas";
%include "&codedir/06_missing_data_sensitivity.sas";
%include "&codedir/07_figure_data_table1.sas";
%include "&codedir/08_htn_sensitivity.sas";
%include "&codedir/09_gdm_matched_sensitivity.sas";
%include "&codedir/10_population_definition_sensitivity.sas";
%include "&codedir/11_spline_robustness.sas";
%include "&codedir/12_validation.sas";
%include "&codedir/13_outcome_denominators.sas";

/* Search every log for problems: prints any ERROR, WARNING or
   uninitialized/invalid-data line, by script */
data logcheck;
  length fn $500 script $40 line $300;
  infile "&outdir/*.log" filename=fn truncover;
  input line $char300.;
  script = scan(fn, -1, '/\');
  if index(line, 'ERROR') = 1 or index(line, 'WARNING') = 1
     or index(line, 'uninitialized') or index(line, 'Invalid data')
     or index(line, 'Missing values were generated') then output;
run;

title "Log check: lines needing attention (none expected)";
proc print data=logcheck noobs; run;
title;
