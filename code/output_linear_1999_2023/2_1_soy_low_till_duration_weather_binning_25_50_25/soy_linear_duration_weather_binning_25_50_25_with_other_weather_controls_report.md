# 20-60-20 Binning Estimator for Conditional Low-Till Duration Effects on soybean yield (With Other Weather Controls)

## Design
- Outcome: log soybean yield in bushels per acre (`log_y`).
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
 1:     GDD_4_5         low     246.339402      5596534
 2:     GDD_4_5      middle     346.358091     11191204
 3:     GDD_4_5        high     470.791684      5597024
 4:     PPT_4_5         low     118.041053      5596357
 5:     PPT_4_5      middle     192.504091     11192243
 6:     PPT_4_5        high     278.901778      5596162
 7:     GDD_6_9         low    1321.096990      5596870
 8:     GDD_6_9      middle    1514.410987     11191915
 9:     GDD_6_9        high    1745.379131      5595977
10:     PPT_6_9         low     259.386225      5596213
11:     PPT_6_9      middle     362.952737     11191516
12:     PPT_6_9        high     506.116932      5597033
13:     EDD_6_9         low       2.251076      5595770
14:     EDD_6_9      middle      11.039869     11193037
15:     EDD_6_9        high      31.404840      5595955
    estimate_log_points_per_year    std_error pct_effect_per_year
                           <num>        <num>               <num>
 1:                 0.0016060029 0.0002886223          0.16072932
 2:                 0.0008097357 0.0001938701          0.08100636
 3:                 0.0031928015 0.0002436461          0.31979040
 4:                 0.0018341735 0.0002631615          0.18358566
 5:                 0.0016435967 0.0002135501          0.16449481
 6:                 0.0012214795 0.0002596550          0.12222258
 7:                 0.0002685765 0.0004004367          0.02686126
 8:                 0.0006714593 0.0001979081          0.06716848
 9:                 0.0037667299 0.0002524283          0.37738329
10:                 0.0021494051 0.0002679513          0.21517168
11:                 0.0020147686 0.0002083654          0.20167996
12:                 0.0011220188 0.0002424108          0.11226485
13:                 0.0013434283 0.0002948187          0.13443311
14:                 0.0010609952 0.0002074071          0.10615582
15:                 0.0034906961 0.0002436632          0.34967957
    pct_effect_low_per_year pct_effect_high_per_year
                      <num>                    <num>
 1:              0.10408445                0.2174063
 2:              0.04298426                0.1190429
 3:              0.27189449                0.3677092
 4:              0.13192464                0.2352733
 5:              0.12257892                0.2064283
 6:              0.07128096                0.1731901
 7:             -0.05161461                0.1053987
 8:              0.02835997                0.1059920
 9:              0.32773293                0.4270582
10:              0.16255403                0.2678170
11:              0.16076634                0.2426103
12:              0.06471028                0.1598420
13:              0.07658768                0.1923120
14:              0.06546915                0.1468590
15:              0.30176602                0.3976160

## Additive Other-Weather Control Terms
    weather_var focal_weather_source_var additive_control      estimate
         <char>                   <char>           <char>         <num>
 1:     GDD_4_5                  GDD_4_5          ppt_4_5 -1.178090e-04
 2:     GDD_4_5                  GDD_4_5          GDD_6_9  2.988423e-05
 3:     GDD_4_5                  GDD_4_5          ppt_6_9  9.697326e-05
 4:     GDD_4_5                  GDD_4_5          EDD_6_9 -5.940966e-03
 5:     PPT_4_5                  ppt_4_5          GDD_4_5  5.842782e-04
 6:     PPT_4_5                  ppt_4_5          GDD_6_9  2.016928e-05
 7:     PPT_4_5                  ppt_4_5          ppt_6_9  9.931960e-05
 8:     PPT_4_5                  ppt_4_5          EDD_6_9 -5.665632e-03
 9:     GDD_6_9                  GDD_6_9          GDD_4_5  5.001606e-04
10:     GDD_6_9                  GDD_6_9          ppt_4_5 -1.154588e-04
11:     GDD_6_9                  GDD_6_9          ppt_6_9  9.529487e-05
12:     GDD_6_9                  GDD_6_9          EDD_6_9 -5.269191e-03
13:     PPT_6_9                  ppt_6_9          GDD_4_5  5.295772e-04
14:     PPT_6_9                  ppt_6_9          ppt_4_5 -1.095712e-04
15:     PPT_6_9                  ppt_6_9          GDD_6_9  9.944138e-05
16:     PPT_6_9                  ppt_6_9          EDD_6_9 -5.671399e-03
17:     EDD_6_9                  EDD_6_9          GDD_4_5  5.664395e-04
18:     EDD_6_9                  EDD_6_9          ppt_4_5 -1.145821e-04
19:     EDD_6_9                  EDD_6_9          GDD_6_9  7.269091e-05
20:     EDD_6_9                  EDD_6_9          ppt_6_9  9.598843e-05
    weather_var focal_weather_source_var additive_control      estimate
       std_error        ci_low       ci_high
           <num>         <num>         <num>
 1: 1.525166e-05 -1.477022e-04 -8.791571e-05
 2: 2.790462e-05 -2.480881e-05  8.457728e-05
 3: 1.025564e-05  7.687220e-05  1.170743e-04
 4: 1.452462e-04 -6.225648e-03 -5.656283e-03
 5: 3.675276e-05  5.122428e-04  6.563136e-04
 6: 2.751947e-05 -3.376889e-05  7.410744e-05
 7: 1.059498e-05  7.855344e-05  1.200858e-04
 8: 1.498038e-04 -5.959247e-03 -5.372016e-03
 9: 3.594767e-05  4.297032e-04  5.706181e-04
10: 1.344745e-05 -1.418158e-04 -8.910181e-05
11: 1.026889e-05  7.516784e-05  1.154219e-04
12: 1.485843e-04 -5.560416e-03 -4.977966e-03
13: 3.732688e-05  4.564165e-04  6.027379e-04
14: 1.395007e-05 -1.369134e-04 -8.222907e-05
15: 2.926692e-05  4.207822e-05  1.568045e-04
16: 1.361411e-04 -5.938236e-03 -5.404563e-03
17: 4.039484e-05  4.872656e-04  6.456134e-04
18: 1.370914e-05 -1.414520e-04 -8.771220e-05
19: 2.536020e-05  2.298492e-05  1.223969e-04
20: 1.033924e-05  7.572352e-05  1.162533e-04
       std_error        ci_low       ci_high

## Model Summaries
### GDD_4_5
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error   t value   Pr(>|t|)
bin_middle                         0.05940384 0.00415046  14.31260  < 2.2e-16
bin_high                           0.11988487 0.00814490  14.71901  < 2.2e-16
duration_years_low                 0.00160600 0.00028862   5.56438 3.6194e-08
duration_years_middle              0.00080974 0.00019387   4.17669 3.2921e-05
duration_years_high                0.00319280 0.00024365  13.10426  < 2.2e-16
weather_c_low                      0.00033265 0.00007288   4.56412 5.8265e-06
weather_c_middle                   0.00052873 0.00005312   9.95362  < 2.2e-16
weather_c_high                     0.00039747 0.00004749   8.36920 2.6758e-16
duration_years_x_weather_c_low     0.00002207 0.00000620   3.55958 3.9397e-04
duration_years_x_weather_c_middle  0.00000834 0.00000328   2.54055 1.1261e-02
duration_years_x_weather_c_high    0.00003332 0.00000315  10.58306  < 2.2e-16
ppt_4_5                           -0.00011781 0.00001525  -7.72434 3.4596e-14
GDD_6_9                            0.00002988 0.00002790   1.07094 2.8453e-01
ppt_6_9                            0.00009697 0.00001026   9.45560  < 2.2e-16
EDD_6_9                           -0.00594097 0.00014525 -40.90274  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low    ***
duration_years_x_weather_c_middle *  
duration_years_x_weather_c_high   ***
ppt_4_5                           ***
GDD_6_9                              
ppt_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26581     Adj. R2: 0.686625
                Within R2: 0.140745

### PPT_4_5
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                         0.00019507 0.00274009   0.071190 9.4326e-01
bin_high                          -0.01235191 0.00347241  -3.557162 3.9755e-04
duration_years_low                 0.00183417 0.00026316   6.969765 6.7694e-12
duration_years_middle              0.00164360 0.00021355   7.696539 4.2355e-14
duration_years_high                0.00122148 0.00025966   4.704240 3.0144e-06
weather_c_low                      0.00034063 0.00006679   5.100222 4.2639e-07
weather_c_middle                  -0.00014163 0.00006434  -2.201186 2.8015e-02
weather_c_high                    -0.00022035 0.00004913  -4.484722 8.3993e-06
duration_years_x_weather_c_low    -0.00002613 0.00000563  -4.641598 4.0558e-06
duration_years_x_weather_c_middle -0.00000143 0.00000489  -0.293067 7.6955e-01
duration_years_x_weather_c_high    0.00000624 0.00000358   1.745713 8.1255e-02
GDD_4_5                            0.00058428 0.00003675  15.897534  < 2.2e-16
GDD_6_9                            0.00002017 0.00002752   0.732909 4.6383e-01
ppt_6_9                            0.00009932 0.00001059   9.374212  < 2.2e-16
EDD_6_9                           -0.00566563 0.00014980 -37.820342  < 2.2e-16
                                     
bin_middle                           
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  *  
weather_c_high                    ***
duration_years_x_weather_c_low    ***
duration_years_x_weather_c_middle    
duration_years_x_weather_c_high   .  
GDD_4_5                           ***
GDD_6_9                              
ppt_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26692     Adj. R2: 0.686076
                Within R2: 0.13924 

### GDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error    t value   Pr(>|t|)
bin_middle                         0.00746409 0.00585812   1.274145 2.0299e-01
bin_high                          -0.02992902 0.01231364  -2.430558 1.5300e-02
duration_years_low                 0.00026858 0.00040044   0.670709 5.0260e-01
duration_years_middle              0.00067146 0.00019791   3.392784 7.2680e-04
duration_years_high                0.00376673 0.00025243  14.921982  < 2.2e-16
weather_c_low                      0.00015814 0.00003725   4.245783 2.4412e-05
weather_c_middle                  -0.00011837 0.00003666  -3.229086 1.2939e-03
weather_c_high                    -0.00002571 0.00004368  -0.588620 5.5629e-01
duration_years_x_weather_c_low    -0.00000394 0.00000419  -0.940933 3.4703e-01
duration_years_x_weather_c_middle  0.00000828 0.00000168   4.941364 9.5002e-07
duration_years_x_weather_c_high    0.00001217 0.00000206   5.912104 5.0510e-09
GDD_4_5                            0.00050016 0.00003595  13.913575  < 2.2e-16
ppt_4_5                           -0.00011546 0.00001345  -8.585925  < 2.2e-16
ppt_6_9                            0.00009529 0.00001027   9.279957  < 2.2e-16
EDD_6_9                           -0.00526919 0.00014858 -35.462649  < 2.2e-16
                                     
bin_middle                           
bin_high                          *  
duration_years_low                   
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  ** 
weather_c_high                       
duration_years_x_weather_c_low       
duration_years_x_weather_c_middle ***
duration_years_x_weather_c_high   ***
GDD_4_5                           ***
ppt_4_5                           ***
ppt_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.26279     Adj. R2: 0.68812 
                Within R2: 0.144845

### PPT_6_9
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                     Estimate Std. Error   t value   Pr(>|t|)
bin_middle                         0.02598318 0.00294234   8.83079  < 2.2e-16
bin_high                           0.04485959 0.00389114  11.52865  < 2.2e-16
duration_years_low                 0.00214941 0.00026795   8.02163 3.8263e-15
duration_years_middle              0.00201477 0.00020837   9.66940  < 2.2e-16
duration_years_high                0.00112202 0.00024241   4.62858 4.3119e-06
weather_c_low                      0.00046931 0.00007850   5.97860 3.4256e-09
weather_c_middle                   0.00022526 0.00003748   6.00952 2.8561e-09
weather_c_high                    -0.00014400 0.00002537  -5.67643 1.9406e-08
duration_years_x_weather_c_low     0.00000696 0.00000544   1.27910 2.0124e-01
duration_years_x_weather_c_middle -0.00000797 0.00000287  -2.77674 5.6226e-03
duration_years_x_weather_c_high    0.00000368 0.00000186   1.97361 4.8779e-02
GDD_4_5                            0.00052958 0.00003733  14.18755  < 2.2e-16
ppt_4_5                           -0.00010957 0.00001395  -7.85453 1.3302e-14
GDD_6_9                            0.00009944 0.00002927   3.39774 7.1395e-04
EDD_6_9                           -0.00567140 0.00013614 -41.65823  < 2.2e-16
                                     
bin_middle                        ***
bin_high                          ***
duration_years_low                ***
duration_years_middle             ***
duration_years_high               ***
weather_c_low                     ***
weather_c_middle                  ***
weather_c_high                    ***
duration_years_x_weather_c_low       
duration_years_x_weather_c_middle ** 
duration_years_x_weather_c_high   *  
GDD_4_5                           ***
ppt_4_5                           ***
GDD_6_9                           ***
EDD_6_9                           ***
---
Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
RMSE: 1.2606     Adj. R2: 0.6892  
               Within R2: 0.147808

### EDD_6_9
OLS estimation, Dep. Var.: log_y
Observations: 21,851,378
Weights: size
Fixed-effects: OBJECTID: 3,118,645,  year: 25
Standard-errors: Clustered (FIPS) 
                                   Estimate Std. Error    t value   Pr(>|t|)
bin_middle                        -0.066693   0.006229 -10.706149  < 2.2e-16
bin_high                          -0.204495   0.011114 -18.399766  < 2.2e-16
duration_years_low                 0.001343   0.000295   4.556794 6.0278e-06
duration_years_middle              0.001061   0.000207   5.115521 3.9428e-07
duration_years_high                0.003491   0.000244  14.325906  < 2.2e-16
weather_c_low                     -0.006434   0.001695  -3.795669 1.5868e-04
weather_c_middle                  -0.005774   0.000430 -13.435049  < 2.2e-16
weather_c_high                    -0.006252   0.000219 -28.502546  < 2.2e-16
duration_years_x_weather_c_low    -0.000689   0.000136  -5.070384 4.9647e-07
duration_years_x_weather_c_middle  0.000021   0.000028   0.768821 4.4223e-01
duration_years_x_weather_c_high    0.000062   0.000013   4.735181 2.6000e-06
GDD_4_5                            0.000566   0.000040  14.022572  < 2.2e-16
ppt_4_5                           -0.000115   0.000014  -8.358083 2.9176e-16
GDD_6_9                            0.000073   0.000025   2.866338 4.2645e-03
ppt_6_9                            0.000096   0.000010   9.283897  < 2.2e-16
                                     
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
RMSE: 1.26546     Adj. R2: 0.686801
                Within R2: 0.141228


