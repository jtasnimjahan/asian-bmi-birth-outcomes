/******************************************************************************
*** _knots.sas : primary spline knots, computed from the data (never typed in).
*** %getknots(ds) sets global macro variables k1-k5 to the 5th, 27.5th, 50th,
*** 72.5th and 95th percentiles of prepregnancy BMI in data set ds (all
*** records), the specification used in 03, 04, 07, 11 and 12.
******************************************************************************/
%macro getknots(ds);
  %global k1 k2 k3 k4 k5;
  proc univariate data=&ds noprint;
    var bmi;
    output out=_knots pctlpts=5 27.5 50 72.5 95 pctlpre=kq;
  run;
  data _null_;
    set _knots;
    call symputx('k1', kq5,    'G'); call symputx('k2', kq27_5, 'G');
    call symputx('k3', kq50,   'G'); call symputx('k4', kq72_5, 'G');
    call symputx('k5', kq95,   'G');
  run;
  %put NOTE: spline knots from &ds: &k1 &k2 &k3 &k4 &k5;
%mend getknots;
