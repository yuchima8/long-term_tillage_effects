# Binning Estimator for Conditional Low-Till Duration Effects on corn Yield (With Other Weather Controls)

## Design
- Outcome: log corn yield in bushels per acre (`log_y`).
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
1:                                  full_cleaned_panel     51439358 4408427
2: clean_controls_and_continuous_low_till_with_weather     27959120 4268210
3:                                   estimation_sample     25254122 3876630
   counties years low_till_observations mean_low_till_duration
      <int> <int>                 <int>                  <num>
1:      799    25                    NA                     NA
2:      797    25              15514929               8.839200
3:      797    25              14344510               9.002554

## Conditional Low-Till Duration Effects by Weather Bin
    weather_var weather_bin weather_median observations
         <char>      <char>          <num>        <int>
 1:     GDD_4_5         low     252.205527      8416986
 2:     GDD_4_5      middle     329.289823      8417755
 3:     GDD_4_5        high     433.578966      8419381
 4:     PPT_4_5         low     127.422580      8418407
 5:     PPT_4_5      middle     186.188683      8416817
 6:     PPT_4_5        high     252.103907      8418898
 7:     GDD_6_9         low    1338.246621      8418336
 8:     GDD_6_9      middle    1482.662483      8417853
 9:     GDD_6_9        high    1672.162314      8417933
10:     PPT_6_9         low     274.584773      8418947
11:     PPT_6_9      middle     365.845677      8416881
12:     PPT_6_9        high     483.077626      8418294
13:     EDD_6_9         low       2.695924      8418309
14:     EDD_6_9      middle       9.723996      8417918
15:     EDD_6_9        high      24.499970      8417895
    estimate_log_points_per_year    std_error pct_effect_per_year
                           <num>        <num>               <num>
 1:                  0.002843747 0.0004686036           0.2847794
 2:                  0.002027387 0.0003308781           0.2029444
 3:                  0.001860513 0.0003175324           0.1862244
 4:                  0.002270220 0.0003326840           0.2272799
 5:                  0.001840507 0.0003246198           0.1842202
 6:                  0.001615572 0.0003370571           0.1616878
 7:                  0.002809126 0.0004612656           0.2813075
 8:                  0.002018915 0.0003813460           0.2020955
 9:                  0.002059462 0.0003007864           0.2061584
10:                  0.003053020 0.0003061192           0.3057685
11:                  0.002281730 0.0003293638           0.2284335
12:                  0.001315197 0.0003168161           0.1316062
13:                  0.002088747 0.0004068397           0.2090930
14:                  0.001144802 0.0003372876           0.1145457
15:                  0.002553686 0.0002887606           0.2556950
    pct_effect_low_per_year pct_effect_high_per_year
                      <num>                    <num>
 1:              0.19271384                0.3769296
 2:              0.13798172                0.2679492
 3:              0.12389160                0.2485961
 4:              0.16194694                0.2926555
 5:              0.12049777                0.2479832
 6:              0.09553962                0.2278797
 7:              0.19068612                0.3720109
 8:              0.12722857                0.2770183
 9:              0.14710014                0.2652515
10:              0.24560370                0.3659694
11:              0.16375159                0.2931571
12:              0.06944786                0.1938032
13:              0.12921756                0.2890322
14:              0.04838350                0.1807517
15:              0.19896924                0.3124528

## Additive Other-Weather Control Terms
    weather_var focal_weather_source_var additive_control      estimate
         <char>                   <char>           <char>         <num>
 1:     GDD_4_5                  GDD_4_5          ppt_4_5 -1.906228e-04
 2:     GDD_4_5                  GDD_4_5          GDD_6_9  9.391028e-05
 3:     GDD_4_5                  GDD_4_5          ppt_6_9  1.457250e-05
 4:     GDD_4_5                  GDD_4_5          EDD_6_9 -9.326488e-03
 5:     PPT_4_5                  ppt_4_5          GDD_4_5  2.971052e-04
 6:     PPT_4_5                  ppt_4_5          GDD_6_9  9.322899e-05
 7:     PPT_4_5                  ppt_4_5          ppt_6_9  1.508141e-05
 8:     PPT_4_5                  ppt_4_5          EDD_6_9 -9.096136e-03
 9:     GDD_6_9                  GDD_6_9          GDD_4_5  2.943970e-04
10:     GDD_6_9                  GDD_6_9          ppt_4_5 -1.971894e-04
11:     GDD_6_9                  GDD_6_9          ppt_6_9  1.573275e-05
12:     GDD_6_9                  GDD_6_9          EDD_6_9 -9.240493e-03
13:     PPT_6_9                  ppt_6_9          GDD_4_5  2.575592e-04
14:     PPT_6_9                  ppt_6_9          ppt_4_5 -2.087545e-04
15:     PPT_6_9                  ppt_6_9          GDD_6_9  1.572916e-04
16:     PPT_6_9                  ppt_6_9          EDD_6_9 -9.172303e-03
17:     EDD_6_9                  EDD_6_9          GDD_4_5  3.036736e-04
18:     EDD_6_9                  EDD_6_9          ppt_4_5 -1.970418e-04
19:     EDD_6_9                  EDD_6_9          GDD_6_9  7.455976e-05
20:     EDD_6_9                  EDD_6_9          ppt_6_9  2.619005e-05
    weather_var focal_weather_source_var additive_control      estimate
       std_error        ci_low       ci_high
           <num>         <num>         <num>
 1: 1.423152e-05 -2.185166e-04 -1.627290e-04
 2: 3.636897e-05  2.262709e-05  1.651935e-04
 3: 1.118914e-05 -7.358212e-06  3.650322e-05
 4: 2.383271e-04 -9.793609e-03 -8.859367e-03
 5: 4.413251e-05  2.106055e-04  3.836050e-04
 6: 3.639006e-05  2.190447e-05  1.645535e-04
 7: 1.094423e-05 -6.369278e-06  3.653210e-05
 8: 2.367386e-04 -9.560143e-03 -8.632128e-03
 9: 4.574085e-05  2.047450e-04  3.840491e-04
10: 1.403114e-05 -2.246905e-04 -1.696884e-04
11: 1.114840e-05 -6.118113e-06  3.758361e-05
12: 2.603964e-04 -9.750870e-03 -8.730116e-03
13: 4.299200e-05  1.732948e-04  3.418235e-04
14: 1.422160e-05 -2.366288e-04 -1.808801e-04
15: 3.664190e-05  8.547346e-05  2.291097e-04
16: 2.312898e-04 -9.625631e-03 -8.718975e-03
17: 4.537561e-05  2.147374e-04  3.926098e-04
18: 1.432871e-05 -2.251261e-04 -1.689576e-04
19: 3.936828e-05 -2.602073e-06  1.517216e-04
20: 1.102573e-05  4.579621e-06  4.780048e-05
       std_error        ci_low       ci_high

## Model Summaries
### GDD_4_5
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                         0.02042617 0.00427835   4.774312 2.1521e-06
bin_high                           0.04851790 0.00845631   5.737481 1.3731e-08
duration_years_low                 0.00284375 0.00046860   6.068556 2.0093e-09
duration_years_middle              0.00202739 0.00033088   6.127293 1.4150e-09
duration_years_high                0.00186051 0.00031753   5.859284 6.8445e-09
weather_c_low                      0.00027578 0.00006064   4.548097 6.2709e-06
weather_c_middle                   0.00007647 0.00008599   0.889261 3.7414e-01
weather_c_high                     0.00035803 0.00006944   5.155633 3.2039e-07
duration_years_x_weather_c_low    -0.00001129 0.00000539  -2.094578 3.6529e-02
duration_years_x_weather_c_middle  0.00000252 0.00000729   0.345679 7.2968e-01
duration_years_x_weather_c_high    0.00000514 0.00000336   1.528626 1.2676e-01
ppt_4_5                           -0.00019062 0.00001423 -13.394404  < 2.2e-16
GDD_6_9                            0.00009391 0.00003637   2.582154 9.9991e-03
ppt_6_9                            0.00001457 0.00001119   1.302379 1.9317e-01
EDD_6_9                           -0.00932649 0.00023833 -39.133142  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                     
weather_c_high                    ***
duration_years_x_weather_c_low    *  
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high      
ppt_4_5                           ***
GDD_6_9                           ** 
ppt_6_9                              
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.4322     Adj. R2: 0.686967
               Within R2: 0.188175

### PPT_4_5
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                        -0.00031124 0.00255290  -0.121917 9.0300e-01
bin_high                          -0.02089980 0.00296862  -7.040241 4.1998e-12
duration_years_low                 0.00227022 0.00033268   6.823953 1.7741e-11
duration_years_middle              0.00184051 0.00032462   5.669732 2.0115e-08
duration_years_high                0.00161557 0.00033706   4.793170 1.9645e-06
weather_c_low                      0.00027021 0.00008972   3.011829 2.6803e-03
weather_c_middle                  -0.00034390 0.00011672  -2.946313 3.3113e-03
weather_c_high                    -0.00028527 0.00003738  -7.630680 6.7893e-14
duration_years_x_weather_c_low    -0.00002198 0.00000796  -2.761869 5.8818e-03
duration_years_x_weather_c_middle -0.00000634 0.00001007  -0.629276 5.2935e-01
duration_years_x_weather_c_high    0.00000733 0.00000302   2.428197 1.5398e-02
GDD_4_5                            0.00029711 0.00004413   6.732117 3.2333e-11
GDD_6_9                            0.00009323 0.00003639   2.561936 1.0595e-02
ppt_6_9                            0.00001508 0.00001094   1.378024 1.6859e-01
EDD_6_9                           -0.00909614 0.00023674 -38.422692  < 2.2e-16
                                     
bin_middle                           
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ** 
weather_c_middle                  ** 
weather_c_high                    ***
duration_years_x_weather_c_low    ** 
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high   *  
GDD_4_5                           ***
GDD_6_9                           *  
ppt_6_9                              
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.43015     Adj. R2: 0.687863
                Within R2: 0.190498

### GDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error   t value   Pr(>|t|)
bin_middle                         0.01471747 0.00561899   2.61924 8.9832e-03
bin_high                           0.03281075 0.01309568   2.50546 1.2431e-02
duration_years_low                 0.00280913 0.00046127   6.09004 1.7680e-09
duration_years_middle              0.00201892 0.00038135   5.29418 1.5541e-07
duration_years_high                0.00205946 0.00030079   6.84693 1.5251e-11
weather_c_low                      0.00007588 0.00004065   1.86648 6.2347e-02
weather_c_middle                   0.00012289 0.00005776   2.12761 3.3682e-02
weather_c_high                     0.00007675 0.00006053   1.26785 2.0523e-01
duration_years_x_weather_c_low    -0.00001073 0.00000310  -3.46023 5.6892e-04
duration_years_x_weather_c_middle -0.00001043 0.00000409  -2.54924 1.0986e-02
duration_years_x_weather_c_high    0.00000527 0.00000226   2.33664 1.9709e-02
GDD_4_5                            0.00029440 0.00004574   6.43620 2.1336e-10
ppt_4_5                           -0.00019719 0.00001403 -14.05370  < 2.2e-16
ppt_6_9                            0.00001573 0.00001115   1.41121 1.5858e-01
EDD_6_9                           -0.00924049 0.00026040 -35.48625  < 2.2e-16
                                     
bin_middle                        ** 
bin_high                          *  
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     .  
weather_c_middle                  *  
weather_c_high                       
duration_years_x_weather_c_low    ***
duration_years_x_weather_c_middle *  
duration_years_x_weather_c_high   *  
GDD_4_5                           ***
ppt_4_5                           ***
ppt_6_9                              
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.4326     Adj. R2: 0.686792
               Within R2: 0.187719

### PPT_6_9
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error   t value   Pr(>|t|)
bin_middle                         0.02160482 0.00277164   7.79496 2.0516e-14
bin_high                           0.03043243 0.00304463   9.99544  < 2.2e-16
duration_years_low                 0.00305302 0.00030612   9.97330  < 2.2e-16
duration_years_middle              0.00228173 0.00032936   6.92769 8.9314e-12
duration_years_high                0.00131520 0.00031682   4.15129 3.6688e-05
weather_c_low                      0.00018147 0.00005976   3.03640 2.4736e-03
weather_c_middle                   0.00021601 0.00006421   3.36422 8.0496e-04
weather_c_high                    -0.00023026 0.00002590  -8.88867  < 2.2e-16
duration_years_x_weather_c_low    -0.00001137 0.00000535  -2.12553 3.3855e-02
duration_years_x_weather_c_middle -0.00001139 0.00000587  -1.93840 5.2934e-02
duration_years_x_weather_c_high    0.00000335 0.00000199   1.68310 9.2755e-02
GDD_4_5                            0.00025756 0.00004299   5.99086 3.1809e-09
ppt_4_5                           -0.00020875 0.00001422 -14.67869  < 2.2e-16
GDD_6_9                            0.00015729 0.00003664   4.29267 1.9868e-05
EDD_6_9                           -0.00917230 0.00023129 -39.65720  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ** 
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low    *  
duration_years_x_weather_c_middle .  
duration_years_x_weather_c_high   .  
GDD_4_5                           ***
ppt_4_5                           ***
GDD_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.42385     Adj. R2: 0.690608
                Within R2: 0.197617

### EDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                   Estimate Std. Error   t value   Pr(>|t|)    
bin_middle                        -0.066831   0.004725 -14.14537  < 2.2e-16 ***
bin_high                          -0.192831   0.008793 -21.93066  < 2.2e-16 ***
duration_years_low                 0.002089   0.000407   5.13408 3.5803e-07 ***
duration_years_middle              0.001145   0.000337   3.39414 7.2307e-04 ***
duration_years_high                0.002554   0.000289   8.84361  < 2.2e-16 ***
weather_c_low                     -0.011910   0.001248  -9.53986  < 2.2e-16 ***
weather_c_middle                  -0.007746   0.000842  -9.20125  < 2.2e-16 ***
weather_c_high                    -0.010534   0.000351 -30.02078  < 2.2e-16 ***
duration_years_x_weather_c_low    -0.000248   0.000094  -2.64640 8.2986e-03 ** 
duration_years_x_weather_c_middle -0.000126   0.000059  -2.14962 3.1891e-02 *  
duration_years_x_weather_c_high    0.000131   0.000023   5.73045 1.4289e-08 ***
GDD_4_5                            0.000304   0.000045   6.69244 4.1816e-11 ***
ppt_4_5                           -0.000197   0.000014 -13.75154  < 2.2e-16 ***
GDD_6_9                            0.000075   0.000039   1.89390 5.8606e-02 .  
ppt_6_9                            0.000026   0.000011   2.37536 1.7772e-02 *  
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.42764     Adj. R2: 0.688958
                Within R2: 0.193337


