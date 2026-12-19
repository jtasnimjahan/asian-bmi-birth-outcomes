/******************************************************************************
*** 06_missing_data_sensitivity.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Scenario-based sensitivity analysis for missing or implausible
***           BMI: excluded records reassigned to <23, 23-<25 or 25-<30
***           under seven scenarios (uniform, differential by population,
***           differential by outcome status). Pre-specified material change:
***           ratio measures >10% relative change or RR crossing 1;
***           percentages >2 percentage points. Also covariate missingness
***           for the adjusted models.
*** Produces: eTable: missing-BMI scenarios (missing_bmi_scenarios.csv)
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";               /* SAS datasets (from 01)              */
libname fig "&outdir";

/* keep the full log for this run */
proc printto log="&outdir/06_missing_data_sensitivity.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

%let outs6 = gdm htn_disorder primary_cs ptb sga lga;


/*==========================================================================
  Part A1. Complete-case cells: cases (a) and non-cases (d) by BMI band
           1 <23, 2 23-<25, 3 25-<30, 4 >=30
==========================================================================*/
data cc / view=cc;
  set ana.analytic_sga(keep=asian raceeth bmi &outs6);
  length pop $8;
  band = 1 + (bmi >= 23) + (bmi >= 25) + (bmi >= 30);
  pop  = ifc(asian = 1, 'Asian', 'NonAsian');
  output;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;

proc means data=cc noprint nway;
  class pop band;
  var &outs6;
  output out=_c n= sum= / autoname;
run;

data _l(keep=pop band outcome a d);
  set _c;
  length outcome $12;
  array nn{6} gdm_N htn_disorder_N primary_cs_N ptb_N sga_N lga_N;
  array ss{6} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum sga_Sum lga_Sum;
  do i = 1 to 6;
    outcome = scan("&outs6", i, ' ');
    a = ss{i}; d = nn{i} - ss{i};
    output;
  end;
run;

proc sql;
  create table cells as
  select pop, outcome,
         sum(a*(band=1)) as a1, sum(a*(band=2)) as a2,
         sum(a*(band=3)) as a3, sum(a*(band=4)) as a4,
         sum(d*(band=1)) as d1, sum(d*(band=2)) as d2,
         sum(d*(band=3)) as d3, sum(d*(band=4)) as d4
  from _l
  group by pop, outcome
  order by pop, outcome;
quit;


/*==========================================================================
  Part A2. Records excluded only for missing or implausible BMI
==========================================================================*/
data aris_lms;
  input sex $ ga L M S;
  datalines;
M 22 1.362 494.570 0.142
M 23 1.435 595.591 0.153
M 24 1.509 681.817 0.168
M 25 1.559 777.477 0.183
M 26 1.554 886.921 0.196
M 27 1.484 1008.568 0.206
M 28 1.368 1142.504 0.209
M 29 1.238 1290.461 0.204
M 30 1.124 1465.963 0.196
M 31 1.041 1660.905 0.189
M 32 0.980 1855.855 0.182
M 33 0.934 2081.769 0.173
M 34 0.905 2328.236 0.163
M 35 0.872 2586.847 0.152
M 36 0.712 2840.807 0.144
M 37 0.486 3057.622 0.135
M 38 0.346 3272.907 0.125
M 39 0.355 3461.522 0.117
M 40 0.434 3572.973 0.112
M 41 0.498 3686.785 0.111
M 42 0.593 3797.275 0.116
F 22 0.868 469.074 0.137
F 23 1.061 552.366 0.156
F 24 1.181 633.758 0.180
F 25 1.207 725.641 0.200
F 26 1.174 823.942 0.212
F 27 1.123 937.473 0.216
F 28 1.067 1062.797 0.217
F 29 1.001 1208.956 0.213
F 30 0.916 1375.672 0.205
F 31 0.818 1555.810 0.196
F 32 0.720 1758.998 0.188
F 33 0.659 1978.934 0.177
F 34 0.674 2225.948 0.164
F 35 0.680 2487.121 0.153
F 36 0.546 2731.347 0.147
F 37 0.369 2936.346 0.139
F 38 0.251 3143.923 0.126
F 39 0.232 3324.318 0.117
F 40 0.293 3436.793 0.111
F 41 0.364 3546.078 0.110
F 42 0.477 3623.167 0.118
;

data mp0;
  set ana.allyears(keep=restatus dplural mager mracehisp mbstate_rec bmi bmi_r rf_ghype
                        rf_ehype rf_phype rf_pdiab rf_gdiab oegest_comb rdmeth_rec dbwt sex);
  where restatus in (1,2,3) and dplural = 1 and 12 <= mager <= 50
        and mracehisp in (1,2,3,4,5,6,7) and mbstate_rec in (1,2)
        and not (13.0 <= bmi <= 69.9 and bmi_r ne 9);

  /* new-onset hypertensive disorders; requires confirmed absence of chronic
     hypertension (as in 01) */
  if upcase(rf_phype) ne 'N' then htn_disorder = .;
  else if upcase(rf_ghype) = 'Y' or upcase(rf_ehype) = 'Y' then htn_disorder = 1;
  else if upcase(rf_ghype) = 'N' and upcase(rf_ehype) = 'N' then htn_disorder = 0;
  if upcase(rf_pdiab) = 'N' then do;   /* confirmed absence, as in 01 */
    if upcase(rf_gdiab) = 'Y' then gdm = 1;
    else if upcase(rf_gdiab) = 'N' then gdm = 0;
  end;
  if rdmeth_rec in (1,3) then primary_cs = (rdmeth_rec = 3);
  if oegest_comb not in (., 99) then ptb = (oegest_comb < 37);
run;

proc sql;
  create table mp1 as
  select a.*, r.L, r.M, r.S
  from mp0 as a left join aris_lms as r
       on upcase(a.sex) = r.sex and a.oegest_comb = r.ga;
quit;

data mp;
  set mp1;
  length pop $8;
  if nmiss(L, M, S) = 0 and dbwt not in (., 9999) then do;
    bw_z = ((dbwt / M)**L - 1) / (L * S);
    /* implausible birthweight for gestational age (|z| > 5): SGA/LGA missing, as in 01 */
    if abs(bw_z) <= 5 then do;
      sga  = (bw_z < -1.2815516);
      lga  = (bw_z >  1.2815516);
    end;
  end;
  pop = ifc(mracehisp = 4, 'Asian', 'NonAsian');
  output;
  if mracehisp = 1 then do; pop = 'White'; output; end;
  keep pop &outs6;
run;

title "Check: US-resident records excluded only for BMI (v2.1, all births: Asian 39,487; NonAsian 584,541)";
proc freq data=mp; tables pop / nocum; run;
title;

proc means data=mp noprint nway;
  class pop;
  var &outs6;
  output out=_m n= sum= / autoname;
run;

data miss(keep=pop outcome mc mn);
  set _m;
  length outcome $12;
  array nn{6} gdm_N htn_disorder_N primary_cs_N ptb_N sga_N lga_N;
  array ss{6} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum sga_Sum lga_Sum;
  do i = 1 to 6;
    outcome = scan("&outs6", i, ' ');
    mc = ss{i}; mn = nn{i} - ss{i};
    output;
  end;
run;

title "Records excluded for BMI with known outcome: cases (mc) and non-cases (mn)";
proc print data=miss noobs; format mc mn comma12.; run;
title;


/*==========================================================================
  Part A3. Recompute estimates under each scenario
==========================================================================*/
proc iml;
  use cells;
    read all var {outcome} into oc; read all var {pop} into pp;
    read all var {a1 a2 a3 a4 d1 d2 d3 d4} into CM;
  close cells;
  use miss;
    read all var {outcome} into mo; read all var {pop} into mpop;
    read all var {mc mn} into MM;
  close miss;

  /* metrics for one population from its 8 cells */
  start met(c);   /* returns a 1 x 11 row vector */
    a = c[1:4]; d = c[5:8];
    ncase = sum(a); nnon = sum(d); ntot = ncase + nnon;
    tp23 = a[2]+a[3]+a[4]; fp23 = d[2]+d[3]+d[4];
    tp25 = a[3]+a[4];      fp25 = d[3]+d[4];
    r = j(1, 11, .);
    r[1]  = a[2]/(a[2]+d[2]);             /* risk 23-<25          */
    r[2]  = a[3]/(a[3]+d[3]);             /* risk 25-<30          */
    r[3]  = tp23/ncase;                       /* sensitivity >=23     */
    r[4]  = d[1]/nnon;                       /* specificity >=23     */
    r[5]  = tp23/(tp23+fp23);             /* PPV >=23             */
    r[6]  = (tp23+fp23)/ntot;                /* flagged >=23         */
    r[7]  = tp25/ncase;                       /* sensitivity >=25     */
    r[8]  = (d[1]+d[2])/nnon;                /* specificity >=25     */
    r[9]  = tp25/(tp25+fp25);             /* PPV >=25             */
    r[10] = (tp25+fp25)/ntot;                /* flagged >=25         */
    r[11] = d[2]/a[2];                    /* non-cases per extra case, 25 -> 23 */
    return(r);
  finish;

  /* add missing-BMI cases to band bc and non-cases to band bn */
  start addm(c, m, bc, bn);
    x = c;
    x[bc]     = x[bc]     + m[1];
    x[4 + bn] = x[4 + bn] + m[2];
    return(x);
  finish;

  /* columns: Asian cases, Asian non-cases, comparator cases, comparator non-cases */
  ASG = {1 1 1 1,
       2 2 2 2,
       3 3 3 3,
       1 1 3 3,
       3 3 1 1,
       3 1 3 1,
       1 3 1 3};
  snames = {"A All <23", "B All 23-<25", "C All 25-<30",
            "D Asian <23, comparator 25-<30", "E Asian 25-<30, comparator <23",
            "F Cases 25-<30, non-cases <23", "G Cases <23, non-cases 25-<30"};

  mnames = {"01 RR Asian 23-<25 vs comp 23-<25",
            "02 RR Asian 23-<25 vs comp 25-<30",
            "03 Asian sensitivity >=23",
            "04 Asian specificity >=23",
            "05 Asian PPV >=23",
            "06 Asian flagged >=23",
            "07 Asian sensitivity >=25",
            "08 Asian flagged >=25",
            "09 Comp sensitivity >=25",
            "10 Comp specificity >=25",
            "11 Comp flagged >=25",
            "12 Asian sens >=23 minus >=25",
            "13 Asian >=23 minus comp >=25, sensitivity",
            "14 Asian >=23 minus comp >=25, flagged",
            "15 Asian non-cases per extra case"};
  isratio = {1,1,0,0,0,0,0,0,0,0,0,0,0,0,1};

  outcome  = "xxxxxxxxxxxx"; comp = "xxxxxxxx";
  scenario = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  metric   = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  baseline = 0; value = 0; change = 0; material = 0;
  create bmis var {outcome comp scenario metric baseline value change material};

  outs  = unique(oc);
  comps = {"NonAsian" "White"};
  do i = 1 to ncol(outs);
    o  = outs[i];
    cA = CM[loc(oc = o & pp   = "Asian"),];
    mA = MM[loc(mo = o & mpop = "Asian"),];
    do jc = 1 to 2;
      cmp = comps[jc];
      cC = CM[loc(oc = o & pp   = cmp),];
      mC = MM[loc(mo = o & mpop = cmp),];
      do t = 0 to nrow(ASG);
        if t = 0 then do; xA = cA; xC = cC; sn = "0 Complete case"; end;
        else do;
          xA = addm(cA, mA, ASG[t,1], ASG[t,2]);
          xC = addm(cC, mC, ASG[t,3], ASG[t,4]);
          sn = snames[t];
        end;
        eA = met(xA); eC = met(xC);
        v = (eA[1]/eC[1]) || (eA[1]/eC[2]) || 100#eA[,3:6] || 100#eA[7] ||
            100#eA[10] || 100#eC[7] || 100#eC[8] || 100#eC[10] ||
            100#(eA[3]-eA[7]) || 100#(eA[3]-eC[7]) || 100#(eA[6]-eC[10]) || eA[11];
        if t = 0 then base = v;
        chg = j(15, 1, 0); mat = j(15, 1, 0);
        do k = 1 to 15;
          if isratio[k] then do;
            chg[k] = 100*(v[k]/base[k] - 1);                 /* % relative change */
            mat[k] = (abs(chg[k]) > 10);
            if k <= 2 then mat[k] = mat[k] | ((v[k]-1)*(base[k]-1) < 0);
          end;
          else do;
            chg[k] = v[k] - base[k];                         /* percentage points */
            mat[k] = (abs(chg[k]) > 2);
          end;
        end;
        outcome = repeat(o, 15, 1); comp = repeat(cmp, 15, 1);
        scenario = repeat(sn, 15, 1); metric = mnames;
        baseline = base`; value = v`; change = chg; material = mat;
        append;
      end;
    end;
  end;
  close bmis;
quit;

data fig.missing_bmi_scenarios; set bmis; run;
proc export data=bmis outfile="&outdir/missing_bmi_scenarios.csv" dbms=csv replace; run;

/* summary: number of material changes per scenario */
proc means data=bmis(where=(scenario ne '0 Complete case')) noprint nway;
  class comp outcome scenario;
  var material;
  output out=msum(drop=_type_ _freq_) sum=n_material;
run;

title "Part A. Number of the 15 estimates with a material change, by scenario";
title2 "Material: ratio measures >10% relative change or RR crossing 1; percentages >2 points";
proc print data=msum noobs; by comp outcome; var scenario n_material; run;

title "Part A. Estimates with a material change (all scenarios)";
proc print data=bmis noobs;
  where material = 1;
  var comp outcome scenario metric baseline value change;
  format baseline value change 8.2;
run;

title "Part A. Key estimates under each scenario (non-Asian comparator)";
title2 "change = % relative change for ratio measures; percentage points otherwise";
proc print data=bmis noobs;
  where comp = 'NonAsian' and substr(metric,1,2) in ('01','02','03','06','12','13','14');
  by outcome notsorted;
  var scenario metric baseline value change material;
  format baseline value change 8.2;
run;
title;


/*==========================================================================
  Part B. Covariate missingness for the secondary adjusted models
==========================================================================*/
data cov / view=cov;
  set ana.analytic_sga(keep=asian raceeth lbo_rec meduc pay_rec smoke dmar year);
  length pop $8;
  m_parity    = not (1 <= lbo_rec <= 8);
  m_education = not (1 <= meduc  <= 8);
  m_payer     = not (1 <= pay_rec <= 4);
  m_smoking   = missing(smoke);
  m_any_cc    = max(m_parity, m_education, m_payer, m_smoking);  /* dropped in adjusted models */
  m_marital   = dmar not in (1,2);                               /* kept as 'not reported' level */
  pop = ifc(asian = 1, 'Asian', 'NonAsian');
  output;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;

proc means data=cov noprint nway;
  class pop;
  var m_parity m_education m_payer m_smoking m_any_cc m_marital;
  output out=covm(drop=_type_ rename=(_freq_=records)) mean=;
run;
data covm; set covm;
  array v{*} m_parity m_education m_payer m_smoking m_any_cc m_marital;
  do i = 1 to dim(v); v{i} = 100*v{i}; end; drop i;
run;

title "Part B. Missing covariates (%) by population";
title2 "m_any_cc: excluded from adjusted models; m_marital: retained as a 'not reported' category";
proc print data=covm noobs; format records comma12. m_parity--m_marital 6.2; run;

proc means data=cov noprint nway;
  class pop year;
  var m_marital;
  output out=marm(drop=_type_ rename=(_freq_=records)) mean=pct_not_reported;
run;
data marm; set marm; pct_not_reported = 100*pct_not_reported; run;

title "Part B. Marital status not reported (%) by population and year";
proc print data=marm noobs; format records comma12. pct_not_reported 6.2; run;
title;

/* exports */
proc export data=covm outfile="&outdir/covariate_missingness.csv" dbms=csv replace; run;
proc export data=marm outfile="&outdir/marital_not_reported_by_year.csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
