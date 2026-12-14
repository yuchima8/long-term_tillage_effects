# 20-60-20 Binning Estimator for Conditional Low-Till Duration Effects on corn Yield (With Other Weather Controls)

## Design
- Outcome: log corn yield in bushels per acre (`log_y`).
- Treatment: continuous low-till duration in years (`low_till_duration`).
- Control/reference duration: clean conventional-till observations with no prior low-till exposure (`till == 0` and `till_1_count == 0`).
- Low-till observations: current low-till in an uninterrupted low-till spell (`till == 1` and `till_1_count == till_1_streak`).
- Excluded years: none..
- Focal weather moderator: one of `GDD_4_5`, `PPT_4_5`, `GDD_6_9`, `PPT_6_9`, or `EDD_6_9`, depending on the panel.
- Additive weather controls: the other four weather variables enter linearly outside the bins in each panel.
- Full weather sample: no focal-weather trimming is applied before constructing 20-60-20 weather bins and fitting the estimator.
- Pooled estimator: each focal weather moderator is split into low/middle/high bins using the bottom 20%, middle 60%, and top 20% of the full focal-weather sample.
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
 1:     GDD_4_5         low     238.786453      6314290
 2:     GDD_4_5      middle     329.309082     12626100
 3:     GDD_4_5        high     453.996089      6313732
 4:     PPT_4_5         low     117.394398      6314787
 5:     PPT_4_5      middle     186.188683     12626124
 6:     PPT_4_5        high     266.695802      6313211
 7:     GDD_6_9         low    1311.383689      6314047
 8:     GDD_6_9      middle    1482.662483     12626992
 9:     GDD_6_9        high    1706.749962      6313083
10:     PPT_6_9         low     259.732320      6314043
11:     PPT_6_9      middle     365.845677     12626449
12:     PPT_6_9        high     511.140614      6313630
13:     EDD_6_9         low       1.981402      6312257
14:     EDD_6_9      middle       9.723979     12627248
15:     EDD_6_9        high      28.438816      6314617
    estimate_log_points_per_year    std_error pct_effect_per_year
                           <num>        <num>               <num>
 1:                  0.003137112 0.0004721666           0.3142038
 2:                  0.002042386 0.0003309350           0.2044473
 3:                  0.001873578 0.0003296800           0.1875334
 4:                  0.002386600 0.0003568305           0.2389451
 5:                  0.001916778 0.0003068065           0.1918616
 6:                  0.001273220 0.0003493696           0.1274031
 7:                  0.003159292 0.0004780793           0.3164288
 8:                  0.001967506 0.0003729524           0.1969442
 9:                  0.002192519 0.0003124420           0.2194924
10:                  0.003202351 0.0003172495           0.3207484
11:                  0.002150595 0.0003088339           0.2152909
12:                  0.001348034 0.0003219591           0.1348943
13:                  0.002365089 0.0004293317           0.2367888
14:                  0.001223085 0.0003289595           0.1223834
15:                  0.003014868 0.0003308500           0.3019418
    pct_effect_low_per_year pct_effect_high_per_year
                      <num>                    <num>
 1:              0.22141131                0.4070822
 2:              0.13947247                0.2694642
 3:              0.12281587                0.2522928
 4:              0.16886367                0.3090755
 5:              0.13163030                0.2521292
 6:              0.05886289                0.1959903
 7:              0.22247274                0.4104729
 8:              0.12372837                0.2702136
 9:              0.15813818                0.2808843
10:              0.25838748                0.3831482
11:              0.15464752                0.2759710
12:              0.07172510                0.1981033
13:              0.15247603                0.3211726
14:              0.05784920                0.1869591
15:              0.23692046                0.3670053

## Additive Other-Weather Control Terms
    weather_var focal_weather_source_var additive_control      estimate
         <char>                   <char>           <char>         <num>
 1:     GDD_4_5                  GDD_4_5          ppt_4_5 -1.915271e-04
 2:     GDD_4_5                  GDD_4_5          GDD_6_9  9.438054e-05
 3:     GDD_4_5                  GDD_4_5          ppt_6_9  1.541286e-05
 4:     GDD_4_5                  GDD_4_5          EDD_6_9 -9.322076e-03
 5:     PPT_4_5                  ppt_4_5          GDD_4_5  3.013063e-04
 6:     PPT_4_5                  ppt_4_5          GDD_6_9  9.240208e-05
 7:     PPT_4_5                  ppt_4_5          ppt_6_9  1.399918e-05
 8:     PPT_4_5                  ppt_4_5          EDD_6_9 -9.107033e-03
 9:     GDD_6_9                  GDD_6_9          GDD_4_5  3.001881e-04
10:     GDD_6_9                  GDD_6_9          ppt_4_5 -1.996751e-04
11:     GDD_6_9                  GDD_6_9          ppt_6_9  1.425404e-05
12:     GDD_6_9                  GDD_6_9          EDD_6_9 -9.336719e-03
13:     PPT_6_9                  ppt_6_9          GDD_4_5  2.544739e-04
14:     PPT_6_9                  ppt_6_9          ppt_4_5 -2.108111e-04
15:     PPT_6_9                  ppt_6_9          GDD_6_9  1.562071e-04
16:     PPT_6_9                  ppt_6_9          EDD_6_9 -9.172915e-03
17:     EDD_6_9                  EDD_6_9          GDD_4_5  2.991923e-04
18:     EDD_6_9                  EDD_6_9          ppt_4_5 -2.010609e-04
19:     EDD_6_9                  EDD_6_9          GDD_6_9  5.746298e-05
20:     EDD_6_9                  EDD_6_9          ppt_6_9  3.108347e-05
    weather_var focal_weather_source_var additive_control      estimate
       std_error        ci_low       ci_high
           <num>         <num>         <num>
 1: 1.402410e-05 -2.190143e-04 -1.640399e-04
 2: 3.626634e-05  2.329852e-05  1.654626e-04
 3: 1.120596e-05 -6.550823e-06  3.737655e-05
 4: 2.385450e-04 -9.789624e-03 -8.854528e-03
 5: 4.392533e-05  2.152127e-04  3.874000e-04
 6: 3.650733e-05  2.084771e-05  1.639564e-04
 7: 1.094026e-05 -7.443741e-06  3.544210e-05
 8: 2.371627e-04 -9.571872e-03 -8.642194e-03
 9: 4.586479e-05  2.102931e-04  3.900831e-04
10: 1.429259e-05 -2.276886e-04 -1.716616e-04
11: 1.122201e-05 -7.741100e-06  3.624919e-05
12: 2.619898e-04 -9.850220e-03 -8.823219e-03
13: 4.270307e-05  1.707759e-04  3.381720e-04
14: 1.433065e-05 -2.388992e-04 -1.827230e-04
15: 3.665898e-05  8.435551e-05  2.280587e-04
16: 2.324163e-04 -9.628451e-03 -8.717379e-03
17: 4.551119e-05  2.099904e-04  3.883943e-04
18: 1.435062e-05 -2.291882e-04 -1.729337e-04
19: 3.883906e-05 -1.866158e-05  1.335875e-04
20: 1.092533e-05  9.669824e-06  5.249711e-05
       std_error        ci_low       ci_high

## Model Summaries
### GDD_4_5
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                         0.02637578 0.00470800   5.602334 2.9292e-08
bin_high                           0.06408770 0.01010684   6.341021 3.8544e-10
duration_years_low                 0.00313711 0.00047217   6.644079 5.7112e-11
duration_years_middle              0.00204239 0.00033094   6.171561 1.0843e-09
duration_years_high                0.00187358 0.00032968   5.683020 1.8669e-08
weather_c_low                      0.00017992 0.00006677   2.694742 7.1953e-03
weather_c_middle                   0.00015674 0.00006016   2.605506 9.3481e-03
weather_c_high                     0.00029765 0.00007810   3.811227 1.4913e-04
duration_years_x_weather_c_low    -0.00000347 0.00000604  -0.574867 5.6555e-01
duration_years_x_weather_c_middle -0.00000441 0.00000505  -0.873114 3.8287e-01
duration_years_x_weather_c_high    0.00000916 0.00000430   2.129836 3.3496e-02
ppt_4_5                           -0.00019153 0.00001402 -13.656997  < 2.2e-16
GDD_6_9                            0.00009438 0.00003627   2.602428 9.4316e-03
ppt_6_9                            0.00001541 0.00001121   1.375416 1.6940e-01
EDD_6_9                           -0.00932208 0.00023854 -39.078901  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ** 
weather_c_middle                  ** 
weather_c_high                    ***
duration_years_x_weather_c_low       
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high   *  
ppt_4_5                           ***
GDD_6_9                           ** 
ppt_6_9                              
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.43206     Adj. R2: 0.687028
                Within R2: 0.188333

### PPT_4_5
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                        -0.00029364 0.00285927  -0.102698 9.1823e-01
bin_high                          -0.01920049 0.00352647  -5.444669 6.9504e-08
duration_years_low                 0.00238660 0.00035683   6.688330 4.2942e-11
duration_years_middle              0.00191678 0.00030681   6.247514 6.8407e-10
duration_years_high                0.00127322 0.00034937   3.644336 2.8577e-04
weather_c_low                      0.00030954 0.00010526   2.940866 3.3694e-03
weather_c_middle                  -0.00035321 0.00007017  -5.033273 5.9860e-07
weather_c_high                    -0.00035524 0.00004181  -8.496910  < 2.2e-16
duration_years_x_weather_c_low    -0.00002743 0.00001019  -2.690810 7.2799e-03
duration_years_x_weather_c_middle  0.00000293 0.00000542   0.540301 5.8914e-01
duration_years_x_weather_c_high    0.00001483 0.00000342   4.340222 1.6100e-05
GDD_4_5                            0.00030131 0.00004393   6.859513 1.4036e-11
GDD_6_9                            0.00009240 0.00003651   2.531055 1.1567e-02
ppt_6_9                            0.00001400 0.00001094   1.279601 2.0106e-01
EDD_6_9                           -0.00910703 0.00023716 -38.399939  < 2.2e-16
                                     
bin_middle                           
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ** 
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low    ** 
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high   ***
GDD_4_5                           ***
GDD_6_9                           *  
ppt_6_9                              
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.42998     Adj. R2: 0.687937
                Within R2: 0.190689

### GDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error   t value   Pr(>|t|)
bin_middle                         0.01924216 0.00643532   2.99009 2.8763e-03
bin_high                           0.03938221 0.01564725   2.51688 1.2039e-02
duration_years_low                 0.00315929 0.00047808   6.60830 7.1836e-11
duration_years_middle              0.00196751 0.00037295   5.27549 1.7151e-07
duration_years_high                0.00219252 0.00031244   7.01736 4.9000e-12
weather_c_low                      0.00004865 0.00004219   1.15307 2.4923e-01
weather_c_middle                   0.00012761 0.00004417   2.88921 3.9687e-03
weather_c_high                     0.00016069 0.00007291   2.20410 2.7808e-02
duration_years_x_weather_c_low    -0.00001095 0.00000376  -2.91642 3.6419e-03
duration_years_x_weather_c_middle -0.00000377 0.00000237  -1.58669 1.1299e-01
duration_years_x_weather_c_high    0.00000368 0.00000290   1.27127 2.0401e-01
GDD_4_5                            0.00030019 0.00004586   6.54507 1.0747e-10
ppt_4_5                           -0.00019968 0.00001429 -13.97053  < 2.2e-16
ppt_6_9                            0.00001425 0.00001122   1.27019 2.0440e-01
EDD_6_9                           -0.00933672 0.00026199 -35.63771  < 2.2e-16
                                     
bin_middle                        ** 
bin_high                          *  
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                        
weather_c_middle                  ** 
weather_c_high                    *  
duration_years_x_weather_c_low    ** 
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high      
GDD_4_5                           ***
ppt_4_5                           ***
ppt_6_9                              
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.4323     Adj. R2: 0.686924
               Within R2: 0.188063

### PPT_6_9
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error   t value   Pr(>|t|)
bin_middle                         0.02548124 0.00314045   8.11388 1.8930e-15
bin_high                           0.03059575 0.00355850   8.59793  < 2.2e-16
duration_years_low                 0.00320235 0.00031725  10.09411  < 2.2e-16
duration_years_middle              0.00215059 0.00030883   6.96360 7.0284e-12
duration_years_high                0.00134803 0.00032196   4.18697 3.1480e-05
weather_c_low                      0.00013914 0.00007608   1.82893 6.7790e-02
weather_c_middle                   0.00022658 0.00003614   6.26970 5.9741e-10
weather_c_high                    -0.00026979 0.00002961  -9.11190  < 2.2e-16
duration_years_x_weather_c_low    -0.00001080 0.00000628  -1.71867 8.6070e-02
duration_years_x_weather_c_middle -0.00001253 0.00000319  -3.92833 9.3088e-05
duration_years_x_weather_c_high    0.00000446 0.00000226   1.97699 4.8394e-02
GDD_4_5                            0.00025447 0.00004270   5.95915 3.8313e-09
ppt_4_5                           -0.00021081 0.00001433 -14.71050  < 2.2e-16
GDD_6_9                            0.00015621 0.00003666   4.26109 2.2821e-05
EDD_6_9                           -0.00917291 0.00023242 -39.46761  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     .  
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low    .  
duration_years_x_weather_c_middle ***
duration_years_x_weather_c_high   *  
GDD_4_5                           ***
ppt_4_5                           ***
GDD_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.42353     Adj. R2: 0.690746
                Within R2: 0.197973

### EDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 24,743,270
Weights: size
Fixed-effects: OBJECTID: 3,365,778,  year: 25
Standard-errors: Clustered (FIPS) 
                                      Estimate Std. Error    t value   Pr(>|t|)
bin_middle                        -0.070577070   0.005020 -14.059835  < 2.2e-16
bin_high                          -0.230085416   0.010920 -21.070113  < 2.2e-16
duration_years_low                 0.002365089   0.000429   5.508769 4.9042e-08
duration_years_middle              0.001223085   0.000329   3.718043 2.1508e-04
duration_years_high                0.003014868   0.000331   9.112494  < 2.2e-16
weather_c_low                     -0.012194188   0.002424  -5.030975 6.0559e-07
weather_c_middle                  -0.007689174   0.000593 -12.969391  < 2.2e-16
weather_c_high                    -0.010819998   0.000369 -29.339551  < 2.2e-16
duration_years_x_weather_c_low    -0.000212216   0.000181  -1.173444 2.4097e-01
duration_years_x_weather_c_middle  0.000000373   0.000034   0.011060 9.9118e-01
duration_years_x_weather_c_high    0.000141993   0.000026   5.548489 3.9442e-08
GDD_4_5                            0.000299192   0.000046   6.574038 8.9394e-11
ppt_4_5                           -0.000201061   0.000014 -14.010609  < 2.2e-16
GDD_6_9                            0.000057463   0.000039   1.479515 1.3940e-01
ppt_6_9                            0.000031083   0.000011   2.845083 4.5559e-03
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low       
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high   ***
GDD_4_5                           ***
ppt_4_5                           ***
GDD_6_9                              
ppt_6_9                           ** 
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.427     Adj. R2: 0.689237
              Within R2: 0.194061


