/******************************************************************************
*** 11_spline_robustness.sas
***
*** Project : Does a BMI cut-off of 23 kg/m2 identify higher-risk Asian
***           mothers? Risk and classification performance for maternal and
***           perinatal outcomes in a US population-based cross-sectional
***           study, 2016-2023 (NVSS natality public-use files)
***
*** Purpose : Robustness of the risk-matched BMI (03_risk_matched_bmi.sas,
***           which stays the primary analysis and is not changed here).
***             A  Search grid: primary model (5 knots), intersections on a
***                0.01 kg/m2 grid instead of 0.1. For outcomes with no
***                intersection, the closest approach of the two curves
***                (smallest |Asian risk - reference risk|) shows whether a
***                touching (tangential) crossing could have been missed.
***             B  Knots: 3, 4 and 6 knots at Harrell's recommended
***                percentiles, 0.1 grid (point estimates).
***             C  Simulation stability: primary model, 10,000 joint draws
***                with a different seed, compared with 03 (2,000 draws).
***           Same population, outcomes, comparators (non-Asian, White),
***           reference BMIs (25, 30) and common supported BMI range as 03.
*** Input   : ana.analytic_sga (from 01)
*** Produces: spline_robustness.csv, spline_stability.csv,
***           11_spline_robustness.log
*** Software: SAS 9.4M5 or later (SAS/STAT, SAS/IML)
******************************************************************************/

options nocenter ls=200 ps=max;

/* Paths: set once in 00_run_all.sas, or replace the placeholders below to
   run this script on its own */
%if not %symexist(datadir) %then %do; %let datadir = /path/to/your/data;   %end;
%if not %symexist(outdir)  %then %do; %let outdir  = /path/to/your/output; %end;
libname ana "&datadir";

proc printto log="&outdir/11_spline_robustness.log" new; run;
%put NOTE: Run started %sysfunc(datetime(), datetime20.), SAS &sysvlong;

/* start from an empty WORK library (data sets and views only; compiled
   macros are kept), so nothing left by an earlier script in the same session
   can collide with, or be mistaken for, this script's own work files */
proc datasets lib=work kill nolist memtype=(data view); quit;


%let outs  = gdm htn_disorder primary_cs ptb lga sga;
%let nsim  = 10000;
%let seed  = 20261218;      /* differs from 03 (20261215) */

/*--------------------------------------------------------------------------
  1. Counts by population and BMI (0.1 units: BMI is recorded to one
     decimal, so the grouped binomial likelihood equals the record-level
     likelihood) and the common supported range, as in 03
--------------------------------------------------------------------------*/
data v / view=v;
  set ana.analytic_sga(keep=asian raceeth bmi &outs);
  length pop $8;
  bmi10 = round(bmi*10);
  pop = ifc(asian = 1, 'Asian', 'NonAsian');
  output;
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

data base(keep=outcome pop bmi n events);
  set agg;
  length outcome $12;
  array nn{6} gdm_N htn_disorder_N primary_cs_N ptb_N lga_N sga_N;
  array ss{6} gdm_Sum htn_disorder_Sum primary_cs_Sum ptb_Sum lga_Sum sga_Sum;
  bmi = bmi10/10;
  do i = 1 to 6;
    outcome = scan("&outs", i, ' ');
    n = nn{i}; events = ss{i};
    if n > 0 then output;
  end;
run;

/*--------------------------------------------------------------------------
  2. Knots and models for k = 3, 4, 5, 6 (Harrell's percentiles; k = 5 is
     the primary specification in 03)
--------------------------------------------------------------------------*/
%macro fitk(k, pcts);
  proc univariate data=ana.analytic_sga noprint;
    var bmi;
    output out=_k&k pctlpts=&pcts pctlpre=q;
  run;
  data _k&k; set _k&k; array q{*} q:; length knots $80;
    knots = catx(' ', of q{*}); call symputx("kn&k", knots, 'G');
  run;
  %put NOTE: &k knots: &&kn&k;

  data long&k;
    set base;
    array t{&k} _temporary_ (&&kn&k);
    array s{%eval(&k-1)} s1-s%eval(&k-1);
    s1 = bmi;
    do j = 1 to &k - 2;
      s{j+1} = ( max(bmi-t{j},0)**3
               - max(bmi-t{&k-1},0)**3 * (t{&k}-t{j}) / (t{&k}-t{&k-1})
               + max(bmi-t{&k},0)**3 * (t{&k-1}-t{j}) / (t{&k}-t{&k-1}) )
               / (t{&k}-t{1})**2;
    end;
    drop j;
  run;
  proc sort data=long&k; by outcome pop; run;

  proc logistic data=long&k outest=est&k(keep=outcome pop _type_ _name_ intercept s1-s%eval(&k-1))
                covout noprint;
    by outcome pop;
    model events/n = s1-s%eval(&k-1);
  run;
%mend fitk;

%fitk(3, 10 50 90)
%fitk(4, 5 35 65 95)
%fitk(5, 5 27.5 50 72.5 95)
%fitk(6, 5 23 41 59 77 95)

/*--------------------------------------------------------------------------
  3. Intersections: grid A (0.01, k = 5), B (0.1, k = 3, 4, 6);
     simulation C (k = 5, 0.1 grid, &nsim draws)
--------------------------------------------------------------------------*/
%macro xing(k, step, sim, outds);
proc iml;
  use est&k;
    read all var {outcome} into eo; read all var {pop} into ep;
    read all var {_TYPE_}  into et;
    vn = "Intercept" || ("s1":"s%eval(&k-1)");
    read all var vn into EB;
  close est&k;
  use supp; read all var {pop} into sp; read all var {lo10 hi10} into SR; close supp;

  kn = {&&kn&k};
  nk = ncol(kn);
  K  = 4;
  call randseed(&seed);

  start basis(b, kn);
    nk = ncol(kn);
    X = j(nrow(b), nk, 1);
    X[,2] = b;
    do jj = 1 to nk - 2;
      X[,jj+2] = ( ((b-kn[jj])<>0)##3
                 - ((b-kn[nk-1])<>0)##3 # (kn[nk]-kn[jj]) / (kn[nk]-kn[nk-1])
                 + ((b-kn[nk])<>0)##3 # (kn[nk-1]-kn[jj]) / (kn[nk]-kn[nk-1]) )
                 / (kn[nk]-kn[1])##2;
    end;
    return(X);
  finish;

  start xings(p, r, b, K);
    d = p - r;
    z = loc(d = 0);
    if ncol(z) > 0 then d[z] = 1e-15;
    n = nrow(d);
    out = j(1, 1 + K, .);
    out[1] = 0;
    idx = loc(d[1:n-1] # d[2:n] < 0);
    if ncol(idx) = 0 then return(out);
    out[1] = ncol(idx);
    do q = 1 to min(ncol(idx), K);
      i = idx[q];
      out[1+q] = b[i] + (b[i+1]-b[i]) * d[i] / (d[i] - d[i+1]);
    end;
    return(out);
  finish;

  spec = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"; outcome = "xxxxxxxxxxxx"; comparator = "xxxxxxxx";
  ref_bmi = 0; n_int = 0; int1 = 0; int2 = 0; int3 = 0; int4 = 0;
  closest_pts = 0; closest_bmi = 0;
  lo1 = 0; hi1 = 0; lo2 = 0; hi2 = 0; lo3 = 0; hi3 = 0; lo4 = 0; hi4 = 0;
  pct_ge1 = 0; pct_ge2 = 0; pct_ge3 = 0; pct_ge4 = 0;
  pct_none = 0; pct_one = 0; pct_multi = 0; pct_gtK = 0;
  create &outds var {spec outcome comparator ref_bmi n_int int1 int2 int3 int4
                     closest_pts closest_bmi lo1 hi1 lo2 hi2 lo3 hi3 lo4 hi4
                     pct_ge1 pct_ge2 pct_ge3 pct_ge4 pct_none pct_one pct_multi pct_gtK};

  outs  = {"gdm" "htn_disorder" "primary_cs" "ptb" "lga" "sga"};
  comps = {"NonAsian" "White"};
  refs  = {25 30};
  %if &sim %then %do; spec = "&k knots, grid &step, &nsim draws"; %end;
  %else %do;         spec = "&k knots, grid &step"; %end;

  do io = 1 to ncol(outs);
    do jc = 1 to ncol(comps);
      o = outs[io]; c = comps[jc];
      ra = loc(eo = o & ep = "Asian"); rc = loc(eo = o & ep = c);
      ta = et[ra]; tc = et[rc];
      bA = EB[ra[loc(ta = "PARMS")], ];  VA = EB[ra[loc(ta = "COV")], ];
      bC = EB[rc[loc(tc = "PARMS")], ];  VC = EB[rc[loc(tc = "COV")], ];
      sA = SR[loc(sp = "Asian"), ]; sC = SR[loc(sp = c), ];
      lo10 = max(sA[1], sC[1]); hi10 = min(sA[2], sC[2]);
      b  = T(do(lo10/10, hi10/10, &step));
      X  = basis(b, kn);
      pA = logistic(X * bA`);
      if &sim then do;
        DA = randnormal(&nsim, bA, VA);
        DC = randnormal(&nsim, bC, VC);
      end;
      do jr = 1 to ncol(refs);
        xr = basis(refs[jr], kn);
        rref = logistic(xr * bC`);
        pt = xings(pA, rref, b, K);
        outcome = o; comparator = c; ref_bmi = refs[jr];
        n_int = pt[1]; int1 = pt[2]; int2 = pt[3]; int3 = pt[4]; int4 = pt[5];
        if n_int > K then print "WARNING: more than 4 intersections; only the first 4 are stored" o c;
        dd = abs(pA - rref); m = dd[><];
        im = loc(dd = m);
        closest_pts = 100*m; closest_bmi = b[im[1]];
        LH = j(4, 2, .); PG = j(4, 1, .);
        pct_none = .; pct_one = .; pct_multi = .; pct_gtK = .;
        if &sim then do;
          S = j(&nsim, 1 + K, .);
          do s_ = 1 to &nsim;
            S[s_,] = xings(logistic(X * DA[s_,]`), logistic(xr * DC[s_,]`), b, K);
          end;
          pct_none  = 100 * sum(S[,1] = 0)  / &nsim;
          pct_one   = 100 * sum(S[,1] = 1)  / &nsim;
          pct_multi = 100 * sum(S[,1] >= 2) / &nsim;
          pct_gtK   = 100 * sum(S[,1] > K)  / &nsim;
          /* every intersection q: share of draws with at least q intersections,
             and the 2.5th-97.5th percentiles of the q-th among those draws */
          do q = 1 to K;
            ix = loc(S[,1] >= q);
            PG[q] = 100 * ncol(ix) / &nsim;
            if ncol(ix) >= 40 then do;
              call qntl(qq, S[ix, 1+q], {0.025 0.975}); LH[q,] = qq`;
            end;
          end;
        end;
        lo1 = LH[1,1]; hi1 = LH[1,2]; lo2 = LH[2,1]; hi2 = LH[2,2];
        lo3 = LH[3,1]; hi3 = LH[3,2]; lo4 = LH[4,1]; hi4 = LH[4,2];
        pct_ge1 = PG[1]; pct_ge2 = PG[2]; pct_ge3 = PG[3]; pct_ge4 = PG[4];
        append;
      end;
    end;
  end;
  close &outds;
quit;
%mend xing;

%xing(5, 0.01, 0, rA)
%xing(3, 0.1,  0, rB3)
%xing(4, 0.1,  0, rB4)
%xing(6, 0.1,  0, rB6)
%xing(5, 0.1,  0, rB5)
%xing(5, 0.1,  1, rC)

data robust;
  set rB5 rA rB3 rB4 rB6;
run;

title "Spline robustness: first intersection (int1), second (int2) and closest approach";
title2 "(closest_pts = smallest |Asian - reference| risk in % points; near 0 with n_int = 0 would mean a possible touching crossing)";
proc print data=robust noobs;
  by spec notsorted;
  var outcome comparator ref_bmi n_int int1 int2 int3 int4 closest_pts closest_bmi;
  format int1 int2 int3 int4 closest_bmi 6.2 closest_pts 7.3;
run;

title "Simulation stability: primary model, &nsim draws, seed &seed (compare with 03: 2,000 draws)";
proc print data=rC noobs;
  var outcome comparator ref_bmi n_int int1 lo1 hi1 int2 lo2 hi2 int3 int4
      pct_ge1 pct_ge2 pct_ge3 pct_ge4 pct_none pct_one pct_multi pct_gtK;
  format int1-int4 lo1 hi1 lo2 hi2 6.2 pct_: 6.2;
run;
title;

proc export data=robust outfile="&outdir/spline_robustness.csv" dbms=csv replace; run;
proc export data=rC     outfile="&outdir/spline_stability.csv"  dbms=csv replace; run;

%put NOTE: Run finished %sysfunc(datetime(), datetime20.);
proc printto; run;
