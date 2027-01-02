# Scaling test: analysis (computed by analyze.py from results/exact_*.json)

## Per net

| net | ρ | c before (a / b) | c after step 5 (a / b / c) | c random control (a / b) | found by | β | residual ratio | D(10)/ρ before → after | cheapest neuron: forecast plain / E,P held / real refit | silent (f32) |
|---|---|---|---|---|---|---|---|---|---|---|
| d8 s0 | 1971 | 0.21 / 0.665 | 0.314 / 0.949 / 3.52 | 0.291 / 0.643 | gradient | 0.659 | 0.882 | 0.0731 → 0.0436 | 0.00584 / 0.0259 / – | 0 |
| d8 s1 | 1971 | 0.23 / 0.377 | 0.328 / 0.849 / 1.62 | 0.218 / 0.705 | gradient | 0.709 | 0.627 | 0.0761 → 0.0441 | 0.00681 / 0.0231 / – | 0 |
| d8 s2 | 1971 | 0.395 / 0.69 | 0.517 / 0.916 / 2.81 | 0.341 / 0.766 | spectrum | 0.695 | 0.555 | 0.0923 → 0.0568 | 0.00609 / 0.0183 / – | 0 |
| d12 s0 | 3877 | 0.862 / 1.06 | 0.77 / 1.31 / 5.12 | 0.542 / 1.31 | gradient | 0.705 | 0.456 | 0.0836 → 0.0583 | 0.00388 / 0.0185 / 0.016 | 0 |
| d12 s1 | 3877 | 0.47 / 0.827 | 0.851 / 0.756 / 1.77 | 0.504 / 0.779 | gradient | 0.707 | 0.611 | 0.09 → 0.0663 | 0.00292 / 0.0311 / – | 0 |
| d12 s2 | 3877 | 0.635 / 1.51 | 0.813 / 2.12 / 3.53 | 0.551 / 1.71 | spectrum | 0.718 | 0.282 | 0.0864 → 0.0578 | 0.00302 / 0.0243 / – | 0 |
| d16 s0 | 6407 | 0.787 / 0.808 | 1.05 / 1.87 / 3.49 | 0.662 / 1.53 | spectrum | 0.731 | 0.643 | 0.089 → 0.0584 | 0.00146 / 0.0306 / 0.0284 | 0 |
| d16 s1 | 6407 | 0.449 / 1.73 | 0.755 / 1.54 / 6.36 | 0.568 / 1.1 | gradient | 0.726 | 0.462 | 0.0924 → 0.0576 | 0.00162 / 0.037 / – | 0 |
| d16 s2 | 6407 | 0.423 / 1.49 | 0.537 / 1.57 / 1.87 | 0.266 / 1.12 | spectrum | 0.714 | 0.614 | 0.0936 → 0.0687 | 0.00134 / 0.026 / – | 0 |
| d24 s0 | 13339 | 0.178 / 0.759 | 0.252 / 0.599 / 3.71 | 0.205 / 0.466 | spectrum | 0.72 | 0.824 | 0.111 → 0.0776 | 0.00051 / 0.0238 / – | 0 |
| d24 s1 | 13339 | 0.936 / 0.778 | 0.879 / 0.738 / 3.22 | 0.275 / 0.473 | spectrum | 0.692 | 0.476 | 0.113 → 0.0774 | 0.000472 / 0.0192 / – | 0 |
| d24 s2 | 13339 | 0.123 / 0.227 | 0.248 / 0.277 / 3.05 | 0.127 / 0.307 | spectrum | 0.7 | 0.682 | 0.117 → 0.081 | 0.000564 / 0.0239 / – | 0 |
| d28 s0 | 17741 | 0.456 / 1.67 | 0.605 / 1.02 / 5.67 | 0.66 / 0.813 | spectrum | 0.734 | 0.475 | – → – | 0.000358 / 0.0194 / – | 0 |
| d28 s1 | 17741 | 0.365 / 0.674 | 0.833 / 0.844 / 3 | 0.316 / 0.707 | gradient | 0.714 | 0.772 | – → – | 0.000348 / 0.0179 / – | 0 |
| d28 s2 | 17741 | 0.444 / 0.664 | 0.937 / 1.14 / 4.12 | 0.663 / 1.03 | gradient | 0.71 | 0.966 | – → – | 0.00037 / 0.0196 / – | 0 |
| d8 s0 q1 | 1971 | 0.198 / 0.666 | 0.177 / 0.275 / 2.78 | 0.187 / 0.362 | spectrum | 0.662 | 0.305 | 0.0827 → 0.0523 | 0.00523 / – / – | 0 |
| d24 s0 q1 | 13339 | 0.381 / 0.435 | 0.476 / 0.551 / 3.26 | 0.2 / 0.293 | gradient | 0.729 | 0.475 | 0.116 → 0.0818 | 0.0005 / 0.0241 / – | 0 |
| d8 s0_eq | 1971 | 0.156 / 0.329 | 1.11 / 0.535 / 7.01 | 0.25 / 0.274 | spectrum | 0.745 | 0.228 | 0.0548 → 0.0193 | 0.000457 / 0.00163 / – | 0 |
| d12 s0_eq | 3877 | 0.669 / 0.87 | 0.616 / 1.13 / 2.36 | 0.641 / 1.17 | spectrum | 0.732 | 0.71 | 0.0722 → 0.0426 | 0.00116 / 0.00417 / – | 0 |
| d16 s0_eq | 6407 | 0.65 / 2.02 | 1.36 / 1.53 / 5.92 | 0.692 / 1.36 | spectrum | 0.744 | 0.6 | 0.0824 → 0.0499 | 0.00138 / 0.0122 / – | 0 |
| d16 s1_eq | 6407 | 0.83 / 1.95 | 1.09 / 2.03 / 4.03 | 0.815 / 0.952 | gradient | 0.728 | 0.638 | 0.0812 → 0.0479 | 0.00192 / 0.0114 / – | 0 |
| d16 s2_eq | 6407 | 0.572 / 1.64 | 0.261 / 0.952 / 5.74 | 1.01 / 1.6 | gradient | 0.732 | 0.453 | 0.0808 → 0.0489 | 0.00129 / 0.0112 / – | 0 |
| d24 s0_eq | 13339 | 0.294 / 0.459 | 0.597 / 0.684 / 2.82 | 0.374 / 0.557 | gradient | 0.718 | 0.971 | – → – | 0.000655 / 0.021 / – | 0 |
| d24 s1_eq | 13339 | 0.923 / 1.91 | 0.818 / 1.17 / 2.35 | 0.465 / 1.14 | spectrum | 0.734 | 0.841 | – → – | 0.000595 / 0.0141 / – | 0 |
| d24 s2_eq | 13339 | 0.309 / 0.333 | 0.155 / 0.586 / 1.42 | 0.255 / 0.444 | spectrum | 0.711 | 0.51 | – → – | 0.000725 / 0.0194 / – | 0 |
| d28 s0_eq | 17741 | 0.51 / 1.49 | 0.989 / 0.849 / 2.2 | 0.477 / 0.778 | gradient | 0.722 | 0.629 | – → – | 0.000403 / 0.017 / – | 0 |
| d16 s0_lrdouble | 6407 | 0.636 / 1.17 | 0.75 / 1.16 / 2.78 | 0.567 / 1.04 | spectrum | 0.725 | 0.551 | – → – | 0.000391 / 0.0403 / – | 0 |
| d16 s0_lrhalf | 6407 | 0.941 / 1.52 | 1.19 / 1.44 / 2.85 | 0.612 / 0.639 | gradient | 0.719 | 0.641 | – → – | 0.00438 / 0.0125 / – | 0 |
| d16 s0_wd | 6407 | 0.579 / 1.33 | 1.27 / 2.25 / 5.61 | 0.625 / 1.28 | spectrum | 0.724 | 0.484 | – → – | 0.0124 / 0.0189 / – | 0 |

## Fits (slope b of log10 c against log10 ρ; α = 0.5 − b is the slope of the price)

| fit | points | b | b 10% | b 50% | b 90% |
|---|---|---|---|---|---|
| main_after_likely | 15 | -0.163 | -0.256 | -0.160 | -0.073 |
| main_before_likely | 15 | +0.021 | -0.145 | +0.021 | +0.189 |
| main_random_likely | 15 | -0.155 | -0.222 | -0.154 | -0.088 |
| main_after_any | 15 | +0.103 | -0.025 | +0.103 | +0.235 |
| main_before_any | 15 | +0.004 | -0.168 | +0.001 | +0.189 |
| main_random_any | 15 | +0.005 | -0.107 | +0.007 | +0.118 |
| main_after_text | 15 | +0.176 | +0.054 | +0.175 | +0.303 |
| main_before_text | 15 | +0.238 | +0.103 | +0.239 | +0.375 |
| main_random_text | 15 | +0.036 | -0.162 | +0.042 | +0.235 |
| main_after_likely_no_low_norm | 14 | -0.122 | -0.205 | -0.120 | -0.041 |
| equal_budget_after_likely | 9 | +0.003 | -0.094 | +0.001 | +0.109 |
| equal_budget_before_likely | 9 | +0.228 | -0.016 | +0.227 | +0.472 |
| equal_budget_random_likely | 9 | +0.147 | +0.015 | +0.147 | +0.278 |
| equal_budget_after_any | 9 | -0.277 | -0.518 | -0.277 | -0.045 |
| equal_budget_before_any | 9 | +0.252 | +0.091 | +0.252 | +0.416 |
| equal_budget_random_any | 9 | -0.029 | -0.110 | -0.029 | +0.055 |
| equal_budget_after_text | 9 | -0.526 | -0.622 | -0.526 | -0.430 |
| equal_budget_before_text | 9 | +0.193 | +0.091 | +0.193 | +0.295 |
| equal_budget_random_text | 9 | -0.143 | -0.228 | -0.143 | -0.059 |
| equal_budget_after_likely_no_low_norm | 8 | -0.445 | -0.623 | -0.445 | -0.259 |

## Decision (PLAN.md version 2)

```
{
 "largest_d": 28,
 "c_L_median_largest": 1.0243781368863811,
 "rho_largest": 17741.0,
 "beta": 0.7135981255192002,
 "b10": -0.2562727675700805,
 "b50": -0.15975081486672216,
 "b90": -0.07262240321555798,
 "c_star_b10": 0.01057023069719439,
 "c_star_b50": 0.05918726003798107,
 "c_star_b90": 0.28026086802731803,
 "c_star_adj_b10": 0.010775566874033467,
 "c_star_adj_b50": 0.060337025453886806,
 "c_star_adj_b90": 0.2857051858295402,
 "E1_400": 63.791355894278134,
 "E1_1e4": 1594.7838973569533,
 "branch_b10": "75%",
 "branch_b90": "85% stays",
 "sigma_star": 7.504863795008018e-12,
 "undetermined": true,
 "step5_below_0p5_at_largest": false,
 "hidden_D10_over_rho_d24": 0.07759202339005923,
 "hidden_slope": {
  "b": 0.24485111658673092,
  "b10": 0.1970960644512225,
  "b50": 0.24507491676626492,
  "b90": 0.2910696707197529,
  "alpha": 0.2551488834132691,
  "n_points": 12,
  "sizes": [
   8,
   12,
   16,
   24
  ]
 },
 "spare_fit": {
  "b": -2.3499491976202362,
  "b10": -2.3981307980850453,
  "b50": -2.349331322195109,
  "b90": -2.3037341519829284,
  "alpha": 2.8499491976202362,
  "n_points": 15,
  "sizes": [
   8,
   12,
   16,
   24,
   28
  ]
 },
 "spare_extrapolated_2p6e7_b10": 2.558640263578473e-16,
 "spare_fit_holdEP": {
  "b": -0.10729360377685039,
  "b10": -0.19698797519914168,
  "b50": -0.11042910539755471,
  "b90": -0.014707324039858855,
  "alpha": 0.6072936037768504,
  "n_points": 15,
  "sizes": [
   8,
   12,
   16,
   24,
   28
  ]
 },
 "spare_extrapolated_2p6e7_b10_holdEP": 0.001950346351845376,
 "silent_after_step5": [],
 "search_limited": {
  "likely": {
   "d_small": 8,
   "d_big": 28,
   "median_ratio_small": 1.0,
   "median_ratio_big": 0.9839119390347162,
   "n_small": 3,
   "n_big": 3,
   "sources": [
    "replay",
    "replay",
    "replay",
    "replay",
    "replay",
    "run"
   ],
   "search_limited": false
  },
  "any": {
   "d_small": 8,
   "d_big": 28,
   "median_ratio_small": 0.45701818181818177,
   "median_ratio_big": 0.8107899807321772,
   "n_small": 3,
   "n_big": 3,
   "sources": [
    "replay",
    "replay",
    "replay",
    "replay",
    "replay",
    "run"
   ],
   "search_limited": true
  }
 }
}
```

## Post hoc (added after the reviews; not part of the registered rule. The registered equal-budget fit is equal_budget_after_likely in the Fits table)

```
{
 "lack_of_fit": {
  "F": 6.384503647339483,
  "df": [
   3,
   10
  ],
  "p": 0.01085664903701975,
  "residuals_by_size": {
   "8": [
    -0.102,
    -0.15,
    -0.117
   ],
   "12": [
    0.085,
    -0.153,
    0.295
   ],
   "16": [
    0.277,
    0.192,
    0.199
   ],
   "24": [
    -0.167,
    -0.076,
    -0.502
   ],
   "28": [
    0.086,
    0.002,
    0.132
   ]
  }
 },
 "size_level_interval": {
  "b": -0.1626348540552114,
  "se": 0.27507080233919373,
  "b10": -0.6131305074529119,
  "b90": 0.28786079934248915,
  "c_star_adj_b10": 1.846834454040023e-05,
  "c_star_adj_b90": 177.8407668669126,
  "branch_b10": "50%",
  "branch_b90": "85% stays",
  "size_medians": {
   "8": 0.9163045470876365,
   "12": 1.3068789636636031,
   "16": 1.5689955010941918,
   "24": 0.5994674712300139,
   "28": 1.0243781368863811
  }
 },
 "leave_one_size_out": [
  {
   "label": "without d=8",
   "b": -0.4575,
   "b10": -0.6653,
   "b90": -0.2534,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 7.14613036768355e-06,
   "c_star_raw_b90": 0.011118260979907585,
   "c_star_adj_b10": 7.2849503358497355e-06,
   "c_star_adj_b90": 0.0113342431347076,
   "branch_b10": "50%",
   "branch_b90": "75%"
  },
  {
   "label": "without d=12",
   "b": -0.1236,
   "b10": -0.1984,
   "b90": -0.0543,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 0.02968992408929253,
   "c_star_raw_b90": 0.38834725553923793,
   "c_star_adj_b10": 0.030266677395609284,
   "c_star_adj_b90": 0.3958912480047515,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  {
   "label": "without d=16",
   "b": -0.1598,
   "b10": -0.2529,
   "b90": -0.0683,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 0.011219706557661831,
   "c_star_raw_b90": 0.30284719051214665,
   "c_star_adj_b10": 0.011437659383461375,
   "c_star_adj_b90": 0.30873026781174856,
   "branch_b10": "75%",
   "branch_b90": "85% stays"
  },
  {
   "label": "without d=24",
   "b": 0.0375,
   "b10": -0.0242,
   "b90": 0.0982,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 0.6646953916177396,
   "c_star_raw_b90": 5.911926466011716,
   "c_star_adj_b10": 0.6776076935709567,
   "c_star_adj_b90": 6.026770920504728,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  {
   "label": "without d=28",
   "b": -0.271,
   "b10": -0.4364,
   "b90": -0.1032,
   "largest_d": 24,
   "beta_anchor": 0.7004583409357225,
   "c_star_raw_b10": 0.00021934127462070997,
   "c_star_raw_b90": 0.09232852272008144,
   "c_star_adj_b10": 0.00021948489331364174,
   "c_star_adj_b90": 0.09238897692222058,
   "branch_b10": "50%",
   "branch_b90": "85% stays"
  }
 ],
 "drop_low_norm": {
  "label": "without targets of residual ratio < 0.3",
  "b": -0.1225,
  "b10": -0.2049,
  "b90": -0.0413,
  "largest_d": 28,
  "beta_anchor": 0.7135981255192002,
  "c_star_raw_b10": 0.026426969226741422,
  "c_star_raw_b90": 0.49041137334539314,
  "c_star_adj_b10": 0.02694033671908038,
  "c_star_adj_b90": 0.49993805250367035,
  "branch_b10": "85% stays",
  "branch_b90": "85% stays"
 },
 "d8_s0_with_list_q1": {
  "label": "d8 s0 with question list q1",
  "b": -0.0097,
  "b10": -0.1847,
  "b90": 0.1776,
  "largest_d": 28,
  "beta_anchor": 0.7135981255192002,
  "c_star_raw_b10": 0.03792209003401341,
  "c_star_raw_b90": 24.38696854533863,
  "c_star_adj_b10": 0.038658760520060446,
  "c_star_adj_b90": 24.86070720149906,
  "branch_b10": "85% stays",
  "branch_b90": "85% stays"
 },
 "d24_s0_with_list_q1": {
  "label": "d24 s0 with question list q1",
  "b": -0.1689,
  "b10": -0.261,
  "b90": -0.0796,
  "largest_d": 28,
  "beta_anchor": 0.7135981255192002,
  "c_star_raw_b10": 0.009721638061467778,
  "c_star_raw_b90": 0.24723527078282287,
  "c_star_adj_b10": 0.009910489568056456,
  "c_star_adj_b90": 0.2520380368469347,
  "branch_b10": "75%",
  "branch_b90": "85% stays"
 },
 "d8_and_d24_s0_with_list_q1": {
  "label": "d8 s0 and d24 s0 with question list q1",
  "b": -0.016,
  "b10": -0.1908,
  "b90": 0.1709,
  "largest_d": 28,
  "beta_anchor": 0.7135981255192002,
  "c_star_raw_b10": 0.03403632439370022,
  "c_star_raw_b90": 21.62537100853328,
  "c_star_adj_b10": 0.03469751040986844,
  "c_star_adj_b90": 22.045463164780863,
  "branch_b10": "85% stays",
  "branch_b90": "85% stays"
 },
 "by_method": {
  "gradient_only": {
   "label": "gradient search only",
   "b": 0.0543,
   "b10": -0.0737,
   "b90": 0.1907,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 0.30560033870030057,
   "c_star_raw_b90": 34.221369565906784,
   "c_star_adj_b10": 0.31153689836366744,
   "c_star_adj_b90": 34.88615024990127,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  "guided_only": {
   "label": "spectrum-guided search only",
   "b": -0.2123,
   "b10": -0.2928,
   "b90": -0.1354,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 0.005505774774687652,
   "c_star_raw_b90": 0.09137551586626563,
   "c_star_adj_b10": 0.005612729369640008,
   "c_star_adj_b90": 0.09315056691502444,
   "branch_b10": "75%",
   "branch_b90": "85% stays"
  },
  "random_gradient_only": {
   "label": "random control, gradient only",
   "b": 0.0192,
   "b10": -0.1376,
   "b90": 0.1783,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 0.08869949027143781,
   "c_star_raw_b90": 24.890428522665363,
   "c_star_adj_b10": 0.09042255713172366,
   "c_star_adj_b90": 25.373947338776627,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  "random_guided_only": {
   "label": "random control, guided only",
   "b": -0.2037,
   "b10": -0.2931,
   "b90": -0.1107,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 0.004350389364518047,
   "c_star_raw_b90": 0.11277340664315086,
   "c_star_adj_b10": 0.004434899565426776,
   "c_star_adj_b90": 0.1149641308413814,
   "branch_b10": "75%",
   "branch_b90": "85% stays"
  },
  "guided_starts": {
   "exact_d12_s0_q0.json": 40,
   "exact_d12_s1_q0.json": 40,
   "exact_d12_s2_q0.json": 40,
   "exact_d16_s0_q0.json": 20,
   "exact_d16_s1_q0.json": 20,
   "exact_d16_s2_q0.json": 20,
   "exact_d24_s0_q0.json": 20,
   "exact_d24_s1_q0.json": 20,
   "exact_d24_s2_q0.json": 20,
   "exact_d28_s0_q0.json": 20,
   "exact_d28_s1_q0.json": 20,
   "exact_d28_s2_q0.json": 20,
   "exact_d8_s0_q0.json": 40,
   "exact_d8_s1_q0.json": 40,
   "exact_d8_s2_q0.json": 40
  },
  "random_guided_starts": {
   "exact_d12_s0_q0.json": 20,
   "exact_d12_s1_q0.json": 20,
   "exact_d12_s2_q0.json": 20,
   "exact_d16_s0_q0.json": 20,
   "exact_d16_s1_q0.json": 20,
   "exact_d16_s2_q0.json": 20,
   "exact_d24_s0_q0.json": 20,
   "exact_d24_s1_q0.json": 20,
   "exact_d24_s2_q0.json": 20,
   "exact_d28_s0_q0.json": 20,
   "exact_d28_s1_q0.json": 20,
   "exact_d28_s2_q0.json": 20,
   "exact_d8_s0_q0.json": 20,
   "exact_d8_s1_q0.json": 20,
   "exact_d8_s2_q0.json": 20
  },
  "gradient_over_final": {
   "exact_d12_s0_q0.json": 1.0,
   "exact_d12_s1_q0.json": 1.0,
   "exact_d12_s2_q0.json": 1.126,
   "exact_d16_s0_q0.json": 1.457,
   "exact_d16_s1_q0.json": 1.0,
   "exact_d16_s2_q0.json": 1.421,
   "exact_d24_s0_q0.json": 1.464,
   "exact_d24_s1_q0.json": 2.057,
   "exact_d24_s2_q0.json": 4.027,
   "exact_d28_s0_q0.json": 2.269,
   "exact_d28_s1_q0.json": 1.0,
   "exact_d28_s2_q0.json": 1.0,
   "exact_d8_s0_q0.json": 1.0,
   "exact_d8_s1_q0.json": 1.0,
   "exact_d8_s2_q0.json": 1.461
  },
  "gradient_over_guided": {
   "per_net": {
    "d12_s0": 0.94,
    "d12_s1": 0.51,
    "d12_s2": 1.126,
    "d16_s0": 1.457,
    "d16_s1": 0.948,
    "d16_s2": 1.421,
    "d24_s0": 1.464,
    "d24_s1": 2.057,
    "d24_s2": 4.027,
    "d28_s0": 2.269,
    "d28_s1": 0.951,
    "d28_s2": 1.0,
    "d8_s0": 0.978,
    "d8_s1": 0.902,
    "d8_s2": 1.461
   },
   "size_medians": {
    "8": 0.978,
    "12": 0.94,
    "16": 1.421,
    "24": 2.057,
    "28": 1.0
   },
   "slope_seed_bootstrap": {
    "b": 0.2666857006703888,
    "b10": 0.13571431655768904,
    "b50": 0.2659576354079033,
    "b90": 0.40625171077989897,
    "alpha": 0.23331429932961117,
    "n_points": 15,
    "sizes": [
     8,
     12,
     16,
     24,
     28
    ]
   },
   "slope_size_level": {
    "b": 0.26668570067038855,
    "se": 0.1889582040882229,
    "b10": -0.04277953115967442,
    "b90": 0.5761509325004515,
    "sizes": [
     8,
     12,
     16,
     24,
     28
    ]
   }
  }
 },
 "top5_median": {
  "label": "median of the top 5 distinct strings, kind (b), of the search that found the worst target",
  "b": 0.0139,
  "b10": -0.0868,
  "b90": 0.1174,
  "largest_d": 28,
  "beta_anchor": 0.7135981255192002,
  "c_star_raw_b10": 0.37819759759612176,
  "c_star_raw_b90": 14.47585791689378,
  "c_star_adj_b10": 0.38554442388636756,
  "c_star_adj_b90": 14.757064392539538,
  "branch_b10": "85% stays",
  "branch_b90": "85% stays"
 },
 "top5_median_pooled": {
  "smallest_slope": {
   "label": "top-5 median pooled over both searches: series giving the smallest slope",
   "b": 0.0477,
   "b10": -0.0167,
   "b90": 0.1132,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 1.1736187319543452,
   "c_star_raw_b90": 11.92046276722234,
   "c_star_adj_b10": 1.1964173245669163,
   "c_star_adj_b90": 12.152028408587544,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  "largest_slope": {
   "label": "top-5 median pooled over both searches: series giving the largest slope",
   "b": 0.1052,
   "b10": 0.0242,
   "b90": 0.1907,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 2.5917381410172644,
   "c_star_raw_b90": 50.55178189091489,
   "c_star_adj_b10": 2.6420849703807665,
   "c_star_adj_b90": 51.53379542716045,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  "all_lower": {
   "label": "all nets at the lower bound",
   "b": 0.0671,
   "b10": 0.006,
   "b90": 0.1325,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 1.7579721537547404,
   "c_star_raw_b90": 16.817853626158463,
   "c_star_adj_b10": 1.7921223337633343,
   "c_star_adj_b90": 17.144555461261376,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  "all_upper": {
   "label": "all nets at the upper bound",
   "b": 0.0859,
   "b10": 0.0042,
   "b90": 0.1715,
   "largest_d": 28,
   "beta_anchor": 0.7135981255192002,
   "c_star_raw_b10": 1.8113156561498538,
   "c_star_raw_b90": 35.88934729791606,
   "c_star_adj_b10": 1.8465020813601658,
   "c_star_adj_b90": 36.586529939857826,
   "branch_b10": "85% stays",
   "branch_b90": "85% stays"
  },
  "per_net": {
   "exact_d12_s0_q0.json": [
    1.45,
    1.46
   ],
   "exact_d12_s1_q0.json": [
    1.48,
    1.518
   ],
   "exact_d12_s2_q0.json": [
    2.29,
    2.29
   ],
   "exact_d16_s0_q0.json": [
    2.197,
    2.2
   ],
   "exact_d16_s1_q0.json": [
    1.72,
    1.844
   ],
   "exact_d16_s2_q0.json": [
    2.23,
    2.234
   ],
   "exact_d24_s0_q0.json": [
    0.732,
    0.732
   ],
   "exact_d24_s1_q0.json": [
    1.52,
    2.032
   ],
   "exact_d24_s2_q0.json": [
    0.844,
    0.844
   ],
   "exact_d28_s0_q0.json": [
    1.78,
    1.78
   ],
   "exact_d28_s1_q0.json": [
    1.58,
    1.594
   ],
   "exact_d28_s2_q0.json": [
    1.45,
    1.681
   ],
   "exact_d8_s0_q0.json": [
    0.969,
    0.969
   ],
   "exact_d8_s1_q0.json": [
    0.942,
    1.085
   ],
   "exact_d8_s2_q0.json": [
    0.98,
    0.98
   ]
  }
 },
 "kind_a": {
  "resid_ratio": {
   "exact_d12_s0_q0.json": 0.445,
   "exact_d12_s1_q0.json": 1.324,
   "exact_d12_s2_q0.json": 0.215,
   "exact_d16_s0_q0.json": 0.585,
   "exact_d16_s1_q0.json": 0.418,
   "exact_d16_s2_q0.json": 0.522,
   "exact_d24_s0_q0.json": 0.85,
   "exact_d24_s1_q0.json": 0.422,
   "exact_d24_s2_q0.json": 0.567,
   "exact_d28_s0_q0.json": 0.59,
   "exact_d28_s1_q0.json": 0.589,
   "exact_d28_s2_q0.json": 0.599,
   "exact_d8_s0_q0.json": 0.136,
   "exact_d8_s1_q0.json": 0.236,
   "exact_d8_s2_q0.json": 0.24
  },
  "all": {
   "b": 0.10289021140477686,
   "b10": -0.024753599070132724,
   "b50": 0.10344846125883474,
   "b90": 0.23544996587606518,
   "alpha": 0.39710978859522317,
   "n_points": 15,
   "sizes": [
    8,
    12,
    16,
    24,
    28
   ]
  },
  "without_low_norm": {
   "b": -0.2159558888357785,
   "b10": -0.3737463554728044,
   "b50": -0.2213982369902193,
   "b90": -0.042131844023725204,
   "alpha": 0.7159558888357784,
   "n_points": 11,
   "sizes": [
    12,
    16,
    24,
    28
   ]
  },
  "without_d8": {
   "b": -0.22540915583224588,
   "b10": -0.37561760976605657,
   "b50": -0.23075716509462968,
   "b90": -0.06488539569887586,
   "alpha": 0.7254091558322459,
   "n_points": 12,
   "sizes": [
    12,
    16,
    24,
    28
   ]
  }
 },
 "worst_b_target_logp": [
  -2.298,
  -2.272,
  -2.298,
  -2.271,
  -2.276,
  -2.3,
  -2.302,
  -2.302,
  -2.236,
  -2.241,
  -2.296,
  -2.254,
  -2.283,
  -2.295,
  -2.21
 ],
 "best24_over_best12_per_net": {
  "exact_d12_s0_q0.json": {
   "ratio": 0.691,
   "best_start": 15
  },
  "exact_d12_s1_q0.json": {
   "ratio": 0.62,
   "best_start": 22
  },
  "exact_d12_s2_q0.json": {
   "ratio": 1.0,
   "best_start": 1
  },
  "exact_d16_s0_q0.json": {
   "ratio": 0.5,
   "best_start": 13
  },
  "exact_d16_s1_q0.json": {
   "ratio": 0.755,
   "best_start": 14
  },
  "exact_d16_s2_q0.json": {
   "ratio": 1.0,
   "best_start": 7
  },
  "exact_d24_s0_q0.json": {
   "ratio": 0.967,
   "best_start": 23
  },
  "exact_d24_s1_q0.json": {
   "ratio": 0.67,
   "best_start": 20
  },
  "exact_d24_s2_q0.json": {
   "ratio": 1.0,
   "best_start": 11
  },
  "exact_d28_s0_q0.json": {
   "ratio": 0.984,
   "best_start": 17
  },
  "exact_d28_s1_q0.json": {
   "ratio": 0.44,
   "best_start": 22
  },
  "exact_d28_s2_q0.json": {
   "ratio": 1.0,
   "best_start": 7
  },
  "exact_d8_s0_q0.json": {
   "ratio": 1.0,
   "best_start": 2
  },
  "exact_d8_s1_q0.json": {
   "ratio": 0.916,
   "best_start": 18
  },
  "exact_d8_s2_q0.json": {
   "ratio": 1.0,
   "best_start": 1
  }
 },
 "hidden": {
  "max": {
   "8": [
    51.882230070449125,
    152.02294672745342,
    59.8554438713877
   ],
   "12": [
    111.8667381628088,
    148.7477285493764,
    125.99502354282458
   ],
   "16": [
    253.83894299486752,
    257.9535726648186,
    182.58200770133658
   ],
   "24": [
    890.6493181212122,
    305.39305532484616,
    650.9017836129045
   ],
   "28": []
  },
  "D100": {
   "8": [
    0,
    2,
    0
   ],
   "12": [
    2,
    1,
    1
   ],
   "16": [
    2,
    4,
    4
   ],
   "24": [
    39,
    20,
    67
   ],
   "28": []
  },
  "V_nats": {
   "8": [
    45.88414609502587,
    49.45689566391763,
    65.43220326798044
   ],
   "12": [
    142.4825063642002,
    167.68720660598572,
    127.06229984493677
   ],
   "16": [
    230.28015314124812,
    233.3454535255671,
    300.74262446049306
   ],
   "24": [
    857.7493859393077,
    804.3440469724679,
    962.346642685229
   ],
   "28": []
  },
  "D10": {
   "8": [
    86,
    87,
    112
   ],
   "12": [
    226,
    257,
    224
   ],
   "16": [
    374,
    369,
    440
   ],
   "24": [
    1035,
    1033,
    1081
   ],
   "28": []
  },
  "slope_max_gamma": {
   "b": 1.043572464245093,
   "b10": 0.7812564744253939,
   "b50": 1.0483035871471653,
   "b90": 1.269888080103916,
   "alpha": -0.543572464245093,
   "n_points": 12,
   "sizes": [
    8,
    12,
    16,
    24
   ]
  },
  "slope_V_nats_over_rho": {
   "b": 0.4434037576239837,
   "b10": 0.3775692672118587,
   "b50": 0.44339177343243563,
   "b90": 0.5078059036180395,
   "alpha": 0.05659624237601629,
   "n_points": 12,
   "sizes": [
    8,
    12,
    16,
    24
   ]
  },
  "slope_D10_over_rho_before_step5": {
   "b": 0.17837915833977547,
   "b10": 0.13980364971846787,
   "b50": 0.1789389413479272,
   "b90": 0.21667545335011287,
   "alpha": 0.32162084166022453,
   "n_points": 12,
   "sizes": [
    8,
    12,
    16,
    24
   ]
  },
  "D10_over_rho_ols_reaches_0p2_at_rho": 638037.9012322635
 },
 "spare_refits": {
  "rows": [
   {
    "net": "exact_d8_s0_q0.json",
    "neuron": 29,
    "refit": 0.0151755018903798,
    "forecast_plain": 0.005844334090504808,
    "forecast_held": 0.02593,
    "refit_over_plain": 2.596617793468581,
    "refit_over_held": 0.5852488195287234,
    "fresh_over_asked": 3.2966625619955394
   },
   {
    "net": "exact_d8_s0_q0.json",
    "neuron": 1,
    "refit": 0.017452398690889343,
    "forecast_plain": 0.006047931772418262,
    "forecast_held": 0.02606,
    "refit_over_plain": 2.885680485100944,
    "refit_over_held": 0.6697006404792534,
    "fresh_over_asked": 2.9343426348275954
   },
   {
    "net": "exact_d12_s0_q0.json",
    "neuron": 35,
    "refit": 0.016478084725233443,
    "forecast_plain": 0.003883280390985582,
    "forecast_held": 0.01847,
    "refit_over_plain": 4.243341470650612,
    "refit_over_held": 0.8921540186915778,
    "fresh_over_asked": 3.484499779310332
   },
   {
    "net": "exact_d12_s0_q0.json",
    "neuron": 33,
    "refit": 0.016002630095735736,
    "forecast_plain": 0.003933132371622756,
    "forecast_held": 0.01992,
    "refit_over_plain": 4.0686731550642605,
    "refit_over_held": 0.8033448843240831,
    "fresh_over_asked": 3.5068102308265834
   },
   {
    "net": "exact_d16_s0_q0.json",
    "neuron": 33,
    "refit": 0.03109476250961483,
    "forecast_plain": 0.001461508676495037,
    "forecast_held": 0.03064249215437979,
    "refit_over_plain": 21.27579740695465,
    "refit_over_held": 1.0147595813341963,
    "fresh_over_asked": 3.5377102427332954
   },
   {
    "net": "exact_d16_s0_q0.json",
    "neuron": 62,
    "refit": 0.02844032630868325,
    "forecast_plain": 0.0014641420934927698,
    "forecast_held": 0.032541611270786884,
    "refit_over_plain": 19.424567079304243,
    "refit_over_held": 0.8739679812417457,
    "fresh_over_asked": 3.525243482460278
   }
  ],
  "mean_abs_log10_plain": 0.9633494949506938,
  "mean_abs_log10_held": 0.05238144249385887,
  "adopted": "held"
 },
 "N_lim_L_d_over_rho": {
  "8": 1.0391,
  "12": 1.04,
  "16": 1.0389,
  "24": 1.0076,
  "28": 1.0101
 },
 "equal_budget": {
  "nets": [
   "exact_d12_s0_eq_q0.json",
   "exact_d16_s0_eq_q0.json",
   "exact_d16_s1_eq_q0.json",
   "exact_d16_s2_eq_q0.json",
   "exact_d24_s0_eq_q0.json",
   "exact_d24_s1_eq_q0.json",
   "exact_d24_s2_eq_q0.json",
   "exact_d28_s0_eq_q0.json",
   "exact_d8_s0_eq_q0.json"
  ],
  "fit": {
   "b": 0.0025064344148854226,
   "b10": -0.09362774820267748,
   "b50": 0.0009963432213339965,
   "b90": 0.10918308718757821,
   "alpha": 0.4974935655851146,
   "n_points": 9,
   "sizes": [
    8,
    12,
    16,
    24,
    28
   ]
  },
  "size_level": {
   "b": 0.10283582287845656,
   "se": 0.23456409578703527,
   "b10": -0.2813202005766172,
   "b90": 0.4869918463335303,
   "sizes": [
    8,
    12,
    16,
    24,
    28
   ]
  },
  "size_medians": {
   "8": 0.535,
   "12": 1.131,
   "16": 1.526,
   "24": 0.684,
   "28": 0.849
  },
  "resid_ratio": {
   "exact_d12_s0_eq_q0.json": 0.71,
   "exact_d16_s0_eq_q0.json": 0.6,
   "exact_d16_s1_eq_q0.json": 0.638,
   "exact_d16_s2_eq_q0.json": 0.453,
   "exact_d24_s0_eq_q0.json": 0.971,
   "exact_d24_s1_eq_q0.json": 0.841,
   "exact_d24_s2_eq_q0.json": 0.51,
   "exact_d28_s0_eq_q0.json": 0.629,
   "exact_d8_s0_eq_q0.json": 0.228
  },
  "without_low_norm": {
   "label": "equal-budget arm without targets of residual ratio < 0.3",
   "b": -0.445,
   "b10": -0.6234,
   "b90": -0.2593,
   "largest_d": 28,
   "beta_anchor": 0.7221272117022145,
   "c_star_raw_b10": 1.2507582721351292e-05,
   "c_star_raw_b90": 0.008295902397671756,
   "c_star_adj_b10": 1.2902951193863152e-05,
   "c_star_adj_b90": 0.008558138381406316,
   "branch_b10": "50%",
   "branch_b90": "75%"
  },
  "without_low_norm_size_level": {
   "b": -0.3029736617444212,
   "se": 0.18930834927273704,
   "b10": -0.6599369084270448,
   "b90": 0.05398958493820233,
   "sizes": [
    12,
    16,
    24,
    28
   ]
  },
  "main_arm_same_nets": {
   "b": -0.37919059849069475,
   "b10": -0.5154897539142594,
   "b50": -0.37919059849069386,
   "b90": -0.24220791708631026,
   "alpha": 0.8791905984906947,
   "n_points": 9,
   "sizes": [
    8,
    12,
    16,
    24,
    28
   ]
  },
  "main_arm_without_d8": {
   "b": -0.45746037748110463,
   "b10": -0.665252844050494,
   "b50": -0.459538560845705,
   "b90": -0.25344057352398414,
   "alpha": 0.9574603774811046,
   "n_points": 12,
   "sizes": [
    12,
    16,
    24,
    28
   ]
  },
  "one_size_swapped": {
   "8": {
    "main_with_eq_nets_at_this_size": -0.17211865555985598,
    "eq_with_main_nets_at_this_size": -0.0613889714419318
   },
   "12": {
    "main_with_eq_nets_at_this_size": -0.13151685439573518,
    "eq_with_main_nets_at_this_size": -0.07803128520218956
   },
   "16": {
    "main_with_eq_nets_at_this_size": -0.16200143897241023,
    "eq_with_main_nets_at_this_size": -0.015835154286347235
   },
   "24": {
    "main_with_eq_nets_at_this_size": -0.0627924964857243,
    "eq_with_main_nets_at_this_size": -0.18445197248228268
   },
   "28": {
    "main_with_eq_nets_at_this_size": -0.24110350029304697,
    "eq_with_main_nets_at_this_size": 0.031740088489626644
   }
  },
  "c_L": {
   "exact_d12_s0_eq_q0.json": 1.1314,
   "exact_d16_s0_eq_q0.json": 1.5259,
   "exact_d16_s1_eq_q0.json": 2.0279,
   "exact_d16_s2_eq_q0.json": 0.952,
   "exact_d24_s0_eq_q0.json": 0.6836,
   "exact_d24_s1_eq_q0.json": 1.1668,
   "exact_d24_s2_eq_q0.json": 0.586,
   "exact_d28_s0_eq_q0.json": 0.849,
   "exact_d8_s0_eq_q0.json": 0.5349
  }
 }
}
```