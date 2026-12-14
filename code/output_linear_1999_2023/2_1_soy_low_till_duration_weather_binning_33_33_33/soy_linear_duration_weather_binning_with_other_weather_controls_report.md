# Binning Estimator for Conditional Low-Till Duration Effects on soy Yield (With Other Weather Controls)

## Design
- Outcome: log soy yield in bushels per acre (`log_y`).
- Treatment: continuous low-till duration in years (`low_till_duration`).
- Control/reference duration: clean conventional-till observations with no prior low-till exposure (`till == 0` and `till_1_count == 0`).
- Low-till observations: current low-till in an uninterrupted low-till spell (`till == 1` and `till_1_count == till_1_streak`).
- Excluded years: none..
- Focal weather moderator: one of `GDD_4_5`, `PPT_4_5`, `GDD_6_9`, `PPT_6_9`, or `EDD_6_9`, depending on the panel.
- Additive weather controls: the other four weather variables enter linearly outside the bins in each panel.
- Full weather sample: no focal-weather trimming is applied before constructing tercile bins and fitting the estimator.
- Pooled estimator: each focal weather moderator is split into low/middle/high tercile bins using the full focal-weather sample.
- Model specification: control-group bin intercept dummies, bin-specific low-till duration effects, bin-specific focal-weather slopes, bin-specific duration-by-focal-weather interactions, and additive controls for the other weather variables.
- Fixed effects: field and year.
- Standard errors clustered by `FIPS`.
- Weights: field size.
- Visualization note: the bottom histogram band shows only the middle 95% of the focal-weather distribution (2.5th-97.5th percentiles) to keep extreme tails from dominating the plot scale.

## Interpretation
- `estimate_log_points_per_year` is the conditional marginal effect of one additional year of continuous low-till duration at the median focal-weather value within that bin.
- `pct_effect_per_year` converts that log-point estimate to percent using `100 * (exp(estimate) - 1)`.
- `additive_control_terms` reports the linear control coefficients for the non-focal weather variables included outside the bins.

## Sample Counts
                                                sample observations  fields
                                                <char>        <int>   <int>
1:                                  full_cleaned_panel     46328839 4257538
2: clean_controls_and_continuous_low_till_with_weather     24670407 4026179
3:                                   estimation_sample     22384762 3652029
   counties years low_till_observations mean_low_till_duration
      <int> <int>                 <int>                  <num>
1:      800    25                    NA                     NA
2:      797    25              13402958               9.583684
3:      797    25              12474660               9.756102

## Conditional Low-Till Duration Effects by Weather Bin
    weather_var weather_bin weather_median observations
         <char>      <char>          <num>        <int>
 1:     GDD_4_5         low     261.256064      7461445
 2:     GDD_4_5      middle     346.358091      7461367
 3:     GDD_4_5        high     451.008040      7461950
 4:     PPT_4_5         low     128.641773      7460659
 5:     PPT_4_5      middle     192.504091      7463505
 6:     PPT_4_5        high     262.261802      7460598
 7:     GDD_6_9         low    1353.094268      7461974
 8:     GDD_6_9      middle    1514.410987      7462360
 9:     GDD_6_9        high    1714.437937      7460428
10:     PPT_6_9         low     272.796724      7461323
11:     PPT_6_9      middle     362.952737      7461611
12:     PPT_6_9        high     477.592241      7461828
13:     EDD_6_9         low       3.039677      7462250
14:     EDD_6_9      middle      11.039869      7460680
15:     EDD_6_9        high      27.069011      7461832
    estimate_log_points_per_year    std_error pct_effect_per_year
                           <num>        <num>               <num>
 1:                 0.0010583320 0.0002775243          0.10588923
 2:                 0.0009373721 0.0002006520          0.09378115
 3:                 0.0025299823 0.0002351375          0.25331854
 4:                 0.0017761027 0.0002529712          0.17776809
 5:                 0.0016904539 0.0002282326          0.16918835
 6:                 0.0013066060 0.0002446541          0.13074600
 7:                 0.0002748807 0.0003601746          0.02749185
 8:                 0.0005987313 0.0002136658          0.05989106
 9:                 0.0033462387 0.0002327080          0.33518436
10:                 0.0022651559 0.0002385570          0.22677233
11:                 0.0021056478 0.0002237771          0.21078662
12:                 0.0012541720 0.0002263299          0.12549588
13:                 0.0010487939 0.0002653731          0.10493441
14:                 0.0013830646 0.0002331312          0.13840215
15:                 0.0026470435 0.0002117148          0.26505500
    pct_effect_low_per_year pct_effect_high_per_year
                      <num>                    <num>
 1:              0.05145168               0.16035639
 2:              0.05442422               0.13315357
 3:              0.20712548               0.29953289
 4:              0.12810990               0.22745091
 5:              0.12438911               0.21400764
 6:              0.08274261               0.17877242
 7:             -0.04309686               0.09813041
 8:              0.01799625               0.10180341
 9:              0.28943114               0.38095846
10:              0.17992009               0.27364649
11:              0.16684349               0.25474903
12:              0.08108939               0.16992207
13:              0.05288024               0.15701566
14:              0.09265566               0.18416956
15:              0.22345755               0.30666972

## Additive Other-Weather Control Terms
    weather_var focal_weather_source_var additive_control      estimate
         <char>                   <char>           <char>         <num>
 1:     GDD_4_5                  GDD_4_5          ppt_4_5 -1.152741e-04
 2:     GDD_4_5                  GDD_4_5          GDD_6_9  2.684406e-05
 3:     GDD_4_5                  GDD_4_5          ppt_6_9  9.759859e-05
 4:     GDD_4_5                  GDD_4_5          EDD_6_9 -5.924904e-03
 5:     PPT_4_5                  ppt_4_5          GDD_4_5  5.853553e-04
 6:     PPT_4_5                  ppt_4_5          GDD_6_9  1.981580e-05
 7:     PPT_4_5                  ppt_4_5          ppt_6_9  9.953740e-05
 8:     PPT_4_5                  ppt_4_5          EDD_6_9 -5.660552e-03
 9:     GDD_6_9                  GDD_6_9          GDD_4_5  4.992085e-04
10:     GDD_6_9                  GDD_6_9          ppt_4_5 -1.126090e-04
11:     GDD_6_9                  GDD_6_9          ppt_6_9  9.602446e-05
12:     GDD_6_9                  GDD_6_9          EDD_6_9 -5.196977e-03
13:     PPT_6_9                  ppt_6_9          GDD_4_5  5.300422e-04
14:     PPT_6_9                  ppt_6_9          ppt_4_5 -1.107573e-04
15:     PPT_6_9                  ppt_6_9          GDD_6_9  1.002439e-04
16:     PPT_6_9                  ppt_6_9          EDD_6_9 -5.681609e-03
17:     EDD_6_9                  EDD_6_9          GDD_4_5  5.606908e-04
18:     EDD_6_9                  EDD_6_9          ppt_4_5 -1.155474e-04
19:     EDD_6_9                  EDD_6_9          GDD_6_9  7.538958e-05
20:     EDD_6_9                  EDD_6_9          ppt_6_9  9.530844e-05
    weather_var focal_weather_source_var additive_control      estimate
       std_error        ci_low       ci_high
           <num>         <num>         <num>
 1: 1.526190e-05 -1.451875e-04 -8.536080e-05
 2: 2.803629e-05 -2.810708e-05  8.179519e-05
 3: 1.027618e-05  7.745727e-05  1.177399e-04
 4: 1.466120e-04 -6.212263e-03 -5.637544e-03
 5: 3.699063e-05  5.128536e-04  6.578569e-04
 6: 2.765045e-05 -3.437908e-05  7.401068e-05
 7: 1.057992e-05  7.880075e-05  1.202740e-04
 8: 1.497274e-04 -5.954017e-03 -5.367086e-03
 9: 3.673909e-05  4.271999e-04  5.712171e-04
10: 1.327637e-05 -1.386307e-04 -8.658732e-05
11: 1.018930e-05  7.605343e-05  1.159955e-04
12: 1.486857e-04 -5.488401e-03 -4.905553e-03
13: 3.730831e-05  4.569179e-04  6.031665e-04
14: 1.383833e-05 -1.378805e-04 -8.363422e-05
15: 2.931795e-05  4.278073e-05  1.577071e-04
16: 1.377174e-04 -5.951535e-03 -5.411682e-03
17: 3.974197e-05  4.827966e-04  6.385851e-04
18: 1.374666e-05 -1.424909e-04 -8.860399e-05
19: 2.524034e-05  2.591851e-05  1.248607e-04
20: 1.032293e-05  7.507549e-05  1.155414e-04
       std_error        ci_low       ci_high

## Model Summaries
### GDD_4_5
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                         0.04583828 0.00394676  11.614147  < 2.2e-16
bin_high                           0.09888381 0.00723830  13.661199  < 2.2e-16
duration_years_low                 0.00105833 0.00027752   3.813476 1.4786e-04
duration_years_middle              0.00093737 0.00020065   4.671631 3.5194e-06
duration_years_high                0.00252998 0.00023514  10.759585  < 2.2e-16
weather_c_low                      0.00044874 0.00006794   6.604483 7.3836e-11
weather_c_middle                   0.00046830 0.00008104   5.778464 1.0899e-08
weather_c_high                     0.00039398 0.00004441   8.870956  < 2.2e-16
duration_years_x_weather_c_low     0.00000189 0.00000527   0.358641 7.1996e-01
duration_years_x_weather_c_middle  0.00001332 0.00000575   2.315038 2.0870e-02
duration_years_x_weather_c_high    0.00003332 0.00000239  13.952460  < 2.2e-16
ppt_4_5                           -0.00011527 0.00001526  -7.553065 1.1922e-13
GDD_6_9                            0.00002684 0.00002804   0.957475 3.3862e-01
ppt_6_9                            0.00009760 0.00001028   9.497552  < 2.2e-16
EDD_6_9                           -0.00592490 0.00014661 -40.412134  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low       
duration_years_x_weather_c_middle *  
duration_years_x_weather_c_high   ***
ppt_4_5                           ***
GDD_6_9                              
ppt_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26637     Adj. R2: 0.686346
                Within R2: 0.139982

### PPT_4_5
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                        -0.00345052 0.00281748  -1.224683 2.2106e-01
bin_high                          -0.01097916 0.00313836  -3.498379 4.9465e-04
duration_years_low                 0.00177610 0.00025297   7.020968 4.8008e-12
duration_years_middle              0.00169045 0.00022823   7.406717 3.3694e-13
duration_years_high                0.00130661 0.00024465   5.340625 1.2165e-07
weather_c_low                      0.00028688 0.00006115   4.691546 3.2021e-06
weather_c_middle                  -0.00013165 0.00011893  -1.106941 2.6866e-01
weather_c_high                    -0.00021820 0.00004026  -5.420227 7.9428e-08
duration_years_x_weather_c_low    -0.00001856 0.00000468  -3.968561 7.8987e-05
duration_years_x_weather_c_middle -0.00000536 0.00000916  -0.585400 5.5845e-01
duration_years_x_weather_c_high    0.00000390 0.00000296   1.317513 1.8805e-01
GDD_4_5                            0.00058536 0.00003699  15.824418  < 2.2e-16
GDD_6_9                            0.00001982 0.00002765   0.716654 4.7380e-01
ppt_6_9                            0.00009954 0.00001058   9.408141  < 2.2e-16
EDD_6_9                           -0.00566055 0.00014973 -37.805707  < 2.2e-16
                                     
bin_middle                           
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                     
weather_c_high                    ***
duration_years_x_weather_c_low    ***
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high      
GDD_4_5                           ***
GDD_6_9                              
ppt_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26698     Adj. R2: 0.686045
                Within R2: 0.139155

### GDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                         0.00250119 0.00522077   0.479084 6.3201e-01
bin_high                          -0.03163610 0.01061014  -2.981685 2.9560e-03
duration_years_low                 0.00027488 0.00036017   0.763187 4.4558e-01
duration_years_middle              0.00059873 0.00021367   2.802186 5.2018e-03
duration_years_high                0.00334624 0.00023271  14.379558  < 2.2e-16
weather_c_low                      0.00015986 0.00003230   4.949127 9.1402e-07
weather_c_middle                  -0.00010159 0.00004553  -2.231255 2.5948e-02
weather_c_high                    -0.00010884 0.00004028  -2.702280 7.0364e-03
duration_years_x_weather_c_low    -0.00000207 0.00000304  -0.680096 4.9665e-01
duration_years_x_weather_c_middle  0.00000311 0.00000277   1.124572 2.6112e-01
duration_years_x_weather_c_high    0.00001419 0.00000174   8.133498 1.6416e-15
GDD_4_5                            0.00049921 0.00003674  13.587939  < 2.2e-16
ppt_4_5                           -0.00011261 0.00001328  -8.481913  < 2.2e-16
ppt_6_9                            0.00009602 0.00001019   9.424048  < 2.2e-16
EDD_6_9                           -0.00519698 0.00014869 -34.952770  < 2.2e-16
                                     
bin_middle                           
bin_high                          ** 
duration_years_low                   
duration_years_middle             ** 
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  *  
weather_c_high                    ** 
duration_years_x_weather_c_low       
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high   ***
GDD_4_5                           ***
ppt_4_5                           ***
ppt_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26314     Adj. R2: 0.687948
                Within R2: 0.144372

### PPT_6_9
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                         0.02486300 0.00255920   9.715131  < 2.2e-16
bin_high                           0.04051730 0.00340596  11.896004  < 2.2e-16
duration_years_low                 0.00226516 0.00023856   9.495241  < 2.2e-16
duration_years_middle              0.00210565 0.00022378   9.409576  < 2.2e-16
duration_years_high                0.00125417 0.00022633   5.541344 4.1086e-08
weather_c_low                      0.00035731 0.00005587   6.395114 2.7640e-10
weather_c_middle                   0.00017015 0.00006294   2.703221 7.0167e-03
weather_c_high                    -0.00008715 0.00002112  -4.126213 4.0850e-05
duration_years_x_weather_c_low     0.00000745 0.00000391   1.903361 5.7362e-02
duration_years_x_weather_c_middle -0.00000464 0.00000488  -0.951074 3.4186e-01
duration_years_x_weather_c_high    0.00000117 0.00000166   0.703332 4.8206e-01
GDD_4_5                            0.00053004 0.00003731  14.207082  < 2.2e-16
ppt_4_5                           -0.00011076 0.00001384  -8.003666 4.3791e-15
GDD_6_9                            0.00010024 0.00002932   3.419199 6.6072e-04
EDD_6_9                           -0.00568161 0.00013772 -41.255562  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  ** 
weather_c_high                    ***
duration_years_x_weather_c_low    .  
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high      
GDD_4_5                           ***
ppt_4_5                           ***
GDD_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26129     Adj. R2: 0.688859
                Within R2: 0.146872

### EDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                   Estimate Std. Error    t value   Pr(>|t|)
bin_middle                        -0.065415   0.005057 -12.934320  < 2.2e-16
bin_high                          -0.164404   0.008759 -18.769223  < 2.2e-16
duration_years_low                 0.001049   0.000265   3.952149 8.4491e-05
duration_years_middle              0.001383   0.000233   5.932560 4.4841e-09
duration_years_high                0.002647   0.000212  12.502875  < 2.2e-16
weather_c_low                     -0.007220   0.001447  -4.988530 7.5064e-07
weather_c_middle                  -0.005526   0.000743  -7.440121 2.6621e-13
weather_c_high                    -0.006645   0.000218 -30.468762  < 2.2e-16
duration_years_x_weather_c_low    -0.000317   0.000081  -3.907236 1.0147e-04
duration_years_x_weather_c_middle  0.000014   0.000051   0.276932 7.8191e-01
duration_years_x_weather_c_high    0.000098   0.000011   8.713462  < 2.2e-16
GDD_4_5                            0.000561   0.000040  14.108280  < 2.2e-16
ppt_4_5                           -0.000116   0.000014  -8.405493  < 2.2e-16
GDD_6_9                            0.000075   0.000025   2.986868 2.9069e-03
ppt_6_9                            0.000095   0.000010   9.232692  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low    ***
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high   ***
GDD_4_5                           ***
ppt_4_5                           ***
GDD_6_9                           ** 
ppt_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26565     Adj. R2: 0.686704
                Within R2: 0.140963


