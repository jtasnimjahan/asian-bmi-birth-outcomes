/******************************************************************************
*** 13_outcome_denominators.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? (NVSS natality public-use files, 2016-2023)
*** Purpose : Reporting only (no new analysis). For each outcome and
***           population, counts of birth records that are at risk (event /
***           no event), not eligible, of unknown eligibility, with the
***           outcome not reported, or not classifiable. Every analytic record
***           falls in exactly one category, and the at-risk count must equal
***           the number of records with a non-missing outcome variable.
***           Also counts at-risk records in areas that did not report
***           eclampsia (counted here as not reported; the primary outcome treats
***           eclampsia coded N as absent, see 01 and 08 version C).
*** Produces: outcome_denominators.csv, eclampsia_reporting.csv
*** Software: SAS 9.4 (SAS/STAT)
******************************************************************************/

options nocenter ls=200 ps=max;

%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
%if not %symexist(codedir) %then %do; %let codedir = /path/to/your/code;   %end;
libname ana "&datadir";

proc printto log="&outdir/13_outcome_denominators.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;
%include "&codedir/_assert.sas";

proc datasets lib=work kill nolist memtype=(data view); quit;

data s13_long(keep=pop outcome status atrisk inconsist) / view=s13_long;   /* view: one pass, no large work file */
  set ana.analytic_sga(keep=asian raceeth rf_pdiab rf_phype rdmeth_rec
                            oegest_comb dbwt z_implaus
                            gdm htn_disorder primary_cs ptb sga lga);
  length pop $8 outcome $12 status $60;
  array o{6} gdm htn_disorder primary_cs ptb sga lga;
  array nm{6} $12 _temporary_ ('gdm' 'htn_disorder' 'primary_cs' 'ptb' 'sga' 'lga');

  do i = 1 to 6;
    outcome = nm{i};
    status  = '';
    select (i);
      when (1) do;
        if      upcase(rf_pdiab) = 'Y' then status = '3 Not eligible: prepregnancy diabetes';
        else if upcase(rf_pdiab) ne 'N' then status = '4 Eligibility unknown: prepregnancy diabetes not reported';
      end;
      when (2) do;
        if      upcase(rf_phype) = 'Y' then status = '3 Not eligible: chronic hypertension';
        else if upcase(rf_phype) ne 'N' then status = '4 Eligibility unknown: chronic hypertension not reported';
      end;
      when (3) do;
        if      rdmeth_rec in (2,4) then status = '3 Not eligible: prior cesarean';
        else if rdmeth_rec in (5,6) then status = '4 Eligibility unknown: prior cesarean not stated';
        else if rdmeth_rec not in (1,3) then status = '5 Outcome not reported: delivery method not stated';
      end;
      when (4) do;
        if oegest_comb in (.,99) then status = '5 Outcome not reported: gestational age';
      end;
      otherwise do;   /* SGA, LGA */
        if oegest_comb in (.,99) or dbwt in (.,9999)
          then status = '5 Outcome not reported: gestational age or birthweight';
        else if oegest_comb < 22 or oegest_comb > 42
          then status = '6 Not classifiable: gestation outside reference (22-42 weeks)';
        else if z_implaus = 1
          then status = '6 Not classifiable: birthweight implausible for gestation';
      end;
    end;
    if status = '' then do;
      if      o{i} = .  then status = '5 Outcome not reported';
      else if o{i} = 1  then status = '1 At risk: event';
      else                   status = '2 At risk: no event';
    end;
    atrisk    = (status in: ('1','2'));
    inconsist = (atrisk ne (o{i} ne .));

    if asian = 1 then pop = 'Asian'; else pop = 'NonAsian';
    output;
    if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
  end;
run;

proc sql noprint;
  create table s13_cnt as
    select outcome, status, pop, count(*) as n, sum(inconsist) as n_incons
    from s13_long group by outcome, status, pop;
  select sum(n_incons) format=20. into :n_incons trimmed from s13_cnt;
  create table s13_tot as
    select outcome, pop, sum(n) as n_total from s13_cnt group by outcome, pop;
quit;
%assert(&n_incons eq 0, at-risk status agrees with the outcome variable for every record (&n_incons disagreements))

/* every outcome accounts for the full analytic sample */
proc sql noprint;
  select sum(n_total) format=20. into :n_sum6 trimmed from s13_tot where pop in ('Asian','NonAsian');
quit;
%assert(&n_sum6 eq %sysevalf(6*27962128), the six outcomes each account for all 27962128 analytic records)

proc sort data=s13_cnt; by outcome status pop; run;
proc transpose data=s13_cnt out=s13_wide(drop=_name_);
  by outcome status;
  id pop;
  var n;
run;
data s13_wide;
  set s13_wide;
  array p Asian NonAsian White;
  do over p; if p = . then p = 0; end;
  All = Asian + NonAsian;
run;

proc export data=s13_wide outfile="&outdir/outcome_denominators.csv" dbms=csv replace; run;
title "Outcome denominators: birth records by status (each record in one status per outcome)";
proc print data=s13_wide noobs; format Asian NonAsian White All comma12.; run;

/* eclampsia reporting among records at risk of new-onset hypertensive
   disorder (non-reporting is not confirmed absence) */
data s13_ecl / view=s13_ecl;
  set ana.analytic_sga(keep=asian raceeth year htn_disorder f_rf_eclamp
                       where=(htn_disorder ne .));
  length pop $8;
  ecl_reported = (f_rf_eclamp = 1);
  if asian = 1 then pop = 'Asian'; else pop = 'NonAsian';
  output;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;
proc sql;
  create table s13_eclt as
    select pop, year, count(*) as at_risk,
           sum(ecl_reported = 0) as ecl_not_reported,
           100*mean(ecl_reported = 0) as pct_not_reported
    from s13_ecl group by pop, year order by pop, year;
quit;
proc export data=s13_eclt outfile="&outdir/eclampsia_reporting.csv" dbms=csv replace; run;
title "Records at risk of new-onset hypertensive disorder in areas not reporting eclampsia";
proc print data=s13_eclt noobs; format at_risk ecl_not_reported comma12. pct_not_reported 6.2; run;
title;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
