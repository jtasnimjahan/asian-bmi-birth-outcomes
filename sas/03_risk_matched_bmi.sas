/******************************************************************************
*** 03_risk_matched_bmi.sas  (final method, December 2026)
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
*** Purpose : Risk-matched BMI. For each outcome, the BMI values at which
***           the unadjusted Asian BMI-risk curve intersects the
***           comparator's risk at BMI 25 and 30 kg/m2.
***
*** Method
***   1. Unadjusted logistic models with a restricted cubic spline for BMI
***      (5 knots at the 5th, 27.5th, 50th, 72.5th and 95th percentiles of
***      BMI in all records), fitted separately for Asian mothers and for
***      the comparator, on counts grouped by BMI to 0.1 kg/m2 (identical
***      estimates to record-level fits).
***   2. Common supported range: from the larger of the two populations'
***      1st BMI percentiles to the smaller of their 99th percentiles.
***      Intersections are searched only within this range, on a
***      0.1 kg/m2 grid, and located by linear interpolation between grid
***      points where (Asian risk - reference risk) changes sign.
***   3. All supported intersections are reported (up to 4), with their
***      direction. If the reference risk lies outside the range of the
***      Asian curve over the supported range, no intersection is reported
***      and the table states whether Asian risk is above or below the
***      reference throughout.
***   4. Uncertainty: 2,000 joint draws from the multivariate normal
***      sampling distributions of BOTH models' coefficients. In each draw
***      the Asian curve, the reference risk and the intersections are
***      recomputed. The 95% CI for the k-th intersection is the 2.5th and
***      97.5th percentiles of the k-th intersection among draws with at
***      least k intersections. The share of draws with no intersection
***      and with multiple intersections is reported.
***
*** Outcomes: GDM, hypertensive disorder, primary caesarean, preterm birth,
***   LGA, and SGA as a complementary outcome. SGA risk falls as BMI rises
***   in both populations, so a higher BMI cut-off does not "capture" SGA
***   risk. It is retained because the same cut-off decision applies to
***   fetal growth: its intersection (a downward crossing) shows the Asian
***   BMI at which Asian SGA risk falls to the comparator's level, or that
***   it stays above that level across the supported range. It is not
***   interpreted as a screening target.
***
*** Comparators: non-Asian mothers (primary); non-Hispanic White mothers
***   (sensitivity, as previously reported).
***
*** Changes from the earlier version (affect previously reported values):
***   - search range: common supported range of both populations, not the
***     Asian 1st-99th percentile alone;
***   - all sign changes reported with direction, located by interpolation,
***     instead of the first grid point where Asian risk >= reference;
***   - 2,000 draws instead of 1,000; LGA and SGA added;
***   - models fitted on BMI-grouped counts (same estimates).
***
*** Produces: risk_matched_bmi.csv (for Table 3 and Figure 2), and the log
***           03_risk_matched_bmi.log in the output folder
*** Software: SAS 9.4 (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";               /* SAS datasets (from 01)              */

/* Population (set by 10_population_definition_sensitivity.sas for its
   sensitivity runs; defaults give the primary analysis):
     rmb_in   input data set
     rmb_comp condition a non-Asian record must meet to be in the comparator
     rmb_tag  suffix for this run's log and CSV                              */
%if not %symexist(rmb_in)   %then %do; %let rmb_in   = ana.analytic_sga; %end;
%if not %symexist(rmb_comp) %then %do; %let rmb_comp = 1;                %end;
%if not %symexist(rmb_tag)  %then %do; %let rmb_tag  = ;                 %end;

%let outs  = gdm htn_disorder primary_cs ptb lga sga;
%let nsim  = 2000;
%let seed  = 20261215;
%let kmax  = 4;                          /* max intersections stored        */

/* keep the full log for this run */
proc printto log="&outdir/03_risk_matched_bmi&rmb_tag..log" new; run;
%put NOTE: population: &rmb_in, comparator condition: &rmb_comp;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;


/*============================================================================
  1. Knots (all records)
============================================================================*/
proc univariate data=&rmb_in noprint;
  var bmi;
  output out=_k pctlpts=5 27.5 50 72.5 95 pctlpre=k;
run;
data _null_;
  set _k;
  call symputx('k1', k5);    call symputx('k2', k27_5); call symputx('k3', k50);
  call symputx('k4', k72_5); call symputx('k5', k95);
run;
%put NOTE: knots &k1 &k2 &k3 &k4 &k5;


/*============================================================================
  2. Counts by population and BMI (0.1 units); support by population
============================================================================*/
data v / view=v;
  set &rmb_in(keep=asian anyasian raceeth bmi &outs);
  length pop $8;
  bmi10 = round(bmi*10);
  if asian = 1 then do; pop = 'Asian'; output; end;
  else if (&rmb_comp) then do; pop = 'NonAsian'; output; end;
  if raceeth = 'NHWhite' then do; pop = 'White'; output; end;
run;

proc means data=v noprint nway;
  class pop bmi10;
  var &outs;
  output out=agg(drop=_type_) n= sum= / autoname;
run;

proc sql;
  create table tot as select pop, sum(_freq_) as tot from agg group by pop;
quit;

data supp(keep=pop lo10 hi10);
  merge agg(keep=pop bmi10 _freq_) tot;
  by pop;
  retain cum lo10 hi10;
  if first.pop then do; cum = 0; lo10 = .; hi10 = .; end;
  cum + _freq_;
  if lo10 = . and cum >= 0.01*tot then lo10 = bmi10;
  if hi10 = . and cum >= 0.99*tot then hi10 = bmi10;
  if last.pop then output;
run;

title "BMI support by population (1st to 99th percentile, x10)";
proc print data=supp noobs; run;
title;

data long(keep=outcome pop bmi n events s1-s4);
  set agg;
  length outcome $12;
  array nn{6} gdm_N htn_disorder_N primary_cs_N ptb_N lga_N sga_N;
  array ss{6} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum lga_Sum sga_Sum;
  array t{5} _temporary_ (&k1 &k2 &k3 &k4 &k5);
  array s{4} s1-s4;
  bmi = bmi10/10;
  s1 = bmi;
  do j = 1 to 3;
    s{j+1} = ( max(bmi-t{j},0)**3
             - max(bmi-t{4},0)**3 * (t{5}-t{j}) / (t{5}-t{4})
             + max(bmi-t{5},0)**3 * (t{4}-t{j}) / (t{5}-t{4}) ) / (t{5}-t{1})**2;
  end;
  do i = 1 to 6;
    outcome = scan("&outs", i, ' ');
    n = nn{i}; events = ss{i};
    if n > 0 then output;
  end;
run;

proc sort data=long; by outcome pop; run;


/*============================================================================
  3. Population-specific spline models
============================================================================*/
proc logistic data=long outest=est covout noprint;
  by outcome pop;
  model events/n = s1-s4;
run;


/*============================================================================
  4. Intersections and simulation
============================================================================*/
proc iml;
  use est;
    read all var {outcome} into eo; read all var {pop} into ep;
    read all var {_TYPE_}  into et;
    read all var {Intercept s1 s2 s3 s4} into EB;
  close est;
  use supp;
    read all var {pop} into sp; read all var {lo10 hi10} into SR;
  close supp;

  kn = {&k1 &k2 &k3 &k4 &k5};
  K  = &kmax;
  nsim = &nsim;
  call randseed(&seed);

  /* design matrix (intercept + spline basis) for a column of BMI values */
  start basis(b, kn);
    X = j(nrow(b), 5, 1);
    X[,2] = b;
    do jj = 1 to 3;
      X[,jj+2] = ( ((b-kn[jj])<>0)##3
                 - ((b-kn[4])<>0)##3 # (kn[5]-kn[jj]) / (kn[5]-kn[4])
                 + ((b-kn[5])<>0)##3 # (kn[4]-kn[jj]) / (kn[5]-kn[4]) )
                 / (kn[5]-kn[1])##2;
    end;
    return(X);
  finish;

  /* intersections of curve p with reference r on grid b:
     returns 1 x (1+2K): number, BMI of each, direction (+1 up, -1 down) */
  start xings(p, r, b, K);
    d = p - r;
    z = loc(d = 0);
    if ncol(z) > 0 then d[z] = 1e-15;
    n = nrow(d);
    out = j(1, 1 + 2*K, .);
    out[1] = 0;
    idx = loc(d[1:n-1] # d[2:n] < 0);
    if ncol(idx) = 0 then return(out);
    out[1] = ncol(idx);
    do q = 1 to min(ncol(idx), K);
      i = idx[q];
      out[1+q]   = b[i] + (b[i+1]-b[i]) * d[i] / (d[i] - d[i+1]);
      out[1+K+q] = sign(d[i+1]);
    end;
    return(out);
  finish;

  /* output template */
  outcome = "xxxxxxxxxxxx"; comparator = "xxxxxxxx";
  status  = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  direction = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx";
  ref_bmi = 0; ref_risk = 0; supp_lo = 0; supp_hi = 0;
  asian_min = 0; asian_max = 0; n_int = 0; int_no = 0;
  bmi_int = 0; lo = 0; hi = 0;
  pct_draws_k = 0; pct_draws_none = 0; pct_draws_multi = 0;
  create rmb var {outcome comparator ref_bmi ref_risk supp_lo supp_hi
                  asian_min asian_max n_int status int_no bmi_int lo hi
                  direction pct_draws_k pct_draws_none pct_draws_multi};

  outs  = {"gdm" "htn_disorder" "primary_cs" "ptb" "lga" "sga"};
  comps = {"NonAsian" "White"};
  refs  = {25 30};

  do io = 1 to ncol(outs);
    do jc = 1 to ncol(comps);
      o = outs[io]; c = comps[jc];

      ra = loc(eo = o & ep = "Asian"); rc = loc(eo = o & ep = c);
      ta = et[ra]; tc = et[rc];
      bA = EB[ra[loc(ta = "PARMS")], ];  VA = EB[ra[loc(ta = "COV")], ];
      bC = EB[rc[loc(tc = "PARMS")], ];  VC = EB[rc[loc(tc = "COV")], ];

      sA = SR[loc(sp = "Asian"), ]; sC = SR[loc(sp = c), ];
      lo10 = max(sA[1], sC[1]); hi10 = min(sA[2], sC[2]);
      b  = T(do(lo10, hi10, 1)) / 10;
      X  = basis(b, kn);

      DA = randnormal(nsim, bA, VA);
      DC = randnormal(nsim, bC, VC);

      pA = logistic(X * bA`);

      do jr = 1 to ncol(refs);
        xr = basis(refs[jr], kn);
        rref = logistic(xr * bC`);
        pt = xings(pA, rref, b, K);

        /* simulation: both curves vary jointly */
        SIM = j(nsim, 1 + 2*K, .);
        do dd = 1 to nsim;
          SIM[dd,] = xings(logistic(X * DA[dd,]`), logistic(xr * DC[dd,]`), b, K);
        end;

        outcome = o; comparator = c; ref_bmi = refs[jr];
        ref_risk  = 100*rref;
        supp_lo   = lo10/10; supp_hi = hi10/10;
        asian_min = 100*min(pA); asian_max = 100*max(pA);
        n_int     = pt[1];
        pct_draws_none  = 100 * sum(SIM[,1] = 0)  / nsim;
        pct_draws_multi = 100 * sum(SIM[,1] >= 2) / nsim;

        if n_int = 0 then do;
          if min(pA) > rref then status = "No supported intersection: Asian risk above reference throughout";
          else                status = "No supported intersection: Asian risk below reference throughout";
          int_no = 0; bmi_int = .; lo = .; hi = .; direction = "Not applicable";
          pct_draws_k = 100 - pct_draws_none;
          append;
        end;
        else do;
          if n_int = 1 then status = "One supported intersection";
          else              status = "Multiple supported intersections";
          do q = 1 to min(n_int, K);
            int_no  = q;
            bmi_int = pt[1+q];
            if pt[1+K+q] > 0 then direction = "Asian risk rises above reference";
            else                  direction = "Asian risk falls below reference";
            ix = loc(SIM[,1] >= q);
            pct_draws_k = 100 * ncol(ix) / nsim;
            if ncol(ix) >= 40 then do;
              call qntl(qq, SIM[ix, 1+q], {0.025 0.975});
              lo = qq[1]; hi = qq[2];
            end;
            else do; lo = .; hi = .; end;
            append;
          end;
        end;
      end;
    end;
  end;
  close rmb;
quit;


/*============================================================================
  5. Results
============================================================================*/
title "Risk-matched BMI: Asian BMI at which Asian risk equals the comparator's risk at BMI 25 and 30";
title2 "Common supported BMI range; all intersections; 95% CI from &nsim joint draws of both models";
proc print data=rmb noobs;
  by outcome notsorted;
  var comparator ref_bmi ref_risk supp_lo supp_hi asian_min asian_max n_int status
      int_no bmi_int lo hi direction pct_draws_k pct_draws_none pct_draws_multi;
  format ref_risk asian_min asian_max 6.2 supp_lo supp_hi bmi_int lo hi 5.1
         pct_draws_k pct_draws_none pct_draws_multi 5.1;
run;
title;

proc export data=rmb outfile="&outdir/risk_matched_bmi&rmb_tag..csv" dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
