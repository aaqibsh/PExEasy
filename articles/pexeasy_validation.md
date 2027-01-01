# PExEasy: checks against published models and other R packages

PExEasy is checked against published analyses, against WARDEN’s own
discrete event simulation engine, against five other R packages for
health economic evaluation (heemod, hesim, dampack, BCEA and rdecision);
for the expected values of partial perfect and of sample information,
against mgcv, which fits the regressions in voi, BCEA and dampack,
against dampack’s own estimates, against voi’s Gaussian process for
groups of five or more parameters and the estimates of voi’s overview
and plots vignettes, and against closed forms; and, for survival curves
fitted to data, read from fitted models or made from published
parameters, against flexsurv, flexsurvcure and survival, including the
computations of flexsurv’s vignettes. The probabilities of a state with
two or more ways out are checked against a published tutorial and
hesim’s matrix exponential. Patient data rebuilt from published
Kaplan-Meier curves are checked against the authors’ own code of the
algorithm and a published trial. This article shows every comparison and
explains the conventions that had to be matched, which are also the
usual reasons why two tools give different numbers for the same model.

The comparisons come from the script `tools/pex_crossvalidate.R` in the
package’s source repository. It runs each check whose packages are
installed and writes the table this article reads. The checks against
the published tutorial and WARDEN’s engine are also part of the package
tests, as are reference values from dampack and BCEA for the
acceptability curves and the value of information, from dampack for the
expected loss curves and from mgcv and voi for the EVPPI regressions and
their posterior, and closed forms for the EVSI, so they run without the
other packages.

## Summary

| Compared with | Model | Numbers | Agree | Agreement | Largest relative difference |
|:---|:---|---:|---:|:---|---:|
| Briggs et al. (2006) | HIV | 1 | 1 | to the published digits | 7e-6 |
| Briggs et al. (2006) | THR | 1 | 1 | to the published digits | 1e-5 |
| Alarid-Escudero et al. (2023a) | Sick-Sicker | 10 | 10 | to the published digits | 2e-5 |
| WARDEN 2.0.6 run_sim(), included in PExEasy (a stream per patient) | WARDEN Markov article | 8 | 8 | exact | 1e-15 |
| WARDEN 2.0.6 run_sim(), included in PExEasy (a stream per patient), 20,000 people | WARDEN Markov article | 6 | 6 | within 4 standard errors | 0.005 |
| WARDEN 2.0.6 run_sim(), included in PExEasy (a stream per patient), 10,000 people | Sick-Sicker, progression by time spent Sick | 20 | 20 | within 4 standard errors | 0.01 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, base case | 12 | 12 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: coef_death high (-3.50656) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: coef_noint high (-0.916291) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: cost.int high (2000) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: cost.sick high (5000) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: cost.sicker high (9000) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: HR_int high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: util.sick high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: util.sicker high (0.7) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: coef_death low (-2.30259) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: coef_noint low (-2.30259) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: cost.int low (800) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: cost.sick low (1000) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: cost.sicker low (5000) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: HR_int low (0.5) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: util.sick low (0.6) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, one-way: util.sicker low (0.3) | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, scenario_1 | 4 | 4 | exact | 0 |
| WARDEN’s vignette example_ssd, its own code, 1,000 patients | example_ssd, scenario_2 | 4 | 4 | exact | 0 |
| WARDEN’s article example_markov, counted backward (D45), 1 patient | example_markov, base case | 8 | 8 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, base case | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: util.sick low (0.6) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: util.sicker low (0.3) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: cost.sick low (1000) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: cost.sicker low (5000) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: cost.int low (800) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: coef_noint low (-2.30259) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: HR_int low (0.5) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: util.sick high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: util.sicker high (0.7) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: cost.sick high (5000) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: cost.sicker high (9000) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: cost.int high (2000) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: coef_noint high (-0.916291) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, one-way: HR_int high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, scenario_1 | 4 | 4 | exact | 0 |
| WARDEN’s article inputs_selector, its own code, 5 patients | inputs_selector, scenario_2 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, base case | 12 | 12 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: coef_noint high (-0.916291) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: cost.int high (2000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: cost.sick high (5000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: cost.sicker high (9000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: HR_int high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: util.sick high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: util.sicker high (0.7) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: coef_noint low (-2.30259) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: cost.int low (800) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: cost.sick low (1000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: cost.sicker low (5000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: HR_int low (0.5) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: util.sick low (0.6) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, one-way: util.sicker low (0.3) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, scenario_1 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_stream, its own code, 1,000 patients | example_ssd_stream, scenario_2 | 4 | 4 | exact | 0 |
| WARDEN’s article example_eBC, its own code, 2,000 patients | example_eBC, base case | 12 | 12 | exact | 0 |
| WARDEN’s article example_uncertainty, its own code, 1,000 patients | example_uncertainty, base case | 12 | 12 | exact | 0 |
| WARDEN’s article example_uncertainty, its own code | example_uncertainty, 20 runs of 50 patients | 21 | 21 | exact | 0 |
| WARDEN’s article example_uncertainty, its own code | example_uncertainty, 20 runs of 100 patients | 21 | 21 | exact | 0 |
| WARDEN’s article example_uncertainty, its own code | example_uncertainty, 20 runs of 500 patients | 21 | 21 | exact | 0 |
| WARDEN’s article example_uncertainty, its own code | example_uncertainty, 20 runs of 1,000 patients | 21 | 21 | exact | 0 |
| WARDEN’s article example_uncertainty, its own code | example_uncertainty, PSA, 20 samples of 1,000 patients | 42 | 42 | exact | 8e-15 |
| PExEasy on one core | example_uncertainty, PSA, 20 samples of 1,000 patients, on two cores | 21 | 21 | exact | 0 |
| WARDEN’s article example_avoiding_cycles, its own code, 5,000 patients | example_avoiding_cycles, with cycles | 12 | 12 | exact | 0 |
| WARDEN’s article example_avoiding_cycles, its own code, 5,000 patients | example_avoiding_cycles, without cycles | 12 | 12 | exact | 0 |
| WARDEN’s article example_ipd, its own code, 500 patients | example_ipd, base case | 12 | 12 | exact | 0 |
| WARDEN’s article example_ipd, its own code, on the patients replicate_profiles() draws in WARDEN’s run | example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | 12 | 12 | exact | 0 |
| WARDEN’s article example_colon_degeling, its own code, 5,000 patients | example_colon_degeling, one to one conversion, base case | 12 | 12 | exact | 0 |
| WARDEN’s article example_colon_degeling, its own code, 5,000 patients | example_colon_degeling, costs per cycle, base case | 12 | 12 | exact | 0 |
| WARDEN’s article example_colon_degeling, its own code, 1,000 patients | example_colon_degeling, costs per cycle, PSA sample 1 of 5 | 4 | 4 | exact | 0 |
| WARDEN’s article example_colon_degeling, its own code, 1,000 patients | example_colon_degeling, costs per cycle, PSA sample 2 of 5 | 4 | 4 | exact | 0 |
| WARDEN’s article example_colon_degeling, its own code, 1,000 patients | example_colon_degeling, costs per cycle, PSA sample 3 of 5 | 4 | 4 | exact | 0 |
| WARDEN’s article example_colon_degeling, its own code, 1,000 patients | example_colon_degeling, costs per cycle, PSA sample 4 of 5 | 4 | 4 | exact | 0 |
| WARDEN’s article example_colon_degeling, its own code, 1,000 patients | example_colon_degeling, costs per cycle, PSA sample 5 of 5 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 1,000 patients | example_ssd_constrained, base case | 16 | 16 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 1,000 patients | example_ssd_constrained, a bed for each patient, against not constrained | 12 | 12 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 1,000 patients | example_ssd_constrained, 1,000 beds | 12 | 12 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: util.sick low (0.6) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: util.sicker low (0.3) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: cost.sick low (1000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: cost.sicker low (5000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: cost.int low (800) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: coef_noint low (-2.30259) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: HR_int low (0.5) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: util.sick high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: util.sicker high (0.7) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: cost.sick high (5000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: cost.sicker high (9000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: cost.int high (2000) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: coef_noint high (-0.916291) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, one-way: HR_int high (0.9) | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 1 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 2 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 3 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 4 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 5 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 6 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 7 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 8 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 9 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ssd_constrained, its own code, 100 patients | example_ssd_constrained, simple PSA with 65 beds, run 10 of 10 | 4 | 4 | exact | 0 |
| WARDEN’s article example_ScotCVD_LinBriggs, its own code, 30,000 patients | example_ScotCVD_LinBriggs, base case | 12 | 12 | exact | 0 |
| the workbook data/CVDparameters.xlsx, read by readxl 1.6.0 | example_ScotCVD_LinBriggs, the tests’ copy of the workbook | 1 | 1 | exact | 0 |
| Expected value of the model’s distribution, 20,000 patients | Exponential death (rate 0.08) | 20 | 20 | within 4 standard errors | 0.09 |
| Expected value of the model’s distribution, 20,000 patients | Weibull death (shape 1.4, scale 14) | 4 | 4 | within 4 standard errors | 0.002 |
| Expected value of the model’s distribution, 20,000 patients | Recurring exacerbations, pex_example(“exacerbations”) | 15 | 15 | within 4 standard errors | 0.008 |
| flexsurv 2.4.0 totlos.fs() and pmatrix.fs(); PExEasy 20,000 patients | Illness-death, Weibull hazards (clock forward) | 4 | 4 | within 4 standard errors | 0.001 |
| hesim 0.5.8 IndivCtstm, 20,000 patients each | Illness-death, Weibull hazards (clock forward) | 4 | 4 | within 4 standard errors | 0.005 |
| hesim 0.5.8 IndivCtstm, 1,000,000 patients; PExEasy 200,000 patients | Hip replacement, hesim’s individual-level model (women aged 60) | 8 | 8 | within 4 standard errors | 9e-4 |
| hesim 0.5.8 IndivCtstm, 1,000,000 patients; PExEasy 200,000 patients | Cancer, three states: the oncology example of the paper on hesim | 9 | 9 | within 4 standard errors | 0.001 |
| WARDEN 2.0.6 extract_from_reactions() | What each event changes, in both lists and in either | 13 | 13 | exact | 0 |
| WARDEN 2.0.6 run_sim(timed_freq = 1) | Running totals by each whole year | 236 | 236 | exact | 2e-14 |
| heemod 1.1.1 | HIV | 4 | 4 | exact | 3e-16 |
| heemod 1.1.1 | THR | 4 | 4 | exact | 2e-16 |
| heemod 1.1.1 | HIV, heemod’s one-way analysis vignette | 45 | 45 | exact | 8e-16 |
| heemod 1.1.1 | THR, heemod’s heterogeneity vignette | 416 | 416 | exact | 2e-14 |
| heemod 1.1.1 | Two states, heemod’s introduction vignette | 9 | 9 | exact | 4e-16 |
| heemod 1.1.1 | HIV, heemod’s homogeneous model vignette | 9 | 9 | exact | 5e-14 |
| heemod 1.1.1 | THR, heemod’s time-varying model vignette | 5 | 5 | exact | 4e-14 |
| heemod 1.1.1 | HIV, heemod’s probabilistic analysis vignette | 5 | 5 | exact | 1e-15 |
| heemod 1.1.1 | HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | 12 | 12 | within 4 standard errors | 0.06 |
| heemod 1.1.1 | THR, heemod’s tabular input vignette | 91 | 91 | exact | 1e-13 |
| heemod 1.1.1 | THR, heemod’s tabular input vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | 6 | 6 | within 4 standard errors | 0.007 |
| heemod 1.1.1 | Survival models, heemod’s survival vignette, each curve | 170 | 170 | exact | 3e-16 |
| heemod 1.1.1 | Survival models, heemod’s survival vignette, printed probabilities | 10 | 10 | exact | 2e-16 |
| heemod 1.1.1 | Survival models, heemod’s survival vignette, transition matrix | 32 | 32 | exact | 4e-16 |
| heemod 1.1.1 | Survival models, heemod’s survival vignette, partitioned survival | 32 | 32 | exact | 4e-16 |
| heemod 1.1.1 | THR, heemod’s calibration vignette | 16 | 16 | exact | 7e-16 |
| heemod 1.1.1 | Three states, annual cycles, 40 years | 4 | 4 | exact | 3e-16 |
| heemod 1.1.1 | Three states, monthly cycles, 20 years | 4 | 4 | exact | 8e-16 |
| heemod 1.1.1 | Sick-Sicker, progression by time spent Sick (no one-off values) | 8 | 8 | exact | 9e-16 |
| heemod 1.1.1 | HIV, Combination with starting shares of its own | 4 | 4 | exact | 3e-16 |
| heemod 1.1.1 | Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | 8 | 8 | exact | 9e-16 |
| heemod 1.1.1 | Survival curves, annual cycles, 40 years | 22 | 22 | exact | 1e-13 |
| heemod 1.1.1 | Survival curves, monthly cycles, 20 years | 22 | 22 | exact | 3e-15 |
| heemod 1.1.1 | Advanced cancer, partitioned survival (no one-off cost of dying) | 4 | 4 | exact | 1e-15 |
| heemod 1.1.1 | Budget impact, annual cycles | 35 | 35 | exact | 6e-16 |
| heemod 1.1.1 | Budget impact, monthly cycles | 35 | 35 | exact | 2e-15 |
| heemod 1.1.1 | Budget impact of PSA samples, annual cycles | 15 | 15 | exact | 1e-15 |
| heemod 1.1.1 | Budget impact of scenarios, annual cycles | 15 | 15 | exact | 6e-16 |
| WARDEN 2.0.6 waning_hr() | A hazard ratio that wanes from year 2 to year 5 | 132 | 132 | exact | 0 |
| The survival multiplied cycle by cycle in R | Curves built cycle by cycle, quarterly cycles | 30 | 30 | exact | 1e-16 |
| heemod 1.1.1 | Curves built cycle by cycle, quarterly cycles | 40 | 40 | exact | 2e-16 |
| hesim 0.5.8 | HIV | 4 | 4 | exact | 2e-16 |
| hesim 0.5.8 | HIV, by health state | 12 | 12 | exact | 2e-16 |
| hesim 0.5.8 | THR | 4 | 4 | exact | 4e-16 |
| hesim 0.5.8 | THR, by health state | 16 | 16 | exact | 1e-16 |
| hesim 0.5.8 | THR, PSA with correlated coefficients (5,000 samples each) | 7 | 7 | within 4 standard errors | 0.002 |
| hesim 0.5.8 | THR, PSA of one set of 2,000 samples (custom()) | 9 | 9 | exact | 2e-15 |
| hesim 0.5.8 | Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | 126 | 126 | exact | 2e-16 |
| hesim 0.5.8 | Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | 400 | 400 | exact | 8e-16 |
| hesim 0.5.8 | Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, mean of 100 patients | 4 | 4 | exact | 2e-16 |
| hesim 0.5.8 | Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, PSA of patient 1 (5,000 samples each) | 4 | 4 | within 4 standard errors | 0.002 |
| hesim 0.5.8 | Sick-Sicker, hesim’s cost-effectiveness analysis vignette, PSA of 1,000 samples | 360 | 360 | exact | 5e-10 |
| hesim 0.5.8 | Advanced cancer, partitioned survival (no one-off cost of dying) | 4 | 4 | exact | 1e-15 |
| hesim 0.5.8 | Advanced cancer, partitioned survival (no one-off cost of dying), counted at the start of each cycle | 4 | 4 | exact | 2e-15 |
| hesim 0.5.8 | Advanced cancer, partitioned survival (no one-off cost of dying), by health state | 12 | 12 | exact | 1e-15 |
| hesim 0.5.8 | Advanced cancer, partitioned survival (no one-off cost of dying), shares of the cohort | 12 | 12 | exact | 7e-17 |
| hesim 0.5.8 | Two lines of treatment, hesim’s partitioned survival vignette | 27 | 27 | exact, except near-ties (see below) | 1e-7 |
| heemod 1.1.1 | Spline curves fitted to hesim’s psm4_exdata, partitioned survival | 6 | 6 | exact | 7e-16 |
| hesim 0.5.8 | Spline curves fitted to hesim’s psm4_exdata, partitioned survival | 6 | 6 | exact | 9e-16 |
| hesim 0.5.8 | Spline curves fitted to hesim’s psm4_exdata, partitioned survival, counted at the start of each cycle | 6 | 6 | exact | 6e-16 |
| hesim 0.5.8 | Spline curves fitted to hesim’s psm4_exdata, PSA with the fits’ covariance matrices (2,000 samples each) | 10 | 10 | within 4 standard errors | 0.03 |
| flexsurv 2.4.0 | Curves fitted to flexsurv’s bc data by prognostic group | 132 | 132 | exact | 3e-16 |
| flexsurv 2.4.0 | Curves fitted to flexsurv’s bc data by prognostic group, PSA (10,000 samples each) | 36 | 36 | within 4 standard errors | 7e-4 |
| flexsurvcure 1.3.3 | Cure models fitted to flexsurv’s bc data by prognostic group | 150 | 150 | exact | 4e-15 |
| flexsurvcure 1.3.3 | Cure models fitted to flexsurv’s bc data by prognostic group, PSA (10,000 samples each) | 48 | 48 | within 4 standard errors | 0.008 |
| flexsurv 2.4.0 | Curves from the parameters of fits to flexsurv’s bc data, in months | 117 | 117 | exact | 1e-16 |
| flexsurvcure 1.3.3 | Curves from the parameters of fits to flexsurv’s bc data, in months | 45 | 45 | exact | 2e-16 |
| flexsurv 2.4.0 | Curves fitted by PExEasy to flexsurv’s bc data by prognostic group | 63 | 63 | within the optimizers’ tolerance (see below) | 2e-6 |
| flexsurv 2.4.0 | Curves fitted by PExEasy to survival’s veteran data, in days | 35 | 35 | within the optimizers’ tolerance (see below) | 6e-7 |
| survival 3.8.13 | Kaplan-Meier curve of survival’s veteran data | 97 | 97 | exact | 2e-16 |
| flexsurv 2.4.0 | Hazards of the curves fitted to flexsurv’s bc data by prognostic group | 105 | 105 | exact | 2e-16 |
| flexsurv 2.4.0 | Hazards of the curves fitted to survival’s veteran data, in days | 35 | 35 | exact | 5e-18 |
| survival 3.8.13 | The data’s hazard in the hazard plot of flexsurv’s bc data by prognostic group | 50 | 50 | exact | 3e-15 |
| survival 3.8.13 | The data’s hazard in the hazard plot of survival’s veteran data, in days | 20 | 20 | exact | 0 |
| flexsurvcure 1.3.3 | Cure curves fitted by PExEasy to flexsurv’s bc data by prognostic group | 154 | 154 | within the optimizers’ tolerance (see below) | 6e-7 |
| flexsurvcure 1.3.3 | Cure curves fitted by PExEasy to survival’s colon data (deaths) by treatment, in years | 210 | 210 | within the optimizers’ tolerance (see below) | 2e-7 |
| flexsurvcure 1.3.3 | Cure curves fitted by PExEasy to 400 simulated people, 30% cured, in days | 98 | 98 | within the optimizers’ tolerance (see below) | 2e-8 |
| flexsurvcure 1.3.3 | Cure curves fitted by PExEasy to survival’s veteran data, in days | 30 | 30 | within the optimizers’ tolerance (see below) | 3e-4 |
| flexsurv 2.4.0 | Spline curves fitted by PExEasy to flexsurv’s bc data by prognostic group | 153 | 153 | within the optimizers’ tolerance (see below) | 4e-9 |
| flexsurv 2.4.0 | Hazards of the spline curves fitted to flexsurv’s bc data by prognostic group | 135 | 135 | exact | 1e-15 |
| flexsurv 2.4.0 | Spline curves fitted by PExEasy to survival’s veteran data, in days | 117 | 117 | within the optimizers’ tolerance (see below) | 2e-8 |
| flexsurv 2.4.0 | Hazards of the spline curves fitted to survival’s veteran data, in days | 45 | 45 | exact | 2e-17 |
| flexsurv 2.4.0 | Spline curves fitted by PExEasy to survival’s colon data (deaths) by treatment, in years | 153 | 153 | within the optimizers’ tolerance (see below) | 2e-8 |
| flexsurv 2.4.0 | Hazards of the spline curves fitted to survival’s colon data (deaths) by treatment, in years | 135 | 135 | exact | 2e-16 |
| flexsurv 2.4.0 | Spline curves fitted by PExEasy to survival’s lung data by sex, in days | 135 | 135 | within the optimizers’ tolerance (see below) | 3e-8 |
| flexsurv 2.4.0 | Hazards of the spline curves fitted to survival’s lung data by sex, in days | 90 | 90 | exact | 8e-18 |
| flexsurv 2.4.0 | The user guide’s table of fits to bc, fitted by PExEasy | 12 | 12 | within 1e-4 (see below) | 1e-8 |
| flexsurv 2.4.0 | The user guide’s curves of bc, read from flexsurv | 53 | 53 | exact | 9e-16 |
| flexsurv 2.4.0 | The user guide’s medians of fs1 | 3 | 3 | within twice the change from halving the cycles (see below) | 7e-14 |
| flexsurv 2.4.0 | The supplementary examples’ fs2: medians and restricted means | 6 | 6 | within twice the change from halving the cycles (see below) | 2e-7 |
| flexsurv 2.4.0 | The multi-state vignette’s clock-forward Weibull model (cfwei) | 12 | 12 | within twice the change from halving the cycles (see below) | 3e-4 |
| flexsurv 2.4.0 | The multi-state vignette’s competing risks from No BOS | 5 | 5 | within twice the change from halving the cycles (see below) | 3e-6 |
| flexsurv 2.4.0’s hazards, integrated | The multi-state vignette’s clock-reset Weibull model (crwei) | 12 | 12 | within twice the change from halving the cycles (see below) | 3e-4 |
| flexsurv 2.4.0 | The standardized survival vignette’s model.weibull.sep: survival | 14 | 14 | exact | 6e-17 |
| flexsurv 2.4.0 | The standardized survival vignette’s model.weibull.sep: restricted means | 14 | 14 | within twice the change from halving the cycles (see below) | 1e-6 |
| Gidwani and Russell (2020) | Heart transplant candidates, Table 3 panel C: each 3-year share alone, by rescale_prob() | 15 | 15 | within 0.001 person (see below) | 4e-5 |
| Gidwani and Russell (2020) | Heart transplant candidates, Table 3: the study’s counts by rescale_competing() | 6 | 6 | exact | 6e-16 |
| hesim 0.5.8 | A state with three ways out at 0.3, 0.1 and 0.05 a year: one cycle, competing_prob() of each way’s rate_to_prob() | 6 | 6 | exact | 6e-17 |
| hesim 0.5.8 | A state with three ways out at 0.3, 0.1 and 0.05 a year: a model with monthly cycles | 12 | 12 | exact | 1e-15 |
| survHE 2.0.52 | Bonner trial, locoregional control, as digitized in IPDfromKM 0.1.10 | 12 | 12 | exact | 0 |
| survHE 2.0.52 | bc data, digitized | 23 | 23 | exact | 0 |
| survHE 2.0.52 | Random curves | 3 | 3 | exact | 0 |
| Guyot et al. (2012) | Bonner trial, locoregional control | 9 | 9 | within the reconstruction errors of Guyot et al. (see below) | 0.06 |
| flexsurv 2.4.0, bc data | Data rebuilt from bc’s digitized curves | 22 | 22 | within the reconstruction errors of Guyot et al. (see below) | 0.007 |
| dampack 1.0.2.1000 | hund_strat, 100 strategies | 6 | 6 | exact | 0 |
| dampack 1.0.2.1000 | HIV screening, dampack’s basic cost-effectiveness analysis vignette | 10 | 10 | exact | 0 |
| dampack 1.0.2.1000 | psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | 16 | 16 | exact | 0 |
| dampack 1.0.2.1000 | example_psa means, dampack’s PSA analysis vignette | 4 | 4 | exact | 0 |
| dampack 1.0.2.1000 | example_psa_obj, 3 strategies | 107 | 107 | exact, except near-ties (see below) | 2e-4 |
| dampack 1.0.2.1000 | Sick-Sicker, PExEasy PSA (1,000) | 83 | 83 | exact | 1e-12 |
| dampack 1.0.2.1000 | Sick-Sicker, dampack’s deterministic sensitivity analysis vignette | 12 | 12 | exact | 2e-15 |
| dampack 1.0.2.1000 | Sick-Sicker, dampack’s deterministic sensitivity analysis vignette, one-way analyses | 108 | 108 | exact | 2e-15 |
| dampack 1.0.2.1000 | Sick-Sicker, dampack’s deterministic sensitivity analysis vignette, where the optimal strategy changes | 4 | 4 | between the same two of dampack’s 100 values (see below) | 0.006 |
| dampack 1.0.2.1000 | Sick-Sicker, dampack’s deterministic sensitivity analysis vignette, two-way analysis | 64 | 64 | exact | 4e-15 |
| dampack 1.0.2.1000 | Sick-Sicker, dampack’s PSA generation vignette | 27 | 27 | exact | 3e-15 |
| dampack 1.0.2.1000 | Sick-Sicker, dampack’s PSA generation vignette, distributions | 22 | 22 | exact | 1e-16 |
| dampack 1.0.2.1000 | example_psa, dampack’s value of information vignette | 24 | 24 | within 2 standard errors (see below) | 0.05 |
| BCEA 2.4.83 | Smoking cessation, 4 strategies | 56 | 56 | exact | 2e-15 |
| BCEA 2.4.83 | HIV, PExEasy PSA (1,000) | 34 | 34 | exact | 7e-12 |
| mgcv 1.9.1 | HIV, PExEasy PSA (5,000) | 13 | 13 | within 1% of the EVPPI (see below) | 0.003 |
| mgcv 1.9.1 | Total hip replacement, PExEasy PSA (5,000) | 12 | 12 | within 1% of the EVPPI (see below) | 4e-5 |
| mgcv 1.9.1 | Sick-Sicker, PExEasy PSA (5,000) | 15 | 15 | within 1% of the EVPPI (see below) | 6e-4 |
| mgcv 1.9.1 | HIV, PExEasy PSA (5,000), groups of parameters | 3 | 3 | within 1% of the EVPPI (see below) | 6e-6 |
| mgcv 1.9.1 | Total hip replacement, PExEasy PSA (5,000), groups of parameters | 3 | 3 | within 1% of the EVPPI (see below) | 5e-6 |
| mgcv 1.9.1 | Sick-Sicker, PExEasy PSA (5,000), groups of parameters | 3 | 3 | within 1% of the EVPPI (see below) | 0.007 |
| voi 1.0.3 | HIV, PExEasy PSA (1,000), groups of parameters | 1 | 1 | exact | 6e-14 |
| voi 1.0.3 | Total hip replacement, PExEasy PSA (1,000), groups of parameters | 2 | 2 | exact | 2e-14 |
| voi 1.0.3 | Sick-Sicker, PExEasy PSA (1,000), groups of parameters | 1 | 1 | exact | 0 |
| mgcv 1.9.1 | Total hip replacement, PExEasy PSA (5,000), studies | 21 | 21 | within 1% of the EVSI (see below) | 1e-4 |
| mgcv 1.9.1 | Sick-Sicker, PExEasy PSA (5,000), studies | 14 | 14 | within 1% of the EVSI (see below) | 7e-5 |
| voi 1.0.3 | Sick-Sicker, PExEasy PSA (5,000), studies | 22 | 22 | exact | 0 |
| voi 1.0.3 | Total hip replacement, PExEasy PSA (5,000), studies | 11 | 11 | exact | 0 |
| Exact EVSI (closed form) | One cycle, net benefit linear in its parameters, 12 PSAs (20,000) | 9 | 9 | within 4 standard errors | 0.03 |
| mgcv 1.9.1 | HIV, PExEasy PSA (5,000), posterior of the regressions | 2 | 2 | within 0.1%, exact for straight lines and means (see below) | 6e-7 |
| voi 1.0.3 | HIV, PExEasy PSA (5,000), standard errors | 4 | 4 | within 4 Monte Carlo standard errors (see below) | 0.06 |
| mgcv 1.9.1 | Total hip replacement, PExEasy PSA (5,000), posterior of the regressions | 9 | 9 | within 0.1%, exact for straight lines and means (see below) | 8e-5 |
| voi 1.0.3 | Total hip replacement, PExEasy PSA (5,000), standard errors | 18 | 18 | within 4 Monte Carlo standard errors (see below) | 0.01 |
| mgcv 1.9.1 | Sick-Sicker, PExEasy PSA (5,000), posterior of the regressions | 12 | 12 | within 0.1%, exact for straight lines and means (see below) | 9e-5 |
| voi 1.0.3 | Sick-Sicker, PExEasy PSA (5,000), standard errors | 8 | 8 | within 4 Monte Carlo standard errors (see below) | 0.05 |
| voi 1.0.3 | Sick-Sicker, PExEasy PSA (5,000), studies with uncertain costs | 42 | 42 | exact | 3e-16 |
| voi 1.0.3 | Total hip replacement, PExEasy PSA (5,000), studies with uncertain costs | 21 | 21 | exact | 3e-16 |
| voi 1.0.3 | Two parameters, voi’s overview vignette (10,000) | 4 | 4 | exact | 2e-16 |
| voi 1.0.3 | Chemotherapy, voi’s samples (10,000) | 1 | 1 | exact | 0 |
| Exact EVPI (closed form) | Two parameters, voi’s overview vignette (10,000) | 3 | 3 | within 4 standard errors | 0.008 |
| voi 1.0.3 | Two parameters, voi’s overview vignette (10,000), EVPPI | 9 | 9 | within 1% of the EVPPI (see below) | 9e-5 |
| voi 1.0.3 | Two parameters, voi’s overview vignette (10,000), studies | 9 | 9 | within 1% of the EVSI (see below) | 6e-4 |
| Exact EVPPI and EVSI (closed forms) | Two parameters, voi’s overview vignette, 100 PSAs (10,000) | 15 | 15 | within 4 standard errors | 6e-4 |
| voi 1.0.3 | Chemotherapy, voi’s plots vignette (5,000) | 51 | 51 | exact | 2e-12 |
| voi 1.0.3 | Chemotherapy, voi’s plots vignette (5,000), EVPPI | 51 | 51 | within 2 standard errors (see below) | 0.06 |
| voi 1.0.3 | Chemotherapy, voi’s plots vignette, studies with uncertain costs | 294 | 294 | exact | 1e-15 |
| rdecision 1.3.1 | Diet or exercise, rdecision’s vignette DT00 | 13 | 13 | exact | 3e-14 |
| Closed forms in rdecision’s vignette DT00 | Diet or exercise, rdecision’s vignette DT00 | 5 | 5 | exact | 1e-15 |
| rdecision 1.3.1 | Diet or exercise, rdecision’s vignette DT00, thresholds | 2 | 2 | within rdecision’s tolerance (see below) | 9e-4 |
| rdecision 1.3.1 | Migraine, rdecision’s vignette DT01 | 35 | 35 | exact | 2e-16 |
| rdecision 1.3.1 | Migraine, rdecision’s vignette DT01, one-way analyses | 10 | 10 | exact | 4e-16 |
| rdecision 1.3.1 | Migraine, rdecision’s vignette DT01, thresholds | 3 | 3 | within rdecision’s tolerance (see below) | 9e-5 |
| rdecision 1.3.1 | Tegaderm, rdecision’s vignette DT02 | 2 | 2 | exact | 2e-16 |
| rdecision 1.3.1 | Tegaderm, rdecision’s vignette DT02, one-way analyses | 22 | 22 | exact | 5e-15 |
| rdecision 1.3.1 | Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | 34 | 34 | exact | 2e-16 |
| rdecision 1.3.1 | Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3, thresholds | 2 | 2 | within rdecision’s tolerance (see below) | 0.005 |
| Closed forms | Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3, thresholds | 2 | 2 | exact | 3e-16 |
| Evans et al. (1997) | Migraine | 3 | 3 | within 5% (see below) | 0.04 |
| Briggs et al. (2006) | Migraine, Box 2.3 | 6 | 6 | to the published digits | 0.004 |
| Jenks et al. (2016) | Tegaderm, baseline CRBSI rate 0.3 | 1 | 1 | to the published digits | 0.004 |
| rdecision 1.3.1 | Prosthetic heart valve, rdecision’s vignette SM00 | 5 | 5 | exact | 4e-16 |
| Sonnenberg and Beck (1993) | Prosthetic heart valve, 10,000 people, cycles 1 and 2 | 10 | 10 | to the published digits | 0 |
| Sonnenberg and Beck (1993) | Prosthetic heart valve, 10,000 people, cycles 23 and 24 | 10 | 10 | within the tolerances of rdecision’s tests (see below) | 0.5 |
| rdecision 1.3.1 | HIV, rdecision’s vignette SM01 | 8 | 8 | exact | 4e-15 |
| rdecision 1.3.1 | HIV, rdecision’s vignette SM01, PSA (1,000 runs; PExEasy 10,000 samples) | 6 | 6 | within 4 standard errors | 0.01 |
| Briggs et al. (2006), their workbook’s runs (rdecision’s BriggsEx47) | HIV, PSA (1,000 runs; PExEasy 10,000 samples) | 6 | 6 | within 4 standard errors | 0.04 |
| rdecision 1.3.1 | Knee replacement, rdecision’s vignette SM02, after 10 years | 16 | 16 | exact | 6e-15 |
| Dong and Buxton (2006) | Knee replacement, Table 4 after 10 years | 16 | 16 | within the tolerances of rdecision’s tests (see below) | 0.04 |
| rdecision 1.3.1 | Knee replacement, rdecision’s vignette SM02, PSA (2,000 runs; PExEasy 10,000 samples) | 6 | 6 | within 4 standard errors | 0.02 |

All 7,394 numbers agree. “Exact” means a relative difference below one
in a billion: the remaining differences, of the order of 1e-12 or less,
come from adding up the same numbers in a different order. The relative
difference is the difference divided by the reference value (or by 1 for
values below 1, such as probabilities).

### Numbers that depend on chance

288 of the numbers depend on chance: averages over simulated patients,
summaries of probabilistic analyses and Monte Carlo estimates of the
value of information, each compared with an exact value or with another
package’s own estimate. Each agrees if its difference from the reference
is at most four standard errors of that difference.

The limit of four comes from judging all of them together. If PExEasy
were exactly right, each of these numbers would still differ by more
than three standard errors once in 370 times, so 0.78 of them would on
average: were they independent, a limit of three would fail a correct
program in 54% of its runs. A difference of more than four standard
errors happens about once in 16,000 times, and the chance that any of
the 288 numbers has one is at most 1.8% (Bonferroni’s bound, which holds
however the numbers depend on one another). This is the usual correction
for many comparisons: for an overall chance of 5% it gives a limit of
3.75 standard errors, and for 1% a limit of 4.14.

The price of a wider limit is that a real difference must be larger to
be seen: one of four standard errors passes half the time, where a limit
of three would catch it 84% of the time. The hip replacement model of
hesim, the check that found that WARDEN 2.0.6’s random numbers were
related, therefore simulates enough patients for that error to be 4.6 to
5.3 standard errors (see *Individual patients in continuous time*).

The differences behave as chance predicts. The number of them beyond two
standard errors is 5, where chance alone gives 13.1 on average, the
number beyond three is 1, where it gives 0.78, and the largest
difference is 3.07 standard errors. The limit was three standard errors
(1.96 for one microsimulation) until each simulated patient was given a
random number stream of its own (see
[`?run_sim`](https://pexeasy.ipen.page/reference/run_sim.md)). The new
streams moved one number, the discounted cost at death in year 5 of the
exponential model (see *Closed forms*), to 3.07 standard errors below
its exact value. That cost is exactly what the patients’ simulated times
of death give, and those times follow the exponential distribution
(Kolmogorov–Smirnov test, p = 0.17; deaths in each year, chi-squared
test, p = 0.26): by chance, fewer patients died in year 5 than expected,
1,016 against 1,117.

Two regressions fitted to the same samples are a different case: their
estimates differ by method, not by chance, and are allowed two of
PExEasy’s standard errors, as described with them (dampack and voi).

## Published models

### HIV and total hip replacement

The HIV model (Chancellor et al. 1997) and the total hip replacement
model from *Decision Modelling for Health Economic Evaluation* (Briggs,
Claxton and Sculpher 2006) are included as examples. Both are set to the
conventions of the book: the HIV model counts the cohort at the end of
each cycle and the hip replacement model at the start.

``` r

hiv <- pex_run(pex_example("hiv"))$summary
diff(hiv$cost) / diff(hiv$ly)     # published: 6,276 per life year gained
#> [1] 6275.956
thr <- pex_run(pex_example("thr"))$summary
diff(thr$cost) / diff(thr$qaly)   # published: 2,199 per QALY gained
#> [1] 2198.977
```

### The Sick-Sicker tutorial

The Sick-Sicker model with four strategies comes from the DARTH group’s
introductory tutorial on cohort state-transition models (Alarid-Escudero
et al. 2023a). The tutorial counts the cohort at the 76 cycle boundaries
(years 0 to 75), discounts each boundary at its own time and weights
them as its code does: 1/3 at the first and last boundary, and
alternately 2/3 and 4/3 in between. Simpson’s 1/3 rule needs an even
number of cycles; with 75 cycles these weights add up to 74.67 years
rather than 75.

PExEasy can count the cohort at the start of each cycle, so 76 cycles
counted at their start are the tutorial’s 76 boundaries, and a
calculation can hold the weight of each boundary:

``` r

m <- pex_example("sick_sicker")
m$settings$n_cycles <- 76
m$settings$correction <- "start"
m$settings$discount_timing <- "start"
weight <- "ifelse(cycle == 1 | cycle == 76, 1/3, ifelse(cycle %% 2 == 0, 2/3, 4/3))"
m$calculations <- rbind(m$calculations, data.frame(
  name = "w", description = "Weight of the cycle boundary in the tutorial",
  expression = weight))
m$state_values$expression <- paste0("(", m$state_values$expression, ") * w")
darth <- pex_run(m)$summary
icers <- pex_icer(darth$cost, darth$qaly, darth$strategy)
icers[, c("strategy", "cost", "effect", "status", "icer")]
#>   strategy     cost   effect    status      icer
#> 1      SoC 151579.9 20.71133 reference        NA
#> 2        B 259100.4 22.18447  frontier  72987.64
#> 3        A 284804.5 21.49866 dominated        NA
#> 4       AB 378875.2 23.13684  frontier 125763.79
```

The weight multiplies the utilities too, so
[`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
warns that some utilities are above 1; here that is intended. The
results match Tables 4 and 5 of the tutorial to the published digits:

| Quantity      | Strategy |      PExEasy | Published | Difference |
|:--------------|:---------|-------------:|----------:|-----------:|
| cost          | SoC      |  151,579.866 |   151,580 |      -0.13 |
| cost          | A        | 284,804.5134 |   284,805 |      -0.49 |
| cost          | B        | 259,100.4106 |   259,100 |       0.41 |
| cost          | AB       | 378,875.1984 |   378,875 |        0.2 |
| QALYs         | SoC      |  20.71133146 |    20.711 |    0.00033 |
| QALYs         | A        |  21.49866281 |    21.499 |   -0.00034 |
| QALYs         | B        |  22.18446514 |    22.184 |    0.00047 |
| QALYs         | AB       |  23.13684414 |    23.137 |   -0.00016 |
| ICER per QALY | B        | 72,987.63607 |    72,988 |      -0.36 |
| ICER per QALY | AB       | 125,763.7858 |   125,764 |      -0.21 |

The `"sick_sicker"` example itself keeps PExEasy’s defaults (the
trapezoidal correction, each cycle discounted from its start), which
give totals about 2% (costs) and 3% (QALYs) higher than the tutorial’s.
The conclusions are the same: A is dominated, and the ICERs are 73,132
for B and 125,534 for AB.

## WARDEN’s discrete event simulation engine

WARDEN’s article [Example for a Markov
Model](https://jsanchezalv.github.io/WARDEN/articles/example_markov.html)
runs a four-state Markov model through WARDEN’s discrete event
simulation engine. The same model in PExEasy:

``` r

states <- c("S1", "S2", "S3", "Dead")
P <- list(noint = c(0.4, 0.3, 0.2, 0.1,  0.1, 0.4, 0.3, 0.2,
                    0.1, 0.1, 0.5, 0.3,  0, 0, 0, 1),
          int   = c(0.5, 0.3, 0.1, 0.1,  0.2, 0.4, 0.3, 0.1,
                    0.1, 0.2, 0.5, 0.2,  0, 0, 0, 1))
markov <- pex_model(
  name = "WARDEN Markov article",
  settings = pex_settings(n_cycles = 30, discount_costs = 0.03,
                          discount_effects = 0.03, correction = "start",
                          discount_timing = "start", comparator = "noint"),
  states = data.frame(name = states, initial = c(1, 0, 0, 0),
                      dead = states == "Dead"),
  strategies = names(P),
  transitions = data.frame(strategy = rep(names(P), each = 16),
                           from = rep(states, each = 4), to = states,
                           expression = as.character(unlist(P))),
  state_values = data.frame(
    strategy = rep(names(P), each = 8), state = states,
    value = rep(c("utility", "cost"), each = 4),
    expression = c("0.9", "0.75", "0.6", "0", "2000", "4000", "7000", "0",
                   "0.9", "0.75", "0.6", "0", "1000", "3000", "6000", "0"))
)
pex <- pex_run(markov)$summary
pex[, c("strategy", "cost", "qaly", "cost_undisc", "qaly_undisc")]
#>   strategy     cost     qaly cost_undisc qaly_undisc
#> 1    noint 19217.08 3.641699    21681.18    4.002293
#> 2      int 18809.81 5.148913    22891.52    6.032475
```

### The cohort, one event per cycle

As in WARDEN’s article, one simulated patient carries the cohort trace
and each cycle is an event. At each event the rewards of the cycle that
has just ended are set from the trace, and then the trace moves on.

``` r

markov_inputs <- add_item(
  transition = matrix(if (arm == "noint") {
    c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1)
  } else {
    c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1)
  }, 4, byrow = TRUE),
  utility = c(0.9, 0.75, 0.6, 0),
  cost = if (arm == "noint") c(2000, 4000, 7000, 0) else c(1000, 3000, 6000, 0)
)
markov_events <- add_tte(arm = c("noint", "int"), evts = c("start", "cycle"),
                         input = { start <- 0; cycle <- 1 })

cohort_inputs <- markov_inputs |>
  add_item(trace = c(1, 0, 0, 0), cycle_time = 0,
           q_default = trace %*% utility, c_default = trace %*% cost)
cohort_reactions <- add_reactevt(name_evt = "start", input = {
    new_event(list(cycle = curtime + 1))
  }) |>
  add_reactevt(name_evt = "cycle", input = {
    q_default <- trace %*% utility
    c_default <- trace %*% cost
    cycle_time <- cycle_time + 1
    trace <- trace %*% transition
    if (cycle_time == 30) {
      curtime <- Inf
    } else {
      new_event(list(cycle = curtime + 1))
    }
  })

cohort <- run_sim(
  npats = 1, n_sim = 1, psa_bool = FALSE, arm_list = c("noint", "int"),
  common_all_inputs = add_item(drc = 0.03, drq = 0.03),
  unique_pt_inputs = cohort_inputs, init_event_list = markov_events,
  evt_react_list = cohort_reactions, util_ongoing_list = "q_default",
  cost_ongoing_list = "c_default", accum_backwards = TRUE
)[[1]][[1]]
```

Two conventions differ:

- The rewards set at an event belong to the cycle that has just ended,
  so WARDEN must add them up backwards, from the previous event to this
  one (`accum_backwards = TRUE`). By default it adds them up forwards,
  from this event to the next. WARDEN’s own article uses the default, so
  its totals count the starting cohort twice and leave out the last
  cycle (4.90 instead of 4.00 undiscounted QALYs without the
  intervention); the article’s code run here counts backwards.
- WARDEN adds up rewards continuously in time and discounts them
  continuously, so a cycle that starts at year *t* is discounted by
  1.03^(−*t*) (as in PExEasy) times the average discount factor within
  the cycle, (1 − 1/1.03) / log(1.03) = 0.985365. The table compares
  PExEasy’s discounted results times this factor.

With these, the results are the same:

``` r

kappa <- (1 - 1 / 1.03) / log(1.03)
data.frame(strategy = pex$strategy,
           qaly_pex = pex$qaly * kappa,
           qaly_warden = cohort$total_qalys[pex$strategy],
           cost_pex = pex$cost * kappa,
           cost_warden = cohort$total_costs[pex$strategy], row.names = NULL)
#>   strategy qaly_pex qaly_warden cost_pex cost_warden
#> 1    noint 3.588404    3.588404 18935.84    18935.84
#> 2      int 5.073559    5.073559 18534.53    18534.53
```

| Quantity                       | Strategy |      PExEasy |       WARDEN | Difference |
|:-------------------------------|:---------|-------------:|-------------:|-----------:|
| cost, undiscounted             | noint    | 21,681.18331 | 21,681.18331 |          0 |
| cost, undiscounted             | int      | 22,891.52207 | 22,891.52207 |          0 |
| QALYs, undiscounted            | noint    |   4.00229286 |   4.00229286 |          0 |
| QALYs, undiscounted            | int      |  6.032474718 |  6.032474718 |   -8.9e-16 |
| cost, discounted continuously  | noint    | 18,935.83911 | 18,935.83911 |   -1.8e-11 |
| cost, discounted continuously  | int      | 18,534.52819 | 18,534.52819 |   -1.8e-11 |
| QALYs, discounted continuously | noint    |  3.588403602 |  3.588403602 |   -3.1e-15 |
| QALYs, discounted continuously | int      |  5.073559407 |  5.073559407 |   -6.2e-15 |

### Individuals, one at a time

The same model can be run as a microsimulation: each simulated person
moves between states at random once a year, until death or year 30. The
averages converge to the cohort results as the number of people grows.

With 20,000 people per arm (about 30 seconds) every average is within
0.9 standard errors of PExEasy’s result:

``` r

micro_inputs <- markov_inputs |>
  add_item(state = 1, cycle_time = 0, q_default = utility[1], c_default = cost[1])
micro_reactions <- add_reactevt(name_evt = "start", input = { NULL }) |>
  add_reactevt(name_evt = "cycle", input = {
    state <- draw_categorical(runif(1), transition[state, ])
    q_default <- utility[state]
    c_default <- cost[state]
    cycle_time <- cycle_time + 1
    if (state == 4 || cycle_time == 30) {
      curtime <- Inf
    } else {
      new_event(list(cycle = curtime + 1))
    }
  })
micro <- run_sim(
  npats = 20000, n_sim = 1, psa_bool = FALSE, arm_list = c("noint", "int"),
  common_all_inputs = add_item(drc = 0.03, drq = 0.03),
  unique_pt_inputs = micro_inputs, init_event_list = markov_events,
  evt_react_list = micro_reactions, util_ongoing_list = "q_default",
  cost_ongoing_list = "c_default", seed = 1
)[[1]][[1]]
```

Each person’s totals are added up from the event-level results in
`micro$merged_df` and then averaged:

| Quantity | Strategy | PExEasy | WARDEN | Difference | Allowed (4 SE) |
|:---|:---|---:|---:|---:|---:|
| cost, discounted continuously | noint | 18,935.83911 | 18,915.3943 | 20 | 430 |
| cost, discounted continuously | int | 18,534.52819 | 18,626.39621 | -92 | 460 |
| QALYs, discounted continuously | noint | 3.588403602 | 3.58638241 | 0.002 | 0.065 |
| QALYs, discounted continuously | int | 5.073559407 | 5.094236185 | -0.021 | 0.099 |
| life years, undiscounted | noint | 5.239481087 | 5.23885 | 0.00063 | 0.11 |
| life years, undiscounted | int | 7.788303878 | 7.82895 | -0.041 | 0.18 |

## heemod

heemod (Filipović-Pierucci et al. 2017) reproduces the HIV and hip
replacement models in its vignette “Reproducing Exact Results from
DMHEE”. That code was run unchanged and its results per person compared
with PExEasy’s examples. A three-state model with age-dependent
mortality, a hazard ratio on progression and strategy-specific costs was
also built in both packages, with annual cycles over 40 years and
monthly cycles over 20 years. heemod’s `method = "life-table"` is
PExEasy’s trapezoidal correction. With monthly cycles (`period = 12`),
heemod gives every month of a year the same discount factor unless
`discount()` is given `linear = TRUE`; with it, heemod discounts by
exact time, as PExEasy does.

| Model | Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|:---|---:|---:|---:|
| HIV | cost | Monotherapy | 44,663.45356 | 44,663.45356 | 1.5e-11 |
| HIV | cost | Combination | 50,601.65133 | 50,601.65133 | 0 |
| HIV | life years | Monotherapy | 7.991206646 | 7.991206646 | 2.7e-15 |
| HIV | life years | Combination | 8.937388892 | 8.937388892 | 0 |
| THR | cost | Standard | 512.4326665 | 512.4326665 | 0 |
| THR | cost | NP1 | 610.3112455 | 610.3112455 | -1.1e-13 |
| THR | QALYs | Standard | 14.65283011 | 14.65283011 | 3.6e-15 |
| THR | QALYs | NP1 | 14.69734106 | 14.69734106 | -3.6e-15 |
| Three states, annual cycles, 40 years | cost | old | 13,375.36242 | 13,375.36242 | -1.8e-12 |
| Three states, annual cycles, 40 years | cost | new | 22,427.3901 | 22,427.3901 | 7.3e-12 |
| Three states, annual cycles, 40 years | QALYs | old | 11.76057064 | 11.76057064 | -1.8e-15 |
| Three states, annual cycles, 40 years | QALYs | new | 12.81309453 | 12.81309453 | 3.6e-15 |
| Three states, monthly cycles, 20 years | cost | old | 10,842.49081 | 10,842.49081 | 9.1e-12 |
| Three states, monthly cycles, 20 years | cost | new | 18,892.08012 | 18,892.08012 | 3.6e-12 |
| Three states, monthly cycles, 20 years | QALYs | old | 10.13448372 | 10.13448372 | 3.6e-15 |
| Three states, monthly cycles, 20 years | QALYs | new | 10.7579559 | 10.7579559 | -1.8e-15 |
| Budget impact, annual cycles | budget impact in year 1 | all strategies | 6e+05 | 6e+05 | 0 |
| Budget impact, annual cycles | budget impact in year 2 | all strategies | 761,801.5371 | 761,801.5371 | -4.7e-10 |
| Budget impact, annual cycles | budget impact in year 3 | all strategies | 967,247.4403 | 967,247.4403 | 0 |
| Budget impact, annual cycles | budget impact in year 4 | all strategies | 1,211,490.903 | 1,211,490.903 | 0 |
| Budget impact, annual cycles | budget impact in year 5 | all strategies | 1,490,549.768 | 1,490,549.768 | 0 |
| Budget impact, annual cycles | cost in year 1, current mix | all strategies | 1,200,000 | 1,200,000 | 0 |
| Budget impact, annual cycles | cost in year 2, current mix | all strategies | 1,796,000 | 1,796,000 | 0 |
| Budget impact, annual cycles | cost in year 3, current mix | all strategies | 2,345,480 | 2,345,480 | 0 |
| Budget impact, annual cycles | cost in year 4, current mix | all strategies | 2,850,272.4 | 2,850,272.4 | 0 |
| Budget impact, annual cycles | cost in year 5, current mix | all strategies | 3,312,552.212 | 3,312,552.212 | 0 |
| Budget impact, annual cycles | drug cost in year 1, current mix | all strategies | 1e+06 | 1e+06 | 0 |
| Budget impact, annual cycles | drug cost in year 2, current mix | all strategies | 1,080,000 | 1,080,000 | 0 |
| Budget impact, annual cycles | drug cost in year 3, current mix | all strategies | 1,150,400 | 1,150,400 | 0 |
| Budget impact, annual cycles | drug cost in year 4, current mix | all strategies | 1,212,352 | 1,212,352 | 0 |
| Budget impact, annual cycles | drug cost in year 5, current mix | all strategies | 1,266,869.76 | 1,266,869.76 | 0 |
| Budget impact, annual cycles | care cost in year 1, current mix | all strategies | 2e+05 | 2e+05 | 0 |
| Budget impact, annual cycles | care cost in year 2, current mix | all strategies | 716,000 | 716,000 | 0 |
| Budget impact, annual cycles | care cost in year 3, current mix | all strategies | 1,195,080 | 1,195,080 | 0 |
| Budget impact, annual cycles | care cost in year 4, current mix | all strategies | 1,637,920.4 | 1,637,920.4 | 2.3e-10 |
| Budget impact, annual cycles | care cost in year 5, current mix | all strategies | 2,045,682.452 | 2,045,682.452 | -2.3e-10 |
| Budget impact, annual cycles | cost in year 1, new mix | all strategies | 1,800,000 | 1,800,000 | 0 |
| Budget impact, annual cycles | cost in year 2, new mix | all strategies | 2,557,801.537 | 2,557,801.537 | -4.7e-10 |
| Budget impact, annual cycles | cost in year 3, new mix | all strategies | 3,312,727.44 | 3,312,727.44 | 0 |
| Budget impact, annual cycles | cost in year 4, new mix | all strategies | 4,061,763.303 | 4,061,763.303 | 0 |
| Budget impact, annual cycles | cost in year 5, new mix | all strategies | 4,803,101.98 | 4,803,101.98 | 0 |
| Budget impact, annual cycles | drug cost in year 1, new mix | all strategies | 1,600,000 | 1,600,000 | 0 |
| Budget impact, annual cycles | drug cost in year 2, new mix | all strategies | 1,878,992.315 | 1,878,992.315 | 0 |
| Budget impact, annual cycles | drug cost in year 3, new mix | all strategies | 2,194,384.054 | 2,194,384.054 | 0 |
| Budget impact, annual cycles | drug cost in year 4, new mix | all strategies | 2,544,103.796 | 2,544,103.796 | 0 |
| Budget impact, annual cycles | drug cost in year 5, new mix | all strategies | 2,926,142.074 | 2,926,142.074 | 0 |
| Budget impact, annual cycles | care cost in year 1, new mix | all strategies | 2e+05 | 2e+05 | 0 |
| Budget impact, annual cycles | care cost in year 2, new mix | all strategies | 678,809.2224 | 678,809.2224 | -1.2e-10 |
| Budget impact, annual cycles | care cost in year 3, new mix | all strategies | 1,118,343.386 | 1,118,343.386 | -2.3e-10 |
| Budget impact, annual cycles | care cost in year 4, new mix | all strategies | 1,517,659.507 | 1,517,659.507 | 0 |
| Budget impact, annual cycles | care cost in year 5, new mix | all strategies | 1,876,959.906 | 1,876,959.906 | 0 |
| Budget impact, monthly cycles | budget impact in year 1 | all strategies | 564,574.7733 | 564,574.7733 | -2.3e-10 |
| Budget impact, monthly cycles | budget impact in year 2 | all strategies | 722,409.588 | 722,409.588 | -4.7e-10 |
| Budget impact, monthly cycles | budget impact in year 3 | all strategies | 921,941.8043 | 921,941.8043 | -1.4e-9 |
| Budget impact, monthly cycles | budget impact in year 4 | all strategies | 1,158,879.456 | 1,158,879.456 | -1.4e-9 |
| Budget impact, monthly cycles | budget impact in year 5 | all strategies | 1,429,655.627 | 1,429,655.627 | -9.3e-10 |
| Budget impact, monthly cycles | cost in year 1, current mix | all strategies | 1,355,556.215 | 1,355,556.215 | 0 |
| Budget impact, monthly cycles | cost in year 2, current mix | all strategies | 1,893,582.53 | 1,893,582.53 | -4.7e-10 |
| Budget impact, monthly cycles | cost in year 3, current mix | all strategies | 2,389,391.326 | 2,389,391.326 | 0 |
| Budget impact, monthly cycles | cost in year 4, current mix | all strategies | 2,844,767.778 | 2,844,767.778 | -4.7e-10 |
| Budget impact, monthly cycles | cost in year 5, current mix | all strategies | 3,261,766.602 | 3,261,766.602 | -9.3e-10 |
| Budget impact, monthly cycles | drug cost in year 1, current mix | all strategies | 944,615.4079 | 944,615.4079 | 0 |
| Budget impact, monthly cycles | drug cost in year 2, current mix | all strategies | 1,021,925.323 | 1,021,925.323 | -2.3e-10 |
| Budget impact, monthly cycles | drug cost in year 3, current mix | all strategies | 1,090,100.51 | 1,090,100.51 | -2.3e-10 |
| Budget impact, monthly cycles | drug cost in year 4, current mix | all strategies | 1,150,220.305 | 1,150,220.305 | -2.3e-10 |
| Budget impact, monthly cycles | drug cost in year 5, current mix | all strategies | 1,203,236.509 | 1,203,236.509 | 0 |
| Budget impact, monthly cycles | care cost in year 1, current mix | all strategies | 410,940.8071 | 410,940.8071 | 0 |
| Budget impact, monthly cycles | care cost in year 2, current mix | all strategies | 871,657.2075 | 871,657.2075 | -2.3e-10 |
| Budget impact, monthly cycles | care cost in year 3, current mix | all strategies | 1,299,290.815 | 1,299,290.815 | 2.3e-10 |
| Budget impact, monthly cycles | care cost in year 4, current mix | all strategies | 1,694,547.473 | 1,694,547.473 | -4.7e-10 |
| Budget impact, monthly cycles | care cost in year 5, current mix | all strategies | 2,058,530.093 | 2,058,530.093 | -7e-10 |
| Budget impact, monthly cycles | cost in year 1, new mix | all strategies | 1,920,130.988 | 1,920,130.988 | -2.3e-10 |
| Budget impact, monthly cycles | cost in year 2, new mix | all strategies | 2,615,992.118 | 2,615,992.118 | -9.3e-10 |
| Budget impact, monthly cycles | cost in year 3, new mix | all strategies | 3,311,333.13 | 3,311,333.13 | -1.4e-9 |
| Budget impact, monthly cycles | cost in year 4, new mix | all strategies | 4,003,647.234 | 4,003,647.234 | -1.9e-9 |
| Budget impact, monthly cycles | cost in year 5, new mix | all strategies | 4,691,422.23 | 4,691,422.23 | -1.9e-9 |
| Budget impact, monthly cycles | drug cost in year 1, new mix | all strategies | 1,525,867.291 | 1,525,867.291 | -2.3e-10 |
| Budget impact, monthly cycles | drug cost in year 2, new mix | all strategies | 1,796,284.424 | 1,796,284.424 | -4.7e-10 |
| Budget impact, monthly cycles | drug cost in year 3, new mix | all strategies | 2,102,242.502 | 2,102,242.502 | -9.3e-10 |
| Budget impact, monthly cycles | drug cost in year 4, new mix | all strategies | 2,441,720.022 | 2,441,720.022 | -9.3e-10 |
| Budget impact, monthly cycles | drug cost in year 5, new mix | all strategies | 2,812,759.812 | 2,812,759.812 | -9.3e-10 |
| Budget impact, monthly cycles | care cost in year 1, new mix | all strategies | 394,263.6969 | 394,263.6969 | -1.2e-10 |
| Budget impact, monthly cycles | care cost in year 2, new mix | all strategies | 819,707.6948 | 819,707.6948 | 0 |
| Budget impact, monthly cycles | care cost in year 3, new mix | all strategies | 1,209,090.628 | 1,209,090.628 | -4.7e-10 |
| Budget impact, monthly cycles | care cost in year 4, new mix | all strategies | 1,561,927.213 | 1,561,927.213 | -1.2e-9 |
| Budget impact, monthly cycles | care cost in year 5, new mix | all strategies | 1,878,662.418 | 1,878,662.418 | -9.3e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 1, sample 1 | all strategies | 6e+05 | 6e+05 | 0 |
| Budget impact of PSA samples, annual cycles | budget impact in year 2, sample 1 | all strategies | 755,956.4928 | 755,956.4928 | -2.3e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 3, sample 1 | all strategies | 954,301.5057 | 954,301.5057 | -4.7e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 4, sample 1 | all strategies | 1,189,783.997 | 1,189,783.997 | 0 |
| Budget impact of PSA samples, annual cycles | budget impact in year 5, sample 1 | all strategies | 1,458,091.175 | 1,458,091.175 | 9.3e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 1, sample 2 | all strategies | 6e+05 | 6e+05 | 0 |
| Budget impact of PSA samples, annual cycles | budget impact in year 2, sample 2 | all strategies | 746,240.0825 | 746,240.0825 | 0 |
| Budget impact of PSA samples, annual cycles | budget impact in year 3, sample 2 | all strategies | 935,424.6995 | 935,424.6995 | -4.7e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 4, sample 2 | all strategies | 1,161,817.96 | 1,161,817.96 | -1.4e-9 |
| Budget impact of PSA samples, annual cycles | budget impact in year 5, sample 2 | all strategies | 1,420,858.066 | 1,420,858.066 | -4.7e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 1, sample 3 | all strategies | 6e+05 | 6e+05 | 0 |
| Budget impact of PSA samples, annual cycles | budget impact in year 2, sample 3 | all strategies | 751,861.9345 | 751,861.9345 | -2.3e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 3, sample 3 | all strategies | 947,411.3091 | 947,411.3091 | 4.7e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 4, sample 3 | all strategies | 1,181,306.99 | 1,181,306.99 | -4.7e-10 |
| Budget impact of PSA samples, annual cycles | budget impact in year 5, sample 3 | all strategies | 1,449,286.362 | 1,449,286.362 | -4.7e-10 |
| Budget impact of scenarios, annual cycles | budget impact in year 1, Base case | all strategies | 6e+05 | 6e+05 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 2, Base case | all strategies | 761,801.5371 | 761,801.5371 | -4.7e-10 |
| Budget impact of scenarios, annual cycles | budget impact in year 3, Base case | all strategies | 967,247.4403 | 967,247.4403 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 4, Base case | all strategies | 1,211,490.903 | 1,211,490.903 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 5, Base case | all strategies | 1,490,549.768 | 1,490,549.768 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 1, Slower progression | all strategies | 6e+05 | 6e+05 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 2, Slower progression | all strategies | 794,849.1548 | 794,849.1548 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 3, Slower progression | all strategies | 1,037,517.103 | 1,037,517.103 | 4.7e-10 |
| Budget impact of scenarios, annual cycles | budget impact in year 4, Slower progression | all strategies | 1,324,908.099 | 1,324,908.099 | 4.7e-10 |
| Budget impact of scenarios, annual cycles | budget impact in year 5, Slower progression | all strategies | 1,654,290.451 | 1,654,290.451 | 9.3e-10 |
| Budget impact of scenarios, annual cycles | budget impact in year 1, Smaller effect | all strategies | 6e+05 | 6e+05 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 2, Smaller effect | all strategies | 764,933.421 | 764,933.421 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 3, Smaller effect | all strategies | 971,649.0104 | 971,649.0104 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 4, Smaller effect | all strategies | 1,215,290.418 | 1,215,290.418 | 0 |
| Budget impact of scenarios, annual cycles | budget impact in year 5, Smaller effect | all strategies | 1,491,723.899 | 1,491,723.899 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 0.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.9606054609 | 0.9606054609 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 1, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.9057761366 | 0.9057761366 | 1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 1.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.8456535664 | 0.8456535664 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 2, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.7837417457 | 0.7837417457 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 2.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.7220339368 | 0.7220339368 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 3, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.6618001614 | 0.6618001614 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 3.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.5681064974 | 0.5681064974 | -1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 4, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.4844187436 | 0.4844187436 | -5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 4.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.4105457091 | 0.4105457091 | -5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.3459888176 | 0.3459888176 | -5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 5.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.2900658404 | 0.2900658404 | -5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 6, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.2419979614 | 0.2419979614 | -5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 6.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.2009707816 | 0.2009707816 | -5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 7, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.1661762936 | 0.1661762936 | -5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 7.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.136840795 | 0.136840795 | -2.8e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 8, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.1122424068 | 0.1122424068 | -1.4e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 8.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.09172096592 | 0.09172096592 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 9, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.07468240924 | 0.07468240924 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 9.5, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.06059926933 | 0.06059926933 | 6.9e-18 |
| Curves built cycle by cycle, quarterly cycles | survival at year 10, Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | All | 0.04900852167 | 0.04900852167 | 6.9e-18 |
| Curves built cycle by cycle, quarterly cycles | survival at year 0.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.911538553 | 0.911538553 | 1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 1, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.8045083384 | 0.8045083384 | 1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 1.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.6974487207 | 0.6974487207 | 0 |
| Curves built cycle by cycle, quarterly cycles | survival at year 2, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.5964096133 | 0.5964096133 | 1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 2.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.504182014 | 0.504182014 | 1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 3, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.4219301627 | 0.4219301627 | 2.2e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 3.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.3498766612 | 0.3498766612 | 1.7e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 4, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.2876783254 | 0.2876783254 | 1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 4.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.2346597877 | 0.2346597877 | 8.3e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.1899671939 | 0.1899671939 | 1.1e-16 |
| Curves built cycle by cycle, quarterly cycles | survival at year 5.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.1526712624 | 0.1526712624 | 8.3e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 6, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.121835951 | 0.121835951 | 8.3e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 6.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.09656290792 | 0.09656290792 | 6.9e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 7, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.07601863097 | 0.07601863097 | 5.6e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 7.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.05944929328 | 0.05944929328 | 4.2e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 8, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.04618688984 | 0.04618688984 | 3.5e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 8.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.03564942924 | 0.03564942924 | 2.8e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 9, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.02733720506 | 0.02733720506 | 1.7e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 9.5, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.0208266534 | 0.0208266534 | 1e-17 |
| Curves built cycle by cycle, quarterly cycles | survival at year 10, Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | All | 0.01576289647 | 0.01576289647 | 6.9e-18 |

heemod’s vignette “Deterministic Sensitivity Analysis” runs a simpler
version of the HIV model: the probabilities are given, the relative risk
and lamivudine apply in every cycle, costs are discounted at 6% from the
start of the model and life years are not discounted. Its one-way
analysis varies the relative risk, the costs of zidovudine and
lamivudine and the discount rate, and its summary gives the ICER of each
run. The vignette’s code was run unchanged and the same model built in
PExEasy, whose one-way analysis varies the three parameters; the
discount rate is a setting in PExEasy, so its two values are scenarios.
Every cost, life year and ICER agrees exactly:

| Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|---:|---:|---:|
| cost, base case | mono | 48,417.03115 | 48,417.03115 | 1.5e-11 |
| cost, base case | comb | 85,148.06019 | 85,148.06019 | 0 |
| life years, base case | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, base case | comb | 14.19865059 | 14.19865059 | 0 |
| ICER, base case | comb vs mono | 6,404.418943 | 6,404.418943 | 1.8e-12 |
| cost, rr = 0.4 | mono | 48,417.03115 | 48,417.03115 | 1.5e-11 |
| cost, rr = 0.4 | comb | 89,573.27487 | 89,573.27487 | 0 |
| life years, rr = 0.4 | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, rr = 0.4 | comb | 15.85218968 | 15.85218968 | -3.6e-15 |
| ICER, rr = 0.4 | comb vs mono | 5,570.083142 | 5,570.083142 | 1.8e-12 |
| cost, rr = 0.6 | mono | 48,417.03115 | 48,417.03115 | 1.5e-11 |
| cost, rr = 0.6 | comb | 80,800.67406 | 80,800.67406 | 1.5e-11 |
| life years, rr = 0.6 | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, rr = 0.6 | comb | 12.88197018 | 12.88197018 | -1.8e-15 |
| ICER, rr = 0.6 | comb vs mono | 7,328.965777 | 7,328.965777 | 4.5e-12 |
| cost, cost_zido = 1500 | mono | 43,363.208 | 43,363.208 | 7.3e-12 |
| cost, cost_zido = 1500 | comb | 77,772.95913 | 77,772.95913 | 0 |
| life years, cost_zido = 1500 | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, cost_zido = 1500 | comb | 14.19865059 | 14.19865059 | 0 |
| ICER, cost_zido = 1500 | comb vs mono | 5,999.681133 | 5,999.681133 | 1.8e-12 |
| cost, cost_zido = 3000 | mono | 53,107.08296 | 53,107.08296 | 7.3e-12 |
| cost, cost_zido = 3000 | comb | 91,992.30565 | 91,992.30565 | 1.5e-11 |
| life years, cost_zido = 3000 | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, cost_zido = 3000 | comb | 14.19865059 | 14.19865059 | 0 |
| ICER, cost_zido = 3000 | comb vs mono | 6,780.023954 | 6,780.023954 | 3.6e-12 |
| cost, cost_lami = 1500 | mono | 48,417.03115 | 48,417.03115 | 1.5e-11 |
| cost, cost_lami = 1500 | comb | 79,593.03548 | 79,593.03548 | -1.5e-11 |
| life years, cost_lami = 1500 | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, cost_lami = 1500 | comb | 14.19865059 | 14.19865059 | 0 |
| ICER, cost_lami = 1500 | comb vs mono | 5,435.845331 | 5,435.845331 | -1.8e-12 |
| cost, cost_lami = 3000 | mono | 48,417.03115 | 48,417.03115 | 1.5e-11 |
| cost, cost_lami = 3000 | comb | 93,812.382 | 93,812.382 | 0 |
| life years, cost_lami = 3000 | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, cost_lami = 3000 | comb | 14.19865059 | 14.19865059 | 0 |
| ICER, cost_lami = 3000 | comb vs mono | 7,915.129319 | 7,915.129319 | 9.1e-13 |
| cost, dr = 0.04 (a scenario) | mono | 53,238.46868 | 53,238.46868 | -1.5e-11 |
| cost, dr = 0.04 (a scenario) | comb | 97,480.84563 | 97,480.84563 | 0 |
| life years, dr = 0.04 (a scenario) | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, dr = 0.04 (a scenario) | comb | 14.19865059 | 14.19865059 | 0 |
| ICER, dr = 0.04 (a scenario) | comb vs mono | 7,714.096894 | 7,714.096894 | 6.4e-12 |
| cost, dr = 0.08 (a scenario) | mono | 44,351.92128 | 44,351.92128 | -7.3e-12 |
| cost, dr = 0.08 (a scenario) | comb | 75,259.5275 | 75,259.5275 | -1.5e-11 |
| life years, dr = 0.08 (a scenario) | mono | 8.463387269 | 8.463387269 | 1.8e-15 |
| life years, dr = 0.08 (a scenario) | comb | 14.19865059 | 14.19865059 | 0 |
| ICER, dr = 0.08 (a scenario) | comb vs mono | 5,389.04746 | 5,389.04746 | 9.1e-13 |

heemod’s vignette “Heterogeneity and Demographic Analysis” runs the hip
replacement model with the World Health Organization’s mortality rates
by age group and sex (heemod’s cached copy) for 100 profiles of
patients, whose age and sex it draws at random, and combines the
profiles’ results with equal and with random weights. Its code was run
unchanged after `set.seed(2026)` and the same model built in PExEasy,
with each profile as a subgroup
([`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md))
and the combined results as the population of
[`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md).
The vignette’s profiles replace the parameter `age`, which the model
otherwise increases with each cycle, so a profile’s age stays the same
over the 60 years; the subgroups do the same. The base case and both
combinations agree exactly:

| Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|---:|---:|---:|
| cost, base case | Standard | 530.8899982 | 530.8899982 | 0 |
| cost, base case | NP1 | 615.2591758 | 615.2591758 | -1.1e-13 |
| QALYs, base case | Standard | 16.82238653 | 16.82238653 | -3.6e-15 |
| QALYs, base case | NP1 | 16.881453 | 16.881453 | -3.6e-15 |
| cost, all profiles | Standard | 708.3031081 | 708.3031081 | 3.4e-13 |
| cost, all profiles | NP1 | 664.93828 | 664.93828 | -3.4e-13 |
| QALYs, all profiles | Standard | 26.1107924 | 26.1107924 | -7.1e-15 |
| QALYs, all profiles | NP1 | 26.38566889 | 26.38566889 | 7.1e-15 |
| incremental cost, all profiles | NP1 | -43.36482811 | -43.36482811 | -6.7e-13 |
| incremental QALYs, all profiles | NP1 | 0.2748764898 | 0.2748764898 | 1.7e-14 |
| cost, profiles weighted | Standard | 693.4915867 | 693.4915867 | -3.4e-13 |
| cost, profiles weighted | NP1 | 660.7715037 | 660.7715037 | 1.1e-13 |
| QALYs, profiles weighted | Standard | 25.55325468 | 25.55325468 | 3.6e-15 |
| QALYs, profiles weighted | NP1 | 25.81195866 | 25.81195866 | -7.1e-15 |
| incremental cost, profiles weighted | NP1 | -32.72008299 | -32.72008299 | 3.9e-13 |
| incremental QALYs, profiles weighted | NP1 | 0.2587039824 | 0.2587039824 | -1.2e-14 |

NP1 is less costly and more effective in both combinations: heemod gives
its ICER as a negative number, where PExEasy names the quadrant
(dominant). The costs and QALYs of every profile in both strategies
agree too: 400 of 400, with a largest relative difference of 9.4e-16.

Every profile

| Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|---:|---:|---:|
| cost, profile 1 (age 65, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 2 (age 49, sex 0) | Standard | 626.3537753 | 626.3537753 | -2.3e-13 |
| cost, profile 3 (age 61, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 4 (age 59, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 5 (age 53, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 6 (age 35, sex 1) | Standard | 875.9435163 | 875.9435163 | 2.3e-13 |
| cost, profile 7 (age 53, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 8 (age 50, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 9 (age 61, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 10 (age 55, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 11 (age 56, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 12 (age 53, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 13 (age 58, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 14 (age 58, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 15 (age 35, sex 0) | Standard | 630.9941082 | 630.9941082 | 0 |
| cost, profile 16 (age 73, sex 0) | Standard | 573.3518166 | 573.3518166 | 0 |
| cost, profile 17 (age 66, sex 0) | Standard | 592.3687128 | 592.3687128 | -1.1e-13 |
| cost, profile 18 (age 62, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 19 (age 52, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 20 (age 67, sex 0) | Standard | 592.3687128 | 592.3687128 | -1.1e-13 |
| cost, profile 21 (age 57, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 22 (age 58, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 23 (age 46, sex 1) | Standard | 861.5969314 | 861.5969314 | -4.5e-13 |
| cost, profile 24 (age 75, sex 1) | Standard | 636.544085 | 636.544085 | -1.1e-13 |
| cost, profile 25 (age 60, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 26 (age 79, sex 0) | Standard | 543.4622561 | 543.4622561 | -1.1e-13 |
| cost, profile 27 (age 77, sex 0) | Standard | 543.4622561 | 543.4622561 | -1.1e-13 |
| cost, profile 28 (age 61, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 29 (age 66, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 30 (age 77, sex 1) | Standard | 636.544085 | 636.544085 | -1.1e-13 |
| cost, profile 31 (age 55, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 32 (age 62, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 33 (age 57, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 34 (age 63, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 35 (age 62, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 36 (age 72, sex 1) | Standard | 700.2782575 | 700.2782575 | -3.4e-13 |
| cost, profile 37 (age 66, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 38 (age 51, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 39 (age 66, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 40 (age 52, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 41 (age 48, sex 0) | Standard | 626.3537753 | 626.3537753 | -2.3e-13 |
| cost, profile 42 (age 68, sex 0) | Standard | 592.3687128 | 592.3687128 | -1.1e-13 |
| cost, profile 43 (age 48, sex 1) | Standard | 861.5969314 | 861.5969314 | -4.5e-13 |
| cost, profile 44 (age 63, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 45 (age 52, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 46 (age 74, sex 1) | Standard | 700.2782575 | 700.2782575 | -3.4e-13 |
| cost, profile 47 (age 67, sex 0) | Standard | 592.3687128 | 592.3687128 | -1.1e-13 |
| cost, profile 48 (age 56, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 49 (age 68, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 50 (age 64, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 51 (age 48, sex 1) | Standard | 861.5969314 | 861.5969314 | -4.5e-13 |
| cost, profile 52 (age 58, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 53 (age 51, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 54 (age 64, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 55 (age 54, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 56 (age 58, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 57 (age 48, sex 1) | Standard | 861.5969314 | 861.5969314 | -4.5e-13 |
| cost, profile 58 (age 50, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 59 (age 61, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 60 (age 50, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 61 (age 59, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 62 (age 62, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 63 (age 58, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 64 (age 57, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 65 (age 43, sex 1) | Standard | 871.1621236 | 871.1621236 | 2.3e-13 |
| cost, profile 66 (age 57, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 67 (age 42, sex 0) | Standard | 629.4156466 | 629.4156466 | -1.1e-13 |
| cost, profile 68 (age 72, sex 0) | Standard | 573.3518166 | 573.3518166 | 0 |
| cost, profile 69 (age 50, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 70 (age 61, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 71 (age 65, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 72 (age 60, sex 1) | Standard | 786.6690449 | 786.6690449 | -1.1e-13 |
| cost, profile 73 (age 73, sex 1) | Standard | 700.2782575 | 700.2782575 | -3.4e-13 |
| cost, profile 74 (age 52, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 75 (age 64, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 76 (age 50, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 77 (age 81, sex 1) | Standard | 558.9813677 | 558.9813677 | 1.1e-13 |
| cost, profile 78 (age 67, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 79 (age 57, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 80 (age 68, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 81 (age 48, sex 1) | Standard | 861.5969314 | 861.5969314 | -4.5e-13 |
| cost, profile 82 (age 75, sex 1) | Standard | 636.544085 | 636.544085 | -1.1e-13 |
| cost, profile 83 (age 48, sex 1) | Standard | 861.5969314 | 861.5969314 | -4.5e-13 |
| cost, profile 84 (age 44, sex 1) | Standard | 871.1621236 | 871.1621236 | 2.3e-13 |
| cost, profile 85 (age 59, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 86 (age 68, sex 1) | Standard | 749.3245723 | 749.3245723 | -1.1e-13 |
| cost, profile 87 (age 60, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 88 (age 52, sex 1) | Standard | 845.4505554 | 845.4505554 | 0 |
| cost, profile 89 (age 72, sex 0) | Standard | 573.3518166 | 573.3518166 | 0 |
| cost, profile 90 (age 84, sex 0) | Standard | 500.0896716 | 500.0896716 | -1.7e-13 |
| cost, profile 91 (age 40, sex 0) | Standard | 629.4156466 | 629.4156466 | -1.1e-13 |
| cost, profile 92 (age 75, sex 1) | Standard | 636.544085 | 636.544085 | -1.1e-13 |
| cost, profile 93 (age 55, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 94 (age 70, sex 1) | Standard | 700.2782575 | 700.2782575 | -3.4e-13 |
| cost, profile 95 (age 42, sex 1) | Standard | 871.1621236 | 871.1621236 | 2.3e-13 |
| cost, profile 96 (age 57, sex 0) | Standard | 613.9316623 | 613.9316623 | -3.4e-13 |
| cost, profile 97 (age 50, sex 0) | Standard | 621.5892423 | 621.5892423 | 3.4e-13 |
| cost, profile 98 (age 55, sex 1) | Standard | 819.1977737 | 819.1977737 | -1.1e-13 |
| cost, profile 99 (age 49, sex 0) | Standard | 626.3537753 | 626.3537753 | -2.3e-13 |
| cost, profile 100 (age 64, sex 0) | Standard | 605.006281 | 605.006281 | 0 |
| cost, profile 1 (age 65, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 2 (age 49, sex 0) | NP1 | 641.3547975 | 641.3547975 | 2.3e-13 |
| cost, profile 3 (age 61, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 4 (age 59, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 5 (age 53, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 6 (age 35, sex 1) | NP1 | 712.5629951 | 712.5629951 | 1.1e-13 |
| cost, profile 7 (age 53, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 8 (age 50, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 9 (age 61, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 10 (age 55, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 11 (age 56, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 12 (age 53, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 13 (age 58, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 14 (age 58, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 15 (age 35, sex 0) | NP1 | 642.6172741 | 642.6172741 | 0 |
| cost, profile 16 (age 73, sex 0) | NP1 | 626.9591798 | 626.9591798 | -2.3e-13 |
| cost, profile 17 (age 66, sex 0) | NP1 | 632.1186231 | 632.1186231 | 1.1e-13 |
| cost, profile 18 (age 62, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 19 (age 52, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 20 (age 67, sex 0) | NP1 | 632.1186231 | 632.1186231 | 1.1e-13 |
| cost, profile 21 (age 57, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 22 (age 58, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 23 (age 46, sex 1) | NP1 | 708.4722705 | 708.4722705 | -3.4e-13 |
| cost, profile 24 (age 75, sex 1) | NP1 | 644.8774403 | 644.8774403 | 1.1e-13 |
| cost, profile 25 (age 60, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 26 (age 79, sex 0) | NP1 | 618.8657194 | 618.8657194 | 3.4e-13 |
| cost, profile 27 (age 77, sex 0) | NP1 | 618.8657194 | 618.8657194 | 3.4e-13 |
| cost, profile 28 (age 61, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 29 (age 66, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 30 (age 77, sex 1) | NP1 | 644.8774403 | 644.8774403 | 1.1e-13 |
| cost, profile 31 (age 55, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 32 (age 62, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 33 (age 57, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 34 (age 63, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 35 (age 62, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 36 (age 72, sex 1) | NP1 | 662.7502398 | 662.7502398 | 0 |
| cost, profile 37 (age 66, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 38 (age 51, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 39 (age 66, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 40 (age 52, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 41 (age 48, sex 0) | NP1 | 641.3547975 | 641.3547975 | 2.3e-13 |
| cost, profile 42 (age 68, sex 0) | NP1 | 632.1186231 | 632.1186231 | 1.1e-13 |
| cost, profile 43 (age 48, sex 1) | NP1 | 708.4722705 | 708.4722705 | -3.4e-13 |
| cost, profile 44 (age 63, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 45 (age 52, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 46 (age 74, sex 1) | NP1 | 662.7502398 | 662.7502398 | 0 |
| cost, profile 47 (age 67, sex 0) | NP1 | 632.1186231 | 632.1186231 | 1.1e-13 |
| cost, profile 48 (age 56, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 49 (age 68, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 50 (age 64, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 51 (age 48, sex 1) | NP1 | 708.4722705 | 708.4722705 | -3.4e-13 |
| cost, profile 52 (age 58, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 53 (age 51, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 54 (age 64, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 55 (age 54, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 56 (age 58, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 57 (age 48, sex 1) | NP1 | 708.4722705 | 708.4722705 | -3.4e-13 |
| cost, profile 58 (age 50, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 59 (age 61, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 60 (age 50, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 61 (age 59, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 62 (age 62, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 63 (age 58, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 64 (age 57, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 65 (age 43, sex 1) | NP1 | 711.1992865 | 711.1992865 | 0 |
| cost, profile 66 (age 57, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 67 (age 42, sex 0) | NP1 | 642.1877946 | 642.1877946 | 0 |
| cost, profile 68 (age 72, sex 0) | NP1 | 626.9591798 | 626.9591798 | -2.3e-13 |
| cost, profile 69 (age 50, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 70 (age 61, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 71 (age 65, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 72 (age 60, sex 1) | NP1 | 687.1659033 | 687.1659033 | -2.3e-13 |
| cost, profile 73 (age 73, sex 1) | NP1 | 662.7502398 | 662.7502398 | 0 |
| cost, profile 74 (age 52, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 75 (age 64, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 76 (age 50, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 77 (age 81, sex 1) | NP1 | 623.3556821 | 623.3556821 | -1.1e-13 |
| cost, profile 78 (age 67, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 79 (age 57, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 80 (age 68, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 81 (age 48, sex 1) | NP1 | 708.4722705 | 708.4722705 | -3.4e-13 |
| cost, profile 82 (age 75, sex 1) | NP1 | 644.8774403 | 644.8774403 | 1.1e-13 |
| cost, profile 83 (age 48, sex 1) | NP1 | 708.4722705 | 708.4722705 | -3.4e-13 |
| cost, profile 84 (age 44, sex 1) | NP1 | 711.1992865 | 711.1992865 | 0 |
| cost, profile 85 (age 59, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 86 (age 68, sex 1) | NP1 | 676.5890114 | 676.5890114 | -1.1e-13 |
| cost, profile 87 (age 60, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| cost, profile 88 (age 52, sex 1) | NP1 | 703.872372 | 703.872372 | 2.3e-13 |
| cost, profile 89 (age 72, sex 0) | NP1 | 626.9591798 | 626.9591798 | -2.3e-13 |
| cost, profile 90 (age 84, sex 0) | NP1 | 607.1669225 | 607.1669225 | 1.1e-13 |
| cost, profile 91 (age 40, sex 0) | NP1 | 642.1877946 | 642.1877946 | 0 |
| cost, profile 92 (age 75, sex 1) | NP1 | 644.8774403 | 644.8774403 | 1.1e-13 |
| cost, profile 93 (age 55, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 94 (age 70, sex 1) | NP1 | 662.7502398 | 662.7502398 | 0 |
| cost, profile 95 (age 42, sex 1) | NP1 | 711.1992865 | 711.1992865 | 0 |
| cost, profile 96 (age 57, sex 0) | NP1 | 637.9767 | 637.9767 | -3.4e-13 |
| cost, profile 97 (age 50, sex 0) | NP1 | 640.0588497 | 640.0588497 | 2.3e-13 |
| cost, profile 98 (age 55, sex 1) | NP1 | 696.4029317 | 696.4029317 | 2.3e-13 |
| cost, profile 99 (age 49, sex 0) | NP1 | 641.3547975 | 641.3547975 | 2.3e-13 |
| cost, profile 100 (age 64, sex 0) | NP1 | 635.5509751 | 635.5509751 | 1.1e-13 |
| QALYs, profile 1 (age 65, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 2 (age 49, sex 0) | Standard | 30.85451726 | 30.85451726 | 0 |
| QALYs, profile 3 (age 61, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 4 (age 59, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 5 (age 53, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 6 (age 35, sex 1) | Standard | 30.69919531 | 30.69919531 | 7.1e-15 |
| QALYs, profile 7 (age 53, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 8 (age 50, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 9 (age 61, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 10 (age 55, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 11 (age 56, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 12 (age 53, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 13 (age 58, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 14 (age 58, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 15 (age 35, sex 0) | Standard | 31.52925477 | 31.52925477 | -1.8e-14 |
| QALYs, profile 16 (age 73, sex 0) | Standard | 23.32264859 | 23.32264859 | -7.1e-15 |
| QALYs, profile 17 (age 66, sex 0) | Standard | 25.98577007 | 25.98577007 | 0 |
| QALYs, profile 18 (age 62, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 19 (age 52, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 20 (age 67, sex 0) | Standard | 25.98577007 | 25.98577007 | 0 |
| QALYs, profile 21 (age 57, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 22 (age 58, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 23 (age 46, sex 1) | Standard | 29.68678517 | 29.68678517 | -1.1e-14 |
| QALYs, profile 24 (age 75, sex 1) | Standard | 14.71668516 | 14.71668516 | 3.6e-15 |
| QALYs, profile 25 (age 60, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 26 (age 79, sex 0) | Standard | 19.23856894 | 19.23856894 | 0 |
| QALYs, profile 27 (age 77, sex 0) | Standard | 19.23856894 | 19.23856894 | 0 |
| QALYs, profile 28 (age 61, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 29 (age 66, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 30 (age 77, sex 1) | Standard | 14.71668516 | 14.71668516 | 3.6e-15 |
| QALYs, profile 31 (age 55, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 32 (age 62, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 33 (age 57, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 34 (age 63, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 35 (age 62, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 36 (age 72, sex 1) | Standard | 18.75672016 | 18.75672016 | -1.1e-14 |
| QALYs, profile 37 (age 66, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 38 (age 51, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 39 (age 66, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 40 (age 52, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 41 (age 48, sex 0) | Standard | 30.85451726 | 30.85451726 | 0 |
| QALYs, profile 42 (age 68, sex 0) | Standard | 25.98577007 | 25.98577007 | 0 |
| QALYs, profile 43 (age 48, sex 1) | Standard | 29.68678517 | 29.68678517 | -1.1e-14 |
| QALYs, profile 44 (age 63, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 45 (age 52, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 46 (age 74, sex 1) | Standard | 18.75672016 | 18.75672016 | -1.1e-14 |
| QALYs, profile 47 (age 67, sex 0) | Standard | 25.98577007 | 25.98577007 | 0 |
| QALYs, profile 48 (age 56, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 49 (age 68, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 50 (age 64, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 51 (age 48, sex 1) | Standard | 29.68678517 | 29.68678517 | -1.1e-14 |
| QALYs, profile 52 (age 58, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 53 (age 51, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 54 (age 64, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 55 (age 54, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 56 (age 58, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 57 (age 48, sex 1) | Standard | 29.68678517 | 29.68678517 | -1.1e-14 |
| QALYs, profile 58 (age 50, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 59 (age 61, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 60 (age 50, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 61 (age 59, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 62 (age 62, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 63 (age 58, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 64 (age 57, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 65 (age 43, sex 1) | Standard | 30.36114119 | 30.36114119 | -2.1e-14 |
| QALYs, profile 66 (age 57, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 67 (age 42, sex 0) | Standard | 31.2994814 | 31.2994814 | 3.6e-15 |
| QALYs, profile 68 (age 72, sex 0) | Standard | 23.32264859 | 23.32264859 | -7.1e-15 |
| QALYs, profile 69 (age 50, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 70 (age 61, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 71 (age 65, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 72 (age 60, sex 1) | Standard | 24.4991251 | 24.4991251 | 3.6e-15 |
| QALYs, profile 73 (age 73, sex 1) | Standard | 18.75672016 | 18.75672016 | -1.1e-14 |
| QALYs, profile 74 (age 52, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 75 (age 64, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 76 (age 50, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 77 (age 81, sex 1) | Standard | 10.06345874 | 10.06345874 | -7.1e-15 |
| QALYs, profile 78 (age 67, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 79 (age 57, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 80 (age 68, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 81 (age 48, sex 1) | Standard | 29.68678517 | 29.68678517 | -1.1e-14 |
| QALYs, profile 82 (age 75, sex 1) | Standard | 14.71668516 | 14.71668516 | 3.6e-15 |
| QALYs, profile 83 (age 48, sex 1) | Standard | 29.68678517 | 29.68678517 | -1.1e-14 |
| QALYs, profile 84 (age 44, sex 1) | Standard | 30.36114119 | 30.36114119 | -2.1e-14 |
| QALYs, profile 85 (age 59, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 86 (age 68, sex 1) | Standard | 21.98256908 | 21.98256908 | 7.1e-15 |
| QALYs, profile 87 (age 60, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 88 (age 52, sex 1) | Standard | 28.55439524 | 28.55439524 | -7.1e-15 |
| QALYs, profile 89 (age 72, sex 0) | Standard | 23.32264859 | 23.32264859 | -7.1e-15 |
| QALYs, profile 90 (age 84, sex 0) | Standard | 13.56976193 | 13.56976193 | 5.3e-15 |
| QALYs, profile 91 (age 40, sex 0) | Standard | 31.2994814 | 31.2994814 | 3.6e-15 |
| QALYs, profile 92 (age 75, sex 1) | Standard | 14.71668516 | 14.71668516 | 3.6e-15 |
| QALYs, profile 93 (age 55, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 94 (age 70, sex 1) | Standard | 18.75672016 | 18.75672016 | -1.1e-14 |
| QALYs, profile 95 (age 42, sex 1) | Standard | 30.36114119 | 30.36114119 | -2.1e-14 |
| QALYs, profile 96 (age 57, sex 0) | Standard | 29.05964259 | 29.05964259 | -1.4e-14 |
| QALYs, profile 97 (age 50, sex 0) | Standard | 30.16410057 | 30.16410057 | 1.1e-14 |
| QALYs, profile 98 (age 55, sex 1) | Standard | 26.72978594 | 26.72978594 | 1.1e-14 |
| QALYs, profile 99 (age 49, sex 0) | Standard | 30.85451726 | 30.85451726 | 0 |
| QALYs, profile 100 (age 64, sex 0) | Standard | 27.78065798 | 27.78065798 | 3.6e-15 |
| QALYs, profile 1 (age 65, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 2 (age 49, sex 0) | NP1 | 31.08295462 | 31.08295462 | 1.1e-14 |
| QALYs, profile 3 (age 61, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 4 (age 59, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 5 (age 53, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 6 (age 35, sex 1) | NP1 | 31.16120928 | 31.16120928 | -7.1e-15 |
| QALYs, profile 7 (age 53, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 8 (age 50, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 9 (age 61, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 10 (age 55, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 11 (age 56, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 12 (age 53, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 13 (age 58, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 14 (age 58, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 15 (age 35, sex 0) | NP1 | 31.76519193 | 31.76519193 | -3.6e-15 |
| QALYs, profile 16 (age 73, sex 0) | NP1 | 23.47060531 | 23.47060531 | -7.1e-15 |
| QALYs, profile 17 (age 66, sex 0) | NP1 | 26.1614223 | 26.1614223 | 3.6e-15 |
| QALYs, profile 18 (age 62, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 19 (age 52, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 20 (age 67, sex 0) | NP1 | 26.1614223 | 26.1614223 | 3.6e-15 |
| QALYs, profile 21 (age 57, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 22 (age 58, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 23 (age 46, sex 1) | NP1 | 30.12625377 | 30.12625377 | 0 |
| QALYs, profile 24 (age 75, sex 1) | NP1 | 14.85512302 | 14.85512302 | -3.6e-15 |
| QALYs, profile 25 (age 60, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 26 (age 79, sex 0) | NP1 | 19.34617487 | 19.34617487 | -3.6e-15 |
| QALYs, profile 27 (age 77, sex 0) | NP1 | 19.34617487 | 19.34617487 | -3.6e-15 |
| QALYs, profile 28 (age 61, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 29 (age 66, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 30 (age 77, sex 1) | NP1 | 14.85512302 | 14.85512302 | -3.6e-15 |
| QALYs, profile 31 (age 55, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 32 (age 62, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 33 (age 57, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 34 (age 63, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 35 (age 62, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 36 (age 72, sex 1) | NP1 | 18.96841003 | 18.96841003 | 1.8e-14 |
| QALYs, profile 37 (age 66, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 38 (age 51, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 39 (age 66, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 40 (age 52, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 41 (age 48, sex 0) | NP1 | 31.08295462 | 31.08295462 | 1.1e-14 |
| QALYs, profile 42 (age 68, sex 0) | NP1 | 26.1614223 | 26.1614223 | 3.6e-15 |
| QALYs, profile 43 (age 48, sex 1) | NP1 | 30.12625377 | 30.12625377 | 0 |
| QALYs, profile 44 (age 63, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 45 (age 52, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 46 (age 74, sex 1) | NP1 | 18.96841003 | 18.96841003 | 1.8e-14 |
| QALYs, profile 47 (age 67, sex 0) | NP1 | 26.1614223 | 26.1614223 | 3.6e-15 |
| QALYs, profile 48 (age 56, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 49 (age 68, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 50 (age 64, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 51 (age 48, sex 1) | NP1 | 30.12625377 | 30.12625377 | 0 |
| QALYs, profile 52 (age 58, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 53 (age 51, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 54 (age 64, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 55 (age 54, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 56 (age 58, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 57 (age 48, sex 1) | NP1 | 30.12625377 | 30.12625377 | 0 |
| QALYs, profile 58 (age 50, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 59 (age 61, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 60 (age 50, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 61 (age 59, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 62 (age 62, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 63 (age 58, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 64 (age 57, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 65 (age 43, sex 1) | NP1 | 30.81560613 | 30.81560613 | 1.4e-14 |
| QALYs, profile 66 (age 57, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 67 (age 42, sex 0) | NP1 | 31.53286006 | 31.53286006 | 7.1e-15 |
| QALYs, profile 68 (age 72, sex 0) | NP1 | 23.47060531 | 23.47060531 | -7.1e-15 |
| QALYs, profile 69 (age 50, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 70 (age 61, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 71 (age 65, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 72 (age 60, sex 1) | NP1 | 24.82640248 | 24.82640248 | -1.1e-14 |
| QALYs, profile 73 (age 73, sex 1) | NP1 | 18.96841003 | 18.96841003 | 1.8e-14 |
| QALYs, profile 74 (age 52, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 75 (age 64, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 76 (age 50, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 77 (age 81, sex 1) | NP1 | 10.13073146 | 10.13073146 | 5.3e-15 |
| QALYs, profile 78 (age 67, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 79 (age 57, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 80 (age 68, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 81 (age 48, sex 1) | NP1 | 30.12625377 | 30.12625377 | 0 |
| QALYs, profile 82 (age 75, sex 1) | NP1 | 14.85512302 | 14.85512302 | -3.6e-15 |
| QALYs, profile 83 (age 48, sex 1) | NP1 | 30.12625377 | 30.12625377 | 0 |
| QALYs, profile 84 (age 44, sex 1) | NP1 | 30.81560613 | 30.81560613 | 1.4e-14 |
| QALYs, profile 85 (age 59, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 86 (age 68, sex 1) | NP1 | 22.25785911 | 22.25785911 | 3.6e-15 |
| QALYs, profile 87 (age 60, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |
| QALYs, profile 88 (age 52, sex 1) | NP1 | 28.96887734 | 28.96887734 | 1.8e-14 |
| QALYs, profile 89 (age 72, sex 0) | NP1 | 23.47060531 | 23.47060531 | -7.1e-15 |
| QALYs, profile 90 (age 84, sex 0) | NP1 | 13.62743581 | 13.62743581 | 7.1e-15 |
| QALYs, profile 91 (age 40, sex 0) | NP1 | 31.53286006 | 31.53286006 | 7.1e-15 |
| QALYs, profile 92 (age 75, sex 1) | NP1 | 14.85512302 | 14.85512302 | -3.6e-15 |
| QALYs, profile 93 (age 55, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 94 (age 70, sex 1) | NP1 | 18.96841003 | 18.96841003 | 1.8e-14 |
| QALYs, profile 95 (age 42, sex 1) | NP1 | 30.81560613 | 30.81560613 | 1.4e-14 |
| QALYs, profile 96 (age 57, sex 0) | NP1 | 29.26833497 | 29.26833497 | 7.1e-15 |
| QALYs, profile 97 (age 50, sex 0) | NP1 | 30.38490659 | 30.38490659 | -7.1e-15 |
| QALYs, profile 98 (age 55, sex 1) | NP1 | 27.10456304 | 27.10456304 | 7.1e-15 |
| QALYs, profile 99 (age 49, sex 0) | NP1 | 31.08295462 | 31.08295462 | 1.1e-14 |
| QALYs, profile 100 (age 64, sex 0) | NP1 | 27.97547652 | 27.97547652 | 1.1e-14 |

heemod’s first three vignettes were run unchanged too. “An Introduction
to `heemod`” builds a model of two states and one strategy over 10
cycles: its costs and QALYs, those of cycles 1, 2 and 10 and its example
of
[`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
are compared. “Simple Markov Models (Homogeneous)” runs the HIV model of
the one-way analysis vignette over 50 cycles and gives the net monetary
benefit at four thresholds; in PExEasy a utility of 1 in the alive
states makes the QALYs the life years. “Time-varying Markov Models
(Non-Homogeneous)” runs the hip replacement model with the life-table
method and counts the cost of each strategy’s operation once for
everyone at the start, with heemod’s `define_starting_values()`: in
PExEasy, a value at the start (`start_values`) of the state where
everyone starts. Every number agrees exactly. The vignette between them,
“Time-varying values”, shows only parts of formulas and has no model to
run; its time variables are checked with every heemod model above
(`model_time`) and under *Time spent in a state* (`state_time`).

| Model | Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|:---|---:|---:|---:|
| Two states, heemod’s introduction vignette | cost | I | 19,796.85566 | 19,796.85566 | 7.3e-12 |
| Two states, heemod’s introduction vignette | QALYs | I | 7.654551513 | 7.654551513 | 8.9e-16 |
| Two states, heemod’s introduction vignette | cost, cycle 1 | I | 1,388.35 | 1,388.35 | 0 |
| Two states, heemod’s introduction vignette | cost, cycle 2 | I | 1,650.745 | 1,650.745 | 2.3e-13 |
| Two states, heemod’s introduction vignette | cost, cycle 10 | I | 2,227.704718 | 2,227.704718 | 9.1e-13 |
| Two states, heemod’s introduction vignette | QALYs, cycle 1 | I | 0.8325 | 0.8325 | 0 |
| Two states, heemod’s introduction vignette | QALYs, cycle 2 | I | 0.80275 | 0.80275 | 0 |
| Two states, heemod’s introduction vignette | QALYs, cycle 10 | I | 0.737335066 | 0.737335066 | 4.4e-16 |
| Two states, heemod’s introduction vignette | rate_to_prob(162 / 1000, 5) |  | 0.5551419338 | 0.5551419338 | 0 |
| HIV, heemod’s homogeneous model vignette | cost | mono | 48,762.09305 | 48,762.09305 | -2.9e-11 |
| HIV, heemod’s homogeneous model vignette | cost | comb | 92,984.84781 | 92,984.84781 | 0 |
| HIV, heemod’s homogeneous model vignette | life years | mono | 8.585843146 | 8.585843146 | 1.8e-15 |
| HIV, heemod’s homogeneous model vignette | life years | comb | 17.25693717 | 17.25693717 | 0 |
| HIV, heemod’s homogeneous model vignette | ICER | comb vs mono | 5,100.020211 | 5,100.020211 | 5.5e-12 |
| HIV, heemod’s homogeneous model vignette | incremental net monetary benefit at 1,000 | comb vs mono | -35,551.66074 | -35,551.66074 | -2.9e-11 |
| HIV, heemod’s homogeneous model vignette | incremental net monetary benefit at 5,000 | comb vs mono | -867.2846543 | -867.2846543 | -4.4e-11 |
| HIV, heemod’s homogeneous model vignette | incremental net monetary benefit at 6,000 | comb vs mono | 7,803.809367 | 7,803.809367 | -3.6e-11 |
| HIV, heemod’s homogeneous model vignette | incremental net monetary benefit at 10,000 | comb vs mono | 42,488.18545 | 42,488.18545 | -5.8e-11 |
| THR, heemod’s time-varying model vignette | cost | Standard | 535.002236 | 535.002236 | 1.1e-13 |
| THR, heemod’s time-varying model vignette | cost | NP1 | 616.348538 | 616.348538 | 1.1e-13 |
| THR, heemod’s time-varying model vignette | QALYs | Standard | 16.94956623 | 16.94956623 | 0 |
| THR, heemod’s time-varying model vignette | QALYs | NP1 | 17.00910068 | 17.00910068 | -3.6e-15 |
| THR, heemod’s time-varying model vignette | ICER | NP1 vs Standard | 1,366.373609 | 1,366.373609 | 6.1e-11 |

heemod’s vignettes “Probabilistic Uncertainty Analysis” and “Tabular
Input” were run unchanged as well, and their probabilistic analyses
again with 2,000 samples, for smaller standard errors than their 100 and
10. The first draws the parameters of the homogeneous HIV model: the
relative risk is lognormal, the probabilities from the first state are a
multinomial group of counts (a Dirichlet distribution) and the
probability of death from AIDS is the share of 40 trials, binomial. In
PExEasy the multinomial group is a gamma parameter for each count,
divided by their total, which is how heemod draws it. heemod’s lognormal
is given by its mean, PExEasy’s by its median, so the relative risk’s
median is 0.509 exp(-0.173²/2). PExEasy has no binomial distribution (a
beta distribution is the usual one for a probability), so its model
draws the share as heemod does, by the inverse of its distribution
function: a uniform parameter looked up in a table of the binomial
distribution function, whose base case is the median, 0.25. The vignette
also draws the costs of the three living states, which its states do not
use (they hold the numbers), so they change nothing.

The second reads a hip replacement model from heemod’s files: states,
transition probabilities, parameters with their one-way ranges and PSA
distributions, options, a table of eight weighted profiles and an Excel
table of mortality rates by age group and sex. These are the sections of
a PExEasy model, with calculations for the parameters that are formulas,
two lookup tables for the mortality rates (`lookup()` takes the rate of
the largest age at or below the age, as heemod’s `look_up(bin = TRUE)`
does) and a subgroup for each profile. Two things are written
differently. heemod’s one-way analysis varies `rr`, a formula
(`exp(np1)`); PExEasy varies parameters, so two scenarios replace the
formula with the vignette’s bounds. The PSA’s distributions are centred
away from the base case (lngamma 0.27 against 0.374, agecoef -0.04
against -0.0367, and `rr` binomial with 0.12 and 500 trials against
exp(np1) = 0.261), whereas PExEasy centres each distribution on its
parameter’s value, so the PSA is that of a copy of the model with the
PSA’s means. The profiles code women as 2, which heemod’s mortality
look-up reads as women and the revision hazard, whose coefficient is a
man’s, as twice a man; PExEasy keeps this as it is. The base cases,
every one-way run, the weighted profiles and every profile agree
exactly:

| Model | Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|:---|---:|---:|---:|
| HIV, heemod’s probabilistic analysis vignette | cost | mono | 48,762.09305 | 48,762.09305 | -2.9e-11 |
| HIV, heemod’s probabilistic analysis vignette | cost | comb | 92,984.84781 | 92,984.84781 | 0 |
| HIV, heemod’s probabilistic analysis vignette | life years | mono | 8.585843146 | 8.585843146 | 1.8e-15 |
| HIV, heemod’s probabilistic analysis vignette | life years | comb | 17.25693717 | 17.25693717 | 0 |
| HIV, heemod’s probabilistic analysis vignette | ICER | comb vs mono | 5,100.020211 | 5,100.020211 | 5.5e-12 |
| THR, heemod’s tabular input vignette | cost, base case | standard | 304.2667286 | 304.2667286 | 0 |
| THR, heemod’s tabular input vignette | cost, base case | new | 80.96018043 | 80.96018043 | 0 |
| THR, heemod’s tabular input vignette | QALYs, base case | standard | 14.64150826 | 14.64150826 | 1.8e-15 |
| THR, heemod’s tabular input vignette | QALYs, base case | new | 14.68577389 | 14.68577389 | -5.3e-15 |
| THR, heemod’s tabular input vignette | ICER, base case | new vs standard | -5,044.693471 | -5,044.693471 | -6.9e-10 |
| THR, heemod’s tabular input vignette | cost, profiles weighted | standard | 708.5801137 | 708.5801137 | -1.1e-13 |
| THR, heemod’s tabular input vignette | cost, profiles weighted | new | 200.4971884 | 200.4971884 | 0 |
| THR, heemod’s tabular input vignette | QALYs, profiles weighted | standard | 10.04872206 | 10.04872206 | -3.6e-15 |
| THR, heemod’s tabular input vignette | QALYs, profiles weighted | new | 10.15044059 | 10.15044059 | 1.8e-15 |
| THR, heemod’s tabular input vignette | incremental cost, profiles weighted | new | -508.0829253 | -508.0829253 | 5.7e-14 |
| THR, heemod’s tabular input vignette | incremental QALYs, profiles weighted | new | 0.1017185316 | 0.1017185316 | 5.4e-15 |

Every one-way run and profile

| Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|---:|---:|---:|
| cost, lngamma = 0.2791966 | standard | 201.3104213 | 201.3104213 | -2.8e-14 |
| cost, lngamma = 0.2791966 | new | 53.15488442 | 53.15488442 | 1.4e-14 |
| QALYs, lngamma = 0.2791966 | standard | 14.66095418 | 14.66095418 | -1.8e-15 |
| QALYs, lngamma = 0.2791966 | new | 14.69098963 | 14.69098963 | -1.8e-15 |
| cost, lngamma = 0.468997 | standard | 476.1374909 | 476.1374909 | -5.7e-14 |
| cost, lngamma = 0.468997 | new | 128.4551487 | 128.4551487 | -5.7e-14 |
| QALYs, lngamma = 0.468997 | standard | 14.60962734 | 14.60962734 | 0 |
| QALYs, lngamma = 0.468997 | new | 14.67706634 | 14.67706634 | -7.1e-15 |
| cost, constant = -5.906719 | standard | 202.6596426 | 202.6596426 | -8.5e-14 |
| cost, constant = -5.906719 | new | 53.5521455 | 53.5521455 | -7.1e-15 |
| QALYs, constant = -5.906719 | standard | 14.66169839 | 14.66169839 | 3.6e-15 |
| QALYs, constant = -5.906719 | new | 14.69118009 | 14.69118009 | -3.6e-15 |
| cost, constant = -5.075151 | standard | 454.6608866 | 454.6608866 | 0 |
| cost, constant = -5.075151 | new | 122.2401502 | 122.2401502 | 1.4e-14 |
| QALYs, constant = -5.075151 | standard | 14.61147082 | 14.61147082 | -3.6e-15 |
| QALYs, constant = -5.075151 | new | 14.67762052 | 14.67762052 | -5.3e-15 |
| cost, agecoef = -0.0471246 | standard | 164.9155646 | 164.9155646 | 2.8e-14 |
| cost, agecoef = -0.0471246 | new | 43.46722869 | 43.46722869 | 7.1e-15 |
| QALYs, agecoef = -0.0471246 | standard | 14.66917759 | 14.66917759 | 5.3e-15 |
| QALYs, agecoef = -0.0471246 | new | 14.69316787 | 14.69316787 | -3.6e-15 |
| cost, agecoef = -0.0262798 | standard | 555.2986041 | 555.2986041 | 1.1e-13 |
| cost, agecoef = -0.0262798 | new | 150.3522241 | 150.3522241 | 0 |
| QALYs, agecoef = -0.0262798 | standard | 14.59126674 | 14.59126674 | 3.6e-15 |
| QALYs, agecoef = -0.0262798 | new | 14.67206041 | 14.67206041 | 3.6e-15 |
| cost, malecoef = 0.550404 | standard | 304.2667286 | 304.2667286 | 0 |
| cost, malecoef = 0.550404 | new | 80.96018043 | 80.96018043 | 0 |
| QALYs, malecoef = 0.550404 | standard | 14.64150826 | 14.64150826 | 1.8e-15 |
| QALYs, malecoef = 0.550404 | new | 14.68577389 | 14.68577389 | -5.3e-15 |
| cost, malecoef = 0.986668 | standard | 304.2667286 | 304.2667286 | 0 |
| cost, malecoef = 0.986668 | new | 80.96018043 | 80.96018043 | 0 |
| QALYs, malecoef = 0.986668 | standard | 14.64150826 | 14.64150826 | 1.8e-15 |
| QALYs, malecoef = 0.986668 | new | 14.68577389 | 14.68577389 | -5.3e-15 |
| cost, np1 = -2.109637 | standard | 304.2667286 | 304.2667286 | 0 |
| cost, np1 = -2.109637 | new | 37.81472856 | 37.81472856 | -1.4e-14 |
| QALYs, np1 = -2.109637 | standard | 14.64150826 | 14.64150826 | 1.8e-15 |
| QALYs, np1 = -2.109637 | new | 14.69428167 | 14.69428167 | -1.1e-14 |
| cost, np1 = -0.579311 | standard | 304.2667286 | 304.2667286 | 0 |
| cost, np1 = -0.579311 | new | 172.5635577 | 172.5635577 | -2.8e-14 |
| QALYs, np1 = -0.579311 | standard | 14.64150826 | 14.64150826 | 1.8e-15 |
| QALYs, np1 = -0.579311 | new | 14.667663 | 14.667663 | -5.3e-15 |
| cost, rr = 0.121282 | standard | 304.2667286 | 304.2667286 | 0 |
| cost, rr = 0.121282 | new | 37.81473359 | 37.81473359 | 0 |
| QALYs, rr = 0.121282 | standard | 14.64150826 | 14.64150826 | 1.8e-15 |
| QALYs, rr = 0.121282 | new | 14.69428167 | 14.69428167 | 1.8e-15 |
| cost, rr = 0.5602843 | standard | 304.2667286 | 304.2667286 | 0 |
| cost, rr = 0.5602843 | new | 172.563567 | 172.563567 | 2.8e-14 |
| QALYs, rr = 0.5602843 | standard | 14.64150826 | 14.64150826 | 1.8e-15 |
| QALYs, rr = 0.5602843 | new | 14.667663 | 14.667663 | 5.3e-15 |
| cost, profile 1 (age 82, sex 1) | standard | 46.80997201 | 46.80997201 | -1.4e-14 |
| cost, profile 2 (age 83, sex 1) | standard | 40.36613185 | 40.36613185 | -1.4e-14 |
| cost, profile 3 (age 84, sex 1) | standard | 38.92620429 | 38.92620429 | 7.1e-15 |
| cost, profile 4 (age 60, sex 2) | standard | 1,284.158786 | 1,284.158786 | 2.3e-13 |
| cost, profile 5 (age 61, sex 2) | standard | 1,172.765411 | 1,172.765411 | 0 |
| cost, profile 6 (age 62, sex 2) | standard | 1,068.147354 | 1,068.147354 | 2.3e-13 |
| cost, profile 7 (age 63, sex 2) | standard | 970.1394305 | 970.1394305 | -5.7e-13 |
| cost, profile 8 (age 64, sex 2) | standard | 889.7768722 | 889.7768722 | 2.3e-13 |
| cost, profile 1 (age 82, sex 1) | new | 12.30187187 | 12.30187187 | 0 |
| cost, profile 2 (age 83, sex 1) | new | 10.60503709 | 10.60503709 | -7.1e-15 |
| cost, profile 3 (age 84, sex 1) | new | 10.22388567 | 10.22388567 | -3.6e-15 |
| cost, profile 4 (age 60, sex 2) | new | 366.7429773 | 366.7429773 | 1.1e-13 |
| cost, profile 5 (age 61, sex 2) | new | 332.9731037 | 332.9731037 | -5.7e-14 |
| cost, profile 6 (age 62, sex 2) | new | 301.598444 | 301.598444 | 5.7e-14 |
| cost, profile 7 (age 63, sex 2) | new | 272.5031027 | 272.5031027 | -5.7e-14 |
| cost, profile 8 (age 64, sex 2) | new | 248.7057113 | 248.7057113 | -2.8e-14 |
| QALYs, profile 1 (age 82, sex 1) | standard | 4.533945487 | 4.533945487 | -1.8e-15 |
| QALYs, profile 2 (age 83, sex 1) | standard | 4.098947248 | 4.098947248 | -2.7e-15 |
| QALYs, profile 3 (age 84, sex 1) | standard | 4.09917754 | 4.09917754 | 0 |
| QALYs, profile 4 (age 60, sex 2) | standard | 14.44227898 | 14.44227898 | 5.3e-15 |
| QALYs, profile 5 (age 61, sex 2) | standard | 13.95165355 | 13.95165355 | 0 |
| QALYs, profile 6 (age 62, sex 2) | standard | 13.44771714 | 13.44771714 | -5.3e-15 |
| QALYs, profile 7 (age 63, sex 2) | standard | 12.9303405 | 12.9303405 | 0 |
| QALYs, profile 8 (age 64, sex 2) | standard | 12.55872767 | 12.55872767 | 0 |
| QALYs, profile 1 (age 82, sex 1) | new | 4.539454577 | 4.539454577 | 8.9e-16 |
| QALYs, profile 2 (age 83, sex 1) | new | 4.103703742 | 4.103703742 | 0 |
| QALYs, profile 3 (age 84, sex 1) | new | 4.103764614 | 4.103764614 | -8.9e-16 |
| QALYs, profile 4 (age 60, sex 2) | new | 14.6290526 | 14.6290526 | -1.8e-15 |
| QALYs, profile 5 (age 61, sex 2) | new | 14.1211205 | 14.1211205 | 5.3e-15 |
| QALYs, profile 6 (age 62, sex 2) | new | 13.60103353 | 13.60103353 | 3.6e-15 |
| QALYs, profile 7 (age 63, sex 2) | new | 13.06862208 | 13.06862208 | -1.8e-15 |
| QALYs, profile 8 (age 64, sex 2) | new | 12.68461813 | 12.68461813 | -1.8e-15 |

The means of the probabilistic analyses, the standard deviations of the
differences, the mean incremental net monetary benefits and the
probabilities of being cost-effective agree within four standard errors
of their difference:

| Model | Quantity | Strategy | PExEasy | heemod | Difference | Allowed (4 SE) |
|:---|:---|:---|---:|---:|---:|---:|
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean cost | mono | 50,378.87254 | 50,424.60663 | -46 | 800 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean cost | comb | 95,054.17888 | 95,006.97041 | 47 | 1200 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean life years | mono | 8.957319032 | 8.969221011 | -0.012 | 0.16 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean life years | comb | 18.28059874 | 18.25313379 | 0.027 | 0.41 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | SD of the incremental cost | comb vs mono | 7,427.692726 | 7,423.966969 | 3.7 | 540 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | SD of the incremental life years | comb vs mono | 3.162816297 | 3.140881583 | 0.022 | 0.24 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean incremental net monetary benefit at 1,000 | comb vs mono | -35,352.02663 | -35,298.45101 | -54 | 470 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean incremental net monetary benefit at 5,000 | comb vs mono | 1,941.092182 | 1,837.200093 | 100 | 920 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean incremental net monetary benefit at 6,000 | comb vs mono | 11,264.37189 | 11,121.11287 | 140 | 1200 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean incremental net monetary benefit at 10,000 | comb vs mono | 48,557.4907 | 48,256.76397 | 300 | 2600 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | probability cost-effective at 5,000 | comb vs mono | 0.5134 | 0.5175 | -0.0041 | 0.053 |
| HIV, heemod’s probabilistic analysis vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | probability cost-effective at 6,000 | comb vs mono | 0.8348 | 0.833 | 0.0018 | 0.039 |
| THR, heemod’s tabular input vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean cost | standard | 159.7836716 | 159.9042469 | -0.12 | 1 |
| THR, heemod’s tabular input vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean cost | new | 19.36440925 | 19.45553235 | -0.091 | 0.28 |
| THR, heemod’s tabular input vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean QALYs | standard | 14.66931293 | 14.66928852 | 2.4e-5 | 2e-4 |
| THR, heemod’s tabular input vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | mean QALYs | new | 14.69780816 | 14.69778974 | 1.8e-5 | 5.6e-5 |
| THR, heemod’s tabular input vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | SD of the incremental cost | new vs standard | 8.58196807 | 8.64672487 | -0.065 | 0.66 |
| THR, heemod’s tabular input vignette, PSA (PExEasy 5,000 samples, heemod 2,000) | SD of the incremental QALYs | new vs standard | 0.0017461431 | 0.001759069164 | -1.3e-5 | 0.00013 |

heemod’s vignette “Survival models” was run unchanged too. It defines
survival curves in three ways: parametric curves given by their
parameters (an exponential curve and a spline curve on the odds scale),
curves fitted with flexsurv to the `ovarian` data and to the `bc` data
with its prognostic group as a covariate (`set_covariates()` picks a
group), and Kaplan-Meier curves of the same data. It combines them with
a hazard ratio, an acceleration factor, a join (one curve up to a time,
the other after it, conditional on survival to that time), a mixture and
independent risks. Each curve is written in PExEasy with what it has:
the fits are
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)‘s
parameters and formulas, one per group; a Kaplan-Meier curve is a lookup
table, the key 0 with the value 1 and then each time of `survfit()` with
the survival after it, since `lookup()` takes the value of the largest
key at or below the time, which is the step that `survfit()` and heemod
use; and the operations are formulas of the curves’ formulas. Each
curve, the only curve of a partitioned survival model, agrees exactly
with heemod’s at ten times (with t the time in days, and S_good,
S_medium, S_poor and S_w the curves fitted to the groups of `bc` and to
`ovarian`):

| Curve | heemod | PExEasy | Times | Largest difference |
|:---|:---|:---|:---|:---|
| surv_dist_1 | `define_surv_dist("exp", rate = .5)` | `surv_exponential(t, 0.5)`, t in years | 1 to 10 years | 0 |
| surv_dist_2 | `define_surv_spline(scale = "odds", gamma, knots)` | `surv_spline_odds(t, c(-11.643, 1.843, 0.208), c(4.077537, 5.883183, 6.458338))` | 120 to 1200 days | 1.1e-16 |
| fit_w | `flexsurvreg(dist = "weibull")` of `ovarian` | `surv_weibull(t, w_shape, w_scale)` | 120 to 1200 days | 0 |
| fit_spl | `flexsurvspline(scale = "odds", k = 1)` of `ovarian` | `surv_spline_odds(t, c(spl_gamma0, spl_gamma1, spl_gamma2), c(4.08, 5.88, 6.46))` | 120 to 1200 days | 1.1e-16 |
| fitcov_good | `set_covariates(fit_cov, group = "Good")` | `surv_weibull(t, cov_shape, cov_scale)` | 120 to 1200 days | 0 |
| fitcov_medium | `set_covariates(fit_cov, group = "Medium")` | `surv_weibull(t, cov_shape, cov_scale * exp(cov_groupMedium))` | 120 to 1200 days | 1.1e-16 |
| fitcov_poor | `set_covariates(fit_cov, group = "Poor")` | `surv_weibull(t, cov_shape, cov_scale * exp(cov_groupPoor))` | 120 to 1200 days | 2.8e-16 |
| km_1 | `survfit()` of `ovarian` | `lookup(km_ovarian, t)` | 120 to 1200 days | 1.1e-16 |
| km_good | `set_covariates(km_cov, group = "Good")` | `lookup(km_good, t)` | 120 to 1200 days | 0 |
| km_medium | `set_covariates(km_cov, group = "Medium")` | `lookup(km_medium, t)` | 120 to 1200 days | 0 |
| km_poor | `set_covariates(km_cov, group = "Poor")` | `lookup(km_poor, t)` | 120 to 1200 days | 0 |
| km_poor_ph | `apply_hr(km_poor, hr = 0.5)` | `lookup(km_poor, t)^0.5` | 120 to 1200 days | 0 |
| km_medium_af | `apply_af(km_medium, af = 1.2)` | `lookup(km_medium, t / 1.2)` | 120 to 1200 days | 0 |
| km_poor_join | `join(km_poor, fitcov_poor, at = 365)` | `ifelse(t < 365, lookup(km_poor, t), lookup(km_poor, 365) * S_poor(t) / S_poor(365))` | 120 to 1200 days | 2.2e-16 |
| models_all | `mix(fitcov_good, fitcov_medium, fitcov_poor, weights = c(0.25, 0.25, 0.5))` | `0.25 * S_good(t) + 0.25 * S_medium(t) + 0.5 * S_poor(t)` | 120 to 1200 days | 2.2e-16 |
| combined_risks | `add_hazards(fit_w, fitcov_good)` | `S_w(t) * S_good(t)` | 120 to 1200 days | 0 |
| chain | the chain of the printed example below | `(0.25 * ifelse(t < 3, S_good(t)^2, S_good(3)^2 * S_poor(t) / S_poor(3)) + 0.75 * S_medium(t)) * S_w(t)` | 120 to 1200 days | 2.2e-16 |

Every value of the curves

| Quantity             | Strategy       |        PExEasy |         heemod | Difference |
|:---------------------|:---------------|---------------:|---------------:|-----------:|
| survival at year 1   | surv_dist_1    |   0.6065306597 |   0.6065306597 |          0 |
| survival at year 2   | surv_dist_1    |   0.3678794412 |   0.3678794412 |          0 |
| survival at year 3   | surv_dist_1    |   0.2231301601 |   0.2231301601 |          0 |
| survival at year 4   | surv_dist_1    |   0.1353352832 |   0.1353352832 |          0 |
| survival at year 5   | surv_dist_1    |  0.08208499862 |  0.08208499862 |          0 |
| survival at year 6   | surv_dist_1    |  0.04978706837 |  0.04978706837 |          0 |
| survival at year 7   | surv_dist_1    |  0.03019738342 |  0.03019738342 |          0 |
| survival at year 8   | surv_dist_1    |  0.01831563889 |  0.01831563889 |          0 |
| survival at year 9   | surv_dist_1    |  0.01110899654 |  0.01110899654 |          0 |
| survival at year 10  | surv_dist_1    | 0.006737946999 | 0.006737946999 |          0 |
| survival at day 120  | surv_dist_2    |   0.9446759296 |   0.9446759296 |          0 |
| survival at day 240  | surv_dist_2    |   0.8430347227 |   0.8430347227 |          0 |
| survival at day 360  | surv_dist_2    |   0.7487892099 |   0.7487892099 |          0 |
| survival at day 480  | surv_dist_2    |   0.6731511388 |   0.6731511388 |    1.1e-16 |
| survival at day 600  | surv_dist_2    |   0.6111684535 |   0.6111684535 |    1.1e-16 |
| survival at day 720  | surv_dist_2    |     0.55831417 |     0.55831417 |    1.1e-16 |
| survival at day 840  | surv_dist_2    |    0.512527169 |    0.512527169 |          0 |
| survival at day 960  | surv_dist_2    |   0.4726659164 |   0.4726659164 |          0 |
| survival at day 1080 | surv_dist_2    |   0.4377763853 |   0.4377763853 |          0 |
| survival at day 1200 | surv_dist_2    |   0.4070695687 |   0.4070695687 |          0 |
| survival at day 120  | fit_w          |   0.9266474055 |   0.9266474055 |          0 |
| survival at day 240  | fit_w          |   0.8485596904 |   0.8485596904 |          0 |
| survival at day 360  | fit_w          |   0.7730939693 |   0.7730939693 |          0 |
| survival at day 480  | fit_w          |   0.7018930565 |   0.7018930565 |          0 |
| survival at day 600  | fit_w          |   0.6355486681 |   0.6355486681 |          0 |
| survival at day 720  | fit_w          |   0.5742202225 |   0.5742202225 |          0 |
| survival at day 840  | fit_w          |   0.5178496425 |   0.5178496425 |          0 |
| survival at day 960  | fit_w          |     0.46626035 |     0.46626035 |          0 |
| survival at day 1080 | fit_w          |   0.4192103163 |   0.4192103163 |          0 |
| survival at day 1200 | fit_w          |   0.3764231563 |   0.3764231563 |          0 |
| survival at day 120  | fit_spl        |   0.9445600446 |   0.9445600446 |          0 |
| survival at day 240  | fit_spl        |    0.842687419 |    0.842687419 |          0 |
| survival at day 360  | fit_spl        |   0.7482382151 |   0.7482382151 |          0 |
| survival at day 480  | fit_spl        |   0.6724511116 |   0.6724511116 |          0 |
| survival at day 600  | fit_spl        |   0.6103628785 |   0.6103628785 |          0 |
| survival at day 720  | fit_spl        |   0.5574357726 |   0.5574357726 |          0 |
| survival at day 840  | fit_spl        |   0.5116008718 |   0.5116008718 |          0 |
| survival at day 960  | fit_spl        |   0.4717104182 |   0.4717104182 |    5.6e-17 |
| survival at day 1080 | fit_spl        |   0.4368055399 |   0.4368055399 |    1.1e-16 |
| survival at day 1200 | fit_spl        |   0.4060935565 |   0.4060935565 |    5.6e-17 |
| survival at day 120  | fitcov_good    |   0.9925442882 |   0.9925442882 |          0 |
| survival at day 240  | fitcov_good    |   0.9807155124 |   0.9807155124 |          0 |
| survival at day 360  | fitcov_good    |   0.9665036799 |   0.9665036799 |          0 |
| survival at day 480  | fitcov_good    |   0.9505928264 |   0.9505928264 |          0 |
| survival at day 600  | fitcov_good    |   0.9333860775 |   0.9333860775 |          0 |
| survival at day 720  | fitcov_good    |   0.9151635532 |   0.9151635532 |          0 |
| survival at day 840  | fitcov_good    |   0.8961374313 |   0.8961374313 |          0 |
| survival at day 960  | fitcov_good    |   0.8764770544 |   0.8764770544 |          0 |
| survival at day 1080 | fitcov_good    |   0.8563222849 |   0.8563222849 |          0 |
| survival at day 1200 | fitcov_good    |   0.8357913793 |   0.8357913793 |          0 |
| survival at day 120  | fitcov_medium  |   0.9827027473 |   0.9827027473 |          0 |
| survival at day 240  | fitcov_medium  |   0.9556130366 |   0.9556130366 |          0 |
| survival at day 360  | fitcov_medium  |   0.9236363956 |   0.9236363956 |   -1.1e-16 |
| survival at day 480  | fitcov_medium  |    0.888572441 |    0.888572441 |          0 |
| survival at day 600  | fitcov_medium  |   0.8515223307 |   0.8515223307 |   -1.1e-16 |
| survival at day 720  | fitcov_medium  |   0.8132644403 |   0.8132644403 |          0 |
| survival at day 840  | fitcov_medium  |   0.7743875522 |   0.7743875522 |   -1.1e-16 |
| survival at day 960  | fitcov_medium  |   0.7353530827 |   0.7353530827 |   -1.1e-16 |
| survival at day 1080 | fitcov_medium  |   0.6965293375 |   0.6965293375 |   -1.1e-16 |
| survival at day 1200 | fitcov_medium  |   0.6582126451 |   0.6582126451 |   -1.1e-16 |
| survival at day 120  | fitcov_poor    |   0.9609324071 |   0.9609324071 |          0 |
| survival at day 240  | fitcov_poor    |     0.90150016 |     0.90150016 |          0 |
| survival at day 360  | fitcov_poor    |   0.8340788657 |   0.8340788657 |   -1.1e-16 |
| survival at day 480  | fitcov_poor    |   0.7635166818 |   0.7635166818 |   -2.2e-16 |
| survival at day 600  | fitcov_poor    |   0.6927448669 |   0.6927448669 |   -1.1e-16 |
| survival at day 720  | fitcov_poor    |   0.6237011431 |   0.6237011431 |   -2.2e-16 |
| survival at day 840  | fitcov_poor    |   0.5576860001 |   0.5576860001 |   -2.2e-16 |
| survival at day 960  | fitcov_poor    |   0.4955497988 |   0.4955497988 |   -2.8e-16 |
| survival at day 1080 | fitcov_poor    |   0.4378104512 |   0.4378104512 |   -2.8e-16 |
| survival at day 1200 | fitcov_poor    |   0.3847360751 |   0.3847360751 |   -2.2e-16 |
| survival at day 120  | km_1           |   0.9230769231 |   0.9230769231 |   -1.1e-16 |
| survival at day 240  | km_1           |   0.8846153846 |   0.8846153846 |          0 |
| survival at day 360  | km_1           |   0.7692307692 |   0.7692307692 |   -1.1e-16 |
| survival at day 480  | km_1           |   0.5960784314 |   0.5960784314 |          0 |
| survival at day 600  | km_1           |   0.5464052288 |   0.5464052288 |          0 |
| survival at day 720  | km_1           |   0.4967320261 |   0.4967320261 |          0 |
| survival at day 840  | km_1           |   0.4967320261 |   0.4967320261 |          0 |
| survival at day 960  | km_1           |   0.4967320261 |   0.4967320261 |          0 |
| survival at day 1080 | km_1           |   0.4967320261 |   0.4967320261 |          0 |
| survival at day 1200 | km_1           |   0.4967320261 |   0.4967320261 |          0 |
| survival at day 120  | km_good        |              1 |              1 |          0 |
| survival at day 240  | km_good        |   0.9954954955 |   0.9954954955 |          0 |
| survival at day 360  | km_good        |   0.9954954955 |   0.9954954955 |          0 |
| survival at day 480  | km_good        |   0.9814517645 |   0.9814517645 |          0 |
| survival at day 600  | km_good        |   0.9483047501 |   0.9483047501 |          0 |
| survival at day 720  | km_good        |   0.9289228047 |   0.9289228047 |          0 |
| survival at day 840  | km_good        |   0.8933195871 |   0.8933195871 |          0 |
| survival at day 960  | km_good        |   0.8828706859 |   0.8828706859 |          0 |
| survival at day 1080 | km_good        |   0.8604106717 |   0.8604106717 |          0 |
| survival at day 1200 | km_good        |   0.8310267884 |   0.8310267884 |          0 |
| survival at day 120  | km_medium      |              1 |              1 |          0 |
| survival at day 240  | km_medium      |   0.9821821822 |   0.9821821822 |          0 |
| survival at day 360  | km_medium      |   0.9418185309 |   0.9418185309 |          0 |
| survival at day 480  | km_medium      |   0.8832912364 |   0.8832912364 |          0 |
| survival at day 600  | km_medium      |   0.7880903541 |   0.7880903541 |          0 |
| survival at day 720  | km_medium      |   0.7649376944 |   0.7649376944 |          0 |
| survival at day 840  | km_medium      |   0.7455291721 |   0.7455291721 |          0 |
| survival at day 960  | km_medium      |   0.6998851391 |   0.6998851391 |          0 |
| survival at day 1080 | km_medium      |   0.6838142506 |   0.6838142506 |          0 |
| survival at day 1200 | km_medium      |   0.6333903396 |   0.6333903396 |          0 |
| survival at day 120  | km_poor        |   0.9819004525 |   0.9819004525 |          0 |
| survival at day 240  | km_poor        |   0.9275147929 |   0.9275147929 |          0 |
| survival at day 360  | km_poor        |   0.8090360963 |   0.8090360963 |          0 |
| survival at day 480  | km_poor        |   0.7267041038 |   0.7267041038 |          0 |
| survival at day 600  | km_poor        |   0.6143466194 |   0.6143466194 |          0 |
| survival at day 720  | km_poor        |   0.5651059796 |   0.5651059796 |          0 |
| survival at day 840  | km_poor        |   0.4758549502 |   0.4758549502 |          0 |
| survival at day 960  | km_poor        |   0.4132729365 |   0.4132729365 |          0 |
| survival at day 1080 | km_poor        |   0.3954731213 |   0.3954731213 |          0 |
| survival at day 1200 | km_poor        |   0.3688574934 |   0.3688574934 |          0 |
| survival at day 120  | km_poor_ph     |   0.9909089022 |   0.9909089022 |          0 |
| survival at day 240  | km_poor_ph     |   0.9630756943 |   0.9630756943 |          0 |
| survival at day 360  | km_poor_ph     |   0.8994643386 |   0.8994643386 |          0 |
| survival at day 480  | km_poor_ph     |   0.8524694152 |   0.8524694152 |          0 |
| survival at day 600  | km_poor_ph     |   0.7838026661 |   0.7838026661 |          0 |
| survival at day 720  | km_poor_ph     |   0.7517353122 |   0.7517353122 |          0 |
| survival at day 840  | km_poor_ph     |   0.6898224048 |   0.6898224048 |          0 |
| survival at day 960  | km_poor_ph     |   0.6428630776 |   0.6428630776 |          0 |
| survival at day 1080 | km_poor_ph     |    0.628866537 |    0.628866537 |          0 |
| survival at day 1200 | km_poor_ph     |   0.6073363923 |   0.6073363923 |          0 |
| survival at day 120  | km_medium_af   |              1 |              1 |          0 |
| survival at day 240  | km_medium_af   |   0.9866466466 |   0.9866466466 |          0 |
| survival at day 360  | km_medium_af   |   0.9732124819 |   0.9732124819 |          0 |
| survival at day 480  | km_medium_af   |   0.9104245798 |   0.9104245798 |          0 |
| survival at day 600  | km_medium_af   |   0.8651724418 |   0.8651724418 |          0 |
| survival at day 720  | km_medium_af   |   0.7880903541 |   0.7880903541 |          0 |
| survival at day 840  | km_medium_af   |   0.7695736805 |   0.7695736805 |          0 |
| survival at day 960  | km_medium_af   |   0.7504664514 |   0.7504664514 |          0 |
| survival at day 1080 | km_medium_af   |   0.7102605891 |   0.7102605891 |          0 |
| survival at day 1200 | km_medium_af   |   0.6945829789 |   0.6945829789 |          0 |
| survival at day 120  | km_poor_join   |   0.9819004525 |   0.9819004525 |          0 |
| survival at day 240  | km_poor_join   |   0.9275147929 |   0.9275147929 |          0 |
| survival at day 360  | km_poor_join   |   0.8090360963 |   0.8090360963 |          0 |
| survival at day 480  | km_poor_join   |   0.7431784315 |   0.7431784315 |   -2.2e-16 |
| survival at day 600  | km_poor_join   |   0.6742918076 |   0.6742918076 |          0 |
| survival at day 720  | km_poor_join   |   0.6070872429 |   0.6070872429 |   -2.2e-16 |
| survival at day 840  | km_poor_join   |   0.5428305847 |   0.5428305847 |   -2.2e-16 |
| survival at day 960  | km_poor_join   |   0.4823495426 |   0.4823495426 |   -1.7e-16 |
| survival at day 1080 | km_poor_join   |   0.4261482324 |   0.4261482324 |   -2.2e-16 |
| survival at day 1200 | km_poor_join   |   0.3744876303 |   0.3744876303 |   -1.7e-16 |
| survival at day 120  | models_all     |   0.9742779624 |   0.9742779624 |          0 |
| survival at day 240  | models_all     |   0.9348322172 |   0.9348322172 |          0 |
| survival at day 360  | models_all     |   0.8895744518 |   0.8895744518 |          0 |
| survival at day 480  | models_all     |   0.8415496578 |   0.8415496578 |   -2.2e-16 |
| survival at day 600  | models_all     |   0.7925995355 |   0.7925995355 |   -1.1e-16 |
| survival at day 720  | models_all     |     0.74395757 |     0.74395757 |   -1.1e-16 |
| survival at day 840  | models_all     |   0.6964742459 |   0.6964742459 |   -1.1e-16 |
| survival at day 960  | models_all     |   0.6507324337 |   0.6507324337 |   -2.2e-16 |
| survival at day 1080 | models_all     |   0.6071181312 |   0.6071181312 |   -1.1e-16 |
| survival at day 1200 | models_all     |   0.5658690437 |   0.5658690437 |   -2.2e-16 |
| survival at day 120  | combined_risks |   0.9197385895 |   0.9197385895 |          0 |
| survival at day 240  | combined_risks |   0.8321956516 |   0.8321956516 |          0 |
| survival at day 360  | combined_risks |   0.7471981663 |   0.7471981663 |          0 |
| survival at day 480  | combined_risks |   0.6672145044 |   0.6672145044 |          0 |
| survival at day 600  | combined_risks |   0.5932122784 |   0.5932122784 |          0 |
| survival at day 720  | combined_risks |   0.5255054192 |   0.5255054192 |          0 |
| survival at day 840  | combined_risks |   0.4640644485 |   0.4640644485 |          0 |
| survival at day 960  | combined_risks |   0.4086664982 |   0.4086664982 |          0 |
| survival at day 1080 | combined_risks |   0.3589791359 |   0.3589791359 |          0 |
| survival at day 1200 | combined_risks |    0.314611229 |    0.314611229 |          0 |
| survival at day 120  | chain          |     0.90560973 |     0.90560973 |          0 |
| survival at day 240  | chain          |   0.7994445272 |   0.7994445272 |          0 |
| survival at day 360  | chain          |   0.6967733506 |   0.6967733506 |   -2.2e-16 |
| survival at day 480  | chain          |   0.6017594288 |   0.6017594288 |          0 |
| survival at day 600  | chain          |   0.5159730601 |   0.5159730601 |          0 |
| survival at day 720  | chain          |   0.4397938479 |   0.4397938479 |   -5.6e-17 |
| survival at day 840  | chain          |   0.3729726831 |   0.3729726831 |   -1.1e-16 |
| survival at day 960  | chain          |   0.3149221527 |   0.3149221527 |   -1.1e-16 |
| survival at day 1080 | chain          |   0.2648849134 |   0.2648849134 |          0 |
| survival at day 1200 | chain          |   0.2220363049 |   0.2220363049 |   -5.6e-17 |

The vignette prints the probabilities of the first five days of the
spline curve and of a chain of five operations: the curve of the good
prognostic group with a hazard ratio of 2, joined at day 3 to that of
the poor group, mixed with that of the medium group (weights 0.25 and
0.75) and combined with the Weibull curve of `ovarian` as an independent
risk. In a Markov model of daily cycles, the spline curve’s
probabilities come from
[`tp_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md),
the chain’s from two calculations, its survival at the start and at the
end of each cycle (1 - S(t + 1) / S(t)):

| Quantity             | Strategy    |         PExEasy |          heemod | Difference |
|:---------------------|:------------|----------------:|----------------:|-----------:|
| probability on day 1 | surv_dist_2 | 8.780222752e-06 | 8.780222752e-06 |          0 |
| probability on day 2 | surv_dist_2 |  2.27187724e-05 |  2.27187724e-05 |    1.1e-16 |
| probability on day 3 | surv_dist_2 | 3.500127988e-05 | 3.500127988e-05 |    4.1e-17 |
| probability on day 4 | surv_dist_2 | 4.649849699e-05 | 4.649849699e-05 |   -1.7e-16 |
| probability on day 5 | surv_dist_2 | 5.747782472e-05 | 5.747782472e-05 |      2e-16 |
| probability on day 1 | chain       | 0.0004011356111 | 0.0004011356111 |          0 |
| probability on day 2 | chain       | 0.0004736851039 | 0.0004736851039 |   -1.8e-17 |
| probability on day 3 | chain       |   0.00050697657 |   0.00050697657 |    2.6e-17 |
| probability on day 4 | chain       | 0.0005490092379 | 0.0005490092379 |   -1.3e-17 |
| probability on day 5 | chain       | 0.0005692260714 | 0.0005692260714 |    2.8e-17 |

Its two models follow 1,000 people over 15 years with one strategy:
progression comes from the exponential curve and death from the
Kaplan-Meier curve of `ovarian` joined at 730 days to the Weibull curve,
once as transition probabilities and once as the curves of a partitioned
survival model. Their results are the same, since the transitions keep
the shares that the curves give. heemod’s `cycle_length = 365` counts
365 days in a year, so the formulas take the time as `time * 365`, where
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)’s
unit “days” counts 365.25. The costs and QALYs agree exactly, in total
and in each cycle:

| Model | Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|:---|---:|---:|---:|
| Survival models, heemod’s survival vignette, transition matrix | cost | stratTM | 38.51659349 | 38.51659349 | 0 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs | stratTM | 2.49318856 | 2.49318856 | 8.9e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost | stratPS | 38.51659349 | 38.51659349 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs | stratPS | 2.49318856 | 2.49318856 | 8.9e-16 |

Each cycle

| Model | Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|:---|---:|---:|---:|
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 1 | stratTM | 9.275039009 | 9.275039009 | -1.8e-15 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 2 | stratTM | 7.402962065 | 7.402962065 | 8.9e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 3 | stratTM | 5.621141248 | 5.621141248 | 0 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 4 | stratTM | 4.407356131 | 4.407356131 | 8.9e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 5 | stratTM | 3.346689218 | 3.346689218 | 4.4e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 6 | stratTM | 2.484835881 | 2.484835881 | 4.4e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 7 | stratTM | 1.814195557 | 1.814195557 | 4.4e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 8 | stratTM | 1.30726203 | 1.30726203 | 2.2e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 9 | stratTM | 0.9320164916 | 0.9320164916 | 3.3e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 10 | stratTM | 0.6586429009 | 0.6586429009 | 3.3e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 11 | stratTM | 0.4619813258 | 0.4619813258 | 2.8e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 12 | stratTM | 0.3219530449 | 0.3219530449 | 5.6e-17 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 13 | stratTM | 0.223101985 | 0.223101985 | 1.4e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 14 | stratTM | 0.1538281777 | 0.1538281777 | 1.1e-16 |
| Survival models, heemod’s survival vignette, transition matrix | cost in cycle 15 | stratTM | 0.105588429 | 0.105588429 | 5.6e-17 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 1 | stratTM | 0.8343249726 | 0.8343249726 | 0 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 2 | stratTM | 0.5504778394 | 0.5504778394 | 0 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 3 | stratTM | 0.3621571317 | 0.3621571317 | 0 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 4 | stratTM | 0.2446084445 | 0.2446084445 | 2.8e-17 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 5 | stratTM | 0.1651998361 | 0.1651998361 | 2.8e-17 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 6 | stratTM | 0.1115729221 | 0.1115729221 | 1.4e-17 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 7 | stratTM | 0.07534905834 | 0.07534905834 | 0 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 8 | stratTM | 0.05087393411 | 0.05087393411 | 6.9e-18 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 9 | stratTM | 0.03433465058 | 0.03433465058 | 1.4e-17 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 10 | stratTM | 0.02315867635 | 0.02315867635 | 1e-17 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 11 | stratTM | 0.01560880256 | 0.01560880256 | 6.9e-18 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 12 | stratTM | 0.01051089748 | 0.01051089748 | 3.5e-18 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 13 | stratTM | 0.007070871389 | 0.007070871389 | 2.6e-18 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 14 | stratTM | 0.004751449878 | 0.004751449878 | 1.7e-18 |
| Survival models, heemod’s survival vignette, transition matrix | QALYs in cycle 15 | stratTM | 0.0031890731 | 0.0031890731 | 1.3e-18 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 1 | stratPS | 9.275039009 | 9.275039009 | -1.8e-15 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 2 | stratPS | 7.402962065 | 7.402962065 | 8.9e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 3 | stratPS | 5.621141248 | 5.621141248 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 4 | stratPS | 4.407356131 | 4.407356131 | 8.9e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 5 | stratPS | 3.346689218 | 3.346689218 | 4.4e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 6 | stratPS | 2.484835881 | 2.484835881 | 4.4e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 7 | stratPS | 1.814195557 | 1.814195557 | -2.2e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 8 | stratPS | 1.30726203 | 1.30726203 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 9 | stratPS | 0.9320164916 | 0.9320164916 | -1.1e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 10 | stratPS | 0.6586429009 | 0.6586429009 | -1.1e-16 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 11 | stratPS | 0.4619813258 | 0.4619813258 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 12 | stratPS | 0.3219530449 | 0.3219530449 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 13 | stratPS | 0.223101985 | 0.223101985 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 14 | stratPS | 0.1538281777 | 0.1538281777 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | cost in cycle 15 | stratPS | 0.105588429 | 0.105588429 | 1.4e-17 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 1 | stratPS | 0.8343249726 | 0.8343249726 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 2 | stratPS | 0.5504778394 | 0.5504778394 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 3 | stratPS | 0.3621571317 | 0.3621571317 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 4 | stratPS | 0.2446084445 | 0.2446084445 | 2.8e-17 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 5 | stratPS | 0.1651998361 | 0.1651998361 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 6 | stratPS | 0.1115729221 | 0.1115729221 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 7 | stratPS | 0.07534905834 | 0.07534905834 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 8 | stratPS | 0.05087393411 | 0.05087393411 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 9 | stratPS | 0.03433465058 | 0.03433465058 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 10 | stratPS | 0.02315867635 | 0.02315867635 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 11 | stratPS | 0.01560880256 | 0.01560880256 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 12 | stratPS | 0.01051089748 | 0.01051089748 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 13 | stratPS | 0.007070871389 | 0.007070871389 | 0 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 14 | stratPS | 0.004751449878 | 0.004751449878 | -8.7e-19 |
| Survival models, heemod’s survival vignette, partitioned survival | QALYs in cycle 15 | stratPS | 0.0031890731 | 0.0031890731 | -4.3e-19 |

Beyond the last time of the data, heemod’s Kaplan-Meier curve is
missing, which stops the model, while `lookup()` keeps the last value, a
flat curve, as if nobody died after the follow-up; the models above
leave the Kaplan-Meier curve at 730 days, within the follow-up of 1,227
days. The second survival vignette, “Survival Models Part 2 - PSA”,
draws curves for a probabilistic analysis with `resample_surv()`, which
refits a curve by least squares to the empirical distribution function
of draws from it, or refits a fit to bootstrap samples of its data.
PExEasy draws a fit’s coefficients from their multivariate normal
distribution, as flexsurv’s `normboot.flexsurvreg()` does (see *Survival
curves from fitted models*), and a Kaplan-Meier table does not vary. The
methods differ, and the vignette shows the spread of the curves in plots
only, so it is not compared.

heemod’s vignette “Calibrating heemod models” was run unchanged as well.
It looks for the values of two inputs of the hip replacement model, the
Weibull shape of the revision hazard (`gamma`) and the relative risk of
revision with the new prosthesis (`rrNP1`), at which 2.5 of the 1,000
patients with the standard prosthesis and 0.8 with the new one are in
RevisionTHR at `model_time` 20 (its text says 3 and 1 patients, its code
2.5 and 0.8). With `method = "beginning"`, heemod’s count at
`model_time` 20 is the count at the start of the 20th cycle, after 19
cycles, which is 1,000 times PExEasy’s share at 19 years. The two inputs
become parameters of the model of the heterogeneity vignette above, and
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
searches as `calibrate_model()` does: from the model’s values, it
minimises the sum of the squared differences from the targets with
[`optim()`](https://rdrr.io/r/stats/optim.html)’s Nelder-Mead and its
default settings. The counts before the search, the calibrated values
and the counts at heemod’s calibrated values agree exactly:

| Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|---:|---:|---:|
| count in PrimaryTHR at model_time 20 (start of cycle 20) | Standard | 0 | 0 | 0 |
| count in SuccessP at model_time 20 (start of cycle 20) | Standard | 735.6583514 | 735.6583514 | -3.4e-13 |
| count in RevisionTHR at model_time 20 (start of cycle 20) | Standard | 2.687124086 | 2.687124086 | -1.8e-15 |
| count in SuccessR at model_time 20 (start of cycle 20) | Standard | 21.43801084 | 21.43801084 | -1.4e-14 |
| count in Death at model_time 20 (start of cycle 20) | Standard | 240.2165136 | 240.2165136 | -1.4e-13 |
| count in PrimaryTHR at model_time 20 (start of cycle 20) | NP1 | 0 | 0 | 0 |
| count in SuccessP at model_time 20 (start of cycle 20) | NP1 | 753.8352761 | 753.8352761 | -1.1e-13 |
| count in RevisionTHR at model_time 20 (start of cycle 20) | NP1 | 0.7142820117 | 0.7142820117 | 0 |
| count in SuccessR at model_time 20 (start of cycle 20) | NP1 | 5.651727279 | 5.651727279 | 0 |
| count in Death at model_time 20 (start of cycle 20) | NP1 | 239.7987146 | 239.7987146 | 2.8e-14 |
| define_calibration_fn(), count in RevisionTHR at model_time 20 | Standard | 2.687124086 | 2.687124086 | -1.8e-15 |
| define_calibration_fn(), count in RevisionTHR at model_time 20 | NP1 | 0.7142820117 | 0.7142820117 | 0 |
| calibrated gamma |  | 1.431919427 | 1.431919427 | 0 |
| calibrated rrNP1 |  | 0.314630232 | 0.314630232 | 0 |
| count in RevisionTHR at model_time 20 with heemod’s calibrated values | Standard | 2.500011193 | 2.500011193 | 0 |
| count in RevisionTHR at model_time 20 with heemod’s calibrated values | NP1 | 0.8000144692 | 0.8000144692 | 0 |

The vignette’s second call, from three starts, is not run by the
vignette (`eval = FALSE`), so it is not compared;
[`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
takes several starts in the same way, one row each.

## Time spent in a state

In the `"sick_sicker_time"` example the risk of becoming Sicker grows
with the time spent Sick, following the Weibull hazard of the DARTH
group’s tutorial on time-dependent cohort models (Alarid-Escudero et
al. 2023b). The rate in a cycle is the Weibull cumulative hazard over
that cycle, and its formula uses `time_in_state`, the time already spent
in the state at the start of the cycle:

``` r

sst <- pex_example("sick_sicker_time")
sst$calculations$expression[sst$calculations$name == "r_S1S2_cycle"]
#> [1] "(r_S1S2_scale * (time_in_state + cycle_length))^r_S1S2_shape - (r_S1S2_scale * time_in_state)^r_S1S2_shape"
```

Because a formula uses `time_in_state`, PExEasy follows the cohort in
Sick by the number of cycles spent there, as the tutorial does with
tunnel states (one copy of Sick for each cycle). Becoming Sick also
costs \$1,000 and 0.01 QALYs, and dying costs \$2,000, as values counted
on entering those states. The example keeps the constant mortality of
the introductory tutorial, whereas the time-dependent tutorial uses a
life table, so there are no published results to compare with. Three
checks stand in for them.

### Tunnel states built by hand

The package tests build the tutorial’s tunnel states by hand: Sick
becomes 75 states, one per cycle spent in it, or 10 states of which the
last keeps those who stay, which is what `max_cycle_in_state = 10` does.
For each of the three corrections and both discount timings, the trace
and the costs, QALYs and life years, discounted and undiscounted, are
the same as PExEasy’s to within floating-point error.

### heemod’s state_time

heemod’s `state_time` counts the cycles spent in a state as PExEasy’s
`cycle_in_state` does, starting from 1 in the first cycle, and heemod
builds the tunnel states itself. The rate of becoming Sicker is then

``` r

rate = (v[["r_S1S2_scale"]] * state_time)^v[["r_S1S2_shape"]] -
  (v[["r_S1S2_scale"]] * (state_time - 1))^v[["r_S1S2_shape"]]
```

heemod has no values on entering a state, so the comparison leaves them
out (the example with no `entry_values`). With the trapezoidal
correction (`method = "life-table"`), the totals are the same:

| Quantity | Strategy |      PExEasy |       heemod | Difference |
|:---------|:---------|-------------:|-------------:|-----------:|
| cost     | SoC      | 135,408.8566 | 135,408.8566 |    1.2e-10 |
| cost     | A        | 259,258.0722 | 259,258.0722 |    5.8e-11 |
| cost     | B        | 237,265.8957 | 237,265.8957 |    2.9e-11 |
| cost     | AB       |    349,303.5 |    349,303.5 |    5.8e-11 |
| QALYs    | SoC      |  22.61811693 |  22.61811693 |   -7.1e-15 |
| QALYs    | A        |  23.56278004 |  23.56278004 |          0 |
| QALYs    | B        |  23.88689538 |  23.88689538 |   -1.1e-14 |
| QALYs    | AB       |  24.97546068 |  24.97546068 |   -7.1e-15 |

### Individuals who know how long they have been Sick

In a WARDEN microsimulation each person carries the number of cycles
spent in their current state, `k`, which restarts at 1 when they move.
As in the microsimulation above, each person moves once a year and is
counted in the state they start the year in (PExEasy’s correction
`"start"`). Becoming Sick or dying adds the one-off cost or QALY loss at
that moment, as WARDEN’s instant rewards:

``` r

sst$settings$correction <- "start"
sst_v <- setNames(sst$parameters$value, sst$parameters$name)
# Probabilities of moving from `state` (1 Healthy, 2 Sick, 3 Sicker, 4 Dead)
# in the k-th cycle spent in it.
sst_probs <- function(state, k, arm) {
  v <- sst_v
  r2p <- function(r) 1 - exp(-r)
  p_HD <- r2p(v[["r_HD"]])
  p_S1D <- r2p(v[["r_HD"]] * v[["hr_S1"]])
  p_S2D <- r2p(v[["r_HD"]] * v[["hr_S2"]])
  p_HS1 <- r2p(v[["r_HS1"]])
  p_S1H <- r2p(v[["r_S1H"]])
  hr <- if (arm %in% c("B", "AB")) v[["hr_S1S2_trtB"]] else 1
  p_S1S2 <- r2p(hr * ((v[["r_S1S2_scale"]] * k)^v[["r_S1S2_shape"]] -
                        (v[["r_S1S2_scale"]] * (k - 1))^v[["r_S1S2_shape"]]))
  switch(state,
         c((1 - p_HD) * (1 - p_HS1), (1 - p_HD) * p_HS1, 0, p_HD),
         c((1 - p_S1D) * p_S1H, (1 - p_S1D) * (1 - p_S1H - p_S1S2), (1 - p_S1D) * p_S1S2,
           p_S1D),
         c(0, 0, 1 - p_S2D, p_S2D))
}
sst_utility <- function(state, arm) {
  v <- sst_v
  c(v[["u_H"]], if (arm %in% c("A", "AB")) v[["u_trtA"]] else v[["u_S1"]], v[["u_S2"]], 0)[state]
}
sst_cost <- function(state, arm) {
  v <- sst_v
  trt <- switch(arm, SoC = 0, A = v[["c_trtA"]], B = v[["c_trtB"]],
                AB = v[["c_trtA"]] + v[["c_trtB"]])
  c(v[["c_H"]], v[["c_S1"]] + trt, v[["c_S2"]] + trt, 0)[state]
}
sst_inputs <- add_item(state = 1, k = 1, cycle_time = 0, q_on = sst_utility(1, arm),
                       c_on = sst_cost(1, arm), q_inst = 0, c_inst = 0)
sst_events <- add_tte(arm = c("SoC", "A", "B", "AB"), evts = c("start", "cycle"),
                      input = { start <- 0; cycle <- 1 })
sst_reactions <- add_reactevt(name_evt = "start", input = { NULL }) |>
  add_reactevt(name_evt = "cycle", input = {
    new_state <- draw_categorical(runif(1), sst_probs(state, k, arm))
    becomes_sick <- new_state == 2 && state != 2
    q_inst <- -becomes_sick * sst_v[["du_HS1"]]
    c_inst <- becomes_sick * sst_v[["ic_HS1"]] + (new_state == 4) * sst_v[["ic_D"]]
    k <- if (new_state == state) k + 1 else 1
    state <- new_state
    cycle_time <- cycle_time + 1
    if (state == 4 || cycle_time == 75) {
      q_on <- 0
      c_on <- 0
      curtime <- Inf
    } else {
      q_on <- sst_utility(state, arm)
      c_on <- sst_cost(state, arm)
      new_event(list(cycle = curtime + 1))
    }
  })
sst_micro <- run_sim(
  npats = 10000, n_sim = 1, psa_bool = FALSE, arm_list = c("SoC", "A", "B", "AB"),
  common_all_inputs = add_item(drc = 0.03, drq = 0.03),
  unique_pt_inputs = sst_inputs, init_event_list = sst_events,
  evt_react_list = sst_reactions, util_ongoing_list = "q_on", cost_ongoing_list = "c_on",
  util_instant_list = "q_inst", cost_instant_list = "c_inst", seed = 2
)[[1]][[1]]
```

WARDEN discounts continuously. As in the cohort comparison, a year of
ongoing costs and QALYs gets the extra factor (1 − 1/1.03) / log(1.03).
A one-off value, which happens when people move at the end of a year, is
discounted to that moment, by 1/1.03 more than the year’s start, whereas
PExEasy discounts it with the cycle in which it happens (from the start
of the cycle here). The table compares PExEasy’s results with these
factors.

With 10,000 people per arm (about four minutes), every average is within
2.0 standard errors of PExEasy’s result:

| Quantity | Strategy | PExEasy | WARDEN | Difference | Allowed (4 SE) |
|:---|:---|---:|---:|---:|---:|
| cost, undiscounted | SoC | 369,942.3348 | 364,510.3 | 5400 | 11000 |
| cost, undiscounted | A | 693,970.9822 | 684,855.1 | 9100 | 20000 |
| cost, undiscounted | B | 630,623.0188 | 623,768.8 | 6900 | 18000 |
| cost, undiscounted | AB | 921,304.8079 | 911,868.4 | 9400 | 26000 |
| QALYs, undiscounted | SoC | 48.01939986 | 47.788215 | 0.23 | 0.82 |
| QALYs, undiscounted | A | 49.92596097 | 49.706735 | 0.22 | 0.86 |
| QALYs, undiscounted | B | 52.42865277 | 52.353276 | 0.075 | 0.82 |
| QALYs, undiscounted | AB | 54.76542226 | 54.705876 | 0.06 | 0.86 |
| life years, undiscounted | SoC | 59.18212637 | 58.7826 | 0.4 | 0.88 |
| life years, undiscounted | A | 59.18212637 | 58.7826 | 0.4 | 0.88 |
| life years, undiscounted | B | 61.67148997 | 61.4689 | 0.2 | 0.84 |
| life years, undiscounted | AB | 61.67148997 | 61.4689 | 0.2 | 0.84 |
| cost, discounted continuously | SoC | 134,751.7525 | 133,403.9945 | 1300 | 3600 |
| cost, discounted continuously | A | 254,761.3835 | 252,667.4368 | 2100 | 6600 |
| cost, discounted continuously | B | 233,599.1518 | 231,951.625 | 1600 | 6100 |
| cost, discounted continuously | AB | 342,157.8467 | 339,954.6691 | 2200 | 8800 |
| QALYs, discounted continuously | SoC | 22.41487246 | 22.34022715 | 0.075 | 0.27 |
| QALYs, discounted continuously | A | 23.33130466 | 23.26256761 | 0.069 | 0.28 |
| QALYs, discounted continuously | B | 23.63933283 | 23.61095796 | 0.028 | 0.26 |
| QALYs, discounted continuously | AB | 24.69508424 | 24.67281423 | 0.022 | 0.27 |

## Starting shares that differ by strategy

A strategy can start with shares of its own (`initial_shares`), such as
the outcomes of a test or of surgery before the model starts; the other
strategies start with the shares of the health states. heemod’s
`run_model()` starts every strategy with the same `init`, so heemod was
run a second time from the shares of the strategy that has its own, and
that strategy is compared with the second run and the others with the
first. In the HIV model (heemod’s reproduction, run unchanged up to its
`run_model()` call), combination therapy starts with 60% of the cohort
in CD4 200-500, 25% in CD4 below 200 and 15% with AIDS. In the
Sick-Sicker model with the time spent Sick and no one-off values (see
above), AB starts with 30% Sick, whose first cycle in Sick is the
model’s first, as for heemod’s `state_time`:

| Model | Quantity | Strategy | PExEasy | heemod | Difference |
|:---|:---|:---|---:|---:|---:|
| HIV, Combination with starting shares of its own | cost | Monotherapy | 44,663.45356 | 44,663.45356 | 1.5e-11 |
| HIV, Combination with starting shares of its own | cost | Combination | 47,696.40095 | 47,696.40095 | -1.5e-11 |
| HIV, Combination with starting shares of its own | life years | Monotherapy | 7.991206646 | 7.991206646 | 2.7e-15 |
| HIV, Combination with starting shares of its own | life years | Combination | 7.5046212 | 7.5046212 | -1.8e-15 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | cost | SoC | 135,408.8566 | 135,408.8566 | 1.2e-10 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | cost | A | 259,258.0722 | 259,258.0722 | 5.8e-11 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | cost | B | 237,265.8957 | 237,265.8957 | 2.9e-11 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | cost | AB | 367,770.2694 | 367,770.2694 | 1.2e-10 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | QALYs | SoC | 22.61811693 | 22.61811693 | -7.1e-15 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | QALYs | A | 23.56278004 | 23.56278004 | 0 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | QALYs | B | 23.88689538 | 23.88689538 | -1.1e-14 |
| Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values) | QALYs | AB | 24.60543721 | 24.60543721 | -3.6e-15 |

## Patient-level simulations

A patient-level simulation in PExEasy (`pex_model(type = "des")`) is
translated into a model for
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) of
PExEasy’s simulation engine (adapted from WARDEN), which simulates the
patients. Three kinds of check cover it: WARDEN’s own examples run by
their own code, expected values known in closed form, and a multi-state
model that flexsurv and hesim also compute.

### Examples from WARDEN’s articles

WARDEN’s vignette “Example for a Sick-Sicker-Dead model” (example_ssd)
is the example `pex_example("ssd_sim")`. The vignette’s code, run
unchanged by WARDEN with the same number of patients, gives the same
patients as PExEasy’s model, because the translation keeps the
vignette’s statements in their order and WARDEN gives each patient the
same random numbers in both. Every number is identical:

| Quantity                 | Strategy |      PExEasy |       WARDEN | Difference |
|:-------------------------|:---------|-------------:|-------------:|-----------:|
| cost, discounted         | int      | 67,887.65417 | 67,887.65417 |          0 |
| cost, discounted         | noint    | 59,982.82841 | 59,982.82841 |          0 |
| QALYs, discounted        | int      |  6.526718298 |  6.526718298 |          0 |
| QALYs, discounted        | noint    |  6.216462262 |  6.216462262 |          0 |
| life years, discounted   | int      |  10.56208396 |  10.56208396 |          0 |
| life years, discounted   | noint    |  10.45382868 |  10.45382868 |          0 |
| cost, undiscounted       | int      | 113,529.7437 | 113,529.7437 |          0 |
| cost, undiscounted       | noint    |  99,850.0533 |  99,850.0533 |          0 |
| QALYs, undiscounted      | int      |  9.800618811 |  9.800618811 |          0 |
| QALYs, undiscounted      | noint    |  9.343599213 |  9.343599213 |          0 |
| life years, undiscounted | int      |  16.65031781 |  16.65031781 |          0 |
| life years, undiscounted | noint    |  16.42180801 |  16.42180801 |          0 |

The one-way analysis sets each of the 8 parameters with a range to its
low and its high value, the others at their base values; WARDEN runs the
vignette’s model with the same value. The 64 costs and QALYs of these
runs agree exactly (the largest difference is 0), as do the vignette’s
two scenarios:

| Model | Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|:---|---:|---:|---:|
| example_ssd, scenario_1 | cost, discounted | int | 50,550.95434 | 50,550.95434 | 0 |
| example_ssd, scenario_1 | cost, discounted | noint | 47,734.45593 | 47,734.45593 | 0 |
| example_ssd, scenario_1 | QALYs, discounted | int | 6.753805874 | 6.753805874 | 0 |
| example_ssd, scenario_1 | QALYs, discounted | noint | 5.930047963 | 5.930047963 | 0 |
| example_ssd, scenario_2 | cost, discounted | int | 34,515.79267 | 34,515.79267 | 0 |
| example_ssd, scenario_2 | cost, discounted | noint | 27,342.46419 | 27,342.46419 | 0 |
| example_ssd, scenario_2 | QALYs, discounted | int | 2.909131698 | 2.909131698 | 0 |
| example_ssd, scenario_2 | QALYs, discounted | noint | 2.87697781 | 2.87697781 | 0 |

The vignette’s one-way and scenario code leaves out the discount rates,
so WARDEN’s default of 3% applies there instead of the base case’s 3.5%.
PExEasy keeps the model’s rates in every run, and the comparison runs
the vignette’s model with them.

Two more of WARDEN’s articles are examples of PExEasy. “Example for a
Markov Model” (example_markov) runs a four-state Markov model as a
simulation of one patient whose attributes hold the state membership: an
event each year multiplies them by the strategy’s transition matrix and
adds up that year’s costs and QALYs, and a condition ends the simulation
after the last cycle. It is `pex_example("markov_sim")`, with the
transition matrices as items and the yearly event’s statements, in their
order, as reactions. Both sides count backwards, as the article’s code
run here does and as the example does with `accumulate = "backward"`;
WARDEN’s own article counts forwards, so its totals count the starting
cohort twice (section *The cohort, one event per cycle*):

| Quantity            | Strategy |      PExEasy |       WARDEN | Difference |
|:--------------------|:---------|-------------:|-------------:|-----------:|
| cost, discounted    | int      | 18,534.52819 | 18,534.52819 |          0 |
| cost, discounted    | noint    | 18,935.83911 | 18,935.83911 |          0 |
| QALYs, discounted   | int      |  5.073559407 |  5.073559407 |          0 |
| QALYs, discounted   | noint    |  3.588403602 |  3.588403602 |          0 |
| cost, undiscounted  | int      | 22,891.52207 | 22,891.52207 |          0 |
| cost, undiscounted  | noint    | 21,681.18331 | 21,681.18331 |          0 |
| QALYs, undiscounted | int      |  6.032474718 |  6.032474718 |          0 |
| QALYs, undiscounted | noint    |   4.00229286 |   4.00229286 |          0 |

“Selecting inputs” (inputs_selector) describes the inputs of a
simulation with WARDEN’s
[`input_block()`](https://pexeasy.ipen.page/reference/input_block.md):
base values, distributions for the PSA, one-way ranges and two scenarios
in one table. It is `pex_example("ranges_sim")`, in which these are the
parameters’ columns and the model’s scenarios. WARDEN’s own one-way runs
(each parameter at its `DSA_min`, then each at its `DSA_max`) and
scenarios agree with PExEasy’s one-way runs and scenarios to the last
digit:

| Model | Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|:---|---:|---:|---:|
| inputs_selector, base case | cost, discounted | int | 7,768.121373 | 7,768.121373 | 0 |
| inputs_selector, base case | cost, discounted | noint | 5,826.09103 | 5,826.09103 | 0 |
| inputs_selector, base case | QALYs, discounted | int | 1.553624275 | 1.553624275 | 0 |
| inputs_selector, base case | QALYs, discounted | noint | 1.553624275 | 1.553624275 | 0 |
| inputs_selector, scenario_1 | cost, discounted | int | 3,495.654618 | 3,495.654618 | 0 |
| inputs_selector, scenario_1 | cost, discounted | noint | 1,942.030343 | 1,942.030343 | 0 |
| inputs_selector, scenario_1 | QALYs, discounted | int | 1.165218206 | 1.165218206 | 0 |
| inputs_selector, scenario_1 | QALYs, discounted | noint | 1.165218206 | 1.165218206 | 0 |
| inputs_selector, scenario_2 | cost, discounted | int | 13,594.2124 | 13,594.2124 | 0 |
| inputs_selector, scenario_2 | cost, discounted | noint | 9,710.151717 | 9,710.151717 | 0 |
| inputs_selector, scenario_2 | QALYs, discounted | int | 1.747827309 | 1.747827309 | 0 |
| inputs_selector, scenario_2 | QALYs, discounted | noint | 1.747827309 | 1.747827309 | 0 |

The 56 costs and QALYs of the one-way runs also agree exactly (the
largest difference is 0).

“Example for a Sick-Sicker-Dead model with random streams”
(example_ssd_stream) draws each patient’s times from two streams of
random numbers and, for some patients who become sicker, moves the time
of death to another curve with a luck adjustment, which replaces the
last number drawn from a stream. In PExEasy,
`pex_example("ssd_streams_sim")`, a stream is an item whose formula is
`random_stream(100)`, `draw_n()` takes its next number and the action
`set_random_n` replaces its last one. The base case, the one-way runs
and the two scenarios (the article’s model run with the same values, as
for example_ssd) agree exactly:

| Model | Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|:---|---:|---:|---:|
| example_ssd_stream, base case | cost, discounted | int | 54,920.36503 | 54,920.36503 | 0 |
| example_ssd_stream, base case | cost, discounted | noint | 46,558.68409 | 46,558.68409 | 0 |
| example_ssd_stream, base case | QALYs, discounted | int | 5.902471035 | 5.902471035 | 0 |
| example_ssd_stream, base case | QALYs, discounted | noint | 5.654817586 | 5.654817586 | 0 |
| example_ssd_stream, base case | life years, discounted | int | 9.110453102 | 9.110453102 | 0 |
| example_ssd_stream, base case | life years, discounted | noint | 8.923628188 | 8.923628188 | 0 |
| example_ssd_stream, base case | cost, undiscounted | int | 68,321.44033 | 68,321.44033 | 0 |
| example_ssd_stream, base case | cost, undiscounted | noint | 57,821.84411 | 57,821.84411 | 0 |
| example_ssd_stream, base case | QALYs, undiscounted | int | 7.091659673 | 7.091659673 | 0 |
| example_ssd_stream, base case | QALYs, undiscounted | noint | 6.770946089 | 6.770946089 | 0 |
| example_ssd_stream, base case | life years, undiscounted | int | 11.10524336 | 11.10524336 | 0 |
| example_ssd_stream, base case | life years, undiscounted | noint | 10.8366677 | 10.8366677 | 0 |
| example_ssd_stream, scenario_1 | cost, discounted | int | 25,125.75593 | 25,125.75593 | 0 |
| example_ssd_stream, scenario_1 | cost, discounted | noint | 22,245.7198 | 22,245.7198 | 0 |
| example_ssd_stream, scenario_1 | QALYs, discounted | int | 5.071977627 | 5.071977627 | 0 |
| example_ssd_stream, scenario_1 | QALYs, discounted | noint | 4.518177666 | 4.518177666 | 0 |
| example_ssd_stream, scenario_2 | cost, discounted | int | 88,761.92569 | 88,761.92569 | 0 |
| example_ssd_stream, scenario_2 | cost, discounted | noint | 69,700.64704 | 69,700.64704 | 0 |
| example_ssd_stream, scenario_2 | QALYs, discounted | int | 6.749434118 | 6.749434118 | 0 |
| example_ssd_stream, scenario_2 | QALYs, discounted | noint | 6.604641114 | 6.604641114 | 0 |

The 56 costs and QALYs of its one-way runs also agree exactly (the
largest difference is 0).

“Example in Early Breast Cancer” (example_eBC) follows patients through
twelve events: the end of the disease-free time on treatment, remission
and a possible recurrence or an early metastasis, progression to a
second line, and adverse events, each of which brings death forward by
1.5 months. Its first events depend on the patient: a patient in
remission has the times of metastatic disease only if alive at the
recurrence. In PExEasy, `pex_example("ebc_sim")`, these are rows at the
start with conditions, in the article’s order; the number of adverse
events is drawn from a stream at the end of treatment and at the start
of the second line, and their cost counts once, at each event. The model
keeps the choices of the article’s code: each reaction computes the
utility and the cost from the flags before it changes them, and the
times after a recurrence add the disease-free time to the time of the
recurrence, which already includes it. With the article’s 2,000
patients, every number agrees exactly:

| Quantity                 | Strategy |      PExEasy |       WARDEN | Difference |
|:-------------------------|:---------|-------------:|-------------:|-----------:|
| cost, discounted         | int      | 428,715.9225 | 428,715.9225 |          0 |
| cost, discounted         | noint    | 241,526.1638 | 241,526.1638 |          0 |
| QALYs, discounted        | int      |  10.85571832 |  10.85571832 |          0 |
| QALYs, discounted        | noint    |  9.832369684 |  9.832369684 |          0 |
| life years, discounted   | int      |  13.61177813 |  13.61177813 |          0 |
| life years, discounted   | noint    |  12.30635208 |  12.30635208 |          0 |
| cost, undiscounted       | int      |  491,356.844 |  491,356.844 |          0 |
| cost, undiscounted       | noint    | 269,377.4439 | 269,377.4439 |          0 |
| QALYs, undiscounted      | int      |  14.30540837 |  14.30540837 |          0 |
| QALYs, undiscounted      | noint    |  12.48195091 |  12.48195091 |          0 |
| life years, undiscounted | int      |  17.75036001 |  17.75036001 |          0 |
| life years, undiscounted | noint    |  15.50066742 |  15.50066742 |          0 |

“How to Avoid Using Cycles to Speed Up Model” (example_avoiding_cycles)
writes one model twice: a risk of death that grows each year with a
covariate of the patient, a utility that falls with age and a yearly
treatment cost for five years. The first version has a yearly event that
updates them, with a luck adjustment for the risk of death; the second
has none: the time to death comes from WARDEN’s
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md), which
takes the rate as a function of time, the utility from
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md), its
average over the patient’s life weighted by the discounting, and the
cost is counted per cycle. They are `pex_example("cycles_sim")`, with
the event named `annual`, and `pex_example("no_cycles_sim")`, whose
formulas use
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) with the
name `at` for the time, and whose cost is an outcome counted per cycle,
with the cycles in items named as in WARDEN. With the article’s 5,000
patients, both agree exactly with its code:

| Model | Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|:---|---:|---:|---:|
| example_avoiding_cycles, with cycles | cost, discounted | int | 4,274.264673 | 4,274.264673 | 0 |
| example_avoiding_cycles, with cycles | cost, discounted | noint | 2,062.377124 | 2,062.377124 | 0 |
| example_avoiding_cycles, with cycles | QALYs, discounted | int | 6.887008334 | 6.887008334 | 0 |
| example_avoiding_cycles, with cycles | QALYs, discounted | noint | 5.756822029 | 5.756822029 | 0 |
| example_avoiding_cycles, with cycles | life years, discounted | int | 11.37111435 | 11.37111435 | 0 |
| example_avoiding_cycles, with cycles | life years, discounted | noint | 9.402466872 | 9.402466872 | 0 |
| example_avoiding_cycles, with cycles | cost, undiscounted | int | 4,516.8 | 4,516.8 | 0 |
| example_avoiding_cycles, with cycles | cost, undiscounted | noint | 2,177 | 2,177 | 0 |
| example_avoiding_cycles, with cycles | QALYs, undiscounted | int | 9.667568362 | 9.667568362 | 0 |
| example_avoiding_cycles, with cycles | QALYs, undiscounted | noint | 7.628446663 | 7.628446663 | 0 |
| example_avoiding_cycles, with cycles | life years, undiscounted | int | 16.38055794 | 16.38055794 | 0 |
| example_avoiding_cycles, with cycles | life years, undiscounted | noint | 12.68213994 | 12.68213994 | 0 |
| example_avoiding_cycles, without cycles | cost, discounted | int | 4,274.264673 | 4,274.264673 | 0 |
| example_avoiding_cycles, without cycles | cost, discounted | noint | 2,062.377124 | 2,062.377124 | 0 |
| example_avoiding_cycles, without cycles | QALYs, discounted | int | 6.886961686 | 6.886961686 | 0 |
| example_avoiding_cycles, without cycles | QALYs, discounted | noint | 5.756822029 | 5.756822029 | 0 |
| example_avoiding_cycles, without cycles | life years, discounted | int | 11.37099888 | 11.37099888 | 0 |
| example_avoiding_cycles, without cycles | life years, discounted | noint | 9.402466872 | 9.402466872 | 0 |
| example_avoiding_cycles, without cycles | cost, undiscounted | int | 4,516.8 | 4,516.8 | 0 |
| example_avoiding_cycles, without cycles | cost, undiscounted | noint | 2,177 | 2,177 | 0 |
| example_avoiding_cycles, without cycles | QALYs, undiscounted | int | 9.840817749 | 9.840817749 | 0 |
| example_avoiding_cycles, without cycles | QALYs, undiscounted | noint | 7.718415092 | 7.718415092 | 0 |
| example_avoiding_cycles, without cycles | life years, undiscounted | int | 16.37786873 | 16.37786873 | 0 |
| example_avoiding_cycles, without cycles | life years, undiscounted | noint | 12.68213994 | 12.68213994 | 0 |

The two versions also agree with each other on costs, life years and
discounted QALYs, which is the article’s point, but not on undiscounted
QALYs: [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md)
weights the utilities by the discounting of effects, so its average is
right for discounted QALYs only.

“Example with IPD trial data” (example_ipd) simulates the 500 patients
of a trial: each patient’s sex and age are read from the data, the times
to progression and death come from Weibull curves fitted to the trial
with flexsurv, and the times are drawn with seeds made from the patient
and the run, so that an adverse event, meant to bring progression
forward, redraws the same patient’s time. In `pex_example("ipd_sim")`,
the sex and age are the model’s patient data, read with
`patient_value("SEX")` and `patient_value("AGE")`, the seeds are written
with [`paste0()`](https://rdrr.io/r/base/paste.html) as in the article,
the time of progression starts as `NA`, and the coefficients of the fits
are parameters, to 17 digits. The article draws the sex and age without
a seed, so PExEasy draws them once with a fixed one and gives the same
values to the article’s code. The model keeps the article’s choices,
which its description notes: the rate of adverse events is about 1.05 or
1.18 a year where the comment describes probabilities of 0.05 and 0.15
([`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) takes
the logarithm of the rate), and the factor of 1.2 on the scale of the
redrawn time to progression makes it longer, so the adverse event delays
progression. A model can also draw its simulated patients from the
patient data with WARDEN’s
[`replicate_profiles()`](https://pexeasy.ipen.page/reference/replicate_profiles.md)
(the settings `patient_rows` and `patient_weight` of
[`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)),
at the start of each run, which draws them from its own random numbers:
those of the first run start at the first substream of the state that
`set.seed(seed)` gives (see
[`?run_sim`](https://pexeasy.ipen.page/reference/run_sim.md)). Drawing
1,000 patients from the trial’s 500 with replacement, each woman
weighted twice, the article’s code is given the rows that
[`replicate_profiles()`](https://pexeasy.ipen.page/reference/replicate_profiles.md)
draws from those numbers. With the 500 patients, and with the 1,000
drawn, every number agrees exactly:

| Model | Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|:---|---:|---:|---:|
| example_ipd, base case | cost, discounted | int | 257,620.5423 | 257,620.5423 | 0 |
| example_ipd, base case | cost, discounted | ref | 94,070.16387 | 94,070.16387 | 0 |
| example_ipd, base case | QALYs, discounted | int | 1.70083089 | 1.70083089 | 0 |
| example_ipd, base case | QALYs, discounted | ref | 1.406547644 | 1.406547644 | 0 |
| example_ipd, base case | life years, discounted | int | 3.582618498 | 3.582618498 | 0 |
| example_ipd, base case | life years, discounted | ref | 2.740893647 | 2.740893647 | 0 |
| example_ipd, base case | cost, undiscounted | int | 280,708.7214 | 280,708.7214 | 0 |
| example_ipd, base case | cost, undiscounted | ref | 101,490.4008 | 101,490.4008 | 0 |
| example_ipd, base case | QALYs, undiscounted | int | 1.860161138 | 1.860161138 | 0 |
| example_ipd, base case | QALYs, undiscounted | ref | 1.510572302 | 1.510572302 | 0 |
| example_ipd, base case | life years, undiscounted | int | 3.955807754 | 3.955807754 | 0 |
| example_ipd, base case | life years, undiscounted | ref | 2.955698573 | 2.955698573 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | cost, discounted | int | 258,799.2574 | 258,799.2574 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | cost, discounted | ref | 94,053.56169 | 94,053.56169 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | QALYs, discounted | int | 1.69839923 | 1.69839923 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | QALYs, discounted | ref | 1.401141822 | 1.401141822 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | life years, discounted | int | 3.590485625 | 3.590485625 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | life years, discounted | ref | 2.739119199 | 2.739119199 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | cost, undiscounted | int | 282,979.0884 | 282,979.0884 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | cost, undiscounted | ref | 101,476.0175 | 101,476.0175 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | QALYs, undiscounted | int | 1.859054418 | 1.859054418 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | QALYs, undiscounted | ref | 1.505432529 | 1.505432529 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | life years, undiscounted | int | 3.967755625 | 3.967755625 | 0 |
| example_ipd, 1,000 patients drawn from the trial’s 500 (women weighted twice) | life years, undiscounted | ref | 2.95404931 | 2.95404931 | 0 |

“Structural and Parametric Uncertainty” (example_uncertainty) is the
early breast cancer model with utilities, costs and coefficients of the
times to events that each run of a PSA draws: the six utilities together
from a multivariate normal, the ten costs from gammas and the
coefficients from normals. In `pex_example("ebc_psa_sim")` these are
items of the run whose formulas draw only when the name `psa` is `TRUE`,
as the article’s code does with `psa_bool`, such as
`if (psa) mvrnorm(1, util_mean, diag(rep(0.02, 6)^2)) else util_mean`,
in the article’s order, so that a PSA draws the article’s numbers. The
article first runs the base case 20 times with 50, 100, 500 and 1,000
patients, each run with other patients, to show how much the results
vary only because a finite number of patients is simulated. It calls
this spread structural uncertainty; it is the Monte Carlo error of the
simulation, which Briggs et al. (2012) call stochastic or first-order
uncertainty, while structural uncertainty is about the model’s
structure.
[`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
makes these runs, and the means, standard deviations and coefficients of
variation over the runs agree exactly with those the article computes
from its own runs. The ICER, a ratio of two small differences, varies
most:

| Model | Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|:---|---:|---:|---:|
| example_uncertainty, 20 runs of 50 patients | ICER, mean | int | 193,413.6328 | 193,413.6328 | 0 |
| example_uncertainty, 20 runs of 50 patients | ICER, standard deviation | int | 65,494.81382 | 65,494.81382 | 0 |
| example_uncertainty, 20 runs of 50 patients | ICER, coefficient of variation (%) | int | 33.86256329 | 33.86256329 | 0 |
| example_uncertainty, 20 runs of 100 patients | ICER, mean | int | 190,075.3363 | 190,075.3363 | 0 |
| example_uncertainty, 20 runs of 100 patients | ICER, standard deviation | int | 41,702.4164 | 41,702.4164 | 0 |
| example_uncertainty, 20 runs of 100 patients | ICER, coefficient of variation (%) | int | 21.93994088 | 21.93994088 | 0 |
| example_uncertainty, 20 runs of 500 patients | ICER, mean | int | 174,066.0678 | 174,066.0678 | 0 |
| example_uncertainty, 20 runs of 500 patients | ICER, standard deviation | int | 19,957.34369 | 19,957.34369 | 0 |
| example_uncertainty, 20 runs of 500 patients | ICER, coefficient of variation (%) | int | 11.46538434 | 11.46538434 | 0 |
| example_uncertainty, 20 runs of 1,000 patients | ICER, mean | int | 172,048.4763 | 172,048.4763 | 0 |
| example_uncertainty, 20 runs of 1,000 patients | ICER, standard deviation | int | 9,140.923266 | 9,140.923266 | 0 |
| example_uncertainty, 20 runs of 1,000 patients | ICER, coefficient of variation (%) | int | 5.312992861 | 5.312992861 | 0 |

The other 72 numbers of the repeated runs, for each strategy’s cost,
QALYs and life years, also agree exactly (the largest difference is 0),
as does the base case with the article’s 1,000 patients. So do the
article’s 20 PSA samples of 1,000 patients:

| Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|---:|---:|---:|
| cost, mean | int | 402,785.5264 | 402,785.5264 | 0 |
| cost, standard deviation | int | 47,622.87037 | 47,622.87037 | 0 |
| cost, coefficient of variation (%) | int | 11.82338174 | 11.82338174 | 0 |
| QALYs, mean | int | 10.43636204 | 10.43636204 | 0 |
| QALYs, standard deviation | int | 0.4890433156 | 0.4890433156 | 0 |
| QALYs, coefficient of variation (%) | int | 4.685955832 | 4.685955832 | 0 |
| life years, mean | int | 13.16987662 | 13.16987662 | 0 |
| life years, standard deviation | int | 0.6313963855 | 0.6313963855 | 0 |
| life years, coefficient of variation (%) | int | 4.794246777 | 4.794246777 | 0 |
| cost, mean | noint | 225,683.9678 | 225,683.9678 | 0 |
| cost, standard deviation | noint | 36,528.7573 | 36,528.7573 | 0 |
| cost, coefficient of variation (%) | noint | 16.18580072 | 16.18580072 | 0 |
| QALYs, mean | noint | 9.405625545 | 9.405625545 | 0 |
| QALYs, standard deviation | noint | 0.7008018649 | 0.7008018649 | 0 |
| QALYs, coefficient of variation (%) | noint | 7.450879918 | 7.450879918 | 0 |
| life years, mean | noint | 11.87592422 | 11.87592422 | 0 |
| life years, standard deviation | noint | 0.9145783344 | 0.9145783344 | 0 |
| life years, coefficient of variation (%) | noint | 7.701112923 | 7.701112923 | 0 |
| ICER, mean | int | 224,286.0597 | 224,286.0597 | 0 |
| ICER, standard deviation | int | 216,238.0052 | 216,238.0052 | 0 |
| ICER, coefficient of variation (%) | int | 96.41170098 | 96.41170098 | 0 |

WARDEN’s [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md)
gave every strategy a probability of 0 at a threshold where a sample’s
largest net benefit was not positive, while
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) counts
the samples in which each strategy has the largest net benefit at every
threshold. PExEasy’s
[`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) now
counts them too (D116), so the acceptability curves are compared at
every threshold, as is the EVPI of
[`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md):

| Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|---:|---:|---:|
| probability of being cost-effective at 0 | int | 0 | 0 | 0 |
| probability of being cost-effective at 0 | noint | 1 | 1 | 0 |
| probability of being cost-effective at 25,000 | int | 0 | 0 | 0 |
| probability of being cost-effective at 25,000 | noint | 1 | 1 | 0 |
| probability of being cost-effective at 50,000 | int | 0 | 0 | 0 |
| probability of being cost-effective at 50,000 | noint | 1 | 1 | 0 |
| probability of being cost-effective at 75,000 | int | 0.15 | 0.15 | 0 |
| probability of being cost-effective at 75,000 | noint | 0.85 | 0.85 | 0 |
| probability of being cost-effective at 100,000 | int | 0.15 | 0.15 | 0 |
| probability of being cost-effective at 100,000 | noint | 0.85 | 0.85 | 0 |
| probability of being cost-effective at 125,000 | int | 0.2 | 0.2 | 0 |
| probability of being cost-effective at 125,000 | noint | 0.8 | 0.8 | 0 |
| probability of being cost-effective at 150,000 | int | 0.25 | 0.25 | 0 |
| probability of being cost-effective at 150,000 | noint | 0.75 | 0.75 | 0 |
| EVPI at 0 |  | 0 | 0 | 0 |
| EVPI at 25,000 |  | 0 | 0 | 0 |
| EVPI at 50,000 |  | 0 | 0 | 0 |
| EVPI at 75,000 |  | 1,995.308087 | 1,995.308087 | 0 |
| EVPI at 100,000 |  | 7,705.931636 | 7,705.931636 | 0 |
| EVPI at 125,000 |  | 13,746.44974 | 13,746.44974 | -1.2e-10 |
| EVPI at 150,000 |  | 21,654.92087 | 21,654.92087 | 0 |

On a computer with several cores, `pex_run_psa(cores = 2)` and
`pex_replicate(cores = 2)` run a simulation’s samples or runs in two R
sessions with WARDEN’s
[`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md),
which gives each run the random numbers that
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) gives it,
so the number of cores does not change the results. Each of those
sessions loads the installed package, so the script runs the article’s
PSA on two cores in a new R session with
[`library(PExEasy)`](https://github.com/aaqibsh/PExEasy) and compares it
with the PSA above, run on one core from the package’s source. The means
agree exactly, as do the standard deviations and coefficients of
variation:

| Quantity         | Strategy |    Two cores |     One core | Difference |
|:-----------------|:---------|-------------:|-------------:|-----------:|
| cost, mean       | int      | 402,785.5264 | 402,785.5264 |          0 |
| QALYs, mean      | int      |  10.43636204 |  10.43636204 |          0 |
| life years, mean | int      |  13.16987662 |  13.16987662 |          0 |
| cost, mean       | noint    | 225,683.9678 | 225,683.9678 |          0 |
| QALYs, mean      | noint    |  9.405625545 |  9.405625545 |          0 |
| life years, mean | noint    |  11.87592422 |  11.87592422 |          0 |
| ICER, mean       | int      | 224,286.0597 | 224,286.0597 |          0 |

“Degeling et al. (2025) using WARDEN instead of simmer”
(example_colon_degeling) writes for WARDEN the colon cancer model that
Degeling et al. (2025) built with simmer: after surgery, up to 10 cycles
of adjuvant treatment, each with a chance of a toxicity, then up to 5
yearly monitoring visits, until a recurrence, drawn from a log-logistic
cure model of the arm and the patient’s risk group, stops them and can
bring death forward. The article first converts the simmer code one to
one, with an event for each cycle and visit, then reworks it with fewer
events and the costs counted per cycle, and runs a PSA of the reworked
model in which its items draw the inputs, including the coefficients of
the two fitted survival models from multivariate normals. They are
`pex_example("colon_sim")` and `pex_example("colon_cycles_sim")`. The
article’s own functions, the quantile of a cure model and a coefficient
turned into a probability, are written as formulas, which can call
flexsurv’s `qllogis()`, and the PSA’s draws are items of the run, in the
article’s order, as in the article on uncertainty. The models keep the
article’s choices, which their descriptions note: the reworked model
always counts 10 treatment cycles, and its PSA draws probabilities of a
toxicity with means of half their base values. With the article’s 5,000
patients, every number agrees exactly:

| Model | Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|:---|---:|---:|---:|
| example_colon_degeling, one to one conversion, base case | cost, discounted | one | 76,584.37147 | 76,584.37147 | 0 |
| example_colon_degeling, one to one conversion, base case | cost, discounted | two | 170,286.0503 | 170,286.0503 | 0 |
| example_colon_degeling, one to one conversion, base case | QALYs, discounted | one | 6.531930792 | 6.531930792 | 0 |
| example_colon_degeling, one to one conversion, base case | QALYs, discounted | two | 8.427877289 | 8.427877289 | 0 |
| example_colon_degeling, one to one conversion, base case | life years, discounted | one | 8.554466576 | 8.554466576 | 0 |
| example_colon_degeling, one to one conversion, base case | life years, discounted | two | 10.83478432 | 10.83478432 | 0 |
| example_colon_degeling, one to one conversion, base case | cost, undiscounted | one | 78,708.6 | 78,708.6 | 0 |
| example_colon_degeling, one to one conversion, base case | cost, undiscounted | two | 173,255.8 | 173,255.8 | 0 |
| example_colon_degeling, one to one conversion, base case | QALYs, undiscounted | one | 7.709779773 | 7.709779773 | 0 |
| example_colon_degeling, one to one conversion, base case | QALYs, undiscounted | two | 10.07314521 | 10.07314521 | 0 |
| example_colon_degeling, one to one conversion, base case | life years, undiscounted | one | 10.05144444 | 10.05144444 | 0 |
| example_colon_degeling, one to one conversion, base case | life years, undiscounted | two | 12.90777782 | 12.90777782 | 0 |
| example_colon_degeling, costs per cycle, base case | cost, discounted | one | 76,542.55696 | 76,542.55696 | 0 |
| example_colon_degeling, costs per cycle, base case | cost, discounted | two | 170,255.3123 | 170,255.3123 | 0 |
| example_colon_degeling, costs per cycle, base case | QALYs, discounted | one | 6.526623744 | 6.526623744 | 0 |
| example_colon_degeling, costs per cycle, base case | QALYs, discounted | two | 8.421082874 | 8.421082874 | 0 |
| example_colon_degeling, costs per cycle, base case | life years, discounted | one | 8.554466576 | 8.554466576 | 0 |
| example_colon_degeling, costs per cycle, base case | life years, discounted | two | 10.83478432 | 10.83478432 | 0 |
| example_colon_degeling, costs per cycle, base case | cost, undiscounted | one | 78,669.92 | 78,669.92 | 0 |
| example_colon_degeling, costs per cycle, base case | cost, undiscounted | two | 173,229.8 | 173,229.8 | 0 |
| example_colon_degeling, costs per cycle, base case | QALYs, undiscounted | one | 7.704424789 | 7.704424789 | 0 |
| example_colon_degeling, costs per cycle, base case | QALYs, undiscounted | two | 10.06628943 | 10.06628943 | 0 |
| example_colon_degeling, costs per cycle, base case | life years, undiscounted | one | 10.05144444 | 10.05144444 | 0 |
| example_colon_degeling, costs per cycle, base case | life years, undiscounted | two | 12.90777782 | 12.90777782 | 0 |

So do the costs and QALYs of the article’s 5 PSA samples of 1,000
patients (20 numbers; the largest difference is 0).

“Example for a Resource Constrained Sick-Sicker-Dead model”
(example_ssd_constrained) gives the 1,000 patients of each strategy 650
hospital beds to share. A patient who falls sicker takes a bed or, when
none is free, joins the queue for one and dies sooner; a patient who
dies frees the bed, and the next patient in the queue then takes it.
WARDEN’s constrained engine processes the events of all the patients of
a strategy in time order. In `pex_example("beds_sim")` the beds are a
resource of units and the article’s running count of the patients who
fell ill is a shared value; a formula takes a bed with `seize(beds)`,
and a reaction with the action `"release"` gives it back. With the
article’s patients and beds, every number agrees exactly, including the
share of each strategy’s patients who queued and the mean time in the
queue of those who did, which the article plots:

| Quantity | Strategy | PExEasy | WARDEN | Difference |
|:---|:---|---:|---:|---:|
| cost, discounted | int | 59,236.99183 | 59,236.99183 | 0 |
| cost, discounted | noint | 51,077.41085 | 51,077.41085 | 0 |
| QALYs, discounted | int | 6.069458859 | 6.069458859 | 0 |
| QALYs, discounted | noint | 5.848895461 | 5.848895461 | 0 |
| life years, discounted | int | 9.556575679 | 9.556575679 | 0 |
| life years, discounted | noint | 9.443611 | 9.443611 | 0 |
| cost, undiscounted | int | 74,153.78873 | 74,153.78873 | 0 |
| cost, undiscounted | noint | 63,936.05678 | 63,936.05678 | 0 |
| QALYs, undiscounted | int | 7.348010163 | 7.348010163 | 0 |
| QALYs, undiscounted | noint | 7.063601654 | 7.063601654 | 0 |
| life years, undiscounted | int | 11.73594938 | 11.73594938 | 0 |
| life years, undiscounted | noint | 11.56956674 | 11.56956674 | 0 |
| share of patients who queued for a bed | int | 0.097 | 0.097 | 0 |
| share of patients who queued for a bed | noint | 0.166 | 0.166 | 0 |
| mean years in the queue of those who queued | int | 0.5306873447 | 0.5306873447 | 0 |
| mean years in the queue of those who queued | noint | 1.40581764 | 1.40581764 | 0 |

So do the 120 numbers of the model not constrained (in PExEasy, where
resources need a constrained model, the model with a bed for each
patient, so that no one waits), with 1,000 beds, which never run out, in
the article’s one-way analysis of 100 patients with WARDEN’s default
discount rates of 3%, and in its “simple PSA”, 10 runs of 100 patients
with 65 beds and the inputs fixed, which
[`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
repeats (the largest difference is 0).

Lin and Briggs (2026) turned the Scottish cardiovascular disease (CVD)
model, a Markov model, into a discrete event simulation with their own R
functions; WARDEN’s article “Lin and Briggs (2025) Scottish CVD DES
using WARDEN” (example_ScotCVD_LinBriggs) writes it for WARDEN. Patients
aged 60, half of them men, have a first event, a nonfatal coronary heart
disease or cerebrovascular disease event, a CVD death or another death,
whose times follow Gompertz curves of their risk factors; after a
nonfatal event they die, at a time from another Gompertz curve. Costs
change with the time since the last event, and utilities with age and
with the chances of secondary events, through restricted cubic splines,
which the article’s functions evaluate month by month in
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) with
`vectorized_f = TRUE`. In `pex_example("scotcvd_sim")` a spline is a
matrix of the coefficients of its segments, whose rows
[`findInterval()`](https://rdrr.io/r/base/findInterval.html) picks in a
formula of the time, and
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) takes
`vectorized = TRUE`, which PExEasy writes as `vectorized_f = TRUE` with
a check that the formula gives one value for each time and no missing
value. The article reads its coefficients from a workbook with readxl,
which PExEasy does not use; the tests hold a copy of the workbook’s
values, identical to the workbook in all 10 sheets the model uses. With
the article’s 30,000 patients, every number agrees exactly:

| Quantity                 | Strategy |      PExEasy |       WARDEN | Difference |
|:-------------------------|:---------|-------------:|-------------:|-----------:|
| cost, discounted         | int      | 20,366.24886 | 20,366.24886 |          0 |
| cost, discounted         | comp     | 20,204.95486 | 20,204.95486 |          0 |
| QALYs, discounted        | int      |  8.912958994 |  8.912958994 |          0 |
| QALYs, discounted        | comp     |  8.747891101 |  8.747891101 |          0 |
| life years, discounted   | int      |  11.63883619 |  11.63883619 |          0 |
| life years, discounted   | comp     |  11.43513152 |  11.43513152 |          0 |
| cost, undiscounted       | int      | 31,521.12876 | 31,521.12876 |          0 |
| cost, undiscounted       | comp     | 31,410.78208 | 31,410.78208 |          0 |
| QALYs, undiscounted      | int      |  12.35664302 |  12.35664302 |          0 |
| QALYs, undiscounted      | comp     |  12.09166555 |  12.09166555 |          0 |
| life years, undiscounted | int      |  16.25439173 |  16.25439173 |          0 |
| life years, undiscounted | comp     |  15.93066894 |  15.93066894 |          0 |

WARDEN’s
[`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)
lists what the reactions to each event change by reading their code:
each item or event that a statement assigns, schedules or moves, and
whether the statement is inside a condition. The article example_ssd
suggests drawing from it how events affect each other and which events
change each item. PExEasy’s reactions are rows rather than code, so
[`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
reads the rows, and
[`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
draws the events of a strategy, with an arrow for each event that
another schedules, moves or removes. Read by WARDEN’s function, the code
PExEasy writes for the reactions of each example, and for the start of
each strategy, has the rows
[`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
gives, with WARDEN’s names for an end (`curtime <- Inf`) and for a
random number set (`stream$random_n`), and without removals and the
release of a resource, which WARDEN’s function does not read. WARDEN’s
reading also leaves out `.pex_value`, the variable in which the
translation checks the values of
[`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) with
`vectorized = TRUE`. Every row is in both lists:

| Article | Rows in both lists | Rows in either list |
|:---|---:|---:|
| example_ssd | 13 | 13 |
| example_markov | 11 | 11 |
| inputs_selector | 7 | 7 |
| example_ssd_stream | 14 | 14 |
| example_eBC | 86 | 86 |
| example_uncertainty | 86 | 86 |
| example_avoiding_cycles, with cycles | 20 | 20 |
| example_avoiding_cycles, without cycles | 8 | 8 |
| example_ipd | 30 | 30 |
| example_colon_degeling, one to one conversion | 26 | 26 |
| example_colon_degeling, costs per cycle | 30 | 30 |
| example_ssd_constrained | 26 | 26 |
| example_ScotCVD_LinBriggs | 37 | 37 |
| hazard ratio 0.4 at year -1 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 0 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 1 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 2 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 2.5 | 0.5 | 0.5 |
| hazard ratio 0.4 at year 3.2 | 0.64 | 0.64 |
| hazard ratio 0.4 at year 4.999 | 0.9998 | 0.9998 |
| hazard ratio 0.4 at year 5 | 1 | 1 |
| hazard ratio 0.4 at year 5.001 | 1 | 1 |
| hazard ratio 0.4 at year 7 | 1 | 1 |
| hazard ratio 0.4 at year 40 | 1 | 1 |
| hazard ratio 0.8 at year -1 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 0 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 1 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 2 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 2.5 | 0.8333333333 | 0.8333333333 |
| hazard ratio 0.8 at year 3.2 | 0.88 | 0.88 |
| hazard ratio 0.8 at year 4.999 | 0.9999333333 | 0.9999333333 |
| hazard ratio 0.8 at year 5 | 1 | 1 |
| hazard ratio 0.8 at year 5.001 | 1 | 1 |
| hazard ratio 0.8 at year 7 | 1 | 1 |
| hazard ratio 0.8 at year 40 | 1 | 1 |
| hazard ratio 1.25 at year -1 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 0 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 1 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 2 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 2.5 | 1.208333333 | 1.208333333 |
| hazard ratio 1.25 at year 3.2 | 1.15 | 1.15 |
| hazard ratio 1.25 at year 4.999 | 1.000083333 | 1.000083333 |
| hazard ratio 1.25 at year 5 | 1 | 1 |
| hazard ratio 1.25 at year 5.001 | 1 | 1 |
| hazard ratio 1.25 at year 7 | 1 | 1 |
| hazard ratio 1.25 at year 40 | 1 | 1 |
| hazard ratio 2 at year -1 | 2 | 2 |
| hazard ratio 2 at year 0 | 2 | 2 |
| hazard ratio 2 at year 1 | 2 | 2 |
| hazard ratio 2 at year 2 | 2 | 2 |
| hazard ratio 2 at year 2.5 | 1.833333333 | 1.833333333 |
| hazard ratio 2 at year 3.2 | 1.6 | 1.6 |
| hazard ratio 2 at year 4.999 | 1.000333333 | 1.000333333 |
| hazard ratio 2 at year 5 | 1 | 1 |
| hazard ratio 2 at year 5.001 | 1 | 1 |
| hazard ratio 2 at year 7 | 1 | 1 |
| hazard ratio 2 at year 40 | 1 | 1 |
| hazard ratio 0.4 at year -1 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 0 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 1 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 2 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 2.5 | 0.4659972203 | 0.4659972203 |
| hazard ratio 0.4 at year 3.2 | 0.5770799624 | 0.5770799624 |
| hazard ratio 0.4 at year 4.999 | 0.9996946164 | 0.9996946164 |
| hazard ratio 0.4 at year 5 | 1 | 1 |
| hazard ratio 0.4 at year 5.001 | 1 | 1 |
| hazard ratio 0.4 at year 7 | 1 | 1 |
| hazard ratio 0.4 at year 40 | 1 | 1 |
| hazard ratio 0.8 at year -1 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 0 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 1 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 2 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 2.5 | 0.8303126524 | 0.8303126524 |
| hazard ratio 0.8 at year 3.2 | 0.8746896592 | 0.8746896592 |
| hazard ratio 0.8 at year 4.999 | 0.9999256216 | 0.9999256216 |
| hazard ratio 0.8 at year 5 | 1 | 1 |
| hazard ratio 0.8 at year 5.001 | 1 | 1 |
| hazard ratio 0.8 at year 7 | 1 | 1 |
| hazard ratio 0.8 at year 40 | 1 | 1 |
| hazard ratio 1.25 at year -1 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 0 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 1 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 2 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 2.5 | 1.204365605 | 1.204365605 |
| hazard ratio 1.25 at year 3.2 | 1.14326263 | 1.14326263 |
| hazard ratio 1.25 at year 4.999 | 1.000074384 | 1.000074384 |
| hazard ratio 1.25 at year 5 | 1 | 1 |
| hazard ratio 1.25 at year 5.001 | 1 | 1 |
| hazard ratio 1.25 at year 7 | 1 | 1 |
| hazard ratio 1.25 at year 40 | 1 | 1 |
| hazard ratio 2 at year -1 | 2 | 2 |
| hazard ratio 2 at year 0 | 2 | 2 |
| hazard ratio 2 at year 1 | 2 | 2 |
| hazard ratio 2 at year 2 | 2 | 2 |
| hazard ratio 2 at year 2.5 | 1.781797436 | 1.781797436 |
| hazard ratio 2 at year 3.2 | 1.515716567 | 1.515716567 |
| hazard ratio 2 at year 4.999 | 1.000231076 | 1.000231076 |
| hazard ratio 2 at year 5 | 1 | 1 |
| hazard ratio 2 at year 5.001 | 1 | 1 |
| hazard ratio 2 at year 7 | 1 | 1 |
| hazard ratio 2 at year 40 | 1 | 1 |
| hazard ratio 0.4 at year -1 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 0 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 1 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 2 | 0.4 | 0.4 |
| hazard ratio 0.4 at year 2.5 | 1 | 1 |
| hazard ratio 0.4 at year 3.2 | 1 | 1 |
| hazard ratio 0.4 at year 4.999 | 1 | 1 |
| hazard ratio 0.4 at year 5 | 1 | 1 |
| hazard ratio 0.4 at year 5.001 | 1 | 1 |
| hazard ratio 0.4 at year 7 | 1 | 1 |
| hazard ratio 0.4 at year 40 | 1 | 1 |
| hazard ratio 0.8 at year -1 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 0 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 1 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 2 | 0.8 | 0.8 |
| hazard ratio 0.8 at year 2.5 | 1 | 1 |
| hazard ratio 0.8 at year 3.2 | 1 | 1 |
| hazard ratio 0.8 at year 4.999 | 1 | 1 |
| hazard ratio 0.8 at year 5 | 1 | 1 |
| hazard ratio 0.8 at year 5.001 | 1 | 1 |
| hazard ratio 0.8 at year 7 | 1 | 1 |
| hazard ratio 0.8 at year 40 | 1 | 1 |
| hazard ratio 1.25 at year -1 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 0 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 1 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 2 | 1.25 | 1.25 |
| hazard ratio 1.25 at year 2.5 | 1 | 1 |
| hazard ratio 1.25 at year 3.2 | 1 | 1 |
| hazard ratio 1.25 at year 4.999 | 1 | 1 |
| hazard ratio 1.25 at year 5 | 1 | 1 |
| hazard ratio 1.25 at year 5.001 | 1 | 1 |
| hazard ratio 1.25 at year 7 | 1 | 1 |
| hazard ratio 1.25 at year 40 | 1 | 1 |
| hazard ratio 2 at year -1 | 2 | 2 |
| hazard ratio 2 at year 0 | 2 | 2 |
| hazard ratio 2 at year 1 | 2 | 2 |
| hazard ratio 2 at year 2 | 2 | 2 |
| hazard ratio 2 at year 2.5 | 1 | 1 |
| hazard ratio 2 at year 3.2 | 1 | 1 |
| hazard ratio 2 at year 4.999 | 1 | 1 |
| hazard ratio 2 at year 5 | 1 | 1 |
| hazard ratio 2 at year 5.001 | 1 | 1 |
| hazard ratio 2 at year 7 | 1 | 1 |
| hazard ratio 2 at year 40 | 1 | 1 |

WARDEN’s function stops on a statement that defines a function, which it
cannot rebuild. In the example without cycles, the
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) call
that schedules death at the start takes the rate as `function(.time)`,
so that statement is left out of both lists.

WARDEN can also give running totals at regular times
(`run_sim(timed_freq = 1)` for each whole year). It adds the patients’
values up by time point in the order in which the time points first
appear in its patient data, and fills the totals in by position. When no
patient has an event at time 0, every running total therefore moves one
time point earlier, and when only some patients start late, the totals
before the end are wrong; only the final total is always right. PExEasy
instead shares each patient’s values between the years itself, from
WARDEN’s patient data: a value counted over time by its time in each
year (discounted as WARDEN discounts it), a value counted per cycle by
its cycles that start in each year, and a value counted at an event in
the year of the event. Year k runs from time k − 1 up to k, so a value
counted at an event at exactly time k falls in year k + 1, while WARDEN
counts it by time k. In WARDEN’s examples, every patient has an event at
time 0, so WARDEN’s running totals are right. PExEasy’s, plus the values
counted at events at exactly time k, agree with them at every whole
year, in total (costs, QALYs and life years, discounted and
undiscounted) and for each cost outcome. Each running total compared is
the one at the year where the two differ most:

| Article | Whole years | Running totals compared | Largest relative difference |
|:---|---:|---:|---:|
| example_ssd | 103 | 16 | 4e-15 |
| example_markov | 30 | 16 | 9e-15 |
| inputs_selector | 2 | 16 | 1e-14 |
| example_ssd_stream | 21 | 16 | 6e-15 |
| example_eBC | 32 | 20 | 7e-15 |
| example_uncertainty | 32 | 20 | 7e-15 |
| example_avoiding_cycles, with cycles | 78 | 16 | 1e-14 |
| example_avoiding_cycles, without cycles | 78 | 16 | 1e-14 |
| example_ipd | 20 | 20 | 1e-15 |
| example_colon_degeling, one to one conversion | 45 | 24 | 2e-14 |
| example_colon_degeling, costs per cycle | 45 | 24 | 9e-15 |
| example_ssd_constrained | 19 | 16 | 6e-15 |
| example_ScotCVD_LinBriggs | 56 | 16 | 6e-15 |

To give its running totals, WARDEN cuts each time between events at the
whole years and discounts the cycles of each piece as if they started at
the piece’s start. Where the cycles start between two whole years, as
the yearly monitoring visits of the reworked colon cancer model do, from
0.63 years (after 11 treatment cycles of 3 weeks), WARDEN discounts a
visit at 1.63 years as if it were at 1 year, and so on. Its discounted
running totals of these costs, even the last one, are then higher than
its own results, to which PExEasy’s years add up. The discounted costs
of that model are therefore left out of this comparison, while their
undiscounted running totals, which count the same visits, agree.

### Closed forms

When the time to death follows a known distribution, the expected life
years, QALYs and costs have exact values. With an exponential time to
death (rate 0.08), the life expectancy is 1/0.08 = 12.5 years and,
discounted continuously at rate ρ = log(1.035), 1/(0.08 + ρ); a cost of
10,000 at death is worth 10,000 × 0.08/(0.08 + ρ). With a Weibull time
to death (shape 1.4, scale 14), the life expectancy is 14 Γ(1 + 1/1.4),
and the discounted values are integrals of the survival curve times
exp(−ρt), computed numerically. With 20,000 simulated patients, each
mean is within four Monte Carlo standard errors (from the patients’ own
totals) of its exact value. So are the results of each year of the
exponential model (year k runs from time k − 1 up to k), whose standard
errors come from the distribution of the time to death T: in year k, a
patient lives min(max(T − (k − 1), 0), 1) years, the cost at death falls
in the year of death, and the share of patients alive at time t is
exp(−0.08t):

| Model | Quantity | Strategy | PExEasy | Exact | Difference | Allowed (4 SE) |
|:---|:---|:---|---:|---:|---:|---:|
| Exponential death (rate 0.08) | life years, undiscounted | All | 12.54832276 | 12.5 | 0.048 | 0.36 |
| Exponential death (rate 0.08) | life years, discounted | All | 8.768513194 | 8.741149728 | 0.027 | 0.18 |
| Exponential death (rate 0.08) | QALYs, discounted (utility 0.8) | All | 7.014810555 | 6.992919782 | 0.022 | 0.14 |
| Exponential death (rate 0.08) | cost, discounted (1,500 a year and 10,000 at death) | All | 20,136.27615 | 20,104.64437 | 32 | 210 |
| Weibull death (shape 1.4, scale 14) | life years, undiscounted | All | 12.73716599 | 12.75992675 | -0.023 | 0.26 |
| Weibull death (shape 1.4, scale 14) | life years, discounted | All | 9.452941505 | 9.469912 | -0.017 | 0.15 |
| Weibull death (shape 1.4, scale 14) | QALYs, discounted (utility 0.8) | All | 7.562353204 | 7.5759296 | -0.014 | 0.12 |
| Weibull death (shape 1.4, scale 14) | cost, discounted (1,500 a year and 10,000 at death) | All | 20,927.46551 | 20,947.08316 | -20 | 170 |
| Exponential death (rate 0.08) | life years in year 1, undiscounted | All | 0.9624469826 | 0.9610456702 | 0.0014 | 0.0044 |
| Exponential death (rate 0.08) | life years in year 1, discounted | All | 0.9462919924 | 0.9449195829 | 0.0014 | 0.0043 |
| Exponential death (rate 0.08) | cost at death in year 1, discounted | All | 737.2639861 | 755.9356663 | -19 | 74 |
| Exponential death (rate 0.08) | share alive at time 1 | All | 0.925 | 0.9231163464 | 0.0019 | 0.0075 |
| Exponential death (rate 0.08) | life years in year 5, undiscounted | All | 0.7015204151 | 0.697862388 | 0.0037 | 0.013 |
| Exponential death (rate 0.08) | life years in year 5, discounted | All | 0.6010630296 | 0.5979422154 | 0.0031 | 0.011 |
| Exponential death (rate 0.08) | cost at death in year 5, discounted | All | 435.5860157 | 478.3537723 | -43 | 56 |
| Exponential death (rate 0.08) | share alive at time 5 | All | 0.67755 | 0.670320046 | 0.0072 | 0.013 |
| Exponential death (rate 0.08) | life years in year 10, undiscounted | All | 0.4698858965 | 0.467791148 | 0.0021 | 0.014 |
| Exponential death (rate 0.08) | life years in year 10, discounted | All | 0.3389842747 | 0.3374734991 | 0.0015 | 0.01 |
| Exponential death (rate 0.08) | cost at death in year 10, discounted | All | 263.2604918 | 269.9787993 | -6.7 | 39 |
| Exponential death (rate 0.08) | share alive at time 10 | All | 0.45165 | 0.4493289641 | 0.0023 | 0.014 |
| Exponential death (rate 0.08) | life years in year 20, undiscounted | All | 0.2100884984 | 0.210192112 | -1e-4 | 0.011 |
| Exponential death (rate 0.08) | life years in year 20, discounted | All | 0.1074462083 | 0.1074980512 | -5.2e-5 | 0.0058 |
| Exponential death (rate 0.08) | cost at death in year 20, discounted | All | 88.89957149 | 85.99844094 | 2.9 | 19 |
| Exponential death (rate 0.08) | share alive at time 20 | All | 0.201 | 0.201896518 | -9e-4 | 0.011 |

The cost at death checks one-off outcomes, which are counted at the
event that sets them and discounted to its time.

#### Recurring events

`pex_example("exacerbations")` draws each patient’s exacerbations at the
start, at the patient’s own rate l, from a gamma distribution with mean
0.8 a year (0.6 with the new treatment) and shape 1.5 (WARDEN’s
“poisgamma” draws). Each exacerbation is fatal with probability p =
0.02, and patients die of other causes at rate μ = 0.04, over H = 10
years. Given l, the hazard of death is h = μ + lp, so the expected time
alive is A(h) = (1 − exp(−hH))/h, discounted A(h + ρ). Exacerbations
come at rate l while the patient is alive, the fatal one counted, so
their expected number is l A(h), discounted l A(h + ρ), which give the
costs and QALYs. Pairs of exacerbations at times s \< t come at rate
l²(1 − p)exp(−ht), so the count’s expected square is l A(h) + 2l²(1 −
p)B(h), with B(h) = (1 − exp(−hH)(1 + hH))/h². The exact values average
these over the gamma distribution of l by numerical integration. Both
strategies use each patient’s draws (common random numbers), so the
differences between them, whose standard errors come from the patients’
paired results, are far more precise than either strategy’s means. With
20,000 patients, every number is within four standard errors of its
exact value:

| Quantity | Strategy | PExEasy | Exact | Difference | Allowed (4 SE) |
|:---|:---|---:|---:|---:|---:|
| life years, undiscounted | usual_care | 7.662839451 | 7.674908668 | -0.012 | 0.093 |
| life years, discounted | usual_care | 6.586163843 | 6.596411757 | -0.01 | 0.076 |
| QALYs, discounted | usual_care | 4.839386811 | 4.846272903 | -0.0069 | 0.056 |
| cost, discounted | usual_care | 15,421.10199 | 15,493.38769 | -72 | 260 |
| exacerbations per patient | usual_care | 5.813 | 5.861156917 | -0.048 | 0.17 |
| variance of the exacerbations per patient | usual_care | 35.66741437 | 35.55105219 | 0.12 | 2.6 |
| life years, undiscounted | new_treatment | 7.794115061 | 7.80818032 | -0.014 | 0.092 |
| life years, discounted | new_treatment | 6.69210852 | 6.7040693 | -0.012 | 0.075 |
| QALYs, discounted | new_treatment | 4.94188999 | 4.950236714 | -0.0083 | 0.056 |
| cost, discounted | new_treatment | 17,165.93946 | 17,233.06244 | -67 | 240 |
| exacerbations per patient | new_treatment | 4.4834 | 4.521798387 | -0.038 | 0.13 |
| variance of the exacerbations per patient | new_treatment | 22.29233906 | 22.125307 | 0.17 | 1.7 |
| incremental cost, discounted | new_treatment vs usual_care | 1,744.837475 | 1,739.674742 | 5.2 | 62 |
| incremental QALYs, discounted | new_treatment vs usual_care | 0.1025031799 | 0.1039638105 | -0.0015 | 0.0073 |
| incremental exacerbations per patient | new_treatment vs usual_care | -1.3296 | -1.33935853 | 0.0098 | 0.051 |

WARDEN draws at most the 99.99% quantile of the count of exacerbations
without deaths, 61 with usual care and 47 with the new treatment, which
leaves out fewer than 0.001 exacerbations a patient, well within these
standard errors.

### A multi-state model: flexsurv and hesim

An illness-death model in continuous time has three Weibull hazards:
from Healthy to Sick (shape 1.3, scale 8) and to Dead (shape 1.1, scale
25), and from Sick to Dead (shape 1.6, scale 12), all in the time since
the start (“clock forward”). In PExEasy, each patient’s times to Sick
and to death are drawn at the start; when a patient becomes Sick, their
time of death is drawn again from the Sick-to-Dead curve, given that
they are alive, with WARDEN’s
[`qcond_weibull()`](https://pexeasy.ipen.page/reference/qcond_weibull.md):

``` r

pex_model(
  type = "des",
  settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                          patients = 20000),
  strategies = "All",
  parameters = data.frame(name = c("a_hs", "b_hs", "a_hd", "b_hd", "a_sd", "b_sd"),
                          value = c(1.3, 8, 1.1, 25, 1.6, 12)),
  items = data.frame(name = c("in_healthy", "in_sick"), level = "patient_strategy",
                     expression = c("1", "0")),
  events = data.frame(name = c("start", "sick", "death")),
  reactions = data.frame(
    event = c("", "", "", "sick", "sick", "sick", "death"),
    action = c("schedule", "schedule", "schedule", "set", "set", "change_time", "end"),
    target = c("start", "sick", "death", "in_healthy", "in_sick", "death", ""),
    expression = c("0", "rweibull(1, a_hs, b_hs)", "rweibull(1, a_hd, b_hd)", "0", "1",
                   "time + qcond_weibull(runif(1), a_sd, b_sd, time)", "")),
  outcomes = data.frame(variable = c("in_healthy", "in_sick"), kind = c("qaly", "cost")))
```

The time in each state is an item that is 1 while the patient is in it,
counted over time (here as the QALYs and the cost, so that the patient
data hold each patient’s times). flexsurv (Jackson 2016) computes the
expected time in each state from the same three curves, given as fitted
models with fixed parameters: `totlos.fs()` integrates the transition
probabilities to 100 years, by which time everyone has died, and the
discounted times integrate `pmatrix.fs()`’s probabilities times exp(−ρt)
numerically. hesim (Incerti and Jansen 2021) simulates 20,000 patients
of its own through the same model (`IndivCtstm` with
`clock = "forward"`); each patient’s times come from the disease paths
it simulates. The limit for hesim is four standard errors of the
difference between the two simulations.

The table also holds the oncology example of the paper on hesim (Incerti
and Jansen 2021, section 4.1), which is `pex_example("cancer_sim")`:
three states (stable, progression and death), a Weibull curve for each
transition fitted to hesim’s data `onc3` with the paper’s code, with the
strategy and each patient’s sex and age as covariates, the clock reset
at progression, drug costs that change after three months and medical
costs by state. hesim simulates 1,000,000 patients of the paper’s
population and PExEasy 200,000; their discounted costs, QALYs and life
years agree within four standard errors of the difference, for each of
the three strategies.

| Model | Quantity | Strategy | PExEasy | flexsurv or hesim | Difference | Allowed (4 SE) |
|:---|:---|:---|---:|---:|---:|---:|
| Illness-death, Weibull hazards (clock forward) | time Healthy, undiscounted | All | 6.080303948 | 6.085948028 | -0.0056 | 0.14 |
| Illness-death, Weibull hazards (clock forward) | time Healthy, discounted | All | 5.177429276 | 5.18107643 | -0.0036 | 0.1 |
| Illness-death, Weibull hazards (clock forward) | time Sick, undiscounted | All | 6.14652751 | 6.150991687 | -0.0045 | 0.18 |
| Illness-death, Weibull hazards (clock forward) | time Sick, discounted | All | 4.190897733 | 4.19612664 | -0.0052 | 0.12 |
| Illness-death, Weibull hazards (clock forward) | time Healthy, undiscounted | All | 6.080303948 | 6.11131297 | -0.031 | 0.2 |
| Illness-death, Weibull hazards (clock forward) | time Healthy, discounted | All | 5.177429276 | 5.194880059 | -0.017 | 0.14 |
| Illness-death, Weibull hazards (clock forward) | time Sick, undiscounted | All | 6.14652751 | 6.170199751 | -0.024 | 0.26 |
| Illness-death, Weibull hazards (clock forward) | time Sick, discounted | All | 4.190897733 | 4.205568989 | -0.015 | 0.16 |
| Cancer, three states: the oncology example of the paper on hesim | cost, discounted | SOC | 62,495.60335 | 62,501.98804 | -6.4 | 330 |
| Cancer, three states: the oncology example of the paper on hesim | QALYs, discounted | SOC | 6.605409335 | 6.600286876 | 0.0051 | 0.024 |
| Cancer, three states: the oncology example of the paper on hesim | life years, discounted | SOC | 9.212203239 | 9.206837411 | 0.0054 | 0.035 |
| Cancer, three states: the oncology example of the paper on hesim | cost, discounted | New 1 | 125,481.8979 | 125,413.0775 | 69 | 440 |
| Cancer, three states: the oncology example of the paper on hesim | QALYs, discounted | New 1 | 7.127093333 | 7.12312644 | 0.004 | 0.025 |
| Cancer, three states: the oncology example of the paper on hesim | life years, discounted | New 1 | 9.80787928 | 9.803621304 | 0.0043 | 0.036 |
| Cancer, three states: the oncology example of the paper on hesim | cost, discounted | New 2 | 153,216.2734 | 153,066.5755 | 150 | 520 |
| Cancer, three states: the oncology example of the paper on hesim | QALYs, discounted | New 2 | 7.551175766 | 7.54405368 | 0.0071 | 0.026 |
| Cancer, three states: the oncology example of the paper on hesim | life years, discounted | New 2 | 10.32729954 | 10.31819859 | 0.0091 | 0.037 |

## Survival curves

Risks often come from parametric survival curves fitted to trial data.
The `tp_` functions give the probability of the event in a cycle from a
curve *S*(*t*), 1 − *S*(*t* + *h*) / *S*(*t*), where *t* is the time on
the curve’s clock at the start of the cycle (`time`, or `time_in_state`
for a curve that starts when people enter the state) and *h* the cycle
length. Their parameters are those of flexsurv:

``` r

tp_weibull(0:4, cycle_length = 1, shape = 1.4, scale = 12)
#> [1] 0.03037149 0.04929452 0.06029950 0.06873436 0.07574474
S <- function(t) pweibull(t, shape = 1.4, scale = 12, lower.tail = FALSE)
1 - S(1:5) / S(0:4)
#> [1] 0.03037149 0.04929452 0.06029950 0.06873436 0.07574474
```

The package tests compare the eight functions with the survival
functions of stats and flexsurv, and the spline functions with
flexsurv’s `psurvspline()` (see [Spline curves](#spline-curves)). They
also rewrite the hip replacement example’s Weibull revision risk with
[`tp_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and the progression of the time-in-state example with
[`tp_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md);
the results do not change.

heemod turns a curve into probabilities with `compute_surv()` and
applies a hazard ratio with
[`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md).
A two-state model in which the risk of death comes from each
distribution, as it is and with a hazard ratio of 0.7
([`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
in both packages), gives the same life years in both, with annual cycles
over 40 years and monthly cycles over 20 years. The spline curves on the
three scales are fits to the overall survival in hesim’s example data
(see below), entered in heemod with `define_surv_spline()`:

| Curve | Annual, reference | Annual, HR 0.7 | Monthly, reference | Monthly, HR 0.7 | Largest relative difference from heemod |
|:---|---:|---:|---:|---:|---:|
| Exponential (rate = 0.15) | 6.662605994 | 9.389611712 | 6.334835361 | 8.357611149 | 3e-15 |
| Weibull (shape = 1.4, scale = 12) | 10.91508093 | 13.9480586 | 10.11736194 | 12.01078268 | 3e-15 |
| Weibull (PH) (shape = 1.3, scale = 0.03) | 13.49339671 | 17.14115556 | 11.54681673 | 13.36794561 | 1e-15 |
| Gompertz (shape = 0.08, rate = 0.02) | 16.75765926 | 19.81605672 | 14.36742077 | 15.74904732 | 7e-16 |
| Log-logistic (shape = 1.8, scale = 9) | 12.60792427 | 16.55715183 | 10.39302754 | 12.31642858 | 3e-16 |
| Lognormal (meanlog = 2, sdlog = 0.9) | 10.46840692 | 14.0718972 | 9.13052337 | 11.11702818 | 2e-15 |
| Gamma (shape = 2.2, rate = 0.25) | 8.79665869 | 11.18186374 | 8.546126107 | 10.3540571 | 2e-15 |
| Generalized gamma (mu = 2.2, sigma = 0.7, Q = 0.6) | 9.310218817 | 11.92638628 | 8.919016647 | 10.76159819 | 1e-15 |
| Spline, hazard scale (gamma = c(-1.829, 1.184, -0.009945), knots = c(-4.143, 0.761, 2.616)) | 2.989571055 | 3.838549392 | 2.980533123 | 3.832138993 | 1e-13 |
| Spline, odds scale (gamma = c(-2.13, 1.06, 0.008254, 0.8804, -1.293), knots = c(-4.143, 0.122, 0.761, 1.293, 2.616)) | 2.9958346 | 3.935026429 | 2.985310378 | 3.898811904 | 8e-16 |
| Spline, normal scale (gamma = c(-1.932, 0.2088, -0.04993), knots = c(-4.143, 0.761, 2.616)) | 3.059515477 | 4.151433361 | 3.049226962 | 4.104348102 | 1e-15 |

## hesim

hesim (Incerti and Jansen 2021) builds the same HIV model in its
vignette “Simple Markov cohort model” and the hip replacement model in
its vignette “Time inhomogeneous Markov cohort models”, the latter for a
mixed cohort of men and women aged 55 to 75. The vignettes draw their
parameters at random; the check uses their expected values (`fixed()`
distributions), and women aged 60 as in PExEasy’s example. Two settings
match PExEasy’s conventions:

- hesim discounts continuously, so an annual rate of 6% is entered as
  `dr = log(1.06)`. With `dr = 0.06` the discounted costs are about 1%
  lower.
- `integrate_method = "riemann_right"` counts the cohort at the end of
  each cycle, as the HIV example does, and `"riemann_left"` at the
  start, as the hip replacement example does.

| Model | Quantity   | Strategy    |      PExEasy |        hesim | Difference |
|:------|:-----------|:------------|-------------:|-------------:|-----------:|
| HIV   | cost       | Monotherapy | 44,663.45356 | 44,663.45356 |          0 |
| HIV   | cost       | Combination | 50,601.65133 | 50,601.65133 |          0 |
| HIV   | life years | Monotherapy |  7.991206646 |  7.991206646 |    8.9e-16 |
| HIV   | life years | Combination |  8.937388892 |  8.937388892 |    1.8e-15 |
| THR   | cost       | Standard    |  512.4326665 |  512.4326665 |          0 |
| THR   | cost       | NP1         |  610.3112455 |  610.3112455 |   -1.1e-13 |
| THR   | QALYs      | Standard    |  14.65283011 |  14.65283011 |   -3.6e-15 |
| THR   | QALYs      | NP1         |  14.69734106 |  14.69734106 |   -5.3e-15 |

### Results by health state

hesim also reports the costs and QALYs of each health state, which
PExEasy gives with
[`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md).
hesim leaves out the death state, which has no costs or QALYs in these
models. The hip replacement model’s prosthesis cost falls in the first
state in both tools: hesim counts it at time 0 (its `"starting"`
method), PExEasy at the start of the first cycle, when the whole cohort
is in that state.

| Model | Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|:---|---:|---:|---:|
| HIV, by health state | cost, CD4 200-500 | Monotherapy | 10,722.72483 | 10,722.72483 | 0 |
| HIV, by health state | cost, CD4 below 200 | Monotherapy | 7,026.122935 | 7,026.122935 | -9.1e-13 |
| HIV, by health state | cost, AIDS | Monotherapy | 26,914.60579 | 26,914.60579 | -3.6e-12 |
| HIV, by health state | cost, CD4 200-500 | Combination | 17,457.91477 | 17,457.91477 | 3.6e-12 |
| HIV, by health state | cost, CD4 below 200 | Combination | 7,407.284351 | 7,407.284351 | 0 |
| HIV, by health state | cost, AIDS | Combination | 25,736.45221 | 25,736.45221 | 0 |
| HIV, by health state | life years, CD4 200-500 | Monotherapy | 2.586282262 | 2.586282262 | 0 |
| HIV, by health state | life years, CD4 below 200 | Monotherapy | 1.724383533 | 1.724383533 | 0 |
| HIV, by health state | life years, AIDS | Monotherapy | 3.68054085 | 3.68054085 | 0 |
| HIV, by health state | life years, CD4 200-500 | Combination | 3.497099212 | 3.497099212 | 0 |
| HIV, by health state | life years, CD4 below 200 | Combination | 1.772604541 | 1.772604541 | 0 |
| HIV, by health state | life years, AIDS | Combination | 3.667685138 | 3.667685138 | 0 |
| THR, by health state | cost, PrimaryTHR | Standard | 394 | 394 | 0 |
| THR, by health state | cost, SuccessP | Standard | 0 | 0 | 0 |
| THR, by health state | cost, RevisionTHR | Standard | 118.4326665 | 118.4326665 | -1.4e-14 |
| THR, by health state | cost, SuccessR | Standard | 0 | 0 | 0 |
| THR, by health state | cost, PrimaryTHR | NP1 | 579 | 579 | 0 |
| THR, by health state | cost, SuccessP | NP1 | 0 | 0 | 0 |
| THR, by health state | cost, RevisionTHR | NP1 | 31.31124551 | 31.31124551 | 0 |
| THR, by health state | cost, SuccessR | NP1 | 0 | 0 | 0 |
| THR, by health state | QALYs, PrimaryTHR | Standard | 0 | 0 | 0 |
| THR, by health state | QALYs, SuccessP | Standard | 14.42056438 | 14.42056438 | -1.8e-15 |
| THR, by health state | QALYs, RevisionTHR | Standard | 0.01324814404 | 0.01324814404 | -1.7e-18 |
| THR, by health state | QALYs, SuccessR | Standard | 0.2190175775 | 0.2190175775 | 0 |
| THR, by health state | QALYs, PrimaryTHR | NP1 | 0 | 0 | 0 |
| THR, by health state | QALYs, SuccessP | NP1 | 14.63588088 | 14.63588088 | -1.8e-15 |
| THR, by health state | QALYs, RevisionTHR | NP1 | 0.003519221725 | 0.003519221725 | 0 |
| THR, by health state | QALYs, SuccessR | NP1 | 0.05794096336 | 0.05794096336 | 0 |

### Correlated parameters

The risk of revision in the hip replacement model comes from a Weibull
regression. hesim’s vignette draws its five coefficients together from a
multivariate normal distribution with their covariance matrix (Briggs et
al. 2006), and the other parameters from beta and gamma distributions.
PExEasy’s example has the same distributions: each coefficient is a
normal parameter with its standard error, and the ten correlations
between them come from the covariance matrix
([`cov2cor()`](https://rdrr.io/r/stats/cor.html)). PExEasy samples
correlated parameters with a Gaussian copula, so normal parameters with
correlations are multivariate normal. The coefficients of 20,000 PExEasy
samples have the published standard errors and correlations, up to
sampling error (the standard error of a sample correlation is (1 −
*r*²)/√20,000, 0.007 for a correlation near 0):

| Quantity                           | Published | PExEasy samples |
|:-----------------------------------|----------:|----------------:|
| SE of lngamma                      |   0.04745 |         0.04737 |
| SE of cons                         |    0.2079 |          0.2085 |
| SE of ageC                         |  0.005211 |        0.005208 |
| SE of maleC                        |    0.1091 |          0.1086 |
| SE of lnrrNP1                      |    0.3826 |           0.385 |
| Correlation of lngamma and cons    |    -0.577 |          -0.578 |
| Correlation of lngamma and ageC    |     0.000 |          -0.005 |
| Correlation of lngamma and maleC   |     0.001 |           0.016 |
| Correlation of lngamma and lnrrNP1 |     0.014 |           0.024 |
| Correlation of cons and ageC       |    -0.723 |          -0.719 |
| Correlation of cons and maleC      |    -0.320 |          -0.329 |
| Correlation of cons and lnrrNP1    |    -0.008 |          -0.016 |
| Correlation of ageC and maleC      |     0.058 |           0.057 |
| Correlation of ageC and lnrrNP1    |    -0.056 |          -0.055 |
| Correlation of maleC and lnrrNP1   |     0.004 |           0.014 |

Both models were then run with 5,000 samples: hesim with its own random
draws, PExEasy with its seeded samples. Their summaries are random, so
they agree when they differ by less than four standard errors of the
difference:

| Quantity | Strategy | PExEasy | hesim | Difference | Allowed (4 SE) |
|:---|:---|---:|---:|---:|---:|
| mean cost | Standard | 515.6725507 | 515.2951622 | 0.38 | 3.5 |
| mean cost | NP1 | 613.3884732 | 613.3583834 | 0.03 | 1.5 |
| mean QALYs | Standard | 14.66014421 | 14.64120762 | 0.019 | 0.044 |
| mean QALYs | NP1 | 14.70447127 | 14.685274 | 0.019 | 0.044 |
| SD of the incremental cost | NP1 | 34.81083421 | 34.82895711 | -0.018 | 2.5 |
| SD of the incremental QALYs | NP1 | 0.01696504979 | 0.016741044 | 0.00022 | 0.0012 |
| probability cost-effective, WTP 2,200 | NP1 | 0.4574 | 0.4554 | 0.002 | 0.04 |

The correlations matter. Drawn independently, the coefficients would
give a standard deviation of the incremental cost of 52.1 instead of
34.8, and of the incremental QALYs of 0.0261 instead of 0.0170, far
outside the limits above.

### Samples of the parameters

Evidence often comes as samples rather than as distributions: the
posterior samples of a network meta-analysis, or bootstrap samples of a
regression. hesim takes such samples with `custom()`, and PExEasy as a
set of samples
([`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)):
in each sample of the PSA, the parameters of a set take the values of
one of its samples together. hesim drew 2,000 samples of the hip
replacement model’s uncertain parameters from the vignette’s
distributions (`eval_rng()`), and both tools ran a PSA of 2,000 samples
on them. With as many samples in the PSA as in the set, both take the
samples in order, so the costs and QALYs of every sample agree, and so
do their means and the share of the samples in which NP1 is
cost-effective. The table also gives, for each strategy, the sample
whose costs differ most and the sample whose QALYs differ most:

| Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|---:|---:|---:|
| mean cost | Standard | 514.5863954 | 514.5863954 | 0 |
| mean cost | NP1 | 613.2377928 | 613.2377928 | 0 |
| mean QALYs | Standard | 14.6592036 | 14.6592036 | 0 |
| mean QALYs | NP1 | 14.70357129 | 14.70357129 | -1.8e-15 |
| cost of the sample that differs most | Standard | 547.1684157 | 547.1684157 | 8e-13 |
| cost of the sample that differs most | NP1 | 600.4189823 | 600.4189823 | 1e-12 |
| QALYs of the sample that differs most | Standard | 13.59215728 | 13.59215728 | 2e-14 |
| QALYs of the sample that differs most | NP1 | 15.17787632 | 15.17787632 | -2e-14 |
| probability cost-effective, WTP 2,200 | NP1 | 0.455 | 0.455 | 0 |

### Multinomial logistic regressions

hesim’s vignette “Multinomial logistic regression” fits two regressions
with [`nnet::multinom()`](https://rdrr.io/pkg/nnet/man/multinom.html)
(Venables and Ripley 2002) to its example data `multinom3_exdata`: the
yearly transitions from Healthy to Sick or Dead, and from Sick to Dead.
Both depend on the strategy, sex, a natural spline of age with five
degrees of freedom (`splines::ns(age, df = 5)`) and the period (years 1
and 2, 3 to 6, and 7 on). The cohort model follows 100 patients drawn
from the data for 20 yearly cycles, with utilities and medical costs by
state and drug costs by strategy. Its code was run with a seed before
the patients are drawn, the coefficients fixed (`uncertainty = "none"`)
and the state values at their means.

PExEasy builds the same model from the two fits with formulas. Each
equation’s linear predictor is a calculation of the coefficients
(parameters), the patient’s sex and the values of the spline basis at
the patient’s age, which the fit’s own basis gives (its `predvars`); the
strategy’s coefficient joins it in the Intervention’s transitions, and
the period’s coefficient comes from `time`, the time at the start of the
cycle. With *xb* the linear predictors of the equations Healthy to Sick
(*hs*), Healthy to Dead (*hd*) and Sick to Dead (*sd*), the
probabilities are

- Healthy to Sick: exp(*xb_(hs)*) / (1 + exp(*xb_(hs)*) +
  exp(*xb_(hd)*)),
- Healthy to Dead: exp(*xb_(hd)*) / (1 + exp(*xb_(hs)*) +
  exp(*xb_(hd)*)),
- Sick to Dead: 1 / (1 + exp(−*xb_(sd)*)),

and the rest stay in their state (`C`). The patients are subgroups
([`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md))
that change the sex and the ten values of the basis (each regression has
its own knots), and their population is their plain mean, as hesim’s
mean over its patients. Formulas have no spline functions, so the basis
values are numbers: in neither tool does a patient’s age move along the
spline during the 20 years.

Two conventions differ. hesim discounts continuously, so `dr = 0.03` is
an annual rate of exp(0.03) − 1 = 3.05% in PExEasy. And hesim integrates
over the cycle boundaries by the trapezoid rule, discounting each
boundary at its own time, which is the mean of its left and right
Riemann sums: PExEasy’s runs with `correction` and `discount_timing`
both `"start"`, or both `"end"`. The shares in each state of the first
patient at each cycle boundary, the costs and QALYs of each patient (the
mean of the two runs) and their mean over the patients agree exactly:

| Quantity | Strategy     |      PExEasy |        hesim | Difference |
|:---------|:-------------|-------------:|-------------:|-----------:|
| cost     | Reference    | 8,608.276667 | 8,608.276667 |    1.8e-12 |
| cost     | Intervention | 16,317.97414 | 16,317.97414 |   -1.8e-12 |
| QALYs    | Reference    |  1.567783891 |  1.567783891 |   -2.2e-16 |
| QALYs    | Intervention |  1.759274817 |  1.759274817 |          0 |

All 126 of the 126 shares and all 400 of the 400 patients’ costs and
QALYs agree, with a largest relative difference of 8.3e-16.

Every share and every patient

| Model | Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|:---|---:|---:|---:|
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 0 in Healthy | Reference | 1 | 1 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 1 in Healthy | Reference | 0.3778114969 | 0.3778114969 | 5.6e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 2 in Healthy | Reference | 0.1427415272 | 0.1427415272 | 5.6e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 3 in Healthy | Reference | 0.05084176691 | 0.05084176691 | 1.4e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 4 in Healthy | Reference | 0.01810885251 | 0.01810885251 | 3.5e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 5 in Healthy | Reference | 0.006450022472 | 0.006450022472 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 6 in Healthy | Reference | 0.00229737306 | 0.00229737306 | -4.3e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 7 in Healthy | Reference | 0.0008157374398 | 0.0008157374398 | -3.3e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 8 in Healthy | Reference | 0.000289647155 | 0.000289647155 | -1.6e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 9 in Healthy | Reference | 0.0001028461737 | 0.0001028461737 | -6.8e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 10 in Healthy | Reference | 3.651800218e-05 | 3.651800218e-05 | -2.7e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 11 in Healthy | Reference | 1.296659308e-05 | 1.296659308e-05 | -1.2e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 12 in Healthy | Reference | 4.604100059e-06 | 4.604100059e-06 | -5.1e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 13 in Healthy | Reference | 1.63479622e-06 | 1.63479622e-06 | -2.1e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 14 in Healthy | Reference | 5.804736318e-07 | 5.804736318e-07 | -8.5e-22 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 15 in Healthy | Reference | 2.061110938e-07 | 2.061110938e-07 | -3.4e-22 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 16 in Healthy | Reference | 7.318469036e-08 | 7.318469036e-08 | -1.3e-22 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 17 in Healthy | Reference | 2.598598068e-08 | 2.598598068e-08 | -5.3e-23 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 18 in Healthy | Reference | 9.226946082e-09 | 9.226946082e-09 | -2.2e-23 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 19 in Healthy | Reference | 3.276248645e-09 | 3.276248645e-09 | -7.9e-24 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 20 in Healthy | Reference | 1.163310709e-09 | 1.163310709e-09 | -2.9e-24 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 0 in Sick | Reference | 0 | 0 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 1 in Sick | Reference | 0.2894326067 | 0.2894326067 | -5.6e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 2 in Sick | Reference | 0.2612069007 | 0.2612069007 | -5.6e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 3 in Sick | Reference | 0.1735197322 | 0.1735197322 | -2.8e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 4 in Sick | Reference | 0.1021507817 | 0.1021507817 | -1.4e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 5 in Sick | Reference | 0.05660995747 | 0.05660995747 | -6.9e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 6 in Sick | Reference | 0.03030266307 | 0.03030266307 | -3.5e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 7 in Sick | Reference | 0.01483330686 | 0.01483330686 | -5.2e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 8 in Sick | Reference | 0.007178855159 | 0.007178855159 | -3.5e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 9 in Sick | Reference | 0.003446381654 | 0.003446381654 | -2.6e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 10 in Sick | Reference | 0.001644890643 | 0.001644890643 | -1.5e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 11 in Sick | Reference | 0.0007817320761 | 0.0007817320761 | -8.7e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 12 in Sick | Reference | 0.0003703501607 | 0.0003703501607 | -4.9e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 13 in Sick | Reference | 0.0001750463522 | 0.0001750463522 | -2.7e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 14 in Sick | Reference | 8.259187589e-05 | 8.259187589e-05 | -1.5e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 15 in Sick | Reference | 3.891845496e-05 | 3.891845496e-05 | -7.5e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 16 in Sick | Reference | 1.832099728e-05 | 1.832099728e-05 | -3.7e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 17 in Sick | Reference | 8.618332759e-06 | 8.618332759e-06 | -1.9e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 18 in Sick | Reference | 4.051883075e-06 | 4.051883075e-06 | -9.3e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 19 in Sick | Reference | 1.904185419e-06 | 1.904185419e-06 | -4.9e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 20 in Sick | Reference | 8.945914773e-07 | 8.945914773e-07 | -2.4e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 0 in Dead | Reference | 0 | 0 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 1 in Dead | Reference | 0.3327558964 | 0.3327558964 | 5.6e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 2 in Dead | Reference | 0.5960515721 | 0.5960515721 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 3 in Dead | Reference | 0.7756385009 | 0.7756385009 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 4 in Dead | Reference | 0.8797403658 | 0.8797403658 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 5 in Dead | Reference | 0.9369400201 | 0.9369400201 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 6 in Dead | Reference | 0.9673999639 | 0.9673999639 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 7 in Dead | Reference | 0.9843509557 | 0.9843509557 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 8 in Dead | Reference | 0.9925314977 | 0.9925314977 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 9 in Dead | Reference | 0.9964507722 | 0.9964507722 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 10 in Dead | Reference | 0.9983185914 | 0.9983185914 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 11 in Dead | Reference | 0.9992053013 | 0.9992053013 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 12 in Dead | Reference | 0.9996250457 | 0.9996250457 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 13 in Dead | Reference | 0.9998233189 | 0.9998233189 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 14 in Dead | Reference | 0.9999168277 | 0.9999168277 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 15 in Dead | Reference | 0.9999608754 | 0.9999608754 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 16 in Dead | Reference | 0.9999816058 | 0.9999816058 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 17 in Dead | Reference | 0.9999913557 | 0.9999913557 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 18 in Dead | Reference | 0.9999959389 | 0.9999959389 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 19 in Dead | Reference | 0.9999980925 | 0.9999980925 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 20 in Dead | Reference | 0.9999991042 | 0.9999991042 | 1.1e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 0 in Healthy | Intervention | 1 | 1 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 1 in Healthy | Intervention | 0.4500386402 | 0.4500386402 | -5.6e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 2 in Healthy | Intervention | 0.2025347777 | 0.2025347777 | -5.6e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 3 in Healthy | Intervention | 0.08650286373 | 0.08650286373 | -1.4e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 4 in Healthy | Intervention | 0.03694548421 | 0.03694548421 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 5 in Healthy | Intervention | 0.01577946377 | 0.01577946377 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 6 in Healthy | Intervention | 0.006739429244 | 0.006739429244 | 8.7e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 7 in Healthy | Intervention | 0.002868662644 | 0.002868662644 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 8 in Healthy | Intervention | 0.001221056719 | 0.001221056719 | -2.2e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 9 in Healthy | Intervention | 0.000519747247 | 0.000519747247 | -2.2e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 10 in Healthy | Intervention | 0.0002212323117 | 0.0002212323117 | -1.1e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 11 in Healthy | Intervention | 9.416834056e-05 | 9.416834056e-05 | -5.4e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 12 in Healthy | Intervention | 4.008309769e-05 | 4.008309769e-05 | -2.7e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 13 in Healthy | Intervention | 1.706151676e-05 | 1.706151676e-05 | -1.4e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 14 in Healthy | Intervention | 7.262296848e-06 | 7.262296848e-06 | -6.8e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 15 in Healthy | Intervention | 3.091223147e-06 | 3.091223147e-06 | -3.4e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 16 in Healthy | Intervention | 1.315790409e-06 | 1.315790409e-06 | -1.7e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 17 in Healthy | Intervention | 5.600709878e-07 | 5.600709878e-07 | -8.5e-22 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 18 in Healthy | Intervention | 2.383962591e-07 | 2.383962591e-07 | -4e-22 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 19 in Healthy | Intervention | 1.014742374e-07 | 1.014742374e-07 | -1.9e-22 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 20 in Healthy | Intervention | 4.319287932e-08 | 4.319287932e-08 | -7.9e-23 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 0 in Sick | Intervention | 0 | 0 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 1 in Sick | Intervention | 0.2529066688 | 0.2529066688 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 2 in Sick | Intervention | 0.252946755 | 0.252946755 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 3 in Sick | Intervention | 0.1864108672 | 0.1864108672 | -2.8e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 4 in Sick | Intervention | 0.1209115317 | 0.1209115317 | -1.4e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 5 in Sick | Intervention | 0.07339906273 | 0.07339906273 | -1.4e-17 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 6 in Sick | Intervention | 0.04281245915 | 0.04281245915 | -6.9e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 7 in Sick | Intervention | 0.02276414956 | 0.02276414956 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 8 in Sick | Intervention | 0.01193695584 | 0.01193695584 | 1.7e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 9 in Sick | Intervention | 0.006193221538 | 0.006193221538 | 1.7e-18 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 10 in Sick | Intervention | 0.003186610218 | 0.003186610218 | 8.7e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 11 in Sick | Intervention | 0.001628810796 | 0.001628810796 | 4.3e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 12 in Sick | Intervention | 0.0008281313423 | 0.0008281313423 | 3.3e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 13 in Sick | Intervention | 0.0004192216427 | 0.0004192216427 | 2.2e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 14 in Sick | Intervention | 0.0002114657119 | 0.0002114657119 | 1.4e-19 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 15 in Sick | Intervention | 0.0001063542433 | 0.0001063542433 | 8.1e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 16 in Sick | Intervention | 5.335839684e-05 | 5.335839684e-05 | 4.7e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 17 in Sick | Intervention | 2.671517236e-05 | 2.671517236e-05 | 2.7e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 18 in Sick | Intervention | 1.335251509e-05 | 1.335251509e-05 | 1.4e-20 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 19 in Sick | Intervention | 6.664011045e-06 | 6.664011045e-06 | 7.6e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 20 in Sick | Intervention | 3.321800139e-06 | 3.321800139e-06 | 4.2e-21 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 0 in Dead | Intervention | 0 | 0 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 1 in Dead | Intervention | 0.2970546909 | 0.2970546909 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 2 in Dead | Intervention | 0.5445184673 | 0.5445184673 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 3 in Dead | Intervention | 0.727086269 | 0.727086269 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 4 in Dead | Intervention | 0.8421429841 | 0.8421429841 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 5 in Dead | Intervention | 0.9108214735 | 0.9108214735 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 6 in Dead | Intervention | 0.9504481116 | 0.9504481116 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 7 in Dead | Intervention | 0.9743671878 | 0.9743671878 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 8 in Dead | Intervention | 0.9868419874 | 0.9868419874 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 9 in Dead | Intervention | 0.9932870312 | 0.9932870312 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 10 in Dead | Intervention | 0.9965921575 | 0.9965921575 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 11 in Dead | Intervention | 0.9982770209 | 0.9982770209 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 12 in Dead | Intervention | 0.9991317856 | 0.9991317856 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 13 in Dead | Intervention | 0.9995637168 | 0.9995637168 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 14 in Dead | Intervention | 0.999781272 | 0.999781272 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 15 in Dead | Intervention | 0.9998905545 | 0.9998905545 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 16 in Dead | Intervention | 0.9999453258 | 0.9999453258 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 17 in Dead | Intervention | 0.9999727248 | 0.9999727248 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 18 in Dead | Intervention | 0.9999864091 | 0.9999864091 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 19 in Dead | Intervention | 0.9999932345 | 0.9999932345 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, patient 1 | share at year 20 in Dead | Intervention | 0.999996635 | 0.999996635 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 1 | Reference | 8,414.687879 | 8,414.687879 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 2 | Reference | 9,867.706765 | 9,867.706765 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 3 | Reference | 8,746.379702 | 8,746.379702 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 4 | Reference | 8,801.744864 | 8,801.744864 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 5 | Reference | 9,871.665324 | 9,871.665324 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 6 | Reference | 9,738.680438 | 9,738.680438 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 7 | Reference | 9,526.285783 | 9,526.285783 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 8 | Reference | 9,715.573379 | 9,715.573379 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 9 | Reference | 7,495.140858 | 7,495.140858 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 10 | Reference | 9,841.343902 | 9,841.343902 | 5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 11 | Reference | 9,665.602271 | 9,665.602271 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 12 | Reference | 7,241.331782 | 7,241.331782 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 13 | Reference | 7,248.373639 | 7,248.373639 | 9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 14 | Reference | 8,050.144911 | 8,050.144911 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 15 | Reference | 8,252.677761 | 8,252.677761 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 16 | Reference | 9,121.845376 | 9,121.845376 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 17 | Reference | 7,787.380021 | 7,787.380021 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 18 | Reference | 9,648.069419 | 9,648.069419 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 19 | Reference | 7,957.649585 | 7,957.649585 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 20 | Reference | 7,299.596421 | 7,299.596421 | 9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 21 | Reference | 7,782.458021 | 7,782.458021 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 22 | Reference | 7,653.246709 | 7,653.246709 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 23 | Reference | 7,889.144245 | 7,889.144245 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 24 | Reference | 10,035.03792 | 10,035.03792 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 25 | Reference | 7,965.129641 | 7,965.129641 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 26 | Reference | 9,772.172381 | 9,772.172381 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 27 | Reference | 8,888.930495 | 8,888.930495 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 28 | Reference | 8,604.543354 | 8,604.543354 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 29 | Reference | 7,273.102456 | 7,273.102456 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 30 | Reference | 8,258.25794 | 8,258.25794 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 31 | Reference | 8,531.878354 | 8,531.878354 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 32 | Reference | 8,853.687619 | 8,853.687619 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 33 | Reference | 7,323.866487 | 7,323.866487 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 34 | Reference | 7,771.063448 | 7,771.063448 | 9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 35 | Reference | 9,786.282336 | 9,786.282336 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 36 | Reference | 8,386.438257 | 8,386.438257 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 37 | Reference | 8,203.438236 | 8,203.438236 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 38 | Reference | 8,326.224101 | 8,326.224101 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 39 | Reference | 9,342.343744 | 9,342.343744 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 40 | Reference | 8,272.743226 | 8,272.743226 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 41 | Reference | 8,341.88271 | 8,341.88271 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 42 | Reference | 7,533.258495 | 7,533.258495 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 43 | Reference | 8,517.37139 | 8,517.37139 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 44 | Reference | 8,629.855672 | 8,629.855672 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 45 | Reference | 9,620.484146 | 9,620.484146 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 46 | Reference | 9,686.251542 | 9,686.251542 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 47 | Reference | 9,937.216951 | 9,937.216951 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 48 | Reference | 8,480.008108 | 8,480.008108 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 49 | Reference | 8,272.916341 | 8,272.916341 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 50 | Reference | 8,567.659661 | 8,567.659661 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 51 | Reference | 7,336.967004 | 7,336.967004 | 9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 52 | Reference | 8,710.22881 | 8,710.22881 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 53 | Reference | 8,858.267615 | 8,858.267615 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 54 | Reference | 9,755.208032 | 9,755.208032 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 55 | Reference | 9,778.369114 | 9,778.369114 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 56 | Reference | 8,476.151791 | 8,476.151791 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 57 | Reference | 7,991.469821 | 7,991.469821 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 58 | Reference | 9,981.468377 | 9,981.468377 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 59 | Reference | 9,108.608413 | 9,108.608413 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 60 | Reference | 9,290.125835 | 9,290.125835 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 61 | Reference | 9,948.484756 | 9,948.484756 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 62 | Reference | 7,324.47172 | 7,324.47172 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 63 | Reference | 8,590.09913 | 8,590.09913 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 64 | Reference | 9,849.664149 | 9,849.664149 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 65 | Reference | 7,979.511748 | 7,979.511748 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 66 | Reference | 8,427.664484 | 8,427.664484 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 67 | Reference | 7,447.495492 | 7,447.495492 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 68 | Reference | 9,831.744632 | 9,831.744632 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 69 | Reference | 9,954.471404 | 9,954.471404 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 70 | Reference | 7,952.773079 | 7,952.773079 | 2.7e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 71 | Reference | 7,537.001627 | 7,537.001627 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 72 | Reference | 8,061.150922 | 8,061.150922 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 73 | Reference | 8,077.560703 | 8,077.560703 | 9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 74 | Reference | 8,153.504947 | 8,153.504947 | 9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 75 | Reference | 9,774.167436 | 9,774.167436 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 76 | Reference | 8,304.385432 | 8,304.385432 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 77 | Reference | 7,920.75777 | 7,920.75777 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 78 | Reference | 8,720.375249 | 8,720.375249 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 79 | Reference | 9,594.999992 | 9,594.999992 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 80 | Reference | 8,969.265557 | 8,969.265557 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 81 | Reference | 8,015.206969 | 8,015.206969 | -2.7e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 82 | Reference | 8,444.851331 | 8,444.851331 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 83 | Reference | 8,154.241752 | 8,154.241752 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 84 | Reference | 8,891.759384 | 8,891.759384 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 85 | Reference | 8,330.32106 | 8,330.32106 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 86 | Reference | 8,594.043229 | 8,594.043229 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 87 | Reference | 8,029.025657 | 8,029.025657 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 88 | Reference | 8,940.296873 | 8,940.296873 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 89 | Reference | 7,246.705259 | 7,246.705259 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 90 | Reference | 8,442.308501 | 8,442.308501 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 91 | Reference | 8,017.847164 | 8,017.847164 | -2.7e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 92 | Reference | 8,051.416174 | 8,051.416174 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 93 | Reference | 10,018.57875 | 10,018.57875 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 94 | Reference | 8,291.973253 | 8,291.973253 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 95 | Reference | 9,470.721064 | 9,470.721064 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 96 | Reference | 7,642.246655 | 7,642.246655 | -9.1e-13 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 97 | Reference | 8,789.221484 | 8,789.221484 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 98 | Reference | 7,338.50421 | 7,338.50421 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 99 | Reference | 8,301.249483 | 8,301.249483 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 100 | Reference | 9,311.959351 | 9,311.959351 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 1 | Intervention | 15,933.04248 | 15,933.04248 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 2 | Intervention | 18,872.68957 | 18,872.68957 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 3 | Intervention | 16,617.29591 | 16,617.29591 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 4 | Intervention | 16,697.19017 | 16,697.19017 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 5 | Intervention | 18,880.97587 | 18,880.97587 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 6 | Intervention | 18,613.44806 | 18,613.44806 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 7 | Intervention | 18,206.10545 | 18,206.10545 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 8 | Intervention | 18,569.24421 | 18,569.24421 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 9 | Intervention | 14,041.70296 | 14,041.70296 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 10 | Intervention | 18,817.91945 | 18,817.91945 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 11 | Intervention | 18,474.49728 | 18,474.49728 | 7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 12 | Intervention | 13,511.12958 | 13,511.12958 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 13 | Intervention | 13,525.99233 | 13,525.99233 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 14 | Intervention | 15,168.79753 | 15,168.79753 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 15 | Intervention | 15,598.15089 | 15,598.15089 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 16 | Intervention | 17,388.78226 | 17,388.78226 | 7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 17 | Intervention | 14,648.45337 | 14,648.45337 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 18 | Intervention | 18,441.25213 | 18,441.25213 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 19 | Intervention | 14,984.70251 | 14,984.70251 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 20 | Intervention | 13,633.55782 | 13,633.55782 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 21 | Intervention | 14,638.25287 | 14,638.25287 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 22 | Intervention | 14,370.27659 | 14,370.27659 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 23 | Intervention | 14,859.23825 | 14,859.23825 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 24 | Intervention | 19,230.97195 | 19,230.97195 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 25 | Intervention | 15,000.54178 | 15,000.54178 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 26 | Intervention | 18,678.50577 | 18,678.50577 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 27 | Intervention | 16,882.93954 | 16,882.93954 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 28 | Intervention | 16,324.87143 | 16,324.87143 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 29 | Intervention | 13,574.69802 | 13,574.69802 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 30 | Intervention | 15,620.08842 | 15,620.08842 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 31 | Intervention | 16,173.37236 | 16,173.37236 | 1.1e-11 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 32 | Intervention | 16,806.92937 | 16,806.92937 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 33 | Intervention | 13,678.77421 | 13,678.77421 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 34 | Intervention | 14,614.63654 | 14,614.63654 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 35 | Intervention | 18,706.36735 | 18,706.36735 | -1.1e-11 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 36 | Intervention | 15,881.53718 | 15,881.53718 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 37 | Intervention | 15,496.22393 | 15,496.22393 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 38 | Intervention | 15,750.25658 | 15,750.25658 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 39 | Intervention | 17,837.88701 | 17,837.88701 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 40 | Intervention | 15,639.66442 | 15,639.66442 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 41 | Intervention | 15,790.93587 | 15,790.93587 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 42 | Intervention | 14,121.00388 | 14,121.00388 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 43 | Intervention | 16,144.70381 | 16,144.70381 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 44 | Intervention | 16,362.85816 | 16,362.85816 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 45 | Intervention | 18,388.71778 | 18,388.71778 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 46 | Intervention | 18,513.59563 | 18,513.59563 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 47 | Intervention | 19,020.00808 | 19,020.00808 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 48 | Intervention | 16,070.27833 | 16,070.27833 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 49 | Intervention | 15,640.02252 | 15,640.02252 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 50 | Intervention | 16,243.43548 | 16,243.43548 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 51 | Intervention | 13,711.78911 | 13,711.78911 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 52 | Intervention | 16,514.93273 | 16,514.93273 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 53 | Intervention | 16,847.71924 | 16,847.71924 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 54 | Intervention | 18,645.37983 | 18,645.37983 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 55 | Intervention | 18,690.70556 | 18,690.70556 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 56 | Intervention | 16,062.55696 | 16,062.55696 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 57 | Intervention | 15,050.16261 | 15,050.16261 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 58 | Intervention | 19,115.171 | 19,115.171 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 59 | Intervention | 17,361.69251 | 17,361.69251 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 60 | Intervention | 17,731.99051 | 17,731.99051 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 61 | Intervention | 19,044.16965 | 19,044.16965 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 62 | Intervention | 13,680.01396 | 13,680.01396 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 63 | Intervention | 16,286.867 | 16,286.867 | -1.1e-11 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 64 | Intervention | 18,835.12306 | 18,835.12306 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 65 | Intervention | 15,026.04605 | 15,026.04605 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 66 | Intervention | 15,959.84189 | 15,959.84189 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 67 | Intervention | 13,942.48527 | 13,942.48527 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 68 | Intervention | 18,798.17353 | 18,798.17353 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 69 | Intervention | 19,057.02893 | 19,057.02893 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 70 | Intervention | 14,974.26617 | 14,974.26617 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 71 | Intervention | 14,128.78791 | 14,128.78791 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 72 | Intervention | 15,201.05886 | 15,201.05886 | -9.1e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 73 | Intervention | 15,224.25522 | 15,224.25522 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 74 | Intervention | 15,392.76623 | 15,392.76623 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 75 | Intervention | 18,682.42745 | 18,682.42745 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 76 | Intervention | 15,705.10582 | 15,705.10582 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 77 | Intervention | 14,924.66539 | 14,924.66539 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 78 | Intervention | 16,534.39342 | 16,534.39342 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 79 | Intervention | 18,339.8362 | 18,339.8362 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 80 | Intervention | 17,058.2382 | 17,058.2382 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 81 | Intervention | 15,105.39968 | 15,105.39968 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 82 | Intervention | 15,999.6723 | 15,999.6723 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 83 | Intervention | 15,394.29364 | 15,394.29364 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 84 | Intervention | 16,889.07685 | 16,889.07685 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 85 | Intervention | 15,758.72561 | 15,758.72561 | 5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 86 | Intervention | 16,294.45926 | 16,294.45926 | 5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 87 | Intervention | 15,126.07369 | 15,126.07369 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 88 | Intervention | 16,994.87582 | 16,994.87582 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 89 | Intervention | 13,520.59517 | 13,520.59517 | 1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 90 | Intervention | 15,994.5488 | 15,994.5488 | 3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 91 | Intervention | 15,110.90547 | 15,110.90547 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 92 | Intervention | 15,180.81272 | 15,180.81272 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 93 | Intervention | 19,195.36018 | 19,195.36018 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 94 | Intervention | 15,679.43859 | 15,679.43859 | -5.5e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 95 | Intervention | 18,096.06134 | 18,096.06134 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 96 | Intervention | 14,347.44348 | 14,347.44348 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 97 | Intervention | 16,705.56006 | 16,705.56006 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 98 | Intervention | 13,715.00402 | 13,715.00402 | -1.8e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 99 | Intervention | 15,698.62135 | 15,698.62135 | -7.3e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | cost of patient 100 | Intervention | 17,776.31307 | 17,776.31307 | -3.6e-12 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 1 | Reference | 1.532096871 | 1.532096871 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 2 | Reference | 1.798530276 | 1.798530276 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 3 | Reference | 1.5923626 | 1.5923626 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 4 | Reference | 1.603868674 | 1.603868674 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 5 | Reference | 1.799241684 | 1.799241684 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 6 | Reference | 1.774787863 | 1.774787863 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 7 | Reference | 1.734753831 | 1.734753831 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 8 | Reference | 1.77042411 | 1.77042411 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 9 | Reference | 1.364471613 | 1.364471613 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 10 | Reference | 1.793771052 | 1.793771052 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 11 | Reference | 1.760946877 | 1.760946877 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 12 | Reference | 1.318486489 | 1.318486489 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 13 | Reference | 1.31974563 | 1.31974563 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 14 | Reference | 1.466640144 | 1.466640144 | 6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 15 | Reference | 1.502650791 | 1.502650791 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 16 | Reference | 1.660624414 | 1.660624414 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 17 | Reference | 1.417550825 | 1.417550825 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 18 | Reference | 1.757622678 | 1.757622678 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 19 | Reference | 1.449176132 | 1.449176132 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 20 | Reference | 1.328987355 | 1.328987355 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 21 | Reference | 1.416656998 | 1.416656998 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 22 | Reference | 1.393189739 | 1.393189739 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 23 | Reference | 1.436029724 | 1.436029724 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 24 | Reference | 1.828175195 | 1.828175195 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 25 | Reference | 1.450508663 | 1.450508663 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 26 | Reference | 1.781063878 | 1.781063878 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 27 | Reference | 1.619440327 | 1.619440327 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 28 | Reference | 1.566596866 | 1.566596866 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 29 | Reference | 1.324635321 | 1.324635321 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 30 | Reference | 1.503143611 | 1.503143611 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 31 | Reference | 1.553330686 | 1.553330686 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 32 | Reference | 1.613190159 | 1.613190159 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 33 | Reference | 1.334062006 | 1.334062006 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 34 | Reference | 1.414587729 | 1.414587729 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 35 | Reference | 1.783685213 | 1.783685213 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 36 | Reference | 1.526554807 | 1.526554807 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 37 | Reference | 1.493702068 | 1.493702068 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 38 | Reference | 1.51601825 | 1.51601825 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 39 | Reference | 1.700871516 | 1.700871516 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 40 | Reference | 1.506297723 | 1.506297723 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 41 | Reference | 1.518405286 | 1.518405286 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 42 | Reference | 1.371395011 | 1.371395011 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 43 | Reference | 1.550639944 | 1.550639944 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 44 | Reference | 1.571696754 | 1.571696754 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 45 | Reference | 1.752404859 | 1.752404859 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 46 | Reference | 1.764865341 | 1.764865341 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 47 | Reference | 1.810926985 | 1.810926985 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 48 | Reference | 1.543736689 | 1.543736689 | 6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 49 | Reference | 1.506329187 | 1.506329187 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 50 | Reference | 1.55999731 | 1.55999731 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 51 | Reference | 1.335758452 | 1.335758452 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 52 | Reference | 1.586929893 | 1.586929893 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 53 | Reference | 1.612688719 | 1.612688719 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 54 | Reference | 1.777893574 | 1.777893574 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 55 | Reference | 1.78221693 | 1.78221693 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 56 | Reference | 1.543026002 | 1.543026002 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 57 | Reference | 1.455731127 | 1.455731127 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 58 | Reference | 1.818745211 | 1.818745211 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 59 | Reference | 1.658213964 | 1.658213964 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 60 | Reference | 1.691319356 | 1.691319356 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 61 | Reference | 1.812921595 | 1.812921595 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 62 | Reference | 1.33417429 | 1.33417429 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 63 | Reference | 1.564201869 | 1.564201869 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 64 | Reference | 1.795277328 | 1.795277328 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 65 | Reference | 1.453499809 | 1.453499809 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 66 | Reference | 1.5344553 | 1.5344553 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 67 | Reference | 1.355818691 | 1.355818691 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 68 | Reference | 1.792027959 | 1.792027959 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 69 | Reference | 1.813980139 | 1.813980139 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 70 | Reference | 1.448317244 | 1.448317244 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 71 | Reference | 1.372074906 | 1.372074906 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 72 | Reference | 1.467860542 | 1.467860542 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 73 | Reference | 1.471728356 | 1.471728356 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 74 | Reference | 1.484629066 | 1.484629066 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 75 | Reference | 1.781435411 | 1.781435411 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 76 | Reference | 1.512048893 | 1.512048893 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 77 | Reference | 1.441770417 | 1.441770417 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 78 | Reference | 1.588841917 | 1.588841917 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 79 | Reference | 1.74760276 | 1.74760276 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 80 | Reference | 1.633584223 | 1.633584223 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 81 | Reference | 1.459534761 | 1.459534761 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 82 | Reference | 1.537267179 | 1.537267179 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 83 | Reference | 1.484762925 | 1.484762925 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 84 | Reference | 1.619940245 | 1.619940245 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 85 | Reference | 1.516762906 | 1.516762906 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 86 | Reference | 1.56494285 | 1.56494285 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 87 | Reference | 1.46271795 | 1.46271795 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 88 | Reference | 1.628492316 | 1.628492316 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 89 | Reference | 1.319711948 | 1.319711948 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 90 | Reference | 1.5368 | 1.5368 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 91 | Reference | 1.46001258 | 1.46001258 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 92 | Reference | 1.466094953 | 1.466094953 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 93 | Reference | 1.825279938 | 1.825279938 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 94 | Reference | 1.509792888 | 1.509792888 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 95 | Reference | 1.724460073 | 1.724460073 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 96 | Reference | 1.391191728 | 1.391191728 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 97 | Reference | 1.600144855 | 1.600144855 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 98 | Reference | 1.336037185 | 1.336037185 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 99 | Reference | 1.51147891 | 1.51147891 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 100 | Reference | 1.695311231 | 1.695311231 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 1 | Intervention | 1.719551845 | 1.719551845 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 2 | Intervention | 2.029324654 | 2.029324654 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 3 | Intervention | 1.794132524 | 1.794132524 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 4 | Intervention | 1.796528365 | 1.796528365 | -1.3e-15 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 5 | Intervention | 2.03026249 | 2.03026249 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 6 | Intervention | 2.002383136 | 2.002383136 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 7 | Intervention | 1.964325543 | 1.964325543 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 8 | Intervention | 1.998292757 | 1.998292757 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 9 | Intervention | 1.51585591 | 1.51585591 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 10 | Intervention | 2.023218677 | 2.023218677 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 11 | Intervention | 1.989715433 | 1.989715433 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 12 | Intervention | 1.457468469 | 1.457468469 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 13 | Intervention | 1.459180823 | 1.459180823 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 14 | Intervention | 1.632737146 | 1.632737146 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 15 | Intervention | 1.683102494 | 1.683102494 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 16 | Intervention | 1.878050786 | 1.878050786 | 6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 17 | Intervention | 1.582053532 | 1.582053532 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 18 | Intervention | 1.986701052 | 1.986701052 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 19 | Intervention | 1.615676376 | 1.615676376 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 20 | Intervention | 1.471194732 | 1.471194732 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 21 | Intervention | 1.580939775 | 1.580939775 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 22 | Intervention | 1.551694445 | 1.551694445 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 23 | Intervention | 1.605075492 | 1.605075492 | 1.3e-15 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 24 | Intervention | 2.071720656 | 2.071720656 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 25 | Intervention | 1.617522919 | 1.617522919 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 26 | Intervention | 2.008634619 | 2.008634619 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 27 | Intervention | 1.817959581 | 1.817959581 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 28 | Intervention | 1.762236084 | 1.762236084 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 29 | Intervention | 1.462656786 | 1.462656786 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 30 | Intervention | 1.687801917 | 1.687801917 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 31 | Intervention | 1.746048552 | 1.746048552 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 32 | Intervention | 1.809000495 | 1.809000495 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 33 | Intervention | 1.473060034 | 1.473060034 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 34 | Intervention | 1.578361355 | 1.578361355 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 35 | Intervention | 2.011417728 | 2.011417728 | -1.3e-15 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 36 | Intervention | 1.71577057 | 1.71577057 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 37 | Intervention | 1.672006394 | 1.672006394 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 38 | Intervention | 1.69965657 | 1.69965657 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 39 | Intervention | 1.926206061 | 1.926206061 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 40 | Intervention | 1.687620763 | 1.687620763 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 41 | Intervention | 1.706130591 | 1.706130591 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 42 | Intervention | 1.524505856 | 1.524505856 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 43 | Intervention | 1.743164241 | 1.743164241 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 44 | Intervention | 1.764226709 | 1.764226709 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 45 | Intervention | 1.981878986 | 1.981878986 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 46 | Intervention | 1.993244297 | 1.993244297 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 47 | Intervention | 2.046410042 | 2.046410042 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 48 | Intervention | 1.735553387 | 1.735553387 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 49 | Intervention | 1.687659737 | 1.687659737 | 6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 50 | Intervention | 1.752960434 | 1.752960434 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 51 | Intervention | 1.479801192 | 1.479801192 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 52 | Intervention | 1.778032757 | 1.778032757 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 53 | Intervention | 1.819264734 | 1.819264734 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 54 | Intervention | 2.005411312 | 2.005411312 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 55 | Intervention | 2.009844878 | 2.009844878 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 56 | Intervention | 1.73475558 | 1.73475558 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 57 | Intervention | 1.620939476 | 1.620939476 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 58 | Intervention | 2.057761694 | 2.057761694 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 59 | Intervention | 1.875121052 | 1.875121052 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 60 | Intervention | 1.914943894 | 1.914943894 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 61 | Intervention | 2.049276006 | 2.049276006 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 62 | Intervention | 1.473184452 | 1.473184452 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 63 | Intervention | 1.757135312 | 1.757135312 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 64 | Intervention | 2.025118104 | 2.025118104 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 65 | Intervention | 1.61857879 | 1.61857879 | 8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 66 | Intervention | 1.722469467 | 1.722469467 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 67 | Intervention | 1.505029594 | 1.505029594 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 68 | Intervention | 2.021061628 | 2.021061628 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 69 | Intervention | 2.050806412 | 2.050806412 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 70 | Intervention | 1.614415684 | 1.614415684 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 71 | Intervention | 1.525354845 | 1.525354845 | 6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 72 | Intervention | 1.639797463 | 1.639797463 | -1.3e-15 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 73 | Intervention | 1.638294266 | 1.638294266 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 74 | Intervention | 1.660736086 | 1.660736086 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 75 | Intervention | 2.009022258 | 2.009022258 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 76 | Intervention | 1.694742825 | 1.694742825 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 77 | Intervention | 1.61222128 | 1.61222128 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 78 | Intervention | 1.779852441 | 1.779852441 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 79 | Intervention | 1.977305384 | 1.977305384 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 80 | Intervention | 1.83905687 | 1.83905687 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 81 | Intervention | 1.629276716 | 1.629276716 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 82 | Intervention | 1.728214726 | 1.728214726 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 83 | Intervention | 1.660902565 | 1.660902565 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 84 | Intervention | 1.818690448 | 1.818690448 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 85 | Intervention | 1.700578263 | 1.700578263 | 4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 86 | Intervention | 1.757855937 | 1.757855937 | 6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 87 | Intervention | 1.628468124 | 1.628468124 | 0 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 88 | Intervention | 1.831396248 | 1.831396248 | -6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 89 | Intervention | 1.457349684 | 1.457349684 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 90 | Intervention | 1.727678824 | 1.727678824 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 91 | Intervention | 1.629885087 | 1.629885087 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 92 | Intervention | 1.637577516 | 1.637577516 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 93 | Intervention | 2.067419136 | 2.067419136 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 94 | Intervention | 1.691949468 | 1.691949468 | -4.4e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 95 | Intervention | 1.953197783 | 1.953197783 | -2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 96 | Intervention | 1.549203627 | 1.549203627 | 2.2e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 97 | Intervention | 1.803761924 | 1.803761924 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 98 | Intervention | 1.480153922 | 1.480153922 | 6.7e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 99 | Intervention | 1.694037124 | 1.694037124 | -8.9e-16 |
| Healthy-Sick-Dead, hesim’s multinomial logistic regression vignette, each of 100 patients | QALYs of patient 100 | Intervention | 1.919666978 | 1.919666978 | 0 |

The vignette’s PSA draws each regression’s coefficients from a
multivariate normal distribution with the covariance matrix of the fit
([`vcov()`](https://rdrr.io/r/stats/vcov.html)), the utilities from beta
and the medical costs from gamma distributions. In PExEasy the
coefficients are normal parameters with the standard errors and
correlations of the same matrix, set with
[`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md),
which the Gaussian copula makes the same multivariate normal
distribution; the utilities and medical costs are beta and gamma
parameters with the means and standard errors of the vignette’s tables.
Both tools ran 5,000 samples for the first patient, PExEasy its two runs
with one seed, so that each sample is the mean of the same draws:

| Quantity   | Strategy     |      PExEasy |        hesim | Difference | Allowed (4 SE) |
|:-----------|:-------------|-------------:|-------------:|-----------:|---------------:|
| mean cost  | Reference    | 8,423.367297 | 8,420.440482 |        2.9 |             13 |
| mean cost  | Intervention |  15,945.6634 | 15,942.71571 |        2.9 |             27 |
| mean QALYs | Reference    |  1.529193529 |  1.532756423 |    -0.0036 |          0.021 |
| mean QALYs | Intervention |  1.716214595 |  1.720137161 |    -0.0039 |          0.023 |

### Cost-effectiveness analysis

hesim’s vignette “Cost-effectiveness analysis” summarises PSA samples
with two functions. `cea()` gives, at each threshold, each strategy’s
probability of having the highest net monetary benefit, the strategy
with the highest expected net monetary benefit (the acceptability
frontier) and the EVPI; `cea_pw()` compares each strategy with a
comparator: the means and 95% intervals of the incremental costs and
QALYs, the ICER, the mean incremental net monetary benefit and the
probability that it is positive. The vignette summarises random numbers
drawn for the purpose; here both tools were given the same samples, a
1,000-sample PSA of PExEasy’s Sick-Sicker example (four strategies,
standard of care the comparator), at thresholds from 0 to 200,000 by
10,000. In PExEasy,
[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) gives
the probabilities and the frontier,
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) the EVPI
and [`summary()`](https://rdrr.io/r/base/summary.html) of the PSA the
rest, at each threshold through its `wtp` argument. Both tools take the
95% intervals between R’s default quantiles, so all 360 numbers agree
exactly:

| Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|---:|---:|---:|
| mean cost | SoC | 153,712.703 | 153,712.703 | 0 |
| mean cost | A | 288,255.0434 | 288,255.0434 | 0 |
| mean cost | B | 262,284.5997 | 262,284.5997 | 0 |
| mean cost | AB | 383,386.3274 | 383,386.3274 | 0 |
| 2.5% quantile of cost | SoC | 127,913.2789 | 127,913.2789 | 0 |
| 2.5% quantile of cost | A | 233,899.3506 | 233,899.3506 | 0 |
| 2.5% quantile of cost | B | 208,671.1207 | 208,671.1207 | 0 |
| 2.5% quantile of cost | AB | 304,568.3249 | 304,568.3249 | 0 |
| 97.5% quantile of cost | SoC | 182,833.8374 | 182,833.8374 | 0 |
| 97.5% quantile of cost | A | 347,306.9502 | 347,306.9502 | 0 |
| 97.5% quantile of cost | B | 322,727.3157 | 322,727.3157 | 0 |
| 97.5% quantile of cost | AB | 468,537.5214 | 468,537.5214 | 0 |
| mean QALYs | SoC | 21.40938448 | 21.40938448 | 0 |
| mean QALYs | A | 22.19868016 | 22.19868016 | 0 |
| mean QALYs | B | 22.88533162 | 22.88533162 | 0 |
| mean QALYs | AB | 23.83961936 | 23.83961936 | 0 |
| 2.5% quantile of QALYs | SoC | 19.63181493 | 19.63181493 | 0 |
| 2.5% quantile of QALYs | A | 20.47117963 | 20.47117963 | 0 |
| 2.5% quantile of QALYs | B | 21.24954619 | 21.24954619 | 0 |
| 2.5% quantile of QALYs | AB | 22.29090756 | 22.29090756 | 0 |
| 97.5% quantile of QALYs | SoC | 23.05671892 | 23.05671892 | 0 |
| 97.5% quantile of QALYs | A | 23.77840004 | 23.77840004 | 0 |
| 97.5% quantile of QALYs | B | 24.34133839 | 24.34133839 | 0 |
| 97.5% quantile of QALYs | AB | 25.19226695 | 25.19226695 | 0 |
| EVPI at 0 | All | 0 | 1.164153218e-10 | -1.2e-10 |
| EVPI at 10,000 | All | 0 | -7.275957614e-12 | 7.3e-12 |
| EVPI at 20,000 | All | 0 | -2.910383046e-10 | 2.9e-10 |
| EVPI at 30,000 | All | 0 | 4.074536264e-10 | -4.1e-10 |
| EVPI at 40,000 | All | 0 | -4.656612873e-10 | 4.7e-10 |
| EVPI at 50,000 | All | 94.323862 | 94.323862 | -1e-9 |
| EVPI at 60,000 | All | 982.3309013 | 982.3309013 | -9.3e-10 |
| EVPI at 70,000 | All | 4,742.235782 | 4,742.235782 | -1.4e-9 |
| EVPI at 80,000 | All | 3,763.714087 | 3,763.714087 | -3e-9 |
| EVPI at 90,000 | All | 1,352.200323 | 1,352.200323 | 1.9e-9 |
| EVPI at 100,000 | All | 1,226.845998 | 1,226.845998 | -2.8e-9 |
| EVPI at 110,000 | All | 2,811.974919 | 2,811.974919 | 1.4e-9 |
| EVPI at 120,000 | All | 5,997.80338 | 5,997.80338 | 9.3e-10 |
| EVPI at 130,000 | All | 7,919.888622 | 7,919.888622 | -9.3e-10 |
| EVPI at 140,000 | All | 4,754.666161 | 4,754.666161 | 1.9e-9 |
| EVPI at 150,000 | All | 2,819.04493 | 2,819.04493 | -4.7e-9 |
| EVPI at 160,000 | All | 1,658.210773 | 1,658.210773 | 3.7e-9 |
| EVPI at 170,000 | All | 938.8755212 | 938.8755212 | 1.9e-9 |
| EVPI at 180,000 | All | 540.3807685 | 540.3807685 | 3.7e-9 |
| EVPI at 190,000 | All | 314.3831907 | 314.3831907 | -9.3e-10 |
| EVPI at 200,000 | All | 195.2842113 | 195.2842113 | -2.8e-9 |
| mean incremental cost | A | 134,542.3404 | 134,542.3404 | 0 |
| mean incremental cost | B | 108,571.8967 | 108,571.8967 | 0 |
| mean incremental cost | AB | 229,673.6244 | 229,673.6244 | 0 |
| 2.5% quantile of incremental cost | A | 98,548.03431 | 98,548.03431 | 0 |
| 2.5% quantile of incremental cost | B | 72,575.23919 | 72,575.23919 | 0 |
| 2.5% quantile of incremental cost | AB | 169,754.6505 | 169,754.6505 | 0 |
| 97.5% quantile of incremental cost | A | 176,057.6438 | 176,057.6438 | 0 |
| 97.5% quantile of incremental cost | B | 151,431.4588 | 151,431.4588 | 0 |
| 97.5% quantile of incremental cost | AB | 296,814.5769 | 296,814.5769 | 0 |
| mean incremental QALYs | A | 0.7892956811 | 0.7892956811 | 0 |
| mean incremental QALYs | B | 1.475947136 | 1.475947136 | 0 |
| mean incremental QALYs | AB | 2.430234875 | 2.430234875 | 0 |
| 2.5% quantile of incremental QALYs | A | 0.5348591731 | 0.5348591731 | 0 |
| 2.5% quantile of incremental QALYs | B | 1.234909231 | 1.234909231 | 0 |
| 2.5% quantile of incremental QALYs | AB | 1.976812074 | 1.976812074 | 0 |
| 97.5% quantile of incremental QALYs | A | 1.064791682 | 1.064791682 | 0 |
| 97.5% quantile of incremental QALYs | B | 1.705992845 | 1.705992845 | 0 |
| 97.5% quantile of incremental QALYs | AB | 2.872942039 | 2.872942039 | 0 |
| ICER | A | 170,458.7313 | 170,458.7313 | 0 |
| ICER | B | 73,560.83023 | 73,560.83023 | 0 |
| ICER | AB | 94,506.76015 | 94,506.76015 | 0 |

Every probability, frontier and net benefit

| Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|---:|---:|---:|
| probability of the highest net benefit at 0 | SoC | 1 | 1 | 0 |
| probability of the highest net benefit at 0 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 0 | B | 0 | 0 | 0 |
| probability of the highest net benefit at 0 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 10,000 | SoC | 1 | 1 | 0 |
| probability of the highest net benefit at 10,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 10,000 | B | 0 | 0 | 0 |
| probability of the highest net benefit at 10,000 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 20,000 | SoC | 1 | 1 | 0 |
| probability of the highest net benefit at 20,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 20,000 | B | 0 | 0 | 0 |
| probability of the highest net benefit at 20,000 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 30,000 | SoC | 1 | 1 | 0 |
| probability of the highest net benefit at 30,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 30,000 | B | 0 | 0 | 0 |
| probability of the highest net benefit at 30,000 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 40,000 | SoC | 1 | 1 | 0 |
| probability of the highest net benefit at 40,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 40,000 | B | 0 | 0 | 0 |
| probability of the highest net benefit at 40,000 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 50,000 | SoC | 0.982 | 0.982 | 0 |
| probability of the highest net benefit at 50,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 50,000 | B | 0.018 | 0.018 | 0 |
| probability of the highest net benefit at 50,000 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 60,000 | SoC | 0.879 | 0.879 | 0 |
| probability of the highest net benefit at 60,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 60,000 | B | 0.121 | 0.121 | 0 |
| probability of the highest net benefit at 60,000 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 70,000 | SoC | 0.583 | 0.583 | 0 |
| probability of the highest net benefit at 70,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 70,000 | B | 0.417 | 0.417 | 0 |
| probability of the highest net benefit at 70,000 | AB | 0 | 0 | 0 |
| probability of the highest net benefit at 80,000 | SoC | 0.281 | 0.281 | 0 |
| probability of the highest net benefit at 80,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 80,000 | B | 0.715 | 0.715 | 0 |
| probability of the highest net benefit at 80,000 | AB | 0.004 | 0.004 | 0 |
| probability of the highest net benefit at 90,000 | SoC | 0.101 | 0.101 | 0 |
| probability of the highest net benefit at 90,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 90,000 | B | 0.869 | 0.869 | 0 |
| probability of the highest net benefit at 90,000 | AB | 0.03 | 0.03 | 0 |
| probability of the highest net benefit at 100,000 | SoC | 0.031 | 0.031 | 0 |
| probability of the highest net benefit at 100,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 100,000 | B | 0.863 | 0.863 | 0 |
| probability of the highest net benefit at 100,000 | AB | 0.106 | 0.106 | 0 |
| probability of the highest net benefit at 110,000 | SoC | 0.008 | 0.008 | 0 |
| probability of the highest net benefit at 110,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 110,000 | B | 0.768 | 0.768 | 0 |
| probability of the highest net benefit at 110,000 | AB | 0.224 | 0.224 | 0 |
| probability of the highest net benefit at 120,000 | SoC | 0.001 | 0.001 | 0 |
| probability of the highest net benefit at 120,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 120,000 | B | 0.615 | 0.615 | 0 |
| probability of the highest net benefit at 120,000 | AB | 0.384 | 0.384 | 0 |
| probability of the highest net benefit at 130,000 | SoC | 0.001 | 0.001 | 0 |
| probability of the highest net benefit at 130,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 130,000 | B | 0.451 | 0.451 | 0 |
| probability of the highest net benefit at 130,000 | AB | 0.548 | 0.548 | 0 |
| probability of the highest net benefit at 140,000 | SoC | 0 | 0 | 0 |
| probability of the highest net benefit at 140,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 140,000 | B | 0.3 | 0.3 | 0 |
| probability of the highest net benefit at 140,000 | AB | 0.7 | 0.7 | 0 |
| probability of the highest net benefit at 150,000 | SoC | 0 | 0 | 0 |
| probability of the highest net benefit at 150,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 150,000 | B | 0.186 | 0.186 | 0 |
| probability of the highest net benefit at 150,000 | AB | 0.814 | 0.814 | 0 |
| probability of the highest net benefit at 160,000 | SoC | 0 | 0 | 0 |
| probability of the highest net benefit at 160,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 160,000 | B | 0.123 | 0.123 | 0 |
| probability of the highest net benefit at 160,000 | AB | 0.877 | 0.877 | 0 |
| probability of the highest net benefit at 170,000 | SoC | 0 | 0 | 0 |
| probability of the highest net benefit at 170,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 170,000 | B | 0.073 | 0.073 | 0 |
| probability of the highest net benefit at 170,000 | AB | 0.927 | 0.927 | 0 |
| probability of the highest net benefit at 180,000 | SoC | 0 | 0 | 0 |
| probability of the highest net benefit at 180,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 180,000 | B | 0.045 | 0.045 | 0 |
| probability of the highest net benefit at 180,000 | AB | 0.955 | 0.955 | 0 |
| probability of the highest net benefit at 190,000 | SoC | 0 | 0 | 0 |
| probability of the highest net benefit at 190,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 190,000 | B | 0.023 | 0.023 | 0 |
| probability of the highest net benefit at 190,000 | AB | 0.977 | 0.977 | 0 |
| probability of the highest net benefit at 200,000 | SoC | 0 | 0 | 0 |
| probability of the highest net benefit at 200,000 | A | 0 | 0 | 0 |
| probability of the highest net benefit at 200,000 | B | 0.015 | 0.015 | 0 |
| probability of the highest net benefit at 200,000 | AB | 0.985 | 0.985 | 0 |
| highest expected net benefit at 0 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 0 | A | 0 | 0 | 0 |
| highest expected net benefit at 0 | B | 0 | 0 | 0 |
| highest expected net benefit at 0 | AB | 0 | 0 | 0 |
| highest expected net benefit at 10,000 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 10,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 10,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 10,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 20,000 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 20,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 20,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 20,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 30,000 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 30,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 30,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 30,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 40,000 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 40,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 40,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 40,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 50,000 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 50,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 50,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 50,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 60,000 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 60,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 60,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 60,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 70,000 | SoC | 1 | 1 | 0 |
| highest expected net benefit at 70,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 70,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 70,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 80,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 80,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 80,000 | B | 1 | 1 | 0 |
| highest expected net benefit at 80,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 90,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 90,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 90,000 | B | 1 | 1 | 0 |
| highest expected net benefit at 90,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 100,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 100,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 100,000 | B | 1 | 1 | 0 |
| highest expected net benefit at 100,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 110,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 110,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 110,000 | B | 1 | 1 | 0 |
| highest expected net benefit at 110,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 120,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 120,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 120,000 | B | 1 | 1 | 0 |
| highest expected net benefit at 120,000 | AB | 0 | 0 | 0 |
| highest expected net benefit at 130,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 130,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 130,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 130,000 | AB | 1 | 1 | 0 |
| highest expected net benefit at 140,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 140,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 140,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 140,000 | AB | 1 | 1 | 0 |
| highest expected net benefit at 150,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 150,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 150,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 150,000 | AB | 1 | 1 | 0 |
| highest expected net benefit at 160,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 160,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 160,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 160,000 | AB | 1 | 1 | 0 |
| highest expected net benefit at 170,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 170,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 170,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 170,000 | AB | 1 | 1 | 0 |
| highest expected net benefit at 180,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 180,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 180,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 180,000 | AB | 1 | 1 | 0 |
| highest expected net benefit at 190,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 190,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 190,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 190,000 | AB | 1 | 1 | 0 |
| highest expected net benefit at 200,000 | SoC | 0 | 0 | 0 |
| highest expected net benefit at 200,000 | A | 0 | 0 | 0 |
| highest expected net benefit at 200,000 | B | 0 | 0 | 0 |
| highest expected net benefit at 200,000 | AB | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 0 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 0 | B | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 0 | AB | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 10,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 10,000 | B | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 10,000 | AB | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 20,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 20,000 | B | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 20,000 | AB | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 30,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 30,000 | B | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 30,000 | AB | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 40,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 40,000 | B | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 40,000 | AB | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 50,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 50,000 | B | 0.018 | 0.018 | 0 |
| probability of a positive incremental net benefit at 50,000 | AB | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 60,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 60,000 | B | 0.121 | 0.121 | 0 |
| probability of a positive incremental net benefit at 60,000 | AB | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 70,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 70,000 | B | 0.417 | 0.417 | 0 |
| probability of a positive incremental net benefit at 70,000 | AB | 0.009 | 0.009 | 0 |
| probability of a positive incremental net benefit at 80,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 80,000 | B | 0.719 | 0.719 | 0 |
| probability of a positive incremental net benefit at 80,000 | AB | 0.083 | 0.083 | 0 |
| probability of a positive incremental net benefit at 90,000 | A | 0 | 0 | 0 |
| probability of a positive incremental net benefit at 90,000 | B | 0.897 | 0.897 | 0 |
| probability of a positive incremental net benefit at 90,000 | AB | 0.357 | 0.357 | 0 |
| probability of a positive incremental net benefit at 100,000 | A | 0.003 | 0.003 | 0 |
| probability of a positive incremental net benefit at 100,000 | B | 0.969 | 0.969 | 0 |
| probability of a positive incremental net benefit at 100,000 | AB | 0.692 | 0.692 | 0 |
| probability of a positive incremental net benefit at 110,000 | A | 0.009 | 0.009 | 0 |
| probability of a positive incremental net benefit at 110,000 | B | 0.991 | 0.991 | 0 |
| probability of a positive incremental net benefit at 110,000 | AB | 0.908 | 0.908 | 0 |
| probability of a positive incremental net benefit at 120,000 | A | 0.031 | 0.031 | 0 |
| probability of a positive incremental net benefit at 120,000 | B | 0.999 | 0.999 | 0 |
| probability of a positive incremental net benefit at 120,000 | AB | 0.98 | 0.98 | 0 |
| probability of a positive incremental net benefit at 130,000 | A | 0.08 | 0.08 | 0 |
| probability of a positive incremental net benefit at 130,000 | B | 0.999 | 0.999 | 0 |
| probability of a positive incremental net benefit at 130,000 | AB | 0.996 | 0.996 | 0 |
| probability of a positive incremental net benefit at 140,000 | A | 0.164 | 0.164 | 0 |
| probability of a positive incremental net benefit at 140,000 | B | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 140,000 | AB | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 150,000 | A | 0.254 | 0.254 | 0 |
| probability of a positive incremental net benefit at 150,000 | B | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 150,000 | AB | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 160,000 | A | 0.368 | 0.368 | 0 |
| probability of a positive incremental net benefit at 160,000 | B | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 160,000 | AB | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 170,000 | A | 0.499 | 0.499 | 0 |
| probability of a positive incremental net benefit at 170,000 | B | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 170,000 | AB | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 180,000 | A | 0.611 | 0.611 | 0 |
| probability of a positive incremental net benefit at 180,000 | B | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 180,000 | AB | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 190,000 | A | 0.715 | 0.715 | 0 |
| probability of a positive incremental net benefit at 190,000 | B | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 190,000 | AB | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 200,000 | A | 0.798 | 0.798 | 0 |
| probability of a positive incremental net benefit at 200,000 | B | 1 | 1 | 0 |
| probability of a positive incremental net benefit at 200,000 | AB | 1 | 1 | 0 |
| mean incremental net benefit at 0 | A | -134,542.3404 | -134,542.3404 | 0 |
| mean incremental net benefit at 0 | B | -108,571.8967 | -108,571.8967 | 0 |
| mean incremental net benefit at 0 | AB | -229,673.6244 | -229,673.6244 | 0 |
| mean incremental net benefit at 10,000 | A | -126,649.3836 | -126,649.3836 | 0 |
| mean incremental net benefit at 10,000 | B | -93,812.42535 | -93,812.42535 | 0 |
| mean incremental net benefit at 10,000 | AB | -205,371.2757 | -205,371.2757 | 0 |
| mean incremental net benefit at 20,000 | A | -118,756.4268 | -118,756.4268 | 0 |
| mean incremental net benefit at 20,000 | B | -79,052.95399 | -79,052.95399 | 0 |
| mean incremental net benefit at 20,000 | AB | -181,068.9269 | -181,068.9269 | 0 |
| mean incremental net benefit at 30,000 | A | -110,863.47 | -110,863.47 | 0 |
| mean incremental net benefit at 30,000 | B | -64,293.48263 | -64,293.48263 | 0 |
| mean incremental net benefit at 30,000 | AB | -156,766.5782 | -156,766.5782 | 0 |
| mean incremental net benefit at 40,000 | A | -102,970.5132 | -102,970.5132 | 0 |
| mean incremental net benefit at 40,000 | B | -49,534.01126 | -49,534.01126 | 0 |
| mean incremental net benefit at 40,000 | AB | -132,464.2294 | -132,464.2294 | 0 |
| mean incremental net benefit at 50,000 | A | -95,077.55634 | -95,077.55634 | 0 |
| mean incremental net benefit at 50,000 | B | -34,774.5399 | -34,774.5399 | 0 |
| mean incremental net benefit at 50,000 | AB | -108,161.8807 | -108,161.8807 | 0 |
| mean incremental net benefit at 60,000 | A | -87,184.59953 | -87,184.59953 | 0 |
| mean incremental net benefit at 60,000 | B | -20,015.06854 | -20,015.06854 | 0 |
| mean incremental net benefit at 60,000 | AB | -83,859.53194 | -83,859.53194 | 0 |
| mean incremental net benefit at 70,000 | A | -79,291.64272 | -79,291.64272 | 0 |
| mean incremental net benefit at 70,000 | B | -5,255.597177 | -5,255.597177 | 0 |
| mean incremental net benefit at 70,000 | AB | -59,557.18318 | -59,557.18318 | 0 |
| mean incremental net benefit at 80,000 | A | -71,398.68591 | -71,398.68591 | 0 |
| mean incremental net benefit at 80,000 | B | 9,503.874186 | 9,503.874186 | 0 |
| mean incremental net benefit at 80,000 | AB | -35,254.83443 | -35,254.83443 | 0 |
| mean incremental net benefit at 90,000 | A | -63,505.7291 | -63,505.7291 | 0 |
| mean incremental net benefit at 90,000 | B | 24,263.34555 | 24,263.34555 | 0 |
| mean incremental net benefit at 90,000 | AB | -10,952.48568 | -10,952.48568 | 0 |
| mean incremental net benefit at 100,000 | A | -55,612.77229 | -55,612.77229 | 0 |
| mean incremental net benefit at 100,000 | B | 39,022.81691 | 39,022.81691 | 0 |
| mean incremental net benefit at 100,000 | AB | 13,349.86307 | 13,349.86307 | 0 |
| mean incremental net benefit at 110,000 | A | -47,719.81548 | -47,719.81548 | 0 |
| mean incremental net benefit at 110,000 | B | 53,782.28827 | 53,782.28827 | 0 |
| mean incremental net benefit at 110,000 | AB | 37,652.21182 | 37,652.21182 | 0 |
| mean incremental net benefit at 120,000 | A | -39,826.85867 | -39,826.85867 | 0 |
| mean incremental net benefit at 120,000 | B | 68,541.75964 | 68,541.75964 | 0 |
| mean incremental net benefit at 120,000 | AB | 61,954.56057 | 61,954.56057 | 0 |
| mean incremental net benefit at 130,000 | A | -31,933.90185 | -31,933.90185 | 0 |
| mean incremental net benefit at 130,000 | B | 83,301.231 | 83,301.231 | 0 |
| mean incremental net benefit at 130,000 | AB | 86,256.90932 | 86,256.90932 | 0 |
| mean incremental net benefit at 140,000 | A | -24,040.94504 | -24,040.94504 | 0 |
| mean incremental net benefit at 140,000 | B | 98,060.70236 | 98,060.70236 | 0 |
| mean incremental net benefit at 140,000 | AB | 110,559.2581 | 110,559.2581 | 0 |
| mean incremental net benefit at 150,000 | A | -16,147.98823 | -16,147.98823 | 0 |
| mean incremental net benefit at 150,000 | B | 112,820.1737 | 112,820.1737 | 0 |
| mean incremental net benefit at 150,000 | AB | 134,861.6068 | 134,861.6068 | 0 |
| mean incremental net benefit at 160,000 | A | -8,255.031421 | -8,255.031421 | 0 |
| mean incremental net benefit at 160,000 | B | 127,579.6451 | 127,579.6451 | 0 |
| mean incremental net benefit at 160,000 | AB | 159,163.9556 | 159,163.9556 | 0 |
| mean incremental net benefit at 170,000 | A | -362.0746096 | -362.0746096 | 0 |
| mean incremental net benefit at 170,000 | B | 142,339.1164 | 142,339.1164 | 0 |
| mean incremental net benefit at 170,000 | AB | 183,466.3043 | 183,466.3043 | 0 |
| mean incremental net benefit at 180,000 | A | 7,530.882202 | 7,530.882202 | 0 |
| mean incremental net benefit at 180,000 | B | 157,098.5878 | 157,098.5878 | 0 |
| mean incremental net benefit at 180,000 | AB | 207,768.6531 | 207,768.6531 | 0 |
| mean incremental net benefit at 190,000 | A | 15,423.83901 | 15,423.83901 | 0 |
| mean incremental net benefit at 190,000 | B | 171,858.0592 | 171,858.0592 | 0 |
| mean incremental net benefit at 190,000 | AB | 232,071.0018 | 232,071.0018 | 0 |
| mean incremental net benefit at 200,000 | A | 23,316.79582 | 23,316.79582 | 0 |
| mean incremental net benefit at 200,000 | B | 186,617.5305 | 186,617.5305 | 0 |
| mean incremental net benefit at 200,000 | AB | 256,373.3506 | 256,373.3506 | 0 |

The vignette ends with the expected value of individualised care, the
gain from choosing the best strategy in each subgroup rather than one
strategy for everyone. It needs a PSA of each subgroup, which PExEasy
does not run: its PSA is of the base case or of one scenario.

### Individual patients in continuous time

hesim’s vignette “Time inhomogeneous Markov individual-level models”
simulates the hip replacement model for women aged 60, one patient at a
time, in continuous time, with every hazard in the time since the start
(“clock forward”). The primary operation succeeds at a rate of 2 a year,
or the patient dies of it at the rate of a 2% risk in a year
(−log(0.98)). After a successful operation, the prosthesis fails
following the Weibull regression of the cohort model, and the patient
dies at the women’s mortality rate of their age band (60 to 64, 65 to
74, 75 to 84, and 85 and over). A revision takes a year, with the
operative mortality added to the background, and a successful revision
fails at the rate of a 4% risk in a year. The vignette draws 500 samples
of the parameters for a PSA of 1,000 patients; as in the other hesim
checks, the parameters here take their expected values.

In PExEasy, the model is a patient-level simulation, the example
`pex_example("thr_sim")`. Each patient’s time of death is drawn at the
start from the operative mortality, and drawn again from the new rate
whenever the patient changes state and at each change of age band (5, 15
and 25 years after the start): as the rates are constant within each
band, the times have the same distribution as hesim’s. The time to
revision, drawn when the primary operation succeeds, follows the Weibull
curve in the time since the start, given that the prosthesis has not
failed before
([`qcond_weibullPH()`](https://pexeasy.ipen.page/reference/qcond_weibullPH.md)).
A revision ends a year later, as in hesim, whose fixed times count from
the time a patient enters the state even with the forward clock:

| Event | What happens |
|----|----|
| (at the start) | `start` at 0, `success_p` at `rexp(1, ttr)`, `death` at `rexp(1, omr)`, `age_band` at 5 and `horizon` at 60 |
| `start` | the prosthesis, an instant cost `c_drug`: `ifelse(strategy == "NP1", 579, 394)` |
| `success_p` | `state` 2, utility `u` 0.85; `revision` at `time + qcond_weibullPH(runif(1), exp(lngamma), rr_scale, lower_bound = time)`; `death` moved to `time + rexp(1, mort)` |
| `revision` | `state` 3, utility 0.3, an ongoing cost `c_med` of 5,294 a year; `success_r` at `time + 1`; `death` moved to `time + rexp(1, mort + omr)` |
| `success_r` | `state` 4, utility 0.75, `c_med` 0; `revision` at `time + rexp(1, rrr)`; `death` moved to `time + rexp(1, mort)` |
| `age_band` | `death` moved to `time + rexp(1, mort)` in states 2 and 4, to `time + rexp(1, mort + omr)` in state 3; while `time < 25`, the next `age_band` at `ifelse(time < 15, 15, 25)` |
| `death`, `horizon` | the end |

Here `mort` stands for the women’s mortality,
`ifelse(time < 5, mr_60, ifelse(time < 15, mr_65, ifelse(time < 25, mr_75, mr_85)))`,
and `rr_scale` is an item, the Weibull regression’s scale for a woman
aged 60, `exp(cons + age_coef * 60 + np1_coef * (strategy == "NP1"))`.
hesim discounts continuously, so its rates of 0.06 for costs and 0.015
for QALYs are entered as annual rates of exp(0.06) − 1 and exp(0.015)
− 1. hesim simulates 1,000,000 patients (`IndivCtstm`, with
`sim_disease(max_t = 60, max_age = 120)`) and PExEasy 200,000. The limit
is four standard errors of the difference between the two simulations;
for the revisions per patient, which PExEasy counts over all its
patients, its standard error comes from the spread of hesim’s patients’
counts:

| Quantity | Strategy | PExEasy | hesim | Difference | Allowed (4 SE) |
|:---|:---|---:|---:|---:|---:|
| cost, discounted | Standard | 513.2224484 | 513.6781702 | -0.46 | 6.7 |
| QALYs, discounted | Standard | 15.41567052 | 15.4215377 | -0.0059 | 0.061 |
| life years, discounted | Standard | 18.69599148 | 18.70213133 | -0.0061 | 0.072 |
| revisions per patient | Standard | 0.063265 | 0.063151 | 0.00011 | 0.0032 |
| cost, discounted | NP1 | 610.0833787 | 610.3824637 | -0.3 | 3.4 |
| QALYs, discounted | NP1 | 15.46432127 | 15.45797435 | 0.0063 | 0.061 |
| life years, discounted | NP1 | 18.70324252 | 18.69432495 | 0.0089 | 0.072 |
| revisions per patient | NP1 | 0.016325 | 0.016602 | -0.00028 | 0.0017 |

WARDEN 2.0.6 seeds its patients so that the first random numbers of
consecutive patients are related. With those seeds, this model gave 6%
(Standard) and 12% (NP1) more revisions than hesim and 2% higher costs
with the standard prosthesis. With 100,000 patients in PExEasy and
400,000 in hesim, the standard prosthesis’s costs and revisions were 4.0
and 3.7 standard errors of the difference above hesim’s, close to the
limit; with the numbers of patients here, the costs and revisions of
both prostheses would be 4.6 to 5.3 standard errors above hesim’s, and
the check would fail. PExEasy’s simulation engine gives each patient a
stream of random numbers of its own (see
[`?run_sim`](https://pexeasy.ipen.page/reference/run_sim.md)), and the
numbers agree.

## Partitioned survival

In a partitioned survival model the shares of the cohort in its states
come from survival curves, not from transitions. The `"cancer_psm"`
example has Weibull curves of progression-free and overall survival, and
hazard ratios for the new drug. It is compared with heemod’s
`define_part_surv()` and with hesim’s `Psm`, which have the same curves
and hazard ratios
([`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
in heemod; in hesim, a hazard ratio *hr* on a Weibull curve of shape *a*
divides its scale by *hr*^(1/*a*)). Neither package has values on
entering a state, so the example’s one-off cost of dying is left out.
All three tools evaluate the curves at the monthly cycle boundaries.

With heemod, PExEasy’s trapezoidal rule and discounting from the start
of each cycle are `method = "life-table"` and
`discount(..., period = 12, linear = TRUE)`, as for the Markov models.
heemod discounts only values that change from cycle to cycle, so the
costs and utilities are entered as parameters (`define_parameters()`);
entered as numbers, they are not discounted.

| Quantity | Strategy      |      PExEasy |       heemod | Difference |
|:---------|:--------------|-------------:|-------------:|-----------:|
| cost     | Standard care | 37,441.68415 | 37,441.68415 |          0 |
| cost     | New drug      | 51,196.93311 | 51,196.93311 |    1.5e-11 |
| QALYs    | Standard care |  1.466942495 |  1.466942495 |    1.6e-15 |
| QALYs    | New drug      |  1.891460001 |  1.891460001 |    1.1e-15 |

hesim discounts the cohort at each cycle boundary at its own time, so
its trapezoidal rule (`integrate_method = "trapz"`) matches PExEasy’s
without discounting only. With discounting, the check counts each cycle
at its start (`"riemann_left"`, PExEasy’s correction `"start"`). hesim’s
costs are rates per year: 12 times the monthly costs. The costs, QALYs
and life years of each state, and the shares of the cohort in each state
after 5 and 10 years, are compared too.

| Model | Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|:---|---:|---:|---:|
| Advanced cancer, partitioned survival (no one-off cost of dying) | cost without discounting | Standard care | 40,642.28799 | 40,642.28799 | 2.2e-11 |
| Advanced cancer, partitioned survival (no one-off cost of dying) | cost without discounting | New drug | 56,483.73321 | 56,483.73321 | -5.1e-11 |
| Advanced cancer, partitioned survival (no one-off cost of dying) | QALYs without discounting | Standard care | 1.56589741 | 1.56589741 | 4.4e-16 |
| Advanced cancer, partitioned survival (no one-off cost of dying) | QALYs without discounting | New drug | 2.055673377 | 2.055673377 | 2.7e-15 |
| Advanced cancer, partitioned survival (no one-off cost of dying), counted at the start of each cycle | cost | Standard care | 37,838.64814 | 37,838.64814 | 0 |
| Advanced cancer, partitioned survival (no one-off cost of dying), counted at the start of each cycle | cost | New drug | 51,749.27442 | 51,749.27442 | 5.1e-11 |
| Advanced cancer, partitioned survival (no one-off cost of dying), counted at the start of each cycle | QALYs | Standard care | 1.49613425 | 1.49613425 | 1.3e-15 |
| Advanced cancer, partitioned survival (no one-off cost of dying), counted at the start of each cycle | QALYs | New drug | 1.920039027 | 1.920039027 | -3.3e-15 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 1 | Strategy 1 | 384,086.7082 | 384,086.7083 | -7.3e-5 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 2 | Strategy 1 | 364,052.0726 | 364,052.0698 | 0.0028 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 3 | Strategy 1 | 376,069.8723 | 376,069.867 | 0.0053 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 1 | Strategy 2 | 482,222.6947 | 482,222.6949 | -0.00014 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 2 | Strategy 2 | 457,474.7907 | 457,474.7908 | -0.00013 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 3 | Strategy 2 | 472,034.5289 | 472,034.529 | -0.00012 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 1 | Strategy 3 | 749,120.8801 | 749,120.8804 | -0.00023 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 2 | Strategy 3 | 711,145.7055 | 711,145.7058 | -0.00021 |
| Two lines of treatment, hesim’s partitioned survival vignette | cost, Patient 3 | Strategy 3 | 730,752.9515 | 730,752.9517 | -0.00019 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 1 | Strategy 1 | 1.94408758 | 1.944087582 | -2.3e-9 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 2 | Strategy 1 | 1.843915417 | 1.843915522 | -1e-7 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 3 | Strategy 1 | 1.881211792 | 1.881211984 | -1.9e-7 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 1 | Strategy 2 | 2.296046933 | 2.296046934 | -5.8e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 2 | Strategy 2 | 2.179514512 | 2.179514513 | -5.2e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 3 | Strategy 2 | 2.223047484 | 2.223047484 | -4.8e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 1 | Strategy 3 | 2.486328647 | 2.486328648 | -6.7e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 2 | Strategy 3 | 2.361513411 | 2.361513412 | -6.1e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | QALYs, Patient 3 | Strategy 3 | 2.40819266 | 2.408192661 | -5.6e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 1 | Strategy 1 | 2.547339693 | 2.547339694 | -7.7e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 2 | Strategy 1 | 2.414611954 | 2.414611954 | -6.9e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 3 | Strategy 1 | 2.460022615 | 2.460022616 | -6.3e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 1 | Strategy 2 | 3.000950238 | 3.000950239 | -8.4e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 2 | Strategy 2 | 2.847088508 | 2.847088509 | -7.5e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 3 | Strategy 2 | 2.899794544 | 2.899794545 | -6.8e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 1 | Strategy 3 | 3.246281255 | 3.246281256 | -9.8e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 2 | Strategy 3 | 3.081810544 | 3.081810545 | -8.9e-10 |
| Two lines of treatment, hesim’s partitioned survival vignette | life years, Patient 3 | Strategy 3 | 3.138205549 | 3.13820555 | -8.1e-10 |

| Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|---:|---:|---:|
| cost without discounting, Progression-free | Standard care | 11,066.59473 | 11,066.59473 | 3.6e-12 |
| cost without discounting, Progressed | Standard care | 29,575.69326 | 29,575.69326 | 2.9e-11 |
| cost without discounting, Progression-free | New drug | 23,126.98642 | 23,126.98642 | 1.5e-11 |
| cost without discounting, Progressed | New drug | 33,356.74679 | 33,356.74679 | -1.5e-11 |
| QALYs without discounting, Progression-free | Standard care | 0.7685135228 | 0.7685135228 | -1.1e-16 |
| QALYs without discounting, Progressed | Standard care | 0.7973838869 | 0.7973838869 | 2.2e-16 |
| QALYs without discounting, Progression-free | New drug | 1.156349321 | 1.156349321 | -4.4e-16 |
| QALYs without discounting, Progressed | New drug | 0.8993240555 | 0.8993240555 | 2.2e-16 |
| life years without discounting, Progression-free | Standard care | 1.024684697 | 1.024684697 | 4.4e-16 |
| life years without discounting, Progressed | Standard care | 1.449788885 | 1.449788885 | -2.2e-16 |
| life years without discounting, Progression-free | New drug | 1.541799095 | 1.541799095 | 8.9e-16 |
| life years without discounting, Progressed | New drug | 1.635134646 | 1.635134646 | 0 |

| Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|---:|---:|---:|
| share in Progression-free, year 5 | Standard care | 0.001310957592 | 0.001310957592 | -5.9e-18 |
| share in Progressed, year 5 | Standard care | 0.1185682076 | 0.1185682076 | -2.8e-17 |
| share in Death, year 5 | Standard care | 0.8801208348 | 0.8801208348 | 0 |
| share in Progression-free, year 10 | Standard care | 1.394542685e-07 | 1.394542685e-07 | 3.2e-17 |
| share in Progressed, year 10 | Standard care | 0.009028125359 | 0.009028125359 | -6.6e-17 |
| share in Death, year 10 | Standard care | 0.9909717352 | 0.9909717352 | 0 |
| share in Progression-free, year 5 | New drug | 0.01864460495 | 0.01864460495 | -1e-17 |
| share in Progressed, year 5 | New drug | 0.1850867073 | 0.1850867073 | 0 |
| share in Death, year 5 | New drug | 0.7962686878 | 0.7962686878 | 0 |
| share in Progression-free, year 10 | New drug | 7.702985621e-05 | 7.702985621e-05 | -3.4e-17 |
| share in Progressed, year 10 | New drug | 0.02921188064 | 0.02921188064 | 2.8e-17 |
| share in Death, year 10 | New drug | 0.9707110895 | 0.9707110895 | 0 |

When a curve is above the curve of a later state, for example
extrapolated progression-free survival above overall survival, the
shares are not defined, and the three tools differ. PExEasy lowers the
curve to the later one, so that progression-free survival never exceeds
overall survival. hesim raises the later curve instead and keeps
progression-free survival. heemod keeps both curves and sets the share
in the progressed state to 0, so the shares add up to more than 1. All
three warn. The example’s curves do not cross at the cycle boundaries.

## Spline curves

Royston and Parmar’s flexible parametric models (2002), flexsurv’s
`flexsurvspline()`, make a natural cubic spline of log time the log
cumulative hazard, the log cumulative odds or the probit of the
survival. PExEasy’s
[`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md),
[`surv_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
and
[`surv_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md),
and the `tp_` forms, take the coefficients and the knots of such a fit,
each written as `c(...)`. The package tests compare them with flexsurv’s
`psurvspline()` on the three scales with 0, 1 and 3 internal knots.

Progression-free survival (endpoint 1) and overall survival (endpoint 3)
in hesim’s example data `psm4_exdata` were fitted with
`flexsurvspline()`: on the hazard scale with one internal knot and on
the odds scale with two, the strategy being a covariate, which shifts
gamma0. The partitioned survival model has the three strategies, monthly
cycles over 20 years, a drug cost while progression-free, a cost of care
in each state, and utilities of 0.8 and 0.65. In PExEasy the
coefficients and the knots are parameters, and the curve of the first
new strategy’s progression-free state reads
`surv_spline(time, c(pfs_gamma0 + pfs_new1, pfs_gamma1, pfs_gamma2), c(pfs_k0, pfs_k1, pfs_k2))`.
heemod has the same numbers in `define_surv_spline()`; hesim takes the
fits themselves (`create_PsmCurves()`). The conventions are those of the
previous section.

| Quantity | Strategy |      PExEasy |       heemod | Difference |
|:---------|:---------|-------------:|-------------:|-----------:|
| cost     | SOC      | 9,569.983246 | 9,569.983246 |          0 |
| cost     | New 1    | 23,065.45452 | 23,065.45452 |   -7.3e-12 |
| cost     | New 2    | 28,385.46568 | 28,385.46568 |    1.5e-11 |
| QALYs    | SOC      |  1.788084222 |  1.788084222 |    1.3e-15 |
| QALYs    | New 1    |  2.026940193 |  2.026940193 |   -8.9e-16 |
| QALYs    | New 2    |  2.166212462 |  2.166212462 |          0 |

| Model | Quantity | Strategy | PExEasy | hesim | Difference |
|:---|:---|:---|---:|---:|---:|
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival | cost without discounting | SOC | 10,306.63754 | 10,306.63754 | 9.1e-12 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival | cost without discounting | New 1 | 24,495.69001 | 24,495.69001 | 7.3e-12 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival | cost without discounting | New 2 | 30,167.20605 | 30,167.20605 | -2.2e-11 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival | QALYs without discounting | SOC | 1.915890425 | 1.915890425 | 1.6e-15 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival | QALYs without discounting | New 1 | 2.184603649 | 2.184603649 | 8.9e-16 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival | QALYs without discounting | New 2 | 2.343332433 | 2.343332433 | 2.2e-15 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival, counted at the start of each cycle | cost | SOC | 9,702.253211 | 9,702.253211 | 1.8e-12 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival, counted at the start of each cycle | cost | New 1 | 23,595.62413 | 23,595.62413 | -1.5e-11 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival, counted at the start of each cycle | cost | New 2 | 29,033.17329 | 29,033.17329 | -1.5e-11 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival, counted at the start of each cycle | QALYs | SOC | 1.818893393 | 1.818893393 | -4.4e-16 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival, counted at the start of each cycle | QALYs | New 1 | 2.057403757 | 2.057403757 | -1.3e-15 |
| Spline curves fitted to hesim’s psm4_exdata, partitioned survival, counted at the start of each cycle | QALYs | New 2 | 2.196473894 | 2.196473894 | -8.9e-16 |

The coefficients of a fit are correlated (−0.995 between gamma2 and
gamma3 of overall survival). For the probabilistic analysis they are
normal parameters whose standard errors and correlations come from the
fit’s covariance matrix, `pex_set_covariance(model, vcov(fit))`; hesim
draws them from the same multivariate normal distribution
(`uncertainty = "normal"`). With 2,000 samples each, counted at the
start of each cycle, the summaries agree within four standard errors of
their difference:

| Quantity | Strategy | PExEasy | hesim | Difference | Allowed (4 SE) |
|:---|:---|---:|---:|---:|---:|
| mean cost | SOC | 9,710.416947 | 9,709.942815 | 0.47 | 41 |
| mean cost | New 1 | 23,609.83736 | 23,617.47069 | -7.6 | 82 |
| mean cost | New 2 | 29,076.7094 | 29,048.14812 | 29 | 110 |
| mean QALYs | SOC | 1.820066168 | 1.820756251 | -0.00069 | 0.0066 |
| mean QALYs | New 1 | 2.058521649 | 2.060592725 | -0.0021 | 0.0076 |
| mean QALYs | New 2 | 2.199796472 | 2.195910256 | 0.0039 | 0.0078 |
| SD of the incremental cost | New 1 | 711.4219619 | 704.1237682 | 7.3 | 63 |
| SD of the incremental cost | New 2 | 897.8602368 | 874.5198912 | 23 | 80 |
| SD of the incremental QALYs | New 1 | 0.07695759129 | 0.07564266665 | 0.0013 | 0.0069 |
| SD of the incremental QALYs | New 2 | 0.07706130368 | 0.07859117262 | -0.0015 | 0.0072 |

## Waning effects and curves built cycle by cycle

Two adjustments are routine in survival models: the hazard of death is
kept at or above that of the general population of the same age, and a
treatment’s effect wanes after some years.
[`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) is
WARDEN’s hazard ratio that wanes, to 1 from `start` to
`start + duration`, linearly, linearly on the log scale or at once.
WARDEN’s function takes one time; the formulas’ version takes the values
of all runs and cycles at once. Over a grid of times that has the start
(year 2) and the end (year 5) of the waning on it, for base hazard
ratios of 0.4, 0.8, 1.25 and 2, each of its 132 values is WARDEN’s; the
largest difference is 0. The values for a base hazard ratio of 0.4:

|  Year | linear |  exponential | instant |
|------:|-------:|-------------:|--------:|
|    -1 |    0.4 |          0.4 |     0.4 |
|     0 |    0.4 |          0.4 |     0.4 |
|     1 |    0.4 |          0.4 |     0.4 |
|     2 |    0.4 |          0.4 |     0.4 |
|   2.5 |    0.5 | 0.4659972203 |       1 |
|   3.2 |   0.64 | 0.5770799624 |       1 |
| 4.999 | 0.9998 | 0.9996946164 |       1 |
|     5 |      1 |            1 |       1 |
| 5.001 |      1 |            1 |       1 |
|     7 |      1 |            1 |       1 |
|    40 |      1 |            1 |       1 |

The curves of a partitioned survival model are formulas of the time
alone, so neither adjustment can be written in them directly: the
survival under a floor on the hazard, or under a hazard ratio that
changes over time, is the product of the cycles’ conditional survivals.
`surv_from_tp(p)` builds a curve cycle by cycle from *p*, the
probability of leaving the curve in a cycle, evaluated as the
transitions of a Markov model are: 1 at the start and, at the end of
cycle *t*, (1 − *p*₁) (1 − *p*₂) … (1 − *p*_(*t*)). Three curves were
built in the curve of a two-state model with quarterly cycles and read
at the cycle boundaries:

- a Weibull curve whose hazard falls (shape 0.7, scale 6), for people
  aged 70 whose yearly probability of death at age 70 + *k* is 0.025 ×
  1.1^(*k*),
  `surv_from_tp(max(tp_weibull(time, cycle_length, 0.7, 6), p_gp))`,
  with `p_gp` read from a lookup table and made a quarter’s probability
  with
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md);
  the population’s hazard is the higher from year 14. The reference
  multiplies the survival cycle by cycle in R;
- heemod’s `join()` of a Weibull curve with a hazard ratio of 0.6
  ([`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md))
  and the curve without it, at year 3, against the curve whose hazard
  ratio stops at year 3, read at the middle of each cycle:
  `surv_from_tp(apply_hr(tp_weibull(time, cycle_length, 1.3, 4), waning_hr(0.6, time + cycle_length / 2, 3, 0, "instant")))`;
- heemod’s `add_hazards()` of a Weibull and a Gompertz curve against
  `surv_from_tp()` of the probability of leaving by either,
  `1 - (1 - tp_weibull(...)) * (1 - tp_gompertz(...))`.

| Curve | Compared with | Numbers | Survival at year 10 | Largest relative difference |
|:---|:---|---:|---:|---:|
| Weibull (0.7, 6) with the hazard of a population aged 70 as a floor | The survival multiplied cycle by cycle in R | 30 | 0.239341949 | 1e-16 |
| Weibull (1.3, 4) with a hazard ratio of 0.6 until year 3 (join()) | heemod 1.1.1 | 20 | 0.04900852167 | 1e-16 |
| Weibull (1.3, 4) and Gompertz (0.1, 0.05) hazards added (add_hazards()) | heemod 1.1.1 | 20 | 0.01576289647 | 2e-16 |

Read at the start of each cycle, `time`, the hazard ratio of the second
curve would last a cycle longer, to year 3.25, and heemod’s curve would
not be matched.

## Curves from fitted models

[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
reads a curve fitted with flexsurv and writes PExEasy parameters, with
the standard errors and correlations of the fit, and the formulas of the
curve for each covariate pattern. Each of the eight distributions of
flexsurv’s `flexsurvreg()` and the three scales of `flexsurvspline()`
were fitted to flexsurv’s `bc` data, the recurrence-free survival of 686
women with breast cancer, with the prognostic group (Good, Medium or
Poor) as a covariate. For each fit,
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
wrote the curve of each group,
[`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
added the parameters to a partitioned survival model with a strategy per
group, and the model’s survival at 1, 2, 5 and 10 years was compared
with flexsurv’s `summary(fit, type = "survival")`:

| Curve                                 | Numbers | Largest difference |
|:--------------------------------------|--------:|-------------------:|
| exponential                           |      12 |            5.6e-17 |
| Weibull                               |      12 |            1.1e-16 |
| Weibull (proportional hazards)        |      12 |            1.1e-16 |
| Gompertz                              |      12 |            1.1e-16 |
| log-logistic                          |      12 |            1.1e-16 |
| lognormal                             |      12 |            4.2e-17 |
| gamma                                 |      12 |            1.1e-16 |
| generalized gamma                     |      12 |            5.6e-17 |
| spline, hazard scale, 1 internal knot |      12 |            2.8e-16 |
| spline, odds scale, 2 internal knots  |      12 |            2.2e-16 |
| spline, normal scale, 1 internal knot |      12 |            1.4e-16 |

A covariate acts as in flexsurv: a parameter that flexsurv estimates on
the log scale, such as a Weibull scale, is multiplied by the exponential
of the coefficient (`rfs_scale * exp(rfs_groupPoor)`), and a parameter
estimated as it is, such as the generalised gamma’s mu or a spline’s
gamma0, has the coefficient added (`rfs_mu + rfs_groupPoor`). flexsurv
computes the survival as 1 − F(t), which loses digits where S(t) is
small, beyond these times; the `surv_*()` helpers compute S(t) itself.

The parameters that flexsurv estimates on the log scale are lognormal
with the median at the exponential of the estimate, the others normal,
all with the correlations of the fit’s covariance matrix. The PSA
therefore draws them from the multivariate normal distribution that
flexsurv’s `normboot.flexsurvreg()` draws them from for its confidence
intervals. With 10,000 draws each, of a Weibull curve whose shape also
depends on the group (six parameters) and of the generalised gamma, the
mean and the standard deviation of each group’s survival at 1, 3 and 5
years agree within four standard errors of their difference:

| Curve | Group | Years | Mean, PExEasy | Mean, flexsurv | SD, PExEasy | SD, flexsurv |
|:---|:---|:---|---:|---:|---:|---:|
| Weibull with the group on the shape too | Good | 1 | 0.977342 | 0.977317 | 0.00765148 | 0.00752614 |
|  | Good | 3 | 0.867878 | 0.867729 | 0.0202009 | 0.020213 |
|  | Good | 5 | 0.71466 | 0.714514 | 0.0344746 | 0.03496 |
|  | Medium | 1 | 0.922535 | 0.922229 | 0.0144495 | 0.0143183 |
|  | Medium | 3 | 0.691554 | 0.691187 | 0.0270275 | 0.0270503 |
|  | Medium | 5 | 0.471889 | 0.471855 | 0.0358874 | 0.0366145 |
|  | Poor | 1 | 0.816659 | 0.816473 | 0.0215516 | 0.0215602 |
|  | Poor | 3 | 0.429421 | 0.429373 | 0.0299801 | 0.0303667 |
|  | Poor | 5 | 0.193592 | 0.193703 | 0.0293627 | 0.0292841 |
| generalized gamma | Good | 1 | 0.991371 | 0.991334 | 0.00350254 | 0.00354513 |
|  | Good | 3 | 0.85232 | 0.852144 | 0.021205 | 0.0214625 |
|  | Good | 5 | 0.697329 | 0.69708 | 0.0302297 | 0.0304812 |
|  | Medium | 1 | 0.940546 | 0.940558 | 0.011321 | 0.0113804 |
|  | Medium | 3 | 0.648755 | 0.648792 | 0.0275684 | 0.0276723 |
|  | Medium | 5 | 0.465088 | 0.465077 | 0.0292982 | 0.0294999 |
|  | Poor | 1 | 0.802596 | 0.802134 | 0.0218815 | 0.0218899 |
|  | Poor | 3 | 0.42314 | 0.422501 | 0.0288513 | 0.0291259 |
|  | Poor | 5 | 0.269555 | 0.26902 | 0.030825 | 0.0312141 |

## Cure models

[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
also reads cure models fitted with flexsurvcure’s `flexsurvcure()`
(Amdahl 2025): a mixture model, whose survival is θ + (1 − θ) S(t), and
a non-mixture model, whose survival is θ^(1 − S(t)), where θ is the cure
fraction and S the curve of those not cured. Nine fits to the same `bc`
data, with the cure fraction depending on the prognostic group, cover
both kinds of model, flexsurvcure’s four links (logistic, log(−log),
probit and identity) and eight distributions, with a lognormal curve
whose sdlog also depends on the group and a fit without covariates. Each
group’s curve ran in a partitioned survival model, and its survival at
1, 2, 5, 10 and 25 years was compared with flexsurvcure’s
`summary(fit, type = "survival")`, and its cure fraction with
`summary(fit, type = "link")`, which gives it as a share:

| Model | Numbers | Largest difference |
|:---|---:|---:|
| mixture, Weibull, logistic link | 18 | 5.6e-17 |
| non-mixture, Weibull, logistic link | 18 | 1.1e-16 |
| mixture, exponential, logistic link | 18 | 1.1e-16 |
| mixture, generalized gamma, logistic link | 18 | 3.7e-15 |
| mixture, lognormal with sdlog by group, log(-log) link | 18 | 1.7e-16 |
| non-mixture, Weibull (proportional hazards), log(-log) link | 18 | 1.1e-16 |
| mixture, log-logistic, probit link | 18 | 5.6e-17 |
| non-mixture, Gompertz, probit link | 18 | 1.1e-16 |
| mixture, gamma, identity link, without covariates | 6 | 0 |

The cure fraction is a normal parameter on the scale of the link, as
flexsurvcure estimates it, such as the logit of θ, and the formulas turn
it back into a share with
[`plogis()`](https://rdrr.io/r/stats/Logistic.html), `exp(-exp())` or
[`pnorm()`](https://rdrr.io/r/stats/Normal.html). With 10,000 draws
each, of the mixture Weibull model with the logistic link and of the
lognormal model with the log(−log) link, the mean and the standard
deviation of each group’s survival at 1, 3 and 5 years and of its cure
fraction agree with those of flexsurv’s `normboot.flexsurvreg()` within
four standard errors of their difference:

| Model | Group | Quantity | Mean, PExEasy | Mean, flexsurv | SD, PExEasy | SD, flexsurv |
|:---|:---|:---|---:|---:|---:|---:|
| mixture, Weibull, logistic link | Good | survival at 1 year | 0.953877 | 0.953892 | 0.0070573 | 0.00712275 |
|  | Good | survival at 3 years | 0.815347 | 0.815439 | 0.0229871 | 0.0229655 |
|  | Good | survival at 5 years | 0.725746 | 0.725772 | 0.0333341 | 0.0332749 |
|  | Good | cure fraction | 0.671807 | 0.671481 | 0.0435224 | 0.0438659 |
|  | Medium | survival at 1 year | 0.912692 | 0.912715 | 0.0101514 | 0.0103623 |
|  | Medium | survival at 3 years | 0.650452 | 0.65062 | 0.0264737 | 0.0266161 |
|  | Medium | survival at 5 years | 0.480873 | 0.480938 | 0.036166 | 0.0361035 |
|  | Medium | cure fraction | 0.378861 | 0.378316 | 0.0531849 | 0.0536129 |
|  | Poor | survival at 1 year | 0.872549 | 0.872406 | 0.0161222 | 0.0159872 |
|  | Poor | survival at 3 years | 0.490053 | 0.489507 | 0.0433799 | 0.04195 |
|  | Poor | survival at 5 years | 0.242105 | 0.241025 | 0.0648927 | 0.062574 |
|  | Poor | cure fraction | 0.0922407 | 0.0901243 | 0.0947562 | 0.0925405 |
| mixture, lognormal with sdlog by group, log(-log) link | Good | survival at 1 year | 0.989915 | 0.989839 | 0.00522467 | 0.00523694 |
|  | Good | survival at 3 years | 0.816558 | 0.816257 | 0.02309 | 0.0232715 |
|  | Good | survival at 5 years | 0.718075 | 0.717891 | 0.0339955 | 0.0340547 |
|  | Good | cure fraction | 0.674345 | 0.674247 | 0.0419345 | 0.0413518 |
|  | Medium | survival at 1 year | 0.932976 | 0.933143 | 0.0138202 | 0.0136055 |
|  | Medium | survival at 3 years | 0.636229 | 0.636439 | 0.0262074 | 0.0264828 |
|  | Medium | survival at 5 years | 0.481306 | 0.481657 | 0.035909 | 0.0361895 |
|  | Medium | cure fraction | 0.330382 | 0.331301 | 0.0530244 | 0.0536672 |
|  | Poor | survival at 1 year | 0.912741 | 0.914075 | 0.0750622 | 0.0750228 |
|  | Poor | survival at 3 years | 0.69531 | 0.69944 | 0.259175 | 0.259422 |
|  | Poor | survival at 5 years | 0.585998 | 0.591549 | 0.351896 | 0.352301 |
|  | Poor | cure fraction | 0.430657 | 0.438678 | 0.483215 | 0.483454 |

## Curves from published parameters

[`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
makes a curve from a distribution and the values of its parameters, as a
publication gives them, with the covariance matrix of the estimates for
the probabilistic analysis. Each of the eight distributions of
`flexsurvreg()`, the three scales of `flexsurvspline()` and three of
flexsurvcure’s cure models (mixture and non-mixture, with the logistic,
log(−log) and identity links) were fitted to the `bc` data in months,
without covariates, and
[`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
made a curve from each fit’s parameters on their own scale (`fit$res`),
its knots and its covariance matrix (`vcov(fit)`), in months. In a
partitioned survival model in years, each curve’s survival at 1, 2, 5
and 10 years (and 25 for the cure models) was compared with flexsurv’s
`summary(fit, type = "survival")` at those times in months, and each
parameter’s estimate on flexsurv’s scale, standard error and
correlations with the fit’s, as the probabilistic analysis draws from
them; for the cure models, also the cure fraction, with
`summary(fit, type = "link")`:

| Curve                                       | Numbers | Largest difference |
|:--------------------------------------------|--------:|-------------------:|
| exponential                                 |       6 |            5.6e-17 |
| Weibull                                     |       9 |            5.6e-17 |
| Weibull (proportional hazards)              |       9 |            1.1e-16 |
| Gompertz                                    |       9 |            5.6e-17 |
| log-logistic                                |       9 |            1.1e-16 |
| lognormal                                   |       9 |            5.6e-17 |
| gamma                                       |       9 |            1.1e-16 |
| generalized gamma                           |      13 |            5.6e-17 |
| spline, hazard scale, 1 internal knot       |      13 |            5.6e-17 |
| spline, odds scale, 2 internal knots        |      18 |            5.6e-17 |
| spline, normal scale, 1 internal knot       |      13 |            5.6e-17 |
| mixture cure, Weibull, logistic link        |      15 |            1.7e-16 |
| non-mixture cure, lognormal, log(-log) link |      15 |            1.1e-16 |
| mixture cure, gamma, identity link          |      15 |            1.1e-16 |

## Curves fitted to data

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
fits the exponential, Weibull, Gompertz, log-logistic, lognormal, gamma
and generalised gamma distributions to individual patient data by
maximum likelihood, in base R, so that the web version can fit curves
too. Each distribution was fitted to flexsurv’s `bc` data with the
prognostic group as a covariate, and to survival’s `veteran` data, the
survival in days of 137 patients with advanced lung cancer (Kalbfleisch
and Prentice 1980), as one curve. flexsurv’s `flexsurvreg()` fitted the
same curves with a tight tolerance (`reltol = 1e-15`): at its default
tolerance it stops the Gompertz and the generalised gamma up to 4e-4
from the maximum. The estimates are compared on the scale on which they
are estimated, such as the log of a Weibull scale, and the standard
errors relative to flexsurv’s:

| Data | Curve | Parameters | Estimates, largest difference | Standard errors, largest relative difference | Log-likelihood, PExEasy minus flexsurv |
|:---|:---|---:|---:|---:|---:|
| bc, by group | exponential | 3 | 1e-11 | 1.7e-9 | 0 |
|  | Weibull | 4 | 2.9e-9 | 4.1e-9 | -1.1e-13 |
|  | Gompertz | 4 | 4.4e-9 | 8.2e-9 | 0 |
|  | log-logistic | 4 | 1.2e-11 | 1.2e-7 | 0 |
|  | lognormal | 4 | 3e-9 | 6.2e-7 | 0 |
|  | gamma | 4 | 3.9e-6 | 1.5e-6 | 5e-10 |
|  | generalised gamma | 5 | 2e-6 | 2.2e-6 | 6.7e-11 |
| veteran, in days | exponential | 1 | 1.9e-11 | 6.8e-11 | 0 |
|  | Weibull | 2 | 8.1e-10 | 1.6e-9 | 1.1e-13 |
|  | Gompertz | 2 | 7.3e-11 | 1.8e-8 | 0 |
|  | log-logistic | 2 | 4.3e-10 | 7.6e-8 | 0 |
|  | lognormal | 2 | 5.4e-9 | 6.6e-7 | -1.1e-13 |
|  | gamma | 2 | 8e-7 | 5.3e-7 | 1.6e-11 |
|  | generalised gamma | 3 | 3e-7 | 6.9e-7 | 9.5e-12 |

Two optimisers stop near the same maximum, so their estimates can differ
in digits that the log-likelihood barely tells apart: where they differ
most, for the gamma on the bc data by group (by 3.9e-6), PExEasy’s
log-likelihood is the higher, by 5e-10. The standard errors come from
the curvature of the log-likelihood at its maximum, which PExEasy
computes by finite differences with a step scaled to each parameter: the
Gompertz shape per day has a standard error near 6e-4, and a fixed step
of 1e-3 gave standard errors up to 0.8% off. The Kaplan-Meier curve that
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws under the
fitted curves agrees with survival’s `survfit()` at each of the 97 event
times of the veteran data (largest difference 2.2e-16).

The hazards that
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws with
`type = "hazard"` agree with flexsurv’s hazard functions, `hexp()` to
`hgengamma()`, at the parameters of each curve: the 545 hazards of the
seven distributions at five times, for each group of the `bc` data and
for the `veteran` data (largest relative difference 1e-15). The data’s
hazard drawn with them, the events divided by the time at risk in
intervals with equal numbers of events, agrees with the events and the
time at risk that survival’s `pyears()` counts over the same intervals
(70 numbers, largest relative difference 3e-15).

## Cure curves fitted to data

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
with `cure = "mixture"` or `cure = "non_mixture"` fits the same seven
distributions as cure models with a logistic link, again by maximum
likelihood in base R. Both kinds of each distribution were fitted to
four sets of data: `bc` by prognostic group; survival’s `colon` data,
the deaths among 929 patients of a trial of adjuvant chemotherapy for
colon cancer (Moertel et al. 1990), in years, by treatment; 400 people
simulated in days, 30% of them cured and the others with a Weibull
curve; and `veteran`, as one curve. A group changes the cure fraction
and the location parameter, as in `flexsurvcure()` with the group in the
formula and, through `anc`, on the location parameter. flexsurvcure
fitted each model with a tight tolerance (`reltol = 1e-14`), from its
own start and from PExEasy’s estimates, and the fit with the higher
log-likelihood is the reference: from its own start, flexsurvcure stops
some fits at a lower maximum, such as the Gompertz curves on the
simulated data. flexsurvcure’s own standard errors come from a Hessian
by finite differences with steps of 0.001, too coarse for a Gompertz
shape per day, which is about 0.001 itself and whose standard error they
put up to 43% too low; the reference standard errors are those of the
Hessian of flexsurvcure’s log-likelihood, from its own density and
survival functions, by numDeriv’s Richardson extrapolation (Gilbert and
Varadhan 2019) at flexsurvcure’s estimates:

| Data | Curve | Parameters | Estimates, largest difference | Standard errors, largest relative difference | Log-likelihood, PExEasy minus flexsurvcure |
|:---|:---|---:|---:|---:|---:|
| bc, by group | mixture cure, Weibull | 7 | 6.3e-9 | 1.3e-8 | 0 |
|  | mixture cure, Gompertz | 7 | 1.1e-8 | 1.8e-7 | 0 |
|  | mixture cure, log-logistic | 7 | 4.6e-9 | 5.2e-8 | 0 |
|  | mixture cure, lognormal | 7 | 1.1e-8 | 9.4e-8 | 0 |
|  | mixture cure, gamma | 7 | 4.2e-9 | 3.5e-8 | -1.1e-13 |
|  | non-mixture cure, Weibull | 7 | 7.1e-9 | 1.3e-8 | 0 |
|  | non-mixture cure, Gompertz | 7 | 4e-9 | 6.8e-8 | 1.1e-13 |
|  | non-mixture cure, log-logistic | 7 | 2.7e-10 | 4.9e-8 | -1.1e-13 |
|  | non-mixture cure, lognormal | 7 | 4.1e-9 | 3.3e-8 | 0 |
|  | non-mixture cure, gamma | 7 | 5.7e-9 | 7.4e-9 | 0 |
| colon, by treatment | mixture cure, exponential | 6 | 2.4e-8 | 8.8e-8 | 2.3e-13 |
|  | mixture cure, Weibull | 7 | 1e-8 | 6.2e-8 | 0 |
|  | mixture cure, Gompertz | 7 | 3.7e-9 | 1.3e-7 | 0 |
|  | mixture cure, log-logistic | 7 | 2.3e-8 | 3.2e-8 | 2.3e-13 |
|  | mixture cure, lognormal | 7 | 1.3e-8 | 8.3e-8 | 0 |
|  | mixture cure, gamma | 7 | 1.7e-8 | 7.5e-8 | -2.3e-13 |
|  | mixture cure, generalised gamma | 8 | 7.6e-9 | 7.9e-8 | 2.3e-13 |
|  | non-mixture cure, exponential | 6 | 1.2e-8 | 2.4e-7 | 0 |
|  | non-mixture cure, Weibull | 7 | 7.5e-9 | 8.4e-8 | 0 |
|  | non-mixture cure, Gompertz | 7 | 3.6e-9 | 2.6e-8 | 0 |
|  | non-mixture cure, log-logistic | 7 | 7e-9 | 4.2e-8 | 0 |
|  | non-mixture cure, lognormal | 7 | 4.4e-9 | 1.7e-8 | 0 |
|  | non-mixture cure, gamma | 7 | 9.1e-10 | 1.1e-7 | -2.3e-13 |
|  | non-mixture cure, generalised gamma | 8 | 2.2e-9 | 2.1e-7 | -2.3e-13 |
| simulated, in days | mixture cure, exponential | 2 | 9.7e-9 | 2.3e-8 | 0 |
|  | mixture cure, Weibull | 3 | 6.9e-9 | 2.4e-8 | 0 |
|  | mixture cure, Gompertz | 3 | 3.4e-14 | 2.2e-8 | 0 |
|  | mixture cure, log-logistic | 3 | 1.3e-8 | 6.6e-8 | 0 |
|  | mixture cure, lognormal | 3 | 6.4e-9 | 5.9e-8 | 0 |
|  | mixture cure, gamma | 3 | 8.5e-9 | 1.2e-8 | 2.3e-13 |
|  | mixture cure, generalised gamma | 4 | 2.9e-10 | 2.8e-8 | -2.3e-13 |
|  | non-mixture cure, exponential | 2 | 3.6e-9 | 9e-10 | 0 |
|  | non-mixture cure, Weibull | 3 | 5.2e-9 | 2.4e-8 | 0 |
|  | non-mixture cure, Gompertz | 3 | 2.9e-14 | 7.3e-8 | 0 |
|  | non-mixture cure, log-logistic | 3 | 7e-10 | 2.5e-8 | 0 |
|  | non-mixture cure, lognormal | 3 | 1.1e-8 | 7.3e-9 | 0 |
|  | non-mixture cure, gamma | 3 | 1.1e-8 | 4e-9 | 0 |
|  | non-mixture cure, generalised gamma | 4 | 8.4e-9 | 6.8e-8 | 0 |
| veteran, in days | non-mixture cure, exponential | 2 | 1.1e-8 | 6.5e-8 | 0 |
|  | non-mixture cure, Weibull | 3 | 4.8e-9 | 1.3e-7 | 0 |
|  | non-mixture cure, gamma | 3 | 7.8e-9 | 3.5e-7 | 1.1e-13 |

Where the likelihood keeps rising as a cure fraction falls towards 0,
the maximum lies on the edge of the model, at a cure fraction of 0,
where the estimate and its standard error are not reliable. PExEasy
lists a fit as not converged when its best values have a cure fraction
below 0.0001, naming the groups whose cure fraction falls, and stops it
once a cure fraction falls below 1e-8. Here 15 fits stop: on `bc`, the
exponential and the generalised gamma of both kinds, and on `veteran`
all seven mixture curves and four of the non-mixture ones.
flexsurvcure’s fits of the same models from its own start end with the
smallest cure fraction within 0.001 of 0 (the non-mixture exponential on
`bc` at flexsurvcure’s default tolerance: with `reltol = 1e-14` its
optimiser stops with an error, a non-finite finite-difference value):

| Data | Curve | Group | flexsurvcure’s smallest cure fraction |
|:---|:---|:---|---:|
| bc, by group | mixture cure, exponential | Poor | 2.5e-8 |
|  | mixture cure, generalised gamma | Poor | 6.2e-7 |
|  | non-mixture cure, exponential | Poor | 3.2e-39 |
|  | non-mixture cure, generalised gamma | Poor | 2.7e-31 |
| veteran, in days | mixture cure, exponential |  | 2.6e-8 |
|  | mixture cure, Weibull |  | 5.3e-8 |
|  | mixture cure, Gompertz |  | 0.00026 |
|  | mixture cure, log-logistic |  | 7.4e-8 |
|  | mixture cure, lognormal |  | 5.6e-8 |
|  | mixture cure, gamma |  | 2.9e-8 |
|  | mixture cure, generalised gamma |  | 4.8e-8 |
|  | non-mixture cure, Gompertz |  | 0.00014 |
|  | non-mixture cure, log-logistic |  | 4.6e-6 |
|  | non-mixture cure, lognormal |  | 1.6e-39 |
|  | non-mixture cure, generalised gamma |  | 2.9e-66 |

## Spline curves fitted to data

[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
also fits Royston-Parmar spline curves (Royston and Parmar 2002) with 1
to 5 internal knots, on the hazard, odds and normal scales, by maximum
likelihood in base R. Each scale with 1, 2 and 3 knots was fitted to
four sets of data: `bc` by prognostic group; `veteran`, as one curve, in
days; the deaths in `colon` by treatment, in years; and survival’s
`lung` data, the survival in days of 228 patients with advanced lung
cancer (Loprinzi et al. 1994), by sex. A group has a coefficient on
gamma0, as in `flexsurvspline()` with the group in the formula.
flexsurvspline fitted each curve with a tight tolerance
(`reltol = 1e-14`), from its own start and from PExEasy’s estimates, and
the fit with the higher log-likelihood is the reference: from its own
start, it stops short of the maximum on the normal scale. The knots, on
log time, are compared with flexsurvspline’s. On the hazard and odds
scales, the reference standard errors are those of flexsurv’s analytic
Hessian, inverted as it is: the standard errors flexsurv reports have
passed through Matrix’s `nearPD()`, which raises the eigenvalues of the
covariance below 1e-6 of the largest, and so moves those of the
`veteran` curve with 3 knots on the hazard scale by 1.1e-5. On the
normal scale flexsurv has no analytic Hessian, and its Hessian by finite
differences puts the standard errors up to 0.4% off; the reference
standard errors are those of the Hessian of flexsurv’s log-likelihood,
from `dsurvspline()` and `psurvspline()`, by numDeriv in coordinates
scaled by flexsurv’s own covariance, in which every direction has a
curvature near 1 (so taken, they agree within 3.2e-9 with flexsurv’s
analytic Hessian on eight curves on the hazard and odds scales):

| Data | Curve | Parameters | Knots, largest difference | Estimates, largest difference | Standard errors, largest relative difference | Log-likelihood, PExEasy minus flexsurv |
|:---|:---|---:|---:|---:|---:|---:|
| bc, by group | spline, hazard scale, 1 internal knot | 5 | 0 | 4.8e-10 | 1.9e-9 | -1.1e-13 |
|  | spline, hazard scale, 2 internal knots | 6 | 0 | 2.4e-10 | 2.1e-9 | -1.1e-13 |
|  | spline, hazard scale, 3 internal knots | 7 | 0 | 5.6e-9 | 1.6e-9 | 0 |
|  | spline, odds scale, 1 internal knot | 5 | 0 | 2.5e-13 | 6.1e-13 | 0 |
|  | spline, odds scale, 2 internal knots | 6 | 0 | 6.5e-10 | 2.7e-9 | 0 |
|  | spline, odds scale, 3 internal knots | 7 | 0 | 9.9e-13 | 9.9e-12 | 1.1e-13 |
|  | spline, normal scale, 1 internal knot | 5 | 0 | 3.8e-10 | 9.1e-10 | 0 |
|  | spline, normal scale, 2 internal knots | 6 | 0 | 4.1e-10 | 3.1e-9 | -1.1e-13 |
|  | spline, normal scale, 3 internal knots | 7 | 0 | 4.4e-10 | 5.9e-9 | -1.1e-13 |
| veteran, in days | spline, hazard scale, 1 internal knot | 3 | 0 | 5.2e-12 | 3.9e-11 | 0 |
|  | spline, hazard scale, 2 internal knots | 4 | 0 | 7.4e-8 | 1.2e-8 | 0 |
|  | spline, hazard scale, 3 internal knots | 5 | 0 | 3.1e-8 | 1e-8 | 1.1e-13 |
|  | spline, odds scale, 1 internal knot | 3 | 0 | 6.6e-14 | 8.2e-13 | 0 |
|  | spline, odds scale, 2 internal knots | 4 | 0 | 2e-12 | 4.7e-11 | 1.1e-13 |
|  | spline, odds scale, 3 internal knots | 5 | 0 | 2.9e-9 | 4.3e-9 | 1.1e-13 |
|  | spline, normal scale, 1 internal knot | 3 | 0 | 1.5e-10 | 1.9e-9 | 0 |
|  | spline, normal scale, 2 internal knots | 4 | 0 | 2e-10 | 5.2e-9 | 0 |
|  | spline, normal scale, 3 internal knots | 5 | 0 | 2.2e-10 | 1.1e-8 | 0 |
| colon, by treatment | spline, hazard scale, 1 internal knot | 5 | 0 | 1.9e-8 | 1.1e-8 | 2.3e-13 |
|  | spline, hazard scale, 2 internal knots | 6 | 0 | 1.8e-10 | 3.4e-9 | 0 |
|  | spline, hazard scale, 3 internal knots | 7 | 0 | 1.8e-8 | 4e-9 | 0 |
|  | spline, odds scale, 1 internal knot | 5 | 0 | 3.1e-10 | 1.2e-9 | -2.3e-13 |
|  | spline, odds scale, 2 internal knots | 6 | 0 | 2.2e-10 | 3.2e-9 | 2.3e-13 |
|  | spline, odds scale, 3 internal knots | 7 | 0 | 2.9e-8 | 1.1e-8 | 0 |
|  | spline, normal scale, 1 internal knot | 5 | 0 | 3.1e-10 | 3.2e-9 | 0 |
|  | spline, normal scale, 2 internal knots | 6 | 0 | 5.9e-12 | 1.1e-9 | -2.3e-13 |
|  | spline, normal scale, 3 internal knots | 7 | 0 | 1.7e-10 | 6.6e-9 | 0 |
| lung, by sex | spline, hazard scale, 1 internal knot | 4 | 0 | 7.1e-13 | 8.9e-12 | 2.3e-13 |
|  | spline, hazard scale, 2 internal knots | 5 | 0 | 6.4e-8 | 1.4e-8 | 0 |
|  | spline, hazard scale, 3 internal knots | 6 | 0 | 5.9e-8 | 1.1e-8 | 0 |
|  | spline, odds scale, 1 internal knot | 4 | 0 | 7.4e-8 | 1.4e-8 | -2.3e-13 |
|  | spline, odds scale, 2 internal knots | 5 | 0 | 7.1e-13 | 5.5e-12 | 0 |
|  | spline, odds scale, 3 internal knots | 6 | 0 | 2.1e-12 | 3.5e-11 | 0 |
|  | spline, normal scale, 1 internal knot | 4 | 0 | 1.6e-10 | 2.3e-9 | -2.3e-13 |
|  | spline, normal scale, 2 internal knots | 5 | 0 | 1.3e-9 | 1.1e-8 | 0 |
|  | spline, normal scale, 3 internal knots | 6 | 0 | 3.3e-10 | 5.5e-9 | 0 |

PExEasy’s estimates are those of the maximum: each spline’s
log-likelihood has at most one maximum, which its exact gradient and
Hessian locate, and no fit here has a lower log-likelihood than
flexsurvspline’s by more than 2.3e-13. The hazards that
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws for these
curves agree with flexsurv’s `hsurvspline()` at the parameters of each
curve: 405 hazards at five times, for each group (largest relative
difference 1e-15).

## flexsurv’s vignettes

flexsurv 2.4.0 has five vignettes: its user guide (Jackson 2016),
“Supplementary examples of using flexsurv”, “Multi-state modelling with
flexsurv”, “Calculating standardized survival measures in flexsurv” and
a reference of its distributions, which computes nothing. The check
repeats, on the same data, what PExEasy can compute of the other four.

A number that depends on the cycles, such as a median, a restricted mean
or the share of a cohort in a state, is PExEasy’s with cycles of length
*h*/2, and it is allowed twice its change from cycles of length *h*,
plus the reference’s own error where it has one. If the error is of
order *p* of at least 1 in the cycle length, that change is 2^(*p*) − 1
times the error with the shorter cycles, so the allowance is at least
twice that error. A median, read off the curve by straight lines between
the ends of cycles, has an error of order 2 that depends on where the
median falls in its cycle, and the change from halving the cycles is
again at least the error with the shorter cycles, wherever it falls.

### The user guide

The guide fits seven models to `bc`, the recurrence-free survival of 686
women with breast cancer, by prognostic group: a Weibull (fs1), a
generalised gamma (fs2), the same with the group also on sigma (fs3), a
spline on the odds scale with one internal knot (sp1), the same with the
group also on gamma1 (sp2), a spline on the hazard scale with one knot
(sp3) and the same with the group also on gamma1 and gamma2 (sp4). Of
its table of their −2 log-likelihoods, numbers of parameters and AICs,
the four models with the group on the location only are those that
[`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
fits itself, and its fits have the same numbers of parameters and
log-likelihoods at least as high:

| Model | Parameters | -2 log-likelihood, PExEasy | -2 log-likelihood, flexsurv | AIC, PExEasy | AIC, flexsurv | Difference |
|:---|---:|---:|---:|---:|---:|---:|
| Weibull (fs1) | 4 | 1,623.883813 | 1,623.883813 | 1,631.883813 | 1,631.883813 | 2.3e-13 |
| Generalized gamma (fs2) | 5 | 1,575.136683 | 1,575.136699 | 1,585.136683 | 1,585.136699 | -1.6e-5 |
| Spline (sp1) | 5 | 1,577.963804 | 1,577.963804 | 1,587.963804 | 1,587.963804 | -2.5e-10 |
| Spline (sp3) | 5 | 1,585.727596 | 1,585.727596 | 1,595.727596 | 1,595.727596 | -1.3e-8 |

flexsurv’s −2 log-likelihood of fs2 is 1.6e-5 above PExEasy’s, as its
optimiser stops short of the maximum at its default tolerance, so each
−2 log-likelihood and AIC is allowed 1e-4 (the guide prints them to one
decimal).

[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
reads all seven fits. Curves like fs1, fs2, sp1 and sp3 are compared in
*Curves from fitted models*; in fs3, sp2 and sp4 the group also changes
an ancillary parameter, whose coefficients the formulas add to it as
flexsurv does. These three and sp1 each have the fit’s number of
parameters, and their survival in each group at 1, 2, 5 and 10 years, in
a partitioned survival model with yearly cycles, is flexsurv’s
(`summary(fit, type = "survival")`):

| Curve | The group changes | Parameters | Survival values | Largest difference |
|:---|:---|---:|---:|---:|
| Generalized gamma (fs3) | mu, sigma | 7 | 12 | 8.9e-16 |
| Spline (sp1) | gamma0 | 5 | 12 | 1.7e-16 |
| Spline (sp2) | gamma0, gamma1 | 7 | 12 | 1.7e-16 |
| Spline (sp4) | gamma0, gamma1, gamma2 | 9 | 12 | 3.6e-16 |

The guide then computes sp1’s 5-year survival of the baseline group,
Good, as `1 - psurvspline(5, gamma = gamma, knots = sp1$knots)`. sp1 is
a spline on the odds scale, but `psurvspline()` takes the hazard scale
unless given `scale = "odds"`, so this gives 0.690, the survival of
another curve, rather than the 0.729 of
[`summary()`](https://rdrr.io/r/base/summary.html). With the scale given
it gives 0.7291313949, PExEasy’s survival (difference -1.1e-16).

The guide’s medians of fs1 by group, from
`summary(fs1, fn = median.weibull, t = 1)`, are compared with
[`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
of a partitioned survival model over 20 years, which reads the median
off the curve by straight lines between the ends of cycles, here of
1/104 year:

| Group  |     PExEasy |    flexsurv | Difference | Allowed |
|:-------|------------:|------------:|-----------:|--------:|
| Good   | 8.757939561 | 8.757939561 |   -1.6e-14 |  8.8e-9 |
| Medium | 4.741585158 | 4.741585158 |          0 |  4.7e-9 |
| Poor   | 2.605818797 | 2.605818797 |   -1.9e-13 |  2.6e-9 |

### The supplementary examples

The supplementary examples fit the guide’s fs3 again, as their fs2, and
print its medians and its restricted means to 100 years by group
(`summary(type = "median")` and `summary(type = "rmst", t = 100)`).
[`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
gives them from a partitioned survival model over 100 years with cycles
of 1/24 year, the mean by the trapezoid rule. flexsurv works out a
restricted mean with R’s
[`integrate()`](https://rdrr.io/r/stats/integrate.html) at its default
tolerance, so each is also allowed the error that
[`integrate()`](https://rdrr.io/r/stats/integrate.html) reports for it:

| Group | Quantity | PExEasy | flexsurv | Difference | Allowed |
|:---|:---|---:|---:|---:|---:|
| Good | Median (years) | 9.736554629 | 9.736554629 | 8.9e-15 | 9.7e-9 |
| Medium | Median (years) | 4.71778573 | 4.71778573 | 1.1e-14 | 4.7e-9 |
| Poor | Median (years) | 2.280327572 | 2.280327572 | 6.6e-14 | 2.3e-9 |
| Good | Restricted mean to 100 years | 21.5010201 | 21.50102004 | 6.5e-8 | 0.0013 |
| Medium | Restricted mean to 100 years | 12.00024848 | 12.00025106 | -2.6e-6 | 0.0014 |
| Poor | Restricted mean to 100 years | 5.539196202 | 5.539196249 | -4.7e-8 | 0.00028 |

### Multi-state models

The multi-state vignette fits `bosms3`, the times to bronchiolitis
obliterans syndrome (BOS) and to death of people who had lung
transplants, with three states: No BOS, BOS and Death. In a Markov
cohort of PExEasy, the curve of a transition gives the probability of
moving in a cycle if it were the only way out of the state, as
[`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
writes it. No BOS has two ways out, to BOS and to Death, with such
probabilities *p*₁ and *p*₂. The probability of leaving it in a cycle is
1 − (1 − *p*₁)(1 − *p*₂), and the check shares it between the two in
proportion to their cumulative hazards in the cycle, *H*_(*k*) = −log(1
− *p*_(*k*)), with `H1` and `H2` as calculations:

    No BOS to BOS:    (1 - (1 - p1) * (1 - p2)) * H1 / (H1 + H2)
    No BOS to Death:  (1 - (1 - p1) * (1 - p2)) * H2 / (H1 + H2)

These are `competing_prob(p1, p2)` and `competing_prob(p2, p1)` in
formulas (see *Two or more ways out of a state*), and they are exact if
the hazards are constant within the cycle. A cohort moves each person
once a cycle at most, though, so people who reach BOS and die in the
same cycle stay in BOS until the next: the share in BOS has an error of
the order of the cycle length, while that in No BOS is exact.

For the clock-forward Weibull model `cfwei`, one fit with the transition
as a covariate of the scale and the shape, the vignette gives the shares
in each state 5 and 10 years after starting in No BOS or in BOS, from
`pmatrix.fs()`. That solves the Kolmogorov forward equations with
deSolve’s `lsoda()` at its default tolerances, and each value is allowed
1e-5 for it. The cohort runs for 10 years with cycles of 1/104 year:

| Start  | State  | Years |       PExEasy |      flexsurv | Difference | Allowed |
|:-------|:-------|:------|--------------:|--------------:|-----------:|--------:|
| No BOS | No BOS | 5     |  0.3042206409 |  0.3042199143 |     7.3e-7 |    1e-5 |
|        | No BOS | 10    | 0.09117037545 | 0.09117016323 |     2.1e-7 |    1e-5 |
|        | BOS    | 5     |  0.2524737857 |  0.2521695792 |       3e-4 | 0.00062 |
|        | BOS    | 10    |  0.1206331406 |  0.1204793579 |    0.00015 | 0.00032 |
|        | Death  | 5     |  0.4433055734 |  0.4436105065 |      -3e-4 | 0.00062 |
|        | Death  | 10    |  0.7881964839 |  0.7883504789 |   -0.00015 | 0.00032 |
| BOS    | No BOS | 5     |             0 |             0 |          0 |    1e-5 |
|        | No BOS | 10    |             0 |             0 |          0 |    1e-5 |
|        | BOS    | 5     |  0.2804166107 |  0.2804170903 |    -4.8e-7 |    1e-5 |
|        | BOS    | 10    | 0.06903833158 | 0.06903846189 |    -1.3e-7 |    1e-5 |
|        | Death  | 5     |  0.7195833893 |  0.7195829097 |     4.8e-7 |    1e-5 |
|        | Death  | 10    |  0.9309616684 |  0.9309615381 |     1.3e-7 |    1e-5 |

The vignette then makes BOS absorbing, to find the shares of people in
No BOS who ever reach BOS and Death, from two Weibull and two
exponential fits, with `pmatrix.fs(t = 100000)`; for the exponential
fits the share that reaches BOS is also rate12 / (rate12 + rate13). The
cohort runs for 200 years with cycles of 1/24 year, and the share still
in No BOS at the end is allowed too:

| Fits | Share that ever reaches | Reference | PExEasy | Reference value | Difference | Allowed |
|:---|:---|:---|---:|---:|---:|---:|
| Weibull | BOS | pmatrix.fs() | 0.7177331295 | 0.717736575 | -3.4e-6 | 2.7e-5 |
| Weibull | Death | pmatrix.fs() | 0.2822668705 | 0.282263425 | 3.4e-6 | 2.7e-5 |
| Exponential | BOS | pmatrix.fs() | 0.7803030303 | 0.7803030303 | 0 | 1e-5 |
| Exponential | Death | pmatrix.fs() | 0.2196969697 | 0.2196969697 | -5.6e-15 | 1e-5 |
| Exponential | BOS | rate12 / (rate12 + rate13) | 0.7803030303 | 0.7803030303 | -2.2e-16 | 1e-9 |

The clock-reset Weibull model `crwei` counts the time to death after BOS
from the time of BOS, which PExEasy’s formulas read as the time in the
state (`pex_survival_fit(crwei, clock = "time_in_state")`). flexsurv
simulates such models (`pmatrix.simfs()`, which the vignette does not
run); here the reference is exact, from flexsurv’s hazards and survival
of each transition at the fit’s estimates. Starting in No BOS, the share
in No BOS at time *t* is *S*₁(*t*) *S*₂(*t*), and that in BOS is the
integral over the time *u* of BOS of *h*₁(*u*) *S*₁(*u*) *S*₂(*u*)
*S*₃(*t* − *u*), which
[`integrate()`](https://rdrr.io/r/stats/integrate.html) gives to a
relative tolerance of 1e-10 and whose reported error is allowed too;
starting in BOS, the share in BOS is *S*₃(*t*). The cohort runs for 10
years with cycles of 1/104 year:

| Start  | State  | Years |       PExEasy |         Exact | Difference | Allowed |
|:-------|:-------|:------|--------------:|--------------:|-----------:|--------:|
| No BOS | No BOS | 5     |  0.3042163997 |  0.3042163997 |   -2.3e-15 |    1e-9 |
|        | No BOS | 10    | 0.09116665899 | 0.09116665899 |   -5.1e-15 |    1e-9 |
|        | BOS    | 5     |  0.2561407072 |  0.2557908335 |    0.00035 |    7e-4 |
|        | BOS    | 10    |  0.1109531562 |  0.1107834488 |    0.00017 | 0.00034 |
|        | Death  | 5     |  0.4396428931 |  0.4399927668 |   -0.00035 |    7e-4 |
|        | Death  | 10    |  0.7978801849 |  0.7980498922 |   -0.00017 | 0.00034 |
| BOS    | No BOS | 5     |             0 |             0 |          0 |    1e-9 |
|        | No BOS | 10    |             0 |             0 |          0 |    1e-9 |
|        | BOS    | 5     |  0.2448957607 |  0.2448957607 |   -2.4e-15 |    1e-9 |
|        | BOS    | 10    | 0.03875103037 | 0.03875103037 |   -3.6e-15 |    1e-9 |
|        | Death  | 5     |  0.7551042393 |  0.7551042393 |    3.3e-15 |    1e-9 |
|        | Death  | 10    |  0.9612489696 |  0.9612489696 |    4.8e-15 |    1e-9 |

### Standardised survival

The standardised survival vignette fits `model.weibull.sep`, a Weibull
with proportional hazards (`"weibullPH"`) by `group2`, Good against
Medium or Poor, with the group on the shape too, and shows
`standsurv()`’s survival, hazard and restricted means for each group.
With `group2` the only covariate, the curve standardised at a group is
that group’s curve, so PExEasy’s survival at 1 to 7 years in a
partitioned survival model is `standsurv()`’s (14 values, the largest
difference 5.6e-17). The restricted means are the model’s undiscounted
life years at each horizon with a utility of 1
([`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)),
with cycles of 1/104 year:

| Group       | Years |      PExEasy |     flexsurv | Difference | Allowed |
|:------------|:------|-------------:|-------------:|-----------:|--------:|
| Good        | 1     | 0.9919152539 | 0.9919155309 |    -2.8e-7 |  1.7e-6 |
|             | 2     |  1.948708856 |  1.948709282 |    -4.3e-7 |  2.5e-6 |
|             | 3     |  2.850682296 |  2.850682821 |    -5.2e-7 |  3.1e-6 |
|             | 4     |  3.684835454 |   3.68483604 |    -5.9e-7 |  3.5e-6 |
|             | 5     |  4.443132992 |  4.443133608 |    -6.2e-7 |  3.7e-6 |
|             | 6     |  5.121635496 |  5.121636117 |    -6.2e-7 |  3.7e-6 |
|             | 7     |  5.719779506 |  5.719780111 |    -6.1e-7 |  3.6e-6 |
| Medium/Poor | 1     | 0.9415077565 | 0.9415087736 |      -1e-6 |  5.8e-6 |
|             | 2     |  1.734098165 |  1.734099179 |      -1e-6 |  5.8e-6 |
|             | 3     |  2.375411179 |  2.375412077 |      -9e-7 |    5e-6 |
|             | 4     |    2.8813001 |  2.881300853 |    -7.5e-7 |    4e-6 |
|             | 5     |  3.272617945 |  3.272618559 |    -6.1e-7 |    3e-6 |
|             | 6     |  3.570441058 |  3.570441557 |      -5e-7 |  2.1e-6 |
|             | 7     |  3.793961591 |  3.793962003 |    -4.1e-7 |  1.4e-6 |

Not compared: the distributions the guide defines itself (from eha, or a
Weibull given by its hazard functions, whose built-in form *Curves from
fitted models* reads), most of which it does not run; hazards and hazard
ratios, as PExEasy shows hazards only of the curves it fits (compared in
*Curves fitted to data*); intervals by simulation, by the bootstrap and
by the delta method; sp3’s coefficients against `coxph()`’s; the GBSG2
example, whose data are in TH.data; right truncation; mixtures of
multi-state models (`flexsurvmix()`) and mstate; and survival
standardised over the women’s ages, expected survival from a life table
and relative survival, as PExEasy’s curves are at given values of the
covariates and `bc` has neither ages nor a life table (the vignette
simulates the ages).

## Two or more ways out of a state

A state with two or more ways out, such as progression and death, needs
for each way the probability of leaving by it in a cycle while the
others compete. Two functions of PExEasy’s formulas give it, from two
kinds of data:

- `competing_prob(p1, p2, ...)` takes each way’s probability alone: that
  of leaving by it in a cycle if it were the only way out, as
  [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  writes it for a curve fitted with the other ways censored, or as
  [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  makes it of a rate. It shares the cycle’s probability of leaving, 1 −
  (1 − *p*₁)(1 − *p*₂)···, between the ways by their cumulative hazards
  in the cycle, *H*_(*k*) = −log(1 − *p*_(*k*)), and gives the first
  way’s share, as the formulas of *Multi-state models* above do by hand.
- `rescale_competing(q1, q2, ..., from = , to = )` takes the shares of a
  cohort that left by each way over a period `from`, with all the ways
  competing, and gives the probability of leaving by the first way in a
  period `to`, such as a cycle.

Both are exact for the first move out of the state when the hazards are
constant: for
[`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
within the cycle (or in a constant ratio within it), and for
[`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
over the period `from`, as
[`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
assumes for one way out.

### A tutorial on transition probabilities

Gidwani and Russell (2020) show what goes wrong when each share is made
a cycle’s probability on its own. Of 124 good candidates for a heart
transplant, 92 had one within 3 years, 23 died and 9 were still
candidates. Their Table 3, panel C, makes each 3-year share a year’s
probability with the formula for one way out, 1 − (1 − *q*)^(1/3), which
is `rescale_prob(q, from = 3, to = 1)`, and so projects 23.0 candidates
at 3 years, not 9. A PExEasy model with those probabilities, whose
states are Candidate, Transplant and Dead, with Transplant absorbing so
that it holds the cumulative transplants, reproduces the panel’s 15
numbers from the counts within 0.001 person (the tutorial does not say
how it rounded each step):

| Year | Column | PExEasy | Gidwani and Russell | Difference | Allowed |
|:---|:---|---:|---:|---:|---:|
| 1 | good candidates (A) | 70.74965145 | 70.7494 | 0.00025 | 0.001 |
|  | transplants in the year (B) | 45.05382077 | 45.0543 | -0.00048 | 0.001 |
|  | cumulative transplants (C) | 45.05382077 | 45.0543 | -0.00048 | 0.001 |
|  | deaths in the year (D) | 8.196527776 | 8.1963 | 0.00023 | 0.001 |
|  | cumulative deaths (E) | 8.196527776 | 8.1963 | 0.00023 | 0.001 |
| 2 | good candidates (A) | 40.36704178 | 40.3667 | 0.00034 | 0.001 |
|  | transplants in the year (B) | 25.70598481 | 25.7061 | -0.00012 | 0.001 |
|  | cumulative transplants (C) | 70.75980558 | 70.7604 | -0.00059 | 0.001 |
|  | deaths in the year (D) | 4.676624865 | 4.6765 | 0.00012 | 0.001 |
|  | cumulative deaths (E) | 12.87315264 | 12.8728 | 0.00035 | 0.001 |
| 3 | good candidates (A) | 23.03188819 | 23.0316 | 0.00029 | 0.001 |
|  | transplants in the year (B) | 14.66685053 | 14.6669 | -4.9e-5 | 0.001 |
|  | cumulative transplants (C) | 85.42665611 | 85.4273 | -0.00064 | 0.001 |
|  | deaths in the year (D) | 2.668303058 | 2.6682 | 1e-4 | 0.001 |
|  | cumulative deaths (E) | 15.5414557 | 15.5411 | 0.00036 | 0.001 |

The model gives back the study’s counts at 3 years, with cycles of a
year and of a month, when the move to Transplant is
`rescale_competing(q_transplant, q_death, from = 3, to = cycle_length)`
and the move to Dead is
`rescale_competing(q_death, q_transplant, from = 3, to = cycle_length)`,
with `q_transplant` = 92/124 and `q_death` = 23/124:

| Cycles  | At 3 years       | PExEasy | The study | Difference | Allowed |
|:--------|:-----------------|--------:|----------:|-----------:|--------:|
| A year  | Still candidates |       9 |         9 |   -5.3e-15 |    9e-9 |
|         | Transplanted     |      92 |        92 |          0 |  9.2e-8 |
|         | Dead             |      23 |        23 |          0 |  2.3e-8 |
| A month | Still candidates |       9 |         9 |    5.3e-15 |    9e-9 |
|         | Transplanted     |      92 |        92 |    4.3e-14 |  9.2e-8 |
|         | Dead             |      23 |        23 |    1.1e-14 |  2.3e-8 |

### Constant hazards

hesim’s `expmat()`, the matrix exponential of msm’s `MatrixExp()`, gives
the probabilities of moving between states over a period from constant
rates (hesim 0.5.8). A state with three ways out, at rates of 0.3, 0.1
and 0.05 a year, leads to three absorbing states.
[`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
of the ways’ probabilities alone, from
[`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md),
gives the probabilities of moving in a cycle of a year and of a month:

| Cycle   | From Stable to |        PExEasy |          hesim | Difference | Allowed |
|:--------|:---------------|---------------:|---------------:|-----------:|--------:|
| A year  | Progressed     |   0.2415812323 |   0.2415812323 |    2.8e-17 |    1e-9 |
|         | Transplant     |  0.08052707742 |  0.08052707742 |    5.6e-17 |    1e-9 |
|         | Dead           |  0.04026353871 |  0.04026353871 |    6.9e-18 |    1e-9 |
| A month | Progressed     |  0.02453705485 |  0.02453705485 |   -5.6e-17 |    1e-9 |
|         | Transplant     | 0.008179018284 | 0.008179018284 |   -8.7e-18 |    1e-9 |
|         | Dead           | 0.004089509142 | 0.004089509142 |   -1.6e-17 |    1e-9 |

A model with monthly cycles whose formulas are
`competing_prob(p_progress, p_transplant, p_death)` for the move to
Progressed, and the same with each other way first for the other moves,
gives the shares in the four states at 1, 5 and 10 years:

| Years | State      |       PExEasy |         hesim | Difference | Allowed |
|:------|:-----------|--------------:|--------------:|-----------:|--------:|
| 1     | Stable     |  0.6376281516 |  0.6376281516 |    4.4e-16 |    1e-9 |
|       | Progressed |  0.2415812323 |  0.2415812323 |   -4.4e-16 |    1e-9 |
|       | Transplant | 0.08052707742 | 0.08052707742 |   -4.2e-17 |    1e-9 |
|       | Dead       | 0.04026353871 | 0.04026353871 |   -1.5e-16 |    1e-9 |
| 5     | Stable     |  0.1053992246 |  0.1053992246 |    2.6e-16 |    1e-9 |
|       | Progressed |   0.596400517 |   0.596400517 |   -1.1e-15 |    1e-9 |
|       | Transplant |  0.1988001723 |  0.1988001723 |   -5.6e-17 |    1e-9 |
|       | Dead       | 0.09940008616 | 0.09940008616 |   -3.2e-16 |    1e-9 |
| 10    | Stable     | 0.01110899654 | 0.01110899654 |    3.5e-17 |    1e-9 |
|       | Progressed |   0.659260669 |   0.659260669 |   -8.9e-16 |    1e-9 |
|       | Transplant |  0.2197535563 |  0.2197535563 |    2.8e-17 |    1e-9 |
|       | Dead       |  0.1098767782 |  0.1098767782 |   -3.1e-16 |    1e-9 |

Not compared: hazards whose ratio changes within a cycle, for which
[`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
is an approximation, and moves from the destinations within the same
cycle, which a cohort makes in the next cycle (see *Multi-state
models*).

## Patient data from published curves

[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
rebuilds patient data from the points read off a published Kaplan-Meier
curve, the numbers at risk printed under it and, if published, the total
number of events, with the algorithm of Guyot et al. (2012). The
authors’ R code, as survHE distributes it (`digitise()`), was read from
survHE’s source package, since survHE itself needs Java to install, and
run on the points that
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
had cleaned. The people at risk, the events and the people censored at
each point, and each person’s time and event, are compared on the trial
of the paper’s example (locoregional control in head and neck cancer,
Bonner et al. 2006), as digitised in the IPDfromKM package (Liu et
al. 2021), and on the curves of `bc` by prognostic group, read at both
ends of each drop to three decimals:

| Data | Curve | Information | Points | People | Result |
|:---|:---|:---|---:|---:|:---|
| Bonner trial | Radiotherapy | no total of events | 148 | 213 | identical |
|  | Radiotherapy | a total of 120 events | 148 | 213 | identical |
|  | Radiotherapy | a total of 150 events | 148 | 213 | identical |
|  | Radiotherapy and cetuximab | no total of events | 141 | 211 | identical |
|  | Radiotherapy and cetuximab | a total of 120 events | 141 | 211 | identical |
|  | Radiotherapy and cetuximab | a total of 150 events | 141 | 211 | identical |
| bc | Good | numbers at risk each year | 109 | 229 | identical |
|  | Good | numbers at risk each year and the total of events | 109 | 229 | identical |
|  | Good | the number at the start only | 102 | 229 | identical |
|  | Good | the number at the start only and the total of events | 102 | 229 | identical |
|  | Medium | numbers at risk each year | 204 | 229 | identical |
|  | Medium | numbers at risk each year and the total of events | 204 | 229 | identical |
|  | Medium | the number at the start only | 198 | 229 | identical |
|  | Medium | the number at the start only and the total of events | 198 | 229 | identical |
|  | Poor | numbers at risk each year | 283 | 228 | identical |
|  | Poor | numbers at risk each year and the total of events |  |  | Guyot’s code stops with an error (missing value where TRUE/FALSE needed); PExEasy rebuilds every person |
|  | Poor | the number at the start only | 278 | 228 | identical |
|  | Poor | the number at the start only and the total of events | 278 | 228 | identical |

The counts are the same at every point, for every person, wherever the
authors’ code finishes. Their order of operations matters: with readings
to three decimals, `n (1 - S)` is often an exact half, such as 300 ×
(1 - 0.985) = 4.5, and floating-point error decides whether it is
rounded up, so
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
computes each number as the code does. The code stops with an error on
the `bc` Poor group with the total of events: once a curve’s estimate
reaches 0 near its end, the code divides by 0 when it adjusts the
censoring to the total. The comparison was repeated on random curves,
Weibull survival times with uniform censoring for 20 to 600 people, read
at a share of the drops’ ends with noise and to three decimals, with
numbers at risk at regular times or at the start only, and in 40% of the
curves a total of events up to 3 from the true one:

| Guyot’s code | Curves | PExEasy |
|:---|---:|:---|
| finishes with valid counts | 956 | identical counts and patient data |
| stops with an error (missing value where TRUE/FALSE needed) | 31 | every person rebuilt, no count below 0 |
| stops with an error (invalid ‘times’ argument) | 13 | every person rebuilt, no count below 0 |

The code fails in five ways, each also tested in the package with an
example worked by hand. Rounding an exact half up gives the next point
at the same survival -0.5 events, rounded to -1, which the code’s last
step refuses (“invalid ‘times’ argument”);
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
keeps events at 0 or more. A curve whose estimate reaches 0 before its
end, or that is at 0 at a time with a number at risk, makes the code
divide 0 by 0 (“missing value where TRUE/FALSE needed”);
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
gives no events after the estimate reaches 0. An interval can end with
fewer than 0 people at risk, which the next interval starts from;
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
redoes that interval without censoring. A total of events already passed
by the events at the last time at risk makes the code raise the
censoring for ever;
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
then gives no events or censoring after that time, as the code does when
the events before it pass the total. And a last interval of one point
makes the code write 0 over the censoring of the point before it;
[`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
keeps that censoring.

Rebuilt from the IPDfromKM points, the Bonner trial’s data give its
published results (Bonner et al. 2006, as reported by Guyot et al. 2012,
Table 3) within the errors Guyot et al. found for data rebuilt with both
the numbers at risk and the total of events (Table 4: 97.5% of survival
probabilities within 1.544 percentage points of the published ones, and
medians within 0.036 and hazard ratios within 0.122 on the log scale).
The trial reported no total of events, without which Guyot et al. found
larger errors (2.504 percentage points, 0.045 and 0.167), so these
allowances are the stricter ones. Guyot et al.’s own rebuild, from their
own digitisation of the figure, is shown for comparison; the differences
in the table, like the allowances, are on the log scale for medians and
hazard ratios:

| Quantity | Curve | PExEasy | Published | Guyot et al. | Difference | Allowed |
|:---|:---|---:|---:|---:|---:|---:|
| survival at 1 year | Radiotherapy | 0.547 | 0.55 | 0.561 | -0.003 | 0.015 |
| survival at 2 years | Radiotherapy | 0.415 | 0.41 | 0.411 | 0.0052 | 0.015 |
| survival at 3 years | Radiotherapy | 0.345 | 0.34 | 0.347 | 0.0055 | 0.015 |
| median, in months | Radiotherapy | 14.8 | 14.9 | 14.9 | -0.0067 | 0.036 |
| survival at 1 year | Radiotherapy and cetuximab | 0.618 | 0.63 | 0.640 | -0.012 | 0.015 |
| survival at 2 years | Radiotherapy and cetuximab | 0.503 | 0.50 | 0.504 | 0.003 | 0.015 |
| survival at 3 years | Radiotherapy and cetuximab | 0.472 | 0.47 | 0.467 | 0.0024 | 0.015 |
| median, in months | Radiotherapy and cetuximab | 24.6 | 24.4 | 24.3 | 0.0082 | 0.036 |
| hazard ratio | Radiotherapy and cetuximab vs radiotherapy | 0.721 | 0.68 | 0.73 | 0.058 | 0.12 |

Last, data rebuilt from `bc`’s digitised curves, with the numbers at
risk each year and the total of events, give back `bc`’s own
Kaplan-Meier curves, medians (the Good group’s curve stays above 0.5)
and hazard ratios between the groups from a Cox model, within the same
errors:

| Quantity            | Curve          | PExEasy |    bc | Difference | Allowed |
|:--------------------|:---------------|--------:|------:|-----------:|--------:|
| survival at 1 year  | Good           |   0.995 | 0.995 |          0 |   0.015 |
| survival at 2 years | Good           |   0.923 | 0.924 |   -0.00055 |   0.015 |
| survival at 3 years | Good           |   0.855 | 0.855 |    0.00036 |   0.015 |
| survival at 4 years | Good           |   0.764 | 0.764 |    0.00039 |   0.015 |
| survival at 5 years | Good           |   0.716 | 0.717 |   -0.00096 |   0.015 |
| survival at 6 years | Good           |   0.657 | 0.656 |    0.00062 |   0.015 |
| survival at 1 year  | Medium         |   0.942 | 0.942 |    0.00017 |   0.015 |
| survival at 2 years | Medium         |   0.759 | 0.760 |   -0.00081 |   0.015 |
| survival at 3 years | Medium         |   0.673 | 0.673 |    0.00017 |   0.015 |
| survival at 4 years | Medium         |   0.584 | 0.584 |    0.00025 |   0.015 |
| survival at 5 years | Medium         |   0.506 | 0.506 |   -0.00071 |   0.015 |
| survival at 6 years | Medium         |   0.381 | 0.388 |    -0.0068 |   0.015 |
| median, in years    | Medium         |    5.25 |  5.25 |          0 |   0.036 |
| survival at 1 year  | Poor           |   0.810 | 0.809 |     0.0013 |   0.015 |
| survival at 2 years | Poor           |   0.553 | 0.555 |    -0.0023 |   0.015 |
| survival at 3 years | Poor           |   0.396 | 0.395 |     0.0007 |   0.015 |
| survival at 4 years | Poor           |   0.325 | 0.323 |     0.0016 |   0.015 |
| survival at 5 years | Poor           |   0.239 | 0.239 |   -0.00036 |   0.015 |
| survival at 6 years | Poor           |   0.217 | 0.215 |     0.0018 |   0.015 |
| median, in years    | Poor           |    2.18 |  2.18 |          0 |   0.036 |
| hazard ratio        | Medium vs Good |    2.32 |  2.32 |    0.00013 |    0.12 |
| hazard ratio        | Poor vs Good   |    4.99 |  5.04 |     -0.011 |    0.12 |

## Decision trees

A decision tree has no time. Everyone in a strategy starts at the root,
takes one branch at each chance node and ends at an end node; a
strategy’s expected cost and QALYs add up the values of the nodes, each
weighted by the probability of reaching it. rdecision (Sims et al. 2026)
builds decision trees from nodes and edges. Its three vignettes of
decision trees were run unchanged, without their plots, and the same
trees were built in PExEasy:

- “Introduction to the construction of decision trees” (DT00): a diet or
  an exercise programme, after which those whose programme fails need a
  stent, which costs 0.05 QALYs, PExEasy’s example
  `pex_example("diet_tree")`;
- “Elementary decision tree (Evans 1997)” (DT01): a migraine attack
  treated with oral sumatriptan or with caffeine/ergotamine (Evans et
  al. 1997), PExEasy’s example `pex_example("migraine_tree")`;
- “Decision tree with PSA (Jenks 2016)” (DT02): a dressing with
  chlorhexidine (Tegaderm) or a standard dressing for a catheter, which
  may cause a bloodstream infection, then a local infection, then
  dermatitis (Jenks et al. 2016), PExEasy’s example
  `pex_example("tegaderm_tree")`. It counts costs only.

rdecision puts a cost on the edge into a node, PExEasy on the node
itself, which is the same. rdecision’s results by path are weighted by
the probability of the path, while PExEasy’s `paths` give each path’s
probability and values, so the comparisons multiply them. The results of
the three trees agree exactly:

| Model | Quantity | Strategy | PExEasy | rdecision | Difference |
|:---|:---|:---|---:|---:|---:|
| Diet or exercise, rdecision’s vignette DT00 | cost | Diet | 4,167.647059 | 4,167.647059 | -9.1e-13 |
| Diet or exercise, rdecision’s vignette DT00 | cost | Exercise | 4,198.275862 | 4,198.275862 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | QALYs | Diet | 0.9588235294 | 0.9588235294 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | QALYs | Exercise | 0.9655172414 | 0.9655172414 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | ICER per QALY | Exercise | 4,575.757576 | 4,575.757576 | 1.4e-10 |
| Migraine, rdecision’s vignette DT01 | cost | Sumatriptan | 22.05805736 | 22.05805736 | 0 |
| Migraine, rdecision’s vignette DT01 | cost | Caffeine-Ergotamine | 4.71497244 | 4.71497244 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs | Sumatriptan | 0.001141302976 | 0.001141302976 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs | Caffeine-Ergotamine | 0.0005510635346 | 0.0005510635346 | 0 |
| Migraine, rdecision’s vignette DT01 | ICER per QALY | Sumatriptan | 29,383.13454 | 29,383.13454 | 0 |
| Tegaderm, rdecision’s vignette DT02 | cost | Standard | 151.292605 | 151.292605 | -2.8e-14 |
| Tegaderm, rdecision’s vignette DT02 | cost | Tegaderm | 77.74992504 | 77.74992504 | 0 |

So do the probabilities of the ten paths of the migraine tree and their
costs and QALYs times their probabilities, the diet tree’s results with
both probabilities of success at their 2.5% and at their 97.5%
quantiles, two scenarios in PExEasy, and the Tegaderm tree’s costs and
its 16 paths with 0.3 bloodstream infections per 1,000 catheter days,
the rate of the thresholds below (72 numbers; the largest relative
difference is 2e-16).

The paths of the migraine tree, the diet tree at the quantiles and the
Tegaderm tree at the lower rate

| Model | Quantity | Strategy | PExEasy | rdecision | Difference |
|:---|:---|:---|---:|---:|---:|
| Diet or exercise, rdecision’s vignette DT00 | cost, both probabilities of success at their 2.5% quantiles | Diet | 4,569.403002 | 4,569.403002 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | cost, both probabilities of success at their 2.5% quantiles | Exercise | 4,754.749611 | 4,754.749611 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | QALYs, both probabilities of success at their 2.5% quantiles | Diet | 0.95480597 | 0.95480597 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | QALYs, both probabilities of success at their 2.5% quantiles | Exercise | 0.9599525039 | 0.9599525039 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | cost, both probabilities of success at their 97.5% quantiles | Diet | 3,675.99592 | 3,675.99592 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | cost, both probabilities of success at their 97.5% quantiles | Exercise | 3,579.867932 | 3,579.867932 | -4.5e-13 |
| Diet or exercise, rdecision’s vignette DT00 | QALYs, both probabilities of success at their 97.5% quantiles | Diet | 0.9637400408 | 0.9637400408 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | QALYs, both probabilities of success at their 97.5% quantiles | Exercise | 0.9717013207 | 0.9717013207 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path A (Relief \> No recurrence) | Sumatriptan | 0.331452 | 0.331452 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path B (Relief \> Recurrence) | Sumatriptan | 0.226548 | 0.226548 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path C (No relief \> Endures attack) | Sumatriptan | 0.40664 | 0.40664 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path D (No relief \> Emergency room \> Relief in ER) | Sumatriptan | 0.03528928 | 0.03528928 | -6.9e-18 |
| Migraine, rdecision’s vignette DT01 | probability of path E (No relief \> Emergency room \> Hospitalisation) | Sumatriptan | 7.072e-05 | 7.072e-05 | -1.4e-20 |
| Migraine, rdecision’s vignette DT01 | probability of path F (Relief \> No recurrence) | Caffeine-Ergotamine | 0.266437 | 0.266437 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path G (Relief \> Recurrence) | Caffeine-Ergotamine | 0.112563 | 0.112563 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path H (No relief \> Endures attack) | Caffeine-Ergotamine | 0.57132 | 0.57132 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path I (No relief \> Emergency room \> Relief in ER) | Caffeine-Ergotamine | 0.04958064 | 0.04958064 | 0 |
| Migraine, rdecision’s vignette DT01 | probability of path J (No relief \> Emergency room \> Hospitalisation) | Caffeine-Ergotamine | 9.936e-05 | 9.936e-05 | 1.4e-20 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path A (Relief \> No recurrence) | Sumatriptan | 5.3363772 | 5.3363772 | 0 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path B (Relief \> Recurrence) | Sumatriptan | 7.2948456 | 7.2948456 | 0 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path C (No relief \> Endures attack) | Sumatriptan | 6.546904 | 6.546904 | 0 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path D (No relief \> Emergency room \> Relief in ER) | Sumatriptan | 2.797028333 | 2.797028333 | -4.4e-16 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path E (No relief \> Emergency room \> Hospitalisation) | Sumatriptan | 0.0829022272 | 0.0829022272 | -1.4e-17 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path F (Relief \> No recurrence) | Caffeine-Ergotamine | 0.35169684 | 0.35169684 | 0 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path G (Relief \> Recurrence) | Caffeine-Ergotamine | 0.29716632 | 0.29716632 | 0 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path H (No relief \> Endures attack) | Caffeine-Ergotamine | 0.7541424 | 0.7541424 | 0 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path I (No relief \> Emergency room \> Relief in ER) | Caffeine-Ergotamine | 3.196959667 | 3.196959667 | 0 |
| Migraine, rdecision’s vignette DT01 | cost x probability of path J (No relief \> Emergency room \> Hospitalisation) | Caffeine-Ergotamine | 0.1150072128 | 0.1150072128 | 1.4e-17 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path A (Relief \> No recurrence) | Sumatriptan | 0.0009074661191 | 0.0009074661191 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path B (Relief \> Recurrence) | Sumatriptan | 0.0005582291581 | 0.0005582291581 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path C (No relief \> Endures attack) | Sumatriptan | -0.0003339958932 | -0.0003339958932 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path D (No relief \> Emergency room \> Relief in ER) | Sumatriptan | 9.661678303e-06 | 9.661678303e-06 | -3.4e-21 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path E (No relief \> Emergency room \> Hospitalisation) | Sumatriptan | -5.80862423e-08 | -5.80862423e-08 | 6.6e-24 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path F (Relief \> No recurrence) | Caffeine-Ergotamine | 0.0007294647502 | 0.0007294647502 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path G (Relief \> Recurrence) | Caffeine-Ergotamine | 0.0002773626283 | 0.0002773626283 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path H (No relief \> Endures attack) | Caffeine-Ergotamine | -0.0004692566735 | -0.0004692566735 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path I (No relief \> Emergency room \> Relief in ER) | Caffeine-Ergotamine | 1.357443943e-05 | 1.357443943e-05 | 0 |
| Migraine, rdecision’s vignette DT01 | QALYs x probability of path J (No relief \> Emergency room \> Hospitalisation) | Caffeine-Ergotamine | -8.160985626e-08 | -8.160985626e-08 | -1.3e-23 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t01 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, dermatitis) | Standard | 8.823529412e-09 | 8.823529412e-09 | -1.7e-24 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t02 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, no dermatitis) | Standard | 4.191176471e-06 | 4.191176471e-06 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t03 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, dermatitis) | Standard | 6.293697479e-06 | 6.293697479e-06 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t04 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, no dermatitis) | Standard | 0.002989506303 | 0.002989506303 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t11 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, dermatitis) | Standard | 2.932352941e-06 | 2.932352941e-06 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t12 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, no dermatitis) | Standard | 0.001392867647 | 0.001392867647 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t13 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, dermatitis) | Standard | 0.002091605462 | 0.002091605462 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t14 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, no dermatitis) | Standard | 0.9935125945 | 0.9935125945 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t41 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, dermatitis) | Tegaderm | 1.425917647e-09 | 1.425917647e-09 | 4.1e-25 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t42 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, no dermatitis) | Tegaderm | 6.773108824e-07 | 6.773108824e-07 | 2.1e-22 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t43 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, dermatitis) | Tegaderm | 2.532187528e-06 | 2.532187528e-06 | 4.2e-22 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t44 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, no dermatitis) | Tegaderm | 0.001202789076 | 0.001202789076 | 2.2e-19 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t31 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, dermatitis) | Tegaderm | 1.180927024e-06 | 1.180927024e-06 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t32 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, no dermatitis) | Tegaderm | 0.0005609403362 | 0.0005609403362 | 1.1e-19 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t33 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, dermatitis) | Tegaderm | 0.002097125796 | 0.002097125796 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | probability of path to t34 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, no dermatitis) | Tegaderm | 0.9961347529 | 0.9961347529 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t01 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, dermatitis) | Standard | 8.8329e-05 | 8.8329e-05 | -1.4e-20 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t02 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, no dermatitis) | Standard | 0.04193112794 | 0.04193112794 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t03 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, dermatitis) | Standard | 0.06237444411 | 0.06237444411 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t04 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, no dermatitis) | Standard | 29.60992391 | 29.60992391 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t11 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, dermatitis) | Standard | 0.0003243768824 | 0.0003243768824 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t12 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, no dermatitis) | Standard | 0.1457218132 | 0.1457218132 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t13 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, dermatitis) | Standard | 0.02221285001 | 0.02221285001 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t14 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, no dermatitis) | Standard | 4.590028187 | 4.590028187 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t41 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, dermatitis) | Tegaderm | 1.429451071e-05 | 1.429451071e-05 | 3.4e-21 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t42 (CRBSI \> CRBSI, LSI \> CRBSI, LSI, no dermatitis) | Tegaderm | 0.006785828722 | 0.006785828722 | 1.7e-18 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t43 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, dermatitis) | Tegaderm | 0.02513140413 | 0.02513140413 | 3.5e-18 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t44 (CRBSI \> CRBSI, no LSI \> CRBSI, no LSI, no dermatitis) | Tegaderm | 11.93020023 | 11.93020023 | 1.8e-15 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t31 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, dermatitis) | Tegaderm | 0.000147356074 | 0.000147356074 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t32 (No CRBSI \> No CRBSI, LSI \> No CRBSI, LSI, no dermatitis) | Tegaderm | 0.06662849313 | 0.06662849313 | 1.4e-17 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t33 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, dermatitis) | Tegaderm | 0.05196677722 | 0.05196677722 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost x probability of path to t34 (No CRBSI \> No CRBSI, no LSI \> No CRBSI, no LSI, no dermatitis) | Tegaderm | 18.70741066 | 18.70741066 | 0 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost | Standard | 34.47260504 | 34.47260504 | -7.1e-15 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3 | cost | Tegaderm | 30.78828504 | 30.78828504 | 0 |

The migraine vignette sets the probability of relief with sumatriptan
9.1 and 26.8 percentage points above caffeine/ergotamine’s (0.47 and
0.647), the ends of the range Evans et al. report and the example’s DSA
low and high values. Its tests also draw a tornado diagram of the ICER,
with the cost of each drug at the 2.5% and the 97.5% quantile of a gamma
distribution. The Tegaderm vignette’s tornado diagram sets each of its
11 inputs at the 2.5% and the 97.5% quantile of its distribution and
shows the saving with Tegaderm.
[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
with these as the DSA low and high values, gives the same numbers:

| Quantity | Strategy | PExEasy | rdecision | Difference |
|:---|:---|---:|---:|---:|
| cost, p_relief_sumatriptan = 0.47 (low) | Sumatriptan | 21.9428724 | 21.9428724 | 0 |
| cost, p_relief_sumatriptan = 0.647 (high) | Sumatriptan | 22.17455124 | 22.17455124 | 0 |
| QALYs, p_relief_sumatriptan = 0.47 (low) | Sumatriptan | 0.0008455690075 | 0.0008455690075 | -1.1e-19 |
| QALYs, p_relief_sumatriptan = 0.647 (high) | Sumatriptan | 0.001440397558 | 0.001440397558 | -2.2e-19 |
| ICER per QALY, p_relief_sumatriptan = 0.47 (low) | Sumatriptan | 58,497.72429 | 58,497.72429 | 2.2e-11 |
| ICER per QALY, p_relief_sumatriptan = 0.647 (high) | Sumatriptan | 19,632.19481 | 19,632.19481 | 3.6e-12 |
| ICER per QALY, c_sumatriptan at the 2.5% quantile of a gamma distribution with shape 16.1 and scale 1 | Sumatriptan | 15,087.84415 | 15,087.84415 | 0 |
| ICER per QALY, c_caffeine at the 2.5% quantile of a gamma distribution with shape 1.32 and scale 1 | Sumatriptan | 31,736.46042 | 31,736.46042 | 0 |
| ICER per QALY, c_sumatriptan at the 97.5% quantile of a gamma distribution with shape 16.1 and scale 1 | Sumatriptan | 47,596.91656 | 47,596.91656 | 0 |
| ICER per QALY, c_caffeine at the 97.5% quantile of a gamma distribution with shape 1.32 and scale 1 | Sumatriptan | 23,704.72217 | 23,704.72217 | 0 |

The saving with Tegaderm at both ends of each input’s range

| Quantity | Strategy | PExEasy | rdecision | Difference |
|:---|:---|---:|---:|---:|
| saving with Tegaderm, r_crbsi = 1.254 (low) | Tegaderm | 60.17196625 | 60.17196625 | -4.3e-14 |
| saving with Tegaderm, r_crbsi = 1.724 (high) | Tegaderm | 88.00403382 | 88.00403382 | 0 |
| saving with Tegaderm, r_lsi = 3.924e-21 (low) | Tegaderm | 73.45896 | 73.45896 | 1.4e-14 |
| saving with Tegaderm, r_lsi = 1.466 (high) | Tegaderm | 74.33583571 | 74.33583571 | 1.4e-14 |
| saving with Tegaderm, r_derm = 0.0000533 (low) | Tegaderm | 73.54268 | 73.54268 | -1.4e-14 |
| saving with Tegaderm, r_derm = 0.007736 (high) | Tegaderm | 73.54268 | 73.54268 | 0 |
| saving with Tegaderm, hr_crbsi = 0.1638 (low) | Tegaderm | 108.4471848 | 108.4471848 | 0 |
| saving with Tegaderm, hr_crbsi = 0.8311 (high) | Tegaderm | 10.67496741 | 10.67496741 | -5.7e-14 |
| saving with Tegaderm, hr_lsi = 0.1638 (low) | Tegaderm | 73.57603129 | 73.57603129 | -1.4e-14 |
| saving with Tegaderm, hr_lsi = 0.8311 (high) | Tegaderm | 73.48260984 | 73.48260984 | -1.4e-14 |
| saving with Tegaderm, rr_derm = 0.3544 (low) | Tegaderm | 73.55081823 | 73.55081823 | -1.4e-14 |
| saving with Tegaderm, rr_derm = 2.258 (high) | Tegaderm | 73.52682861 | 73.52682861 | -1.4e-14 |
| saving with Tegaderm, c_crbsi = 4922 (low) | Tegaderm | 29.48316484 | 29.48316484 | 0 |
| saving with Tegaderm, c_crbsi = 16590 (high) | Tegaderm | 132.7394609 | 132.7394609 | -5.7e-14 |
| saving with Tegaderm, c_lsi = 50.12 (low) | Tegaderm | 73.5009239 | 73.5009239 | -1.4e-14 |
| saving with Tegaderm, c_lsi = 166.8 (high) | Tegaderm | 73.59861395 | 73.59861395 | 0 |
| saving with Tegaderm, c_derm = 1.635 (low) | Tegaderm | 73.54268 | 73.54268 | -2.8e-14 |
| saving with Tegaderm, c_derm = 13.15 (high) | Tegaderm | 73.54268 | 73.54268 | 1.4e-14 |
| saving with Tegaderm, n_dressings = 0.4329 (low) | Tegaderm | 85.65928313 | 85.65928313 | -1.4e-14 |
| saving with Tegaderm, n_dressings = 7.999 (high) | Tegaderm | 49.94727601 | 49.94727601 | -1.4e-14 |
| saving with Tegaderm, n_cathdays = 2.725 (low) | Tegaderm | 9.736028527 | 9.736028527 | 0 |
| saving with Tegaderm, n_cathdays = 21.92 (high) | Tegaderm | 178.0683361 | 178.0683361 | -2.8e-14 |

rdecision’s `threshold()` finds by bisection the value of an input at
which two strategies cost the same, or at which the ICER is a given
value, to the tolerance of each call.
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
refines the root to 1e-14 of the range it searches; a willingness to pay
of 0 makes it find where the costs are the same. The values agree within
rdecision’s tolerances:

| Model | Quantity | Strategy | PExEasy | rdecision | Difference | Tolerance |
|:---|:---|:---|---:|---:|---:|---:|
| Diet or exercise, rdecision’s vignette DT00, thresholds | cost of exercise at which both programmes cost the same | Exercise | 719.3711968 | 719.3756104 | -0.0044 | 0.1 |
| Diet or exercise, rdecision’s vignette DT00, thresholds | probability of success with exercise at which both programmes cost the same | Exercise | 0.3164705882 | 0.3173828125 | -0.00091 | 0.001 |
| Migraine, rdecision’s vignette DT01, thresholds | probability of relief with sumatriptan at which the ICER is 29,366 | Sumatriptan | 0.5581038571 | 0.5581054688 | -1.6e-6 | 1e-4 |
| Migraine, rdecision’s vignette DT01, thresholds | probability of relief with sumatriptan at which the ICER is 18,950 | Sumatriptan | 0.6567266847 | 0.6567382812 | -1.2e-5 | 1e-4 |
| Migraine, rdecision’s vignette DT01, thresholds | probability of relief with sumatriptan at which the ICER is 60,839 | Sumatriptan | 0.4666058222 | 0.4666992187 | -9.3e-5 | 1e-4 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3, thresholds | hazard ratio of CRBSI with Tegaderm at which both dressings cost the same | Tegaderm | 0.5260511785 | 0.53125 | -0.0052 | 0.01 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3, thresholds | cost of a CRBSI at which both dressings cost the same | Tegaderm | 7,846.309922 | 7,840.722656 | 5.6 | 10 |

They agree exactly with closed forms: those of the diet vignette, and
those of the Tegaderm tree, where each complication’s probability is the
same on every path of a strategy, so that a strategy’s cost is its
dressings plus each complication’s probability times its cost:

| Model | Quantity | Strategy | PExEasy | Closed form | Difference |
|:---|:---|:---|---:|---:|---:|
| Diet or exercise, rdecision’s vignette DT00 | cost | Diet | 4,167.647059 | 4,167.647059 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | cost | Exercise | 4,198.275862 | 4,198.275862 | 0 |
| Diet or exercise, rdecision’s vignette DT00 | ICER per QALY | Exercise | 4,575.757576 | 4,575.757576 | -6.4e-12 |
| Diet or exercise, rdecision’s vignette DT00 | cost of exercise at which both programmes cost the same | Exercise | 719.3711968 | 719.3711968 | -5.7e-13 |
| Diet or exercise, rdecision’s vignette DT00 | probability of success with exercise at which both programmes cost the same | Exercise | 0.3164705882 | 0.3164705882 | 1.1e-16 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3, thresholds | hazard ratio of CRBSI with Tegaderm at which both dressings cost the same | Tegaderm | 0.5260511785 | 0.5260511785 | -3.3e-16 |
| Tegaderm, rdecision’s vignette DT02, baseline CRBSI rate 0.3, thresholds | cost of a CRBSI at which both dressings cost the same | Tegaderm | 7,846.309922 | 7,846.309922 | 1.8e-12 |

Evans et al. (1997) report an ICER of 29,366 Canadian dollars per QALY
from the health department’s perspective and, as rdecision’s vignette
quotes their Table VIII, ICERs of 60,839 and 18,950 at the ends of the
range of the relief rate. The tree of their published inputs reproduces
them within 5%, the tolerance of rdecision’s vignette. The vignettes
also quote two paths of Box 2.3 of Briggs et al. (2006), with utilities
over the attack rather than QALYs, and the threshold hazard ratio of
Jenks et al. (2016) in the scenario of a lower rate of bloodstream
infections, which PExEasy gives to the published digits:

| Model | Quantity | Strategy | PExEasy | Published | Difference | Allowed |
|:---|:---|:---|---:|---:|---:|---:|
| Migraine | ICER per QALY | Sumatriptan | 29,383.13454 | 29,366 | 17 | 1500 |
| Migraine | ICER per QALY, relief 9.1 points above caffeine/ergotamine’s | Sumatriptan | 58,497.72429 | 60,839 | -2300 | 3000 |
| Migraine | ICER per QALY, relief 26.8 points above caffeine/ergotamine’s | Sumatriptan | 19,632.19481 | 18,950 | 680 | 950 |
| Migraine, Box 2.3 | probability of path A (relief, no recurrence) | Sumatriptan | 0.331452 | 0.331 | 0.00045 | 5e-4 |
| Migraine, Box 2.3 | cost x probability of path A (relief, no recurrence) | Sumatriptan | 5.3363772 | 5.34 | -0.0036 | 0.005 |
| Migraine, Box 2.3 | utility x probability of path A (relief, no recurrence) | Sumatriptan | 0.331452 | 0.33 | 0.0015 | 0.005 |
| Migraine, Box 2.3 | probability of path H (no relief, endures) | Caffeine-Ergotamine | 0.57132 | 0.571 | 0.00032 | 5e-4 |
| Migraine, Box 2.3 | cost x probability of path H (no relief, endures) | Caffeine-Ergotamine | 0.7541424 | 0.75 | 0.0041 | 0.005 |
| Migraine, Box 2.3 | utility x probability of path H (no relief, endures) | Caffeine-Ergotamine | -0.171396 | -0.17 | -0.0014 | 0.005 |
| Tegaderm, baseline CRBSI rate 0.3 | hazard ratio of CRBSI with Tegaderm at which both dressings cost the same | Tegaderm | 0.5260511785 | 0.53 | -0.0039 | 0.005 |

## Markov models in rdecision

rdecision also builds Markov cohort models, which it calls semi-Markov
models, from states and transitions with their costs and utilities. Its
three vignettes of such models were run, without their diagrams, and the
same models were built in PExEasy:

- “Introduction to the construction of Markov models” (SM00): the
  prosthetic heart valve of Sonnenberg and Beck (1993), with 10,000
  people in three states (Well, Disabled and Dead) over 25 yearly
  cycles, without discounting, PExEasy’s example
  `pex_example("heart_valve")`;
- “Elementary Semi-Markov Model (Chancellor 1997)” (SM01): the HIV model
  of Chancellor et al. (1997) as Briggs et al. (2006) give it, PExEasy’s
  example `pex_example("hiv")`, with each state’s costs of direct
  medical and of community care as two inputs and lamivudine at 2,087 a
  year rather than 2,086.5;
- “Markov model with probabilistic sensitivity analysis” (SM02): total
  knee replacement with conventional or computer-assisted surgery (CAS),
  the model of Dong and Buxton (2006), with nine states over 120 monthly
  cycles and costs and QALYs discounted at 3.5% a year, PExEasy’s
  example `pex_example("tkr")` (counted with the trapezoid, as rdecision
  counts its QALYs).

rdecision counts the cohort at the end of each cycle and discounts each
cycle at its end, as PExEasy does with `correction = "end"` and
`discount_timing = "end"`. Its half-cycle correction (the arguments
`hcc.pop`, `hcc.cost` and `hcc.QALY` of `cycles()`, each `TRUE` by
default) counts the mean of the cohort at the start and at the end of a
cycle, as `correction = "trapezoid"` does, and discounts the cycle at
its middle, which PExEasy does not do. The HIV vignette corrects the
cohort and the life years, which are not discounted, but not the costs,
so PExEasy’s numbers come from two runs: `"end"` for the costs and
`"trapezoid"` for the life years. The knee vignette corrects only the
QALYs, which are therefore PExEasy’s `"trapezoid"` QALYs, discounted at
the end of each cycle, times 1.035^(1/24), the discount of half a month.
rdecision puts the cost of an operation on the transitions into the
state of the operation, PExEasy in `entry_values`, counted in the cycle
of the transition. With these, the results agree exactly:

| Model | Quantity | Strategy | PExEasy | rdecision | Difference |
|:---|:---|:---|---:|---:|---:|
| Prosthetic heart valve, rdecision’s vignette SM00 | people in Well (of 10,000), by cycle k = 1 to 25 (largest relative difference at k = 16) | Prosthetic valve | 2.821109907 | 2.821109907 | -4.4e-16 |
| Prosthetic heart valve, rdecision’s vignette SM00 | people in Disabled (of 10,000), by cycle k = 1 to 25 (largest relative difference at k = 22) | Prosthetic valve | 0.9652258282 | 0.9652258282 | -4.4e-16 |
| Prosthetic heart valve, rdecision’s vignette SM00 | people in Dead (of 10,000), by cycle k = 1 to 25 (largest relative difference at k = 7) | Prosthetic valve | 9,066.88 | 9,066.88 | 1.8e-12 |
| Prosthetic heart valve, rdecision’s vignette SM00 | QALYs of the cycle, by cycle k = 1 to 25 (largest relative difference at k = 4) | Prosthetic valve | 0.25056 | 0.25056 | -5.6e-17 |
| Prosthetic heart valve, rdecision’s vignette SM00 | QALYs | Prosthetic valve | 2.374968371 | 2.374968371 | -4.4e-16 |
| HIV, rdecision’s vignette SM01 | life years | Monotherapy | 7.991206646 | 7.991206646 | 1.8e-15 |
| HIV, rdecision’s vignette SM01 | life years | Combination | 8.937388892 | 8.937388892 | 1.8e-15 |
| HIV, rdecision’s vignette SM01 | cost | Monotherapy | 44,663.45356 | 44,663.45356 | 7.3e-12 |
| HIV, rdecision’s vignette SM01 | cost | Combination | 50,602.55934 | 50,602.55934 | 0 |
| HIV, rdecision’s vignette SM01 | ICER per life year | Combination | 6,276.915262 | 6,276.915262 | -8.2e-12 |
| HIV, rdecision’s vignette SM01 | life years, half-cycle correction | Monotherapy | 8.475324868 | 8.475324868 | 3.6e-15 |
| HIV, rdecision’s vignette SM01 | life years, half-cycle correction | Combination | 9.416785238 | 9.416785238 | -1.8e-15 |
| HIV, rdecision’s vignette SM01 | ICER per life year, half-cycle correction of the life years | Combination | 6,308.397001 | 6,308.397001 | 2.8e-11 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative serious complication (%) | Conventional | 87.32458277 | 87.32458277 | -2.8e-14 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative minor complication (%) | Conventional | 135.8349846 | 135.8349846 | -5.7e-14 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative complex revision (%) | Conventional | 5.131688298 | 5.131688298 | -2.7e-15 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative simple revision (%) | Conventional | 2.551485263 | 2.551485263 | -1.3e-15 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative death (%) | Conventional | 37.10152572 | 37.10152572 | 0 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cost | Conventional | 7,693.634252 | 7,693.634252 | -2.7e-12 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | QALYs | Conventional | 5.308982936 | 5.308982936 | -1.8e-15 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative serious complication (%) | Computer-assisted | 58.06377224 | 58.06377224 | -4.3e-14 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative minor complication (%) | Computer-assisted | 136.4883871 | 136.4883871 | -5.7e-14 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative complex revision (%) | Computer-assisted | 3.552899354 | 3.552899354 | -3.1e-15 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative simple revision (%) | Computer-assisted | 1.886102738 | 1.886102738 | -1.6e-15 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cumulative death (%) | Computer-assisted | 37.06119234 | 37.06119234 | 1.4e-14 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | cost | Computer-assisted | 7,133.746646 | 7,133.746646 | -5.5e-12 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | QALYs | Computer-assisted | 5.323291621 | 5.323291621 | -8e-15 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | incremental cost | Computer-assisted | -559.8876063 | -559.8876063 | -2.7e-12 |
| Knee replacement, rdecision’s vignette SM02, after 10 years | incremental QALYs | Computer-assisted | 0.01430868543 | 0.01430868543 | -6.2e-15 |

The HIV vignette’s probability of moving from state A to AIDS with
combination therapy divides the transitions observed from A to AIDS by
those observed from AIDS (`pAC <- RR * nAC / nC`), where its PSA and
Briggs et al. (2006) divide by those from A. It was run here with those
from A (`nA`), which gives Briggs et al.’s ICER of 6,276 per life year
gained; as it stands, the vignette gives 6,264. Its test of the life
years with combination therapy passes either way.

Sonnenberg and Beck’s Table 2, as the heart valve vignette’s tests quote
it, gives the people in each state, the utility of the cycle (the “cycle
sum”) and the cumulative utility as whole numbers. PExEasy gives cycles
1 and 2 to the published digits, and cycles 23 and 24 within the
tolerances of the vignette’s tests of cycle 23: 1, and 5 for the
cumulative utility, which the paper gives as 23,752 after both cycles,
where rdecision’s model and PExEasy’s give 23,749.2 and 23,749.5 (the
test of the utility of cycle 24 takes it per person, which sets no
limit):

| Model | Quantity | Strategy | PExEasy | Published | Difference | Allowed |
|:---|:---|:---|---:|---:|---:|---:|
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | Well, cycle 1 | Prosthetic valve | 6,000 | 6,000 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | Disabled, cycle 1 | Prosthetic valve | 2,000 | 2,000 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | Dead, cycle 1 | Prosthetic valve | 2,000 | 2,000 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | cycle sum, cycle 1 | Prosthetic valve | 7,400 | 7,400 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | cumulative utility, cycle 1 | Prosthetic valve | 7,400 | 7,400 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | Well, cycle 2 | Prosthetic valve | 3,600 | 3,600 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | Disabled, cycle 2 | Prosthetic valve | 2,400 | 2,400 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | Dead, cycle 2 | Prosthetic valve | 4,000 | 4,000 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | cycle sum, cycle 2 | Prosthetic valve | 5,280 | 5,280 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 1 and 2 | cumulative utility, cycle 2 | Prosthetic valve | 12,680 | 12,680 | 0 | 0.5 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | Well, cycle 23 | Prosthetic valve | 0.07897302231 | 0 | 0.079 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | Disabled, cycle 23 | Prosthetic valve | 0.6054598377 | 1 | -0.39 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | Dead, cycle 23 | Prosthetic valve | 9,999.315567 | 9,999 | 0.32 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | cycle sum, cycle 23 | Prosthetic valve | 0.5027949087 | 0 | 0.5 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | cumulative utility, cycle 23 | Prosthetic valve | 23,749.17671 | 23,752 | -2.8 | 5 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | Well, cycle 24 | Prosthetic valve | 0.04738381338 | 0 | 0.047 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | Disabled, cycle 24 | Prosthetic valve | 0.3790705071 | 0 | 0.38 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | Dead, cycle 24 | Prosthetic valve | 9,999.573546 | 10,000 | -0.43 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | cycle sum, cycle 24 | Prosthetic valve | 0.3127331683 | 0 | 0.31 | 1 |
| Prosthetic heart valve, 10,000 people, cycles 23 and 24 | cumulative utility, cycle 24 | Prosthetic valve | 23,749.48944 | 23,752 | -2.5 | 5 |

Dong and Buxton’s Table 4, as the knee vignette’s tests quote it, gives
after 10 years the cumulative percentages of serious and minor
complications and of complex and simple revisions, which add up each
month’s people in the state, the percentage dead, and the costs and
QALYs per 1,000 people, here per person. The vignette notes that its
costs and QALYs do not match the paper’s exactly; its tests allow 0.2
percentage points, 100 pounds and 0.25 QALYs a person (with CAS, a
relative tolerance of 250 sets no limit on the QALYs; here it is 0.25
too), and 50 pounds and 0.005 QALYs for the differences between the
strategies, within which PExEasy’s numbers agree:

| Quantity | Strategy | PExEasy | Published | Difference | Allowed |
|:---|:---|---:|---:|---:|---:|
| cumulative serious complication (%) | Conventional | 87.32458277 | 87.32 | 0.0046 | 0.2 |
| cumulative minor complication (%) | Conventional | 135.8349846 | 135.87 | -0.035 | 0.2 |
| cumulative complex revision (%) | Conventional | 5.131688298 | 5.13 | 0.0017 | 0.2 |
| cumulative simple revision (%) | Conventional | 2.551485263 | 2.55 | 0.0015 | 0.2 |
| cumulative death (%) | Conventional | 37.10152572 | 37.1 | 0.0015 | 0.2 |
| cost | Conventional | 7,693.634252 | 7,791.2889 | -98 | 100 |
| QALYs | Conventional | 5.308982936 | 5.5264 | -0.22 | 0.25 |
| cumulative serious complication (%) | Computer-assisted | 58.06377224 | 58.14 | -0.076 | 0.2 |
| cumulative minor complication (%) | Computer-assisted | 136.4883871 | 136.52 | -0.032 | 0.2 |
| cumulative complex revision (%) | Computer-assisted | 3.552899354 | 3.56 | -0.0071 | 0.2 |
| cumulative simple revision (%) | Computer-assisted | 1.886102738 | 1.89 | -0.0039 | 0.2 |
| cumulative death (%) | Computer-assisted | 37.06119234 | 37.06 | 0.0012 | 0.2 |
| cost | Computer-assisted | 7,133.746646 | 7,208.6714 | -75 | 100 |
| QALYs | Computer-assisted | 5.323291621 | 5.5412 | -0.22 | 0.25 |
| incremental cost | Computer-assisted | -559.8876063 | -583 | 23 | 50 |
| incremental QALYs | Computer-assisted | 0.01430868543 | 0.0164 | -0.0021 | 0.005 |

Both vignettes then run a PSA without setting a seed: the HIV vignette
1,000 times, and the knee vignette 250 times, here 2,000. The HIV
vignette draws the relative risk of progression with combination therapy
from rdecision’s lognormal distribution given by its mean, 0.509, and
its standard deviation; PExEasy’s lognormal is given by its median and
the standard deviation of its logarithm, so the comparison converts one
to the other. Both vignettes draw each row of transition probabilities
from a Dirichlet distribution: the HIV vignette’s parameters are the
counts of observed transitions, as in PExEasy’s example, and the knee
vignette’s are the probabilities times 1,000. PExEasy has no Dirichlet
distribution, but draws one as gamma counts divided by the total of
their row: each count a gamma parameter with the Dirichlet’s parameter
as its mean and the square root of it as its standard error, which make
its shape that parameter and its scale 1. With 10,000 samples in
PExEasy, each strategy’s mean cost and effect and the standard
deviations of the incremental cost and effect agree within four standard
errors of their difference:

| Model | Quantity | Strategy | PExEasy | rdecision | Difference | Allowed (4 SE) |
|:---|:---|:---|---:|---:|---:|---:|
| HIV, rdecision’s vignette SM01, PSA (1,000 runs; PExEasy 10,000 samples) | mean cost | Monotherapy | 44,720.8359 | 44,851.76178 | -130 | 2400 |
| HIV, rdecision’s vignette SM01, PSA (1,000 runs; PExEasy 10,000 samples) | mean cost | Combination | 50,641.57079 | 50,786.81038 | -150 | 2400 |
| HIV, rdecision’s vignette SM01, PSA (1,000 runs; PExEasy 10,000 samples) | mean life years | Monotherapy | 8.487481717 | 8.479611424 | 0.0079 | 0.027 |
| HIV, rdecision’s vignette SM01, PSA (1,000 runs; PExEasy 10,000 samples) | mean life years | Combination | 9.427957785 | 9.422559842 | 0.0054 | 0.036 |
| HIV, rdecision’s vignette SM01, PSA (1,000 runs; PExEasy 10,000 samples) | SD of the incremental cost | Combination | 1,798.650078 | 1,825.69237 | -27 | 270 |
| HIV, rdecision’s vignette SM01, PSA (1,000 runs; PExEasy 10,000 samples) | SD of the incremental life years | Combination | 0.1695240475 | 0.1734953203 | -0.004 | 0.018 |
| Knee replacement, rdecision’s vignette SM02, PSA (2,000 runs; PExEasy 10,000 samples) | mean cost | Conventional | 7,693.564775 | 7,727.116822 | -34 | 120 |
| Knee replacement, rdecision’s vignette SM02, PSA (2,000 runs; PExEasy 10,000 samples) | mean cost | Computer-assisted | 7,113.981076 | 7,128.860044 | -15 | 91 |
| Knee replacement, rdecision’s vignette SM02, PSA (2,000 runs; PExEasy 10,000 samples) | mean QALYs | Conventional | 5.358768163 | 5.445773815 | -0.087 | 0.23 |
| Knee replacement, rdecision’s vignette SM02, PSA (2,000 runs; PExEasy 10,000 samples) | mean QALYs | Computer-assisted | 5.374459334 | 5.460850335 | -0.086 | 0.23 |
| Knee replacement, rdecision’s vignette SM02, PSA (2,000 runs; PExEasy 10,000 samples) | SD of the incremental cost | Computer-assisted | 432.9054347 | 442.1797657 | -9.3 | 46 |
| Knee replacement, rdecision’s vignette SM02, PSA (2,000 runs; PExEasy 10,000 samples) | SD of the incremental QALYs | Computer-assisted | 0.03498690136 | 0.03425990251 | 0.00073 | 0.0031 |

The HIV vignette also shows the 1,000 runs of the workbook of Briggs et
al. (2006), rdecision’s data `BriggsEx47`, rounded to 0.01 life years
and whole pounds but for the first run. The workbook corrects half
cycles for the costs as well as the life years: with the costs counted
at the end of each cycle, as in the vignette, PExEasy’s mean costs are
1.9 standard errors of the difference below the workbook’s, and 0.2 with
`correction = "trapezoid"`. PExEasy’s example as it is, whose relative
risk has the median 0.509, with that correction and its medical costs
drawn as two inputs each, as in the vignette, agrees with the workbook’s
runs within four standard errors:

| Quantity | Strategy | PExEasy | Briggs et al. | Difference | Allowed (4 SE) |
|:---|:---|---:|---:|---:|---:|
| mean cost | Monotherapy | 45,778.09405 | 45,924.07046 | -150 | 2600 |
| mean cost | Combination | 51,607.11511 | 51,758.73609 | -150 | 2500 |
| mean life years | Monotherapy | 8.487481717 | 8.487959421 | -0.00048 | 0.027 |
| mean life years | Combination | 9.41380715 | 9.412582939 | 0.0012 | 0.035 |
| SD of the incremental cost | Combination | 1,725.211608 | 1,796.029504 | -71 | 250 |
| SD of the incremental life years | Combination | 0.170050368 | 0.1737336516 | -0.0037 | 0.017 |

## Budget impact

A budget impact analysis estimates what adopting a new technology would
cost the budget holder in each of the next few years (Sullivan et
al. 2014). In PExEasy the model’s budget table gives the number of
people who start each strategy in each year without the technology (the
current mix) and with it (the new mix).
[`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
follows each year’s starters as a cohort of the model, from the model’s
start, and adds up the cohorts. The costs are not discounted.

heemod does the same calculation with an open cohort: `run_model()` with
the people who start in year 1 as `init`, and those of later years
joining at the start of their year through `define_inflow()`. The check
uses a three-state model (healthy, sick, dead) with a drug cost and a
cost of care. The new drug costs four times as much and lowers the risk
of getting sick by a hazard ratio of 0.6. Each strategy and mix was run
for five years with annual and monthly cycles. In the current mix, 1,000
people start the standard strategy in year 1 (most of them already
treated) and 200 in each later year. In the new mix, the new drug takes
20% of the starters in year 1, rising to 70% in year 5. The table shows
PExEasy’s costs of each year and their largest relative difference from
heemod’s:

| Cycles | Quantity | Year 1 | Year 2 | Year 3 | Year 4 | Year 5 | Largest relative difference from heemod |
|:---|:---|---:|---:|---:|---:|---:|---:|
| Annual | Budget impact | 600,000 | 761,802 | 967,247 | 1,211,491 | 1,490,550 | 6e-16 |
| Annual | Cost, current mix | 1,200,000 | 1,796,000 | 2,345,480 | 2,850,272 | 3,312,552 | 0 |
| Annual | Drug cost, current mix | 1,000,000 | 1,080,000 | 1,150,400 | 1,212,352 | 1,266,870 | 0 |
| Annual | Care cost, current mix | 200,000 | 716,000 | 1,195,080 | 1,637,920 | 2,045,682 | 1e-16 |
| Annual | Cost, new mix | 1,800,000 | 2,557,802 | 3,312,727 | 4,061,763 | 4,803,102 | 2e-16 |
| Annual | Drug cost, new mix | 1,600,000 | 1,878,992 | 2,194,384 | 2,544,104 | 2,926,142 | 0 |
| Annual | Care cost, new mix | 200,000 | 678,809 | 1,118,343 | 1,517,660 | 1,876,960 | 2e-16 |
| Monthly | Budget impact | 564,575 | 722,410 | 921,942 | 1,158,879 | 1,429,656 | 2e-15 |
| Monthly | Cost, current mix | 1,355,556 | 1,893,583 | 2,389,391 | 2,844,768 | 3,261,767 | 3e-16 |
| Monthly | Drug cost, current mix | 944,615 | 1,021,925 | 1,090,101 | 1,150,220 | 1,203,237 | 2e-16 |
| Monthly | Care cost, current mix | 410,941 | 871,657 | 1,299,291 | 1,694,547 | 2,058,530 | 3e-16 |
| Monthly | Cost, new mix | 1,920,131 | 2,615,992 | 3,311,333 | 4,003,647 | 4,691,422 | 5e-16 |
| Monthly | Drug cost, new mix | 1,525,867 | 1,796,284 | 2,102,243 | 2,441,720 | 2,812,760 | 4e-16 |
| Monthly | Care cost, new mix | 394,264 | 819,708 | 1,209,091 | 1,561,927 | 1,878,662 | 7e-16 |

Two conventions had to be matched. heemod’s `"beginning"` method counts
each cycle at its start, as PExEasy’s correction `"start"` does, and
counts people in the cycle they join. Its other methods also count the
people who join at the start of a cycle at the end of the cycle before,
which PExEasy does not: each cohort starts when its people do. And
heemod’s `model_time` counts the cycles since the first people started,
for every cohort, so a probability or cost that depends on it follows
the calendar. In PExEasy, `time` is the time since each cohort started.
The model therefore has no values that change over time.

The budget impact of a PSA is that of each of its samples. The same
model, with annual cycles, was given a beta distribution for the yearly
risk of getting sick (standard error 0.02) and a lognormal one for the
hazard ratio (standard error 0.1), and three samples were drawn with
`pex_run_psa(seed = 12345)`. heemod was run at each sample’s two values.
The table shows each sample’s budget impact in PExEasy and the largest
relative difference from heemod’s. Year 1 is the same in every sample,
as its costs are counted at the start, when everyone is healthy.

| Sample | Year 1 | Year 2 | Year 3 | Year 4 | Year 5 | Largest relative difference from heemod |
|:---|---:|---:|---:|---:|---:|---:|
| 1 | 600,000 | 755,956 | 954,302 | 1,189,784 | 1,458,091 | 6e-16 |
| 2 | 600,000 | 746,240 | 935,425 | 1,161,818 | 1,420,858 | 1e-15 |
| 3 | 600,000 | 751,862 | 947,411 | 1,181,307 | 1,449,286 | 5e-16 |

The budget impact of a scenario analysis is that of each run, with the
costs of the run’s own model and the people of the budget table. The
same model, with annual cycles, was given two scenarios: a yearly risk
of getting sick of 0.05 rather than 0.1 (“Slower progression”) and a
hazard ratio of 0.8 rather than 0.6 (“Smaller effect”). heemod was run
at each scenario’s values. The table shows the budget impact of the base
case and of each scenario in PExEasy and the largest relative difference
from heemod’s. As in the PSA, year 1 is the same in every run.

| Scenario | Year 1 | Year 2 | Year 3 | Year 4 | Year 5 | Largest relative difference from heemod |
|:---|---:|---:|---:|---:|---:|---:|
| Base case | 600,000 | 761,802 | 967,247 | 1,211,491 | 1,490,550 | 6e-16 |
| Slower progression | 600,000 | 794,849 | 1,037,517 | 1,324,908 | 1,654,290 | 6e-16 |
| Smaller effect | 600,000 | 764,933 | 971,649 | 1,215,290 | 1,491,724 | 0 |

## dampack and BCEA

[`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md) was
compared with `calculate_icers()` from dampack (Alarid-Escudero et
al. 2024) on dampack’s example of 100 strategies, many of them strongly
or extendedly dominated: all 100 strategies have the same status, and
the five ICERs on the efficiency frontier are the same.

The same comparison was made on the examples of dampack’s vignettes
“Basic Cost Effectiveness Analysis” (five HIV screening strategies,
whose costs and QALYs are typed in its code, and the mean costs and
effects of a PSA of 11 strategies against *C. difficile* infection) and
“Probabilistic Sensitivity Analysis: Analysis” (the means of its example
PSA of three strategies). Each strategy has the same status, and the
incremental costs, incremental effects and ICERs on the efficiency
frontier are the same:

| Example | Vignette | Same status | On the frontier | Largest relative difference |
|:---|:---|---:|---:|---:|
| HIV screening | basic cost-effectiveness analysis | 5 of 5 | 4 | 0 |
| psa_cdiff means | basic cost-effectiveness analysis | 11 of 11 | 6 | 0 |
| example_psa means | PSA analysis | 3 of 3 | 2 | 0 |

Every incremental cost, effect and ICER

| Model | Quantity | Strategy | PExEasy | dampack | Difference |
|:---|:---|:---|---:|---:|---:|
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | incremental cost | one time | 1,000 | 1,000 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | incremental cost | 5yr | 1,020 | 1,020 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | incremental cost | 3yr | 420 | 420 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | incremental effect | one time | 0.02666666667 | 0.02666666667 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | incremental effect | 5yr | 0.0175 | 0.0175 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | incremental effect | 3yr | 0.004166666667 | 0.004166666667 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | ICER | one time | 37,500 | 37,500 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | ICER | 5yr | 58,285.71429 | 58,285.71429 | 0 |
| HIV screening, dampack’s basic cost-effectiveness analysis vignette | ICER | 3yr | 100,800 | 100,800 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental cost | s27 | 205.2466477 | 205.2466477 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental cost | s33 | 101.0061134 | 101.0061134 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental cost | s31 | 291.8155903 | 291.8155903 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental cost | s43 | 138.0393797 | 138.0393797 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental cost | s44 | 593.6685836 | 593.6685836 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental effect | s27 | 0.07410014939 | 0.07410014939 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental effect | s33 | 0.02484756256 | 0.02484756256 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental effect | s31 | 0.05771416103 | 0.05771416103 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental effect | s43 | 0.0162318759 | 0.0162318759 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | incremental effect | s44 | 0.01547517058 | 0.01547517058 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | ICER | s27 | 2,769.854709 | 2,769.854709 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | ICER | s33 | 4,065.031052 | 4,065.031052 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | ICER | s31 | 5,056.221647 | 5,056.221647 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | ICER | s43 | 8,504.216062 | 8,504.216062 | 0 |
| psa_cdiff means, dampack’s basic cost-effectiveness analysis vignette | ICER | s44 | 38,362.65199 | 38,362.65199 | 0 |
| example_psa means, dampack’s PSA analysis vignette | incremental cost | Chemo | 14,771.92073 | 14,771.92073 | 0 |
| example_psa means, dampack’s PSA analysis vignette | incremental effect | Chemo | 0.383766887 | 0.383766887 | 0 |
| example_psa means, dampack’s PSA analysis vignette | ICER | Chemo | 38,491.91065 | 38,491.91065 | 0 |

[`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) and
[`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) were
compared with dampack’s `ceac()` and `calc_evpi()` and with BCEA’s
`multi.ce()` (Baio et al. 2017): the probability that each strategy is
the most cost-effective, the strategy with the highest expected net
benefit (the acceptability frontier), and the expected value of perfect
information per person. The probabilistic results come from both
packages’ examples (dampack: three strategies, 10,000 samples; BCEA:
four smoking cessation interventions, 500 samples) and from 1,000-sample
PSAs of the HIV and Sick-Sicker examples in PExEasy.
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) makes the
packages’ samples into PExEasy PSAs, their columns taken in order.

| Compared with | PSA | WTP values | Same optimal strategy | Largest CEAC difference | Largest EVPI difference |
|:---|:---|---:|---:|---:|---:|
| dampack 1.0.2.1000 | example_psa_obj, 3 strategies | 15 | 15 of 15 | 2e-4 | 0.002 |
| dampack 1.0.2.1000 | Sick-Sicker, PExEasy PSA (1,000) | 9 | 9 of 9 | 0 | 3e-10 |
| BCEA 2.4.83 | Smoking cessation, 4 strategies | 11 | 11 of 11 | 0 | 5e-14 |
| BCEA 2.4.83 | HIV, PExEasy PSA (1,000) | 11 | 11 of 11 | 0 | 2e-11 |

The only differences beyond rounding are in dampack’s example. dampack
picks the best strategy in each sample with
[`max.col()`](https://rdrr.io/r/base/maxCol.html), which treats values
within 1e-5 of the largest one (relative to the largest absolute value)
as tied and breaks such ties at random. PExEasy, like BCEA, takes the
exact maximum. A handful of the 10,000 samples have such near-ties,
which moves a CEAC probability by one or two samples (1e-4 or 2e-4) and
the EVPI by at most 0.0015 (a relative difference of 6e-8). The checks
allow for exactly these samples and no others.

[`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md)
was compared with dampack’s `calc_exp_loss()` on the same two PSAs: the
expected loss of each strategy at each threshold, the net monetary
benefit given up on average by choosing it rather than the best strategy
in each sample (Alarid-Escudero et al. 2019), and the strategy with the
lowest expected loss. dampack picks each sample’s best strategy with
[`max.col()`](https://rdrr.io/r/base/maxCol.html) here too, so the same
near-ties allow the same differences as for the EVPI.

| Compared with | PSA | Expected losses | Same optimal strategy | Largest difference | Largest relative difference |
|:---|:---|---:|---:|---:|---:|
| dampack 1.0.2.1000 | example_psa_obj, 3 strategies | 45 | 15 of 15 | 0.002 | 7e-8 |
| dampack 1.0.2.1000 | Sick-Sicker, PExEasy PSA (1,000) | 36 | 9 of 9 | 6e-10 | 1e-12 |

### Deterministic sensitivity analysis

dampack’s vignette “Deterministic Sensitivity Analysis: Generation”
builds a Sick-Sicker model of its own with three strategies:
No_Treatment; Treatment_A, which raises the utility of the Sick state;
and Treatment_B, which lowers the probability of becoming Sicker. It
varies four parameters one at a time, each at 100 values
(`run_owsa_det()`), and two of them together on a grid of 50 by 50
values (`run_twsa_det()`). Its code was run unchanged, without its
plots, and the same model was built in PExEasy and run with
[`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
(both ends of each range),
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
(the incremental net monetary benefit at the same 100 values, and the
value at which the best strategy changes) and
[`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md) (the
same 2,500 combinations). Three things had to be matched:

- The vignette counts the cohort at the end of each cycle and discounts
  each cycle from its end: `correction = "end"` and
  `discount_timing = "end"`.
- Its life years also count the whole cohort at time 0, so they are one
  more than PExEasy’s. The tables add 1 to PExEasy’s life years.
- Its `simulate_strategies()` gives the Sick state the cost and utility
  of the Sicker state, and the other way round
  (`c_S1 = c_S2, c_S2 = c_S1`, and the same for the utilities), except
  where a strategy sets them: Treatment_A sets the Sick utility and both
  costs, Treatment_B both costs. Without treatment, Sicker therefore
  costs less than Sick (4,000 against 15,000 a year) and has the higher
  utility (0.75 against 0.5). This looks unintended, but the PExEasy
  model does the same, so that the two can be compared.

The base case agrees exactly:

| Quantity | Strategy | PExEasy | dampack | Difference |
|:---|:---|---:|---:|---:|
| cost | No_Treatment | 112,005.3619 | 112,005.3619 | 1e-10 |
| cost | Treatment_A | 276,350.3509 | 276,350.3509 | 2.9e-10 |
| cost | Treatment_B | 248,990.2335 | 248,990.2335 | 2.9e-10 |
| QALYs | No_Treatment | 21.66566985 | 21.66566985 | 3.9e-14 |
| QALYs | Treatment_A | 23.31164174 | 23.31164174 | 3.2e-14 |
| QALYs | Treatment_B | 22.49848862 | 22.49848862 | 3.2e-14 |
| life years, plus 1 for time 0 | No_Treatment | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0 | Treatment_A | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0 | Treatment_B | 26.95238331 | 26.95238331 | 5e-14 |
| net monetary benefit at 100,000 | No_Treatment | 2,054,561.624 | 2,054,561.624 | 3.5e-9 |
| net monetary benefit at 100,000 | Treatment_A | 2,054,813.823 | 2,054,813.823 | 3e-9 |
| net monetary benefit at 100,000 | Treatment_B | 2,000,858.628 | 2,000,858.628 | 3e-9 |

The one-way analyses vary the utility with Treatment_A (`u_trtA`), its
cost (`c_trtA`), the hazard ratio of becoming Sicker with Treatment_B
(`hr_S1S2_trtB`) and the rate of death from the Healthy state (`r_HD`).
At both ends of each range, the costs, QALYs, life years and net
monetary benefits of the three strategies agree exactly (96 numbers; the
largest relative difference is 2e-15). At the 100 values of each
parameter, the incremental net monetary benefits of Treatment_A and
Treatment_B differ from dampack’s by at most 2e-15 of the largest net
benefit, and the best strategy is the same at every value. dampack’s
`owsa_opt_strat()` shows the best strategy at each of its 100 values, so
it places a change of the best strategy between two neighbouring values.
[`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
finds the value itself, and it falls between the same two values:

| Parameter | Range | Largest INMB difference | Same best strategy | Best strategy | Changes at (PExEasy) | dampack: between |
|:---|:---|---:|---:|:---|---:|---:|
| u_trtA | 0.9 to 1 | 1e-15 | 100 of 100 | No_Treatment to Treatment_A | 0.94931 | 0.94848 and 0.94949 |
| c_trtA | 9,000 to 24,000 | 7e-16 | 100 of 100 | Treatment_A to No_Treatment | 12,024 | 11,879 and 12,030 |
| hr_S1S2_trtB | 0.3 to 0.9 | 1e-15 | 100 of 100 | Treatment_B to Treatment_A | 0.46141 | 0.45758 and 0.46364 |
| r_HD | 0.001 to 0.003 | 2e-15 | 100 of 100 | No_Treatment to Treatment_A | 0.0019902 | 0.0019899 and 0.0020101 |

Every end of the one-way ranges

| Quantity | Strategy | PExEasy | dampack | Difference |
|:---|:---|---:|---:|---:|
| cost, r_HD = 0.001 (low) | No_Treatment | 120,081.8171 | 120,081.8171 | 0 |
| cost, r_HD = 0.001 (low) | Treatment_A | 319,027.1746 | 319,027.1746 | 0 |
| cost, r_HD = 0.001 (low) | Treatment_B | 282,387.3655 | 282,387.3655 | 5.8e-11 |
| cost, r_HD = 0.003 (high) | No_Treatment | 105,534.6337 | 105,534.6337 | -1.5e-11 |
| cost, r_HD = 0.003 (high) | Treatment_A | 244,010.1374 | 244,010.1374 | -2.9e-11 |
| cost, r_HD = 0.003 (high) | Treatment_B | 223,331.3147 | 223,331.3147 | 0 |
| cost, hr_S1S2_trtB = 0.3 (low) | No_Treatment | 112,005.3619 | 112,005.3619 | 1e-10 |
| cost, hr_S1S2_trtB = 0.3 (low) | Treatment_A | 276,350.3509 | 276,350.3509 | 2.9e-10 |
| cost, hr_S1S2_trtB = 0.3 (low) | Treatment_B | 208,004.5731 | 208,004.5731 | 1.7e-10 |
| cost, hr_S1S2_trtB = 0.9 (high) | No_Treatment | 112,005.3619 | 112,005.3619 | 1e-10 |
| cost, hr_S1S2_trtB = 0.9 (high) | Treatment_A | 276,350.3509 | 276,350.3509 | 2.9e-10 |
| cost, hr_S1S2_trtB = 0.9 (high) | Treatment_B | 278,819.5109 | 278,819.5109 | 4.7e-10 |
| cost, c_trtA = 9000 (low) | No_Treatment | 112,005.3619 | 112,005.3619 | 1e-10 |
| cost, c_trtA = 9000 (low) | Treatment_A | 244,417.9954 | 244,417.9954 | 2.6e-10 |
| cost, c_trtA = 9000 (low) | Treatment_B | 248,990.2335 | 248,990.2335 | 2.9e-10 |
| cost, c_trtA = 24000 (high) | No_Treatment | 112,005.3619 | 112,005.3619 | 1e-10 |
| cost, c_trtA = 24000 (high) | Treatment_A | 404,079.7729 | 404,079.7729 | 5.2e-10 |
| cost, c_trtA = 24000 (high) | Treatment_B | 248,990.2335 | 248,990.2335 | 2.9e-10 |
| cost, u_trtA = 0.9 (low) | No_Treatment | 112,005.3619 | 112,005.3619 | 1e-10 |
| cost, u_trtA = 0.9 (low) | Treatment_A | 276,350.3509 | 276,350.3509 | 2.9e-10 |
| cost, u_trtA = 0.9 (low) | Treatment_B | 248,990.2335 | 248,990.2335 | 2.9e-10 |
| cost, u_trtA = 1 (high) | No_Treatment | 112,005.3619 | 112,005.3619 | 1e-10 |
| cost, u_trtA = 1 (high) | Treatment_A | 276,350.3509 | 276,350.3509 | 2.9e-10 |
| cost, u_trtA = 1 (high) | Treatment_B | 248,990.2335 | 248,990.2335 | 2.9e-10 |
| QALYs, r_HD = 0.001 (low) | No_Treatment | 23.18522058 | 23.18522058 | -7.1e-15 |
| QALYs, r_HD = 0.001 (low) | Treatment_A | 24.87254207 | 24.87254207 | 0 |
| QALYs, r_HD = 0.001 (low) | Treatment_B | 23.82565008 | 23.82565008 | 0 |
| QALYs, r_HD = 0.003 (high) | No_Treatment | 20.4473413 | 20.4473413 | -7.1e-15 |
| QALYs, r_HD = 0.003 (high) | Treatment_A | 22.05372175 | 22.05372175 | -7.1e-15 |
| QALYs, r_HD = 0.003 (high) | Treatment_B | 21.3988273 | 21.3988273 | -7.1e-15 |
| QALYs, hr_S1S2_trtB = 0.3 (low) | No_Treatment | 21.66566985 | 21.66566985 | 3.9e-14 |
| QALYs, hr_S1S2_trtB = 0.3 (low) | Treatment_A | 23.31164174 | 23.31164174 | 3.2e-14 |
| QALYs, hr_S1S2_trtB = 0.3 (low) | Treatment_B | 23.36230077 | 23.36230077 | 2.1e-14 |
| QALYs, hr_S1S2_trtB = 0.9 (high) | No_Treatment | 21.66566985 | 21.66566985 | 3.9e-14 |
| QALYs, hr_S1S2_trtB = 0.9 (high) | Treatment_A | 23.31164174 | 23.31164174 | 3.2e-14 |
| QALYs, hr_S1S2_trtB = 0.9 (high) | Treatment_B | 21.84768162 | 21.84768162 | 2.8e-14 |
| QALYs, c_trtA = 9000 (low) | No_Treatment | 21.66566985 | 21.66566985 | 3.9e-14 |
| QALYs, c_trtA = 9000 (low) | Treatment_A | 23.31164174 | 23.31164174 | 3.2e-14 |
| QALYs, c_trtA = 9000 (low) | Treatment_B | 22.49848862 | 22.49848862 | 3.2e-14 |
| QALYs, c_trtA = 24000 (high) | No_Treatment | 21.66566985 | 21.66566985 | 3.9e-14 |
| QALYs, c_trtA = 24000 (high) | Treatment_A | 23.31164174 | 23.31164174 | 3.2e-14 |
| QALYs, c_trtA = 24000 (high) | Treatment_B | 22.49848862 | 22.49848862 | 3.2e-14 |
| QALYs, u_trtA = 0.9 (low) | No_Treatment | 21.66566985 | 21.66566985 | 3.9e-14 |
| QALYs, u_trtA = 0.9 (low) | Treatment_A | 23.12875597 | 23.12875597 | 2.8e-14 |
| QALYs, u_trtA = 0.9 (low) | Treatment_B | 22.49848862 | 22.49848862 | 3.2e-14 |
| QALYs, u_trtA = 1 (high) | No_Treatment | 21.66566985 | 21.66566985 | 3.9e-14 |
| QALYs, u_trtA = 1 (high) | Treatment_A | 23.4945275 | 23.4945275 | 3.9e-14 |
| QALYs, u_trtA = 1 (high) | Treatment_B | 22.49848862 | 22.49848862 | 3.2e-14 |
| life years, plus 1 for time 0, r_HD = 0.001 (low) | No_Treatment | 28.18171521 | 28.18171521 | 3.6e-15 |
| life years, plus 1 for time 0, r_HD = 0.001 (low) | Treatment_A | 28.18171521 | 28.18171521 | 3.6e-15 |
| life years, plus 1 for time 0, r_HD = 0.001 (low) | Treatment_B | 28.61362147 | 28.61362147 | 3.6e-15 |
| life years, plus 1 for time 0, r_HD = 0.003 (high) | No_Treatment | 24.69857552 | 24.69857552 | -1.1e-14 |
| life years, plus 1 for time 0, r_HD = 0.003 (high) | Treatment_A | 24.69857552 | 24.69857552 | -1.1e-14 |
| life years, plus 1 for time 0, r_HD = 0.003 (high) | Treatment_B | 25.58943223 | 25.58943223 | -7.1e-15 |
| life years, plus 1 for time 0, hr_S1S2_trtB = 0.3 (low) | No_Treatment | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, hr_S1S2_trtB = 0.3 (low) | Treatment_A | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, hr_S1S2_trtB = 0.3 (low) | Treatment_B | 27.68364308 | 27.68364308 | 2.5e-14 |
| life years, plus 1 for time 0, hr_S1S2_trtB = 0.9 (high) | No_Treatment | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, hr_S1S2_trtB = 0.9 (high) | Treatment_A | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, hr_S1S2_trtB = 0.9 (high) | Treatment_B | 26.39712753 | 26.39712753 | 2.5e-14 |
| life years, plus 1 for time 0, c_trtA = 9000 (low) | No_Treatment | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, c_trtA = 9000 (low) | Treatment_A | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, c_trtA = 9000 (low) | Treatment_B | 26.95238331 | 26.95238331 | 5e-14 |
| life years, plus 1 for time 0, c_trtA = 24000 (high) | No_Treatment | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, c_trtA = 24000 (high) | Treatment_A | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, c_trtA = 24000 (high) | Treatment_B | 26.95238331 | 26.95238331 | 5e-14 |
| life years, plus 1 for time 0, u_trtA = 0.9 (low) | No_Treatment | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, u_trtA = 0.9 (low) | Treatment_A | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, u_trtA = 0.9 (low) | Treatment_B | 26.95238331 | 26.95238331 | 5e-14 |
| life years, plus 1 for time 0, u_trtA = 1 (high) | No_Treatment | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, u_trtA = 1 (high) | Treatment_A | 26.2411283 | 26.2411283 | 3.9e-14 |
| life years, plus 1 for time 0, u_trtA = 1 (high) | Treatment_B | 26.95238331 | 26.95238331 | 5e-14 |
| net monetary benefit at 100,000, r_HD = 0.001 (low) | No_Treatment | 2,198,440.241 | 2,198,440.241 | -4.7e-10 |
| net monetary benefit at 100,000, r_HD = 0.001 (low) | Treatment_A | 2,168,227.032 | 2,168,227.032 | 0 |
| net monetary benefit at 100,000, r_HD = 0.001 (low) | Treatment_B | 2,100,177.643 | 2,100,177.643 | 0 |
| net monetary benefit at 100,000, r_HD = 0.003 (high) | No_Treatment | 1,939,199.497 | 1,939,199.497 | -9.3e-10 |
| net monetary benefit at 100,000, r_HD = 0.003 (high) | Treatment_A | 1,961,362.037 | 1,961,362.037 | -4.7e-10 |
| net monetary benefit at 100,000, r_HD = 0.003 (high) | Treatment_B | 1,916,551.416 | 1,916,551.416 | -9.3e-10 |
| net monetary benefit at 100,000, hr_S1S2_trtB = 0.3 (low) | No_Treatment | 2,054,561.624 | 2,054,561.624 | 3.5e-9 |
| net monetary benefit at 100,000, hr_S1S2_trtB = 0.3 (low) | Treatment_A | 2,054,813.823 | 2,054,813.823 | 3e-9 |
| net monetary benefit at 100,000, hr_S1S2_trtB = 0.3 (low) | Treatment_B | 2,128,225.503 | 2,128,225.503 | 2.3e-9 |
| net monetary benefit at 100,000, hr_S1S2_trtB = 0.9 (high) | No_Treatment | 2,054,561.624 | 2,054,561.624 | 3.5e-9 |
| net monetary benefit at 100,000, hr_S1S2_trtB = 0.9 (high) | Treatment_A | 2,054,813.823 | 2,054,813.823 | 3e-9 |
| net monetary benefit at 100,000, hr_S1S2_trtB = 0.9 (high) | Treatment_B | 1,905,948.651 | 1,905,948.651 | 2.3e-9 |
| net monetary benefit at 100,000, c_trtA = 9000 (low) | No_Treatment | 2,054,561.624 | 2,054,561.624 | 3.5e-9 |
| net monetary benefit at 100,000, c_trtA = 9000 (low) | Treatment_A | 2,086,746.179 | 2,086,746.179 | 2.8e-9 |
| net monetary benefit at 100,000, c_trtA = 9000 (low) | Treatment_B | 2,000,858.628 | 2,000,858.628 | 3e-9 |
| net monetary benefit at 100,000, c_trtA = 24000 (high) | No_Treatment | 2,054,561.624 | 2,054,561.624 | 3.5e-9 |
| net monetary benefit at 100,000, c_trtA = 24000 (high) | Treatment_A | 1,927,084.401 | 1,927,084.401 | 2.8e-9 |
| net monetary benefit at 100,000, c_trtA = 24000 (high) | Treatment_B | 2,000,858.628 | 2,000,858.628 | 3e-9 |
| net monetary benefit at 100,000, u_trtA = 0.9 (low) | No_Treatment | 2,054,561.624 | 2,054,561.624 | 3.5e-9 |
| net monetary benefit at 100,000, u_trtA = 0.9 (low) | Treatment_A | 2,036,525.247 | 2,036,525.247 | 2.6e-9 |
| net monetary benefit at 100,000, u_trtA = 0.9 (low) | Treatment_B | 2,000,858.628 | 2,000,858.628 | 3e-9 |
| net monetary benefit at 100,000, u_trtA = 1 (high) | No_Treatment | 2,054,561.624 | 2,054,561.624 | 3.5e-9 |
| net monetary benefit at 100,000, u_trtA = 1 (high) | Treatment_A | 2,073,102.4 | 2,073,102.4 | 3.5e-9 |
| net monetary benefit at 100,000, u_trtA = 1 (high) | Treatment_B | 2,000,858.628 | 2,000,858.628 | 3e-9 |

The two-way analysis varies `hr_S1S2_trtB` and `r_HD` together, each at
50 values. At all 2,500 combinations, the costs, QALYs and net monetary
benefits of the three strategies agree exactly, and the best strategy is
the same at 2,500 of 2,500. The largest relative differences over the
2,500 combinations are:

| Strategy     |  Cost | QALYs | Net monetary benefit |
|:-------------|------:|------:|---------------------:|
| No_Treatment | 2e-15 | 3e-15 |                3e-15 |
| Treatment_A  | 3e-15 | 2e-15 |                2e-15 |
| Treatment_B  | 3e-15 | 3e-15 |                4e-15 |

Nine of the 2,500 combinations

| Quantity | Strategy | PExEasy | dampack | Difference |
|:---|:---|---:|---:|---:|
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.001 | No_Treatment | 120,081.8171 | 120,081.8171 | 0 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.001 | Treatment_A | 319,027.1746 | 319,027.1746 | 0 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.001 | Treatment_B | 229,818.4016 | 229,818.4016 | 0 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.001 | No_Treatment | 120,081.8171 | 120,081.8171 | 0 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.001 | Treatment_A | 319,027.1746 | 319,027.1746 | 0 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.001 | Treatment_B | 281,477.628 | 281,477.628 | -5.8e-11 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.001 | No_Treatment | 120,081.8171 | 120,081.8171 | 0 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.001 | Treatment_A | 319,027.1746 | 319,027.1746 | 0 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.001 | Treatment_B | 320,738.6228 | 320,738.6228 | 0 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.001979592 | No_Treatment | 112,152.1833 | 112,152.1833 | 7.3e-11 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.001979592 | Treatment_A | 277,104.8955 | 277,104.8955 | 2.3e-10 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.001979592 | Treatment_B | 208,398.006 | 208,398.006 | -2.9e-11 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.001979592 | No_Treatment | 112,152.1833 | 112,152.1833 | 7.3e-11 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.001979592 | Treatment_A | 277,104.8955 | 277,104.8955 | 2.3e-10 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.001979592 | Treatment_B | 248,873.0274 | 248,873.0274 | 0 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.001979592 | No_Treatment | 112,152.1833 | 112,152.1833 | 7.3e-11 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.001979592 | Treatment_A | 277,104.8955 | 277,104.8955 | 2.3e-10 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.001979592 | Treatment_B | 279,561.6457 | 279,561.6457 | 0 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.003 | No_Treatment | 105,534.6337 | 105,534.6337 | -1.5e-11 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.003 | Treatment_A | 244,010.1374 | 244,010.1374 | -2.9e-11 |
| cost at hr_S1S2_trtB = 0.3, r_HD = 0.003 | Treatment_B | 190,813.1893 | 190,813.1893 | 0 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.003 | No_Treatment | 105,534.6337 | 105,534.6337 | -1.5e-11 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.003 | Treatment_A | 244,010.1374 | 244,010.1374 | -2.9e-11 |
| cost at hr_S1S2_trtB = 0.5938776, r_HD = 0.003 | Treatment_B | 222,769.6836 | 222,769.6836 | 0 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.003 | No_Treatment | 105,534.6337 | 105,534.6337 | -1.5e-11 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.003 | Treatment_A | 244,010.1374 | 244,010.1374 | -2.9e-11 |
| cost at hr_S1S2_trtB = 0.9, r_HD = 0.003 | Treatment_B | 246,970.643 | 246,970.643 | 8.7e-11 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.001 | No_Treatment | 23.18522058 | 23.18522058 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.001 | Treatment_A | 24.87254207 | 24.87254207 | 0 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.001 | Treatment_B | 24.49328969 | 24.49328969 | 0 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.001 | No_Treatment | 23.18522058 | 23.18522058 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.001 | Treatment_A | 24.87254207 | 24.87254207 | 0 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.001 | Treatment_B | 23.83738062 | 23.83738062 | 0 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.001 | No_Treatment | 23.18522058 | 23.18522058 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.001 | Treatment_A | 24.87254207 | 24.87254207 | 0 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.001 | Treatment_B | 23.32489492 | 23.32489492 | 0 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.001979592 | No_Treatment | 21.6933038 | 21.6933038 | 0 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.001979592 | Treatment_A | 23.34010163 | 23.34010163 | 1.4e-14 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.001979592 | Treatment_B | 23.38371177 | 23.38371177 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.001979592 | No_Treatment | 21.6933038 | 21.6933038 | 0 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.001979592 | Treatment_A | 23.34010163 | 23.34010163 | 1.4e-14 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.001979592 | Treatment_B | 22.53819679 | 22.53819679 | 0 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.001979592 | No_Treatment | 21.6933038 | 21.6933038 | 0 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.001979592 | Treatment_A | 23.34010163 | 23.34010163 | 1.4e-14 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.001979592 | Treatment_B | 21.87463623 | 21.87463623 | 0 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.003 | No_Treatment | 20.4473413 | 20.4473413 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.003 | Treatment_A | 22.05372175 | 22.05372175 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.3, r_HD = 0.003 | Treatment_B | 22.38293655 | 22.38293655 | 0 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.003 | No_Treatment | 20.4473413 | 20.4473413 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.003 | Treatment_A | 22.05372175 | 22.05372175 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.5938776, r_HD = 0.003 | Treatment_B | 21.41618401 | 21.41618401 | -3.6e-15 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.003 | No_Treatment | 20.4473413 | 20.4473413 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.003 | Treatment_A | 22.05372175 | 22.05372175 | -7.1e-15 |
| QALYs at hr_S1S2_trtB = 0.9, r_HD = 0.003 | Treatment_B | 20.65553048 | 20.65553048 | 0 |

### Generating a PSA

dampack’s vignette “Probabilistic Sensitivity Analysis: Generation”
draws 100 samples of 15 parameters with `gen_psa_samp()` and runs the
model of the vignette above on each with `run_psa()`. Its code was run
unchanged after `set.seed(2026)`, and PExEasy’s PSA was run on the same
draws: they were given to the model as a set of samples
([`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)),
which a PSA of as many samples takes in order. Two things had to be
matched:

- `run_psa()` replaces only the parameters that the base case names. The
  vignette draws `hr_S1`, `hr_S2` and `u_TrtA`, but the model reads
  `hr_S1D`, `hr_S2D` and `u_trtA`, so these three draws change nothing:
  `hr_S1D`, `hr_S2D` and `u_trtA` keep their base values in every
  sample. The set of samples holds the other 12 parameters.
- As in the deterministic analysis, dampack’s life years also count the
  cohort at time 0, so the tables add 1 to PExEasy’s.

The costs, QALYs, life years and net monetary benefits of every sample
agree exactly, and so do the probabilities that each strategy is the
best at 100,000 per QALY (dampack’s `ceac()`). The table shows the
means, the sample that differs most and the probabilities:

| Quantity | Strategy | PExEasy | dampack | Difference |
|:---|:---|---:|---:|---:|
| mean cost | No_Treatment | 109,651.4188 | 109,651.4188 | 1.5e-11 |
| mean cost | Treatment_A | 263,319.4567 | 263,319.4567 | 0 |
| mean cost | Treatment_B | 235,049.5927 | 235,049.5927 | 2.9e-11 |
| mean QALYs | No_Treatment | 21.91422968 | 21.91422968 | 0 |
| mean QALYs | Treatment_A | 23.51344173 | 23.51344173 | 3.6e-15 |
| mean QALYs | Treatment_B | 22.66774232 | 22.66774232 | 3.6e-15 |
| mean life years, plus 1 for time 0 | No_Treatment | 26.44935994 | 26.44935994 | 3.6e-15 |
| mean life years, plus 1 for time 0 | Treatment_A | 26.44935994 | 26.44935994 | 3.6e-15 |
| mean life years, plus 1 for time 0 | Treatment_B | 27.1023736 | 27.1023736 | 3.6e-15 |
| mean net monetary benefit at 100,000 | No_Treatment | 2,081,771.549 | 2,081,771.549 | 0 |
| mean net monetary benefit at 100,000 | Treatment_A | 2,088,024.716 | 2,088,024.716 | 0 |
| mean net monetary benefit at 100,000 | Treatment_B | 2,031,724.639 | 2,031,724.639 | 2.3e-10 |
| cost of the sample that differs most | No_Treatment | 94,414.74537 | 94,414.74537 | -2.9e-10 |
| cost of the sample that differs most | Treatment_A | 154,357.4047 | 154,357.4047 | -4.7e-10 |
| cost of the sample that differs most | Treatment_B | 222,031.1402 | 222,031.1402 | 7e-10 |
| QALYs of the sample that differs most | No_Treatment | 25.36685459 | 25.36685459 | -7.5e-14 |
| QALYs of the sample that differs most | Treatment_A | 24.97347131 | 24.97347131 | -7.1e-14 |
| QALYs of the sample that differs most | Treatment_B | 21.86390928 | 21.86390928 | -5.7e-14 |
| life years (plus 1) of the sample that differs most | No_Treatment | 27.38828524 | 27.38828524 | -7.1e-14 |
| life years (plus 1) of the sample that differs most | Treatment_A | 27.38828524 | 27.38828524 | -7.1e-14 |
| life years (plus 1) of the sample that differs most | Treatment_B | 27.16190732 | 27.16190732 | 7.8e-14 |
| net monetary benefit of the sample that differs most | No_Treatment | 1,925,488.472 | 1,925,488.472 | -5.8e-9 |
| net monetary benefit of the sample that differs most | Treatment_A | 1,994,987.121 | 1,994,987.121 | -6.1e-9 |
| net monetary benefit of the sample that differs most | Treatment_B | 1,901,727.155 | 1,901,727.155 | -5.1e-9 |
| probability of being optimal at 100,000 | No_Treatment | 0.46 | 0.46 | 0 |
| probability of being optimal at 100,000 | Treatment_A | 0.54 | 0.54 | 0 |
| probability of being optimal at 100,000 | Treatment_B | 0 | 0 | 0 |

The vignette gives three of its distributions by their parameters: a
beta distribution by `a, b`, a gamma distribution by `shape, scale` and
a log-normal one by its `mean, sd`. PExEasy takes a value and a standard
error: for the beta distribution its mean, *a* / (*a* + *b*), and
standard deviation; for the gamma distribution its mean, shape × scale,
and standard deviation, √shape × scale; for the log-normal distribution
its median, mean / √(1 + *cv*²) with *cv* = sd / mean, and the standard
deviation of its logarithm, √log(1 + *cv*²). The 2.5% and 97.5%
quantiles that
[`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
gives for these 11 parameters agree exactly with
[`qbeta()`](https://rdrr.io/r/stats/Beta.html),
[`qgamma()`](https://rdrr.io/r/stats/GammaDist.html) and
[`qlnorm()`](https://rdrr.io/r/stats/Lognormal.html), the last with the
parameters from dampack’s `lnorm_params()` (the largest relative
difference is 1e-16):

The quantiles of the vignette’s beta, gamma and log-normal distributions

| Parameter | Distribution | Quantile | PExEasy | dampack | Difference |
|:---|:---|:---|---:|---:|---:|
| p_HS1 | beta (a, b = 7.5, 42.5) | 2.5% | 0.06624573071 | 0.06624573071 | 4.2e-17 |
| p_HS1 | beta (a, b = 7.5, 42.5) | 97.5% | 0.2601355151 | 0.2601355151 | 0 |
| p_S1H | beta (a, b = 12, 12) | 2.5% | 0.3058780015 | 0.3058780015 | -1.1e-16 |
| p_S1H | beta (a, b = 12, 12) | 97.5% | 0.6941219985 | 0.6941219985 | 1.1e-16 |
| p_S1S2 | beta (a, b = 15, 133) | 2.5% | 0.05824549036 | 0.05824549036 | -6.9e-18 |
| p_S1S2 | beta (a, b = 15, 133) | 97.5% | 0.1546297553 | 0.1546297553 | 0 |
| hr_S1 | log-normal (mean, sd = 3, 0.5) | 2.5% | 2.139318044 | 2.139318044 | 0 |
| hr_S1 | log-normal (mean, sd = 3, 0.5) | 97.5% | 4.093246808 | 4.093246808 | 0 |
| hr_S2 | log-normal (mean, sd = 10, 0.5) | 2.5% | 9.055747326 | 9.055747326 | 0 |
| hr_S2 | log-normal (mean, sd = 10, 0.5) | 97.5% | 11.015173 | 11.015173 | 0 |
| hr_S1S2_trtB | log-normal (mean, sd = 0.6, 0.01) | 2.5% | 0.5806377029 | 0.5806377029 | 0 |
| hr_S1S2_trtB | log-normal (mean, sd = 0.6, 0.01) | 97.5% | 0.6198357874 | 0.6198357874 | 0 |
| c_H | gamma (shape, scale = 44.5, 45) | 2.5% | 1,457.850633 | 1,457.850633 | 0 |
| c_H | gamma (shape, scale = 44.5, 45) | 97.5% | 2,632.25429 | 2,632.25429 | 0 |
| c_S1 | gamma (shape, scale = 178, 22.5) | 2.5% | 3,438.235419 | 3,438.235419 | 4.5e-13 |
| c_S1 | gamma (shape, scale = 178, 22.5) | 97.5% | 4,614.369212 | 4,614.369212 | 0 |
| c_S2 | gamma (shape, scale = 900, 16.67) | 2.5% | 14,038.70532 | 14,038.70532 | 0 |
| c_S2 | gamma (shape, scale = 900, 16.67) | 97.5% | 15,998.87023 | 15,998.87023 | 1.8e-12 |
| c_trtA | gamma (shape, scale = 576, 21) | 2.5% | 11,128.21629 | 11,128.21629 | 0 |
| c_trtA | gamma (shape, scale = 576, 21) | 97.5% | 13,103.55916 | 13,103.55916 | 0 |
| c_trtB | gamma (shape, scale = 676, 19) | 2.5% | 11,893.89741 | 11,893.89741 | 0 |
| c_trtB | gamma (shape, scale = 676, 19) | 97.5% | 13,830.09057 | 13,830.09057 | 0 |

The vignette draws the four utilities from truncated normal
distributions, which PExEasy does not have. The draws of the three that
the model reads are among the samples above; in a model of its own, a
beta distribution with the same mean and standard error is the usual
choice for a utility.

### Value of information

dampack’s vignette “Value of Information” analyses its example PSA,
`example_psa`: 10,000 samples of the costs and effects of three
strategies (Chemo, Radio and Surgery) and of eight parameters. These are
the samples of `example_psa_obj`, whose EVPI at the vignette’s 15
thresholds is among the checks above. The vignette also estimates the
expected value of partial perfect information (EVPPI) of the
probabilities that surgery and chemotherapy fail (`pFailSurg` and
`pFailChemo`) at four thresholds, and the expected value of sample
information (EVSI) of a study of both at 50,000 per QALY, with 10 to 200
people for each.
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md), whose
methods the next section checks against mgcv, were run on the same
samples, made into a PSA by
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) with the
seed 1 for the study’s data and for the draws of the standard errors.

The two packages fit different regressions. For each strategy, dampack’s
`calc_evppi()` regresses its net benefit less that of the strategy with
the highest mean on mgcv’s spline of each parameter and their
interaction (`s()` and `ti()`, three basis functions each), and PExEasy
regresses its net benefit less that of the comparator on the tensor
product of the parameters’ cubic regression splines, with five knots
each. The estimates therefore differ by more than rounding. They are
compared with the standard error of PExEasy’s estimate (`se = TRUE`),
which measures how much the estimate moves with the uncertainty of its
regression’s fit, and agree if they are within two of them.

For the EVSI, dampack’s `calc_evsi()` takes the Gaussian approximation
of Jalal and Alarid-Escudero (2018): the EVPPI’s regression, predicted
with each parameter’s basis shrunk towards its mean by the square root
of *n* / (*n* + *n*₀), where *n* is the size of the study and *n*₀ the
“effective sample size” of the parameter’s prior.
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
simulates the study’s data instead (see “Sample information” below); its
design `"trial_binary"` counts the failures among *n* people for each
probability. For a beta prior with parameters *a* and *b*, the posterior
mean after *n* binomial observations varies, before they are seen, by
*n* / (*n* + *a* + *b*) of the prior’s variance, so the approximation
estimates the same EVSI when *n*₀ is *a* + *b*. For these samples, by
their means and variances, *a* + *b* is 99.6 for `pFailSurg` and 101.0
for `pFailChemo`, and the check sets *n*₀ to these values:

| Quantity | PExEasy | dampack | Standard error | Difference (standard errors) |
|:---|---:|---:|---:|---:|
| EVPPI, 50,000 per QALY | 5,979 | 5,997 | 138 | -0.13 |
| EVPPI, 100,000 per QALY | 8,179 | 8,213 | 253 | -0.14 |
| EVPPI, 200,000 per QALY | 13,509 | 13,559 | 478 | -0.11 |
| EVPPI, 300,000 per QALY | 18,983 | 19,052 | 702 | -0.10 |
| EVSI, n = 10 | 911 | 867 | 146 | 0.31 |
| EVSI, n = 50 | 2,844 | 2,774 | 159 | 0.43 |
| EVSI, n = 100 | 3,781 | 3,745 | 160 | 0.23 |
| EVSI, n = 200 | 4,596 | 4,578 | 156 | 0.11 |

PExEasy’s EVPPIs are 0.30% to 0.42% below dampack’s, as its regression
differs, and its EVSIs lie above dampack’s at some sizes and below at
others, within 0.43 standard errors.

Every EVPPI and EVSI

| Quantity | PExEasy | dampack | Standard error | Difference (standard errors) |
|:---|---:|---:|---:|---:|
| EVPPI, 50,000 per QALY | 5,979 | 5,997 | 138 | -0.13 |
| EVPPI, 100,000 per QALY | 8,179 | 8,213 | 253 | -0.14 |
| EVPPI, 200,000 per QALY | 13,509 | 13,559 | 478 | -0.11 |
| EVPPI, 300,000 per QALY | 18,983 | 19,052 | 702 | -0.10 |
| EVSI, n = 10 | 911 | 867 | 146 | 0.31 |
| EVSI, n = 20 | 1,553 | 1,562 | 154 | -0.06 |
| EVSI, n = 30 | 2,118 | 2,069 | 147 | 0.33 |
| EVSI, n = 40 | 2,445 | 2,460 | 152 | -0.10 |
| EVSI, n = 50 | 2,844 | 2,774 | 159 | 0.43 |
| EVSI, n = 60 | 3,048 | 3,034 | 156 | 0.09 |
| EVSI, n = 70 | 3,289 | 3,253 | 158 | 0.23 |
| EVSI, n = 80 | 3,477 | 3,440 | 160 | 0.23 |
| EVSI, n = 90 | 3,606 | 3,602 | 158 | 0.02 |
| EVSI, n = 100 | 3,781 | 3,745 | 160 | 0.23 |
| EVSI, n = 110 | 3,884 | 3,871 | 158 | 0.09 |
| EVSI, n = 120 | 3,996 | 3,983 | 159 | 0.08 |
| EVSI, n = 130 | 4,107 | 4,084 | 157 | 0.15 |
| EVSI, n = 140 | 4,204 | 4,175 | 158 | 0.18 |
| EVSI, n = 150 | 4,280 | 4,258 | 157 | 0.14 |
| EVSI, n = 160 | 4,355 | 4,333 | 156 | 0.14 |
| EVSI, n = 170 | 4,436 | 4,402 | 158 | 0.22 |
| EVSI, n = 180 | 4,476 | 4,465 | 156 | 0.06 |
| EVSI, n = 190 | 4,545 | 4,524 | 156 | 0.13 |
| EVSI, n = 200 | 4,596 | 4,578 | 156 | 0.11 |

The vignette itself sets *n*₀ to 50 for both parameters, which gives the
EVSI of parameters with about twice the variance of its samples. With
dampack 1.0.2.1000, that EVSI rises from 1,570 with 10 people to 5,182
with 200, 3.8 to 6.6 of PExEasy’s standard errors above PExEasy’s
estimates, so the check would see a prior sample size off by half; the
script stops if any of these values comes within two standard errors. It
is not compared, nor is the vignette’s metamodel (`metamodel()` and its
[`predict()`](https://rdrr.io/r/stats/predict.html), a regression of the
effect of chemotherapy on `pFailChemo` and `cChemo`), which has no
counterpart in PExEasy.

## mgcv and voi: EVPPI and EVSI

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
estimates the expected value of partial perfect information (EVPPI) of
each parameter by regression on the PSA samples (Strong, Oakley and
Brennan 2014), the method that voi, BCEA and dampack implement with the
mgcv package (Wood 2017). PExEasy fits the same regression in base R:
for each strategy against the comparator, mgcv’s cubic regression spline
with 10 knots, its penalty chosen by generalised cross-validation (GCV)
with a factor of 1.4 on the degrees of freedom, or the straight line
when its GCV score is lower. The check fits this regression with mgcv
itself for every uncertain parameter of 5,000-sample PSAs of the three
examples, at each model’s threshold except for the hip replacement
model: at its threshold of 20,000 per QALY only one parameter has an
EVPPI above 0, so it is checked at 2,200, near its ICER, where the
decision is uncertain.

| Model | WTP | Parameter | PExEasy | mgcv | Difference | Allowed |
|:---|---:|:---|---:|---:|---:|---:|
| HIV | 20,000 | rr_comb | 1.596940777 | 1.596940777 | -1.8e-12 | 0.016 |
| HIV | 20,000 | c_med_A | 0.6907950673 | 0.6940620007 | -0.0033 | 0.0069 |
| Total hip replacement | 2,200 | ageC | 12.09016574 | 12.09014846 | 1.7e-5 | 0.12 |
| Total hip replacement | 2,200 | lnrrNP1 | 11.59961676 | 11.59968711 | -7e-5 | 0.12 |
| Total hip replacement | 2,200 | c_revisionTHR | 9.965962881 | 9.965554386 | 0.00041 | 0.1 |
| Total hip replacement | 2,200 | cons | 9.593045871 | 9.593027877 | 1.8e-5 | 0.096 |
| Total hip replacement | 2,200 | u_successR | 7.433222475 | 7.433222475 | 1.4e-14 | 0.074 |
| Total hip replacement | 2,200 | u_successP | 6.574741885 | 6.574738117 | 3.8e-6 | 0.066 |
| Total hip replacement | 2,200 | lngamma | 6.024566103 | 6.024567206 | -1.1e-6 | 0.06 |
| Total hip replacement | 2,200 | rrr | 5.275351922 | 5.275351922 | -8.9e-16 | 0.053 |
| Total hip replacement | 2,200 | maleC | 3.25476836 | 3.254795336 | -2.7e-5 | 0.033 |
| Total hip replacement | 2,200 | omrRTHR | 2.660029715 | 2.660029715 | -3.1e-15 | 0.027 |
| Total hip replacement | 2,200 | omrPTHR | 1.188482432 | 1.188472686 | 9.7e-6 | 0.012 |
| Total hip replacement | 2,200 | u_revisionTHR | 0.9975063231 | 0.9975063231 | 3e-15 | 0.01 |
| Sick-Sicker | 100,000 | c_trtA | 196.4126959 | 196.4126959 | 0 | 2 |
| Sick-Sicker | 100,000 | c_trtB | 29.9114486 | 29.91139938 | 4.9e-5 | 0.3 |
| Sick-Sicker | 100,000 | u_S1 | 3.584344004 | 3.586347933 | -0.002 | 0.036 |

The other 23 parameters have an EVPPI of 0 in both. Where both choose
the straight line, the EVPPIs agree to rounding; where they choose a
spline, the fits can differ slightly, because near the straight line the
GCV score is almost flat and mgcv’s penalty matrix, through rounding,
penalises the straight line a little, so its search stops at a fit with
a slightly higher score than PExEasy’s. An EVPPI that rests on a few
samples in the tail of a parameter’s distribution then moves: the
largest difference is -0.0033 for c_med_A in the HIV model, 0.5% of its
EVPPI. The check allows 1%.

How many samples an EVPPI comes from matters. Near its ICER, the
decision in the hip replacement model is uncertain, and each of its
EVPPIs comes from more than a thousand of the 5,000 samples; that of
`c_trtA`, the cost of treatment A in the Sick-Sicker model, comes from
200. The other EVPPIs come from a few samples in a tail of the
parameter’s distribution, where the fitted incremental net benefit
changes the decision. Such estimates are imprecise: other samples or
other regression settings give other values, and an estimate can even
slightly exceed the EVPI, as the one for `rr_comb` does here (1.597
against an EVPI of 1.592 from the same samples). voi’s default
regression (Jackson and Heath 2024) has other settings: a cubic
regression spline with five knots, GCV without the factor of 1.4 and no
separate straight line. With voi 1.0.3 on the same samples, the EVPPIs
that come from many samples agree within 1%, except the two smallest of
the hip replacement model (`maleC` and `omrPTHR`), which voi puts about
5% higher: without the factor its fit follows the noise in the samples a
little more, which raises an EVPPI. Those that come from a few samples
differ by 1% (`rr_comb`) to 50% (`u_S1`).

### Groups of parameters

[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) also
estimates the EVPPI of a group of two to four parameters, such as those
one study would measure, by regression on the tensor product of the
parameters’ cubic regression splines with one penalty per parameter.
This is voi’s default regression for groups, mgcv’s
`te(..., bs = "cr")`, with five knots per parameter (four for four
parameters); PExEasy chooses the penalties by GCV with the factor of
1.4. The check fits the same regression with mgcv itself for three
groups of each example, each model near its ICER, where the decision is
uncertain and an EVPPI comes from many samples: HIV at 6,300 per life
year (its QALYs are life years), the hip replacement model at 2,200 per
QALY and the Sick-Sicker model at its threshold.

| Model | WTP | Group | Parameters | PExEasy | mgcv | Difference | Allowed |
|:---|---:|:---|:---|---:|---:|---:|---:|
| HIV | 6,300 | Effect and costs | rr_comb, c_med_A, c_med_B, c_med_C | 851.8159566 | 851.8106292 | 0.0053 | 8.5 |
| HIV | 6,300 | Costs in A, B and C | c_med_A, c_med_B, c_med_C | 788.4983438 | 788.4983442 | -3.4e-7 | 7.9 |
| HIV | 6,300 | Effect and cost in A | rr_comb, c_med_A | 761.5866206 | 761.5866278 | -7.2e-6 | 7.6 |
| Total hip replacement | 2,200 | Revision risk | lngamma, cons, lnrrNP1 | 15.59800184 | 15.5980764 | -7.5e-5 | 0.16 |
| Total hip replacement | 2,200 | Risk and cost of revision | lnrrNP1, c_revisionTHR | 15.38296552 | 15.38296398 | 1.5e-6 | 0.15 |
| Total hip replacement | 2,200 | Utilities | u_successP, u_revisionTHR, u_successR | 10.08069733 | 10.08068086 | 1.6e-5 | 0.1 |
| Sick-Sicker | 100,000 | Treatments | c_trtA, c_trtB | 229.344527 | 229.3448625 | -0.00034 | 2.3 |
| Sick-Sicker | 100,000 | Costs | c_H, c_S1, c_S2, c_trtA | 193.1593522 | 193.1593749 | -2.3e-5 | 1.9 |
| Sick-Sicker | 100,000 | Utilities | u_S1, u_S2, u_trtA | 137.6002261 | 136.6116443 | 0.99 | 1.4 |

8 of the 9 EVPPIs agree within 1e-5 of their value. At the same
penalties, the two give the same GCV score to about 1e-7, but with one
penalty per parameter the score can have several local minima, and the
two searches can stop at different ones. For the utilities of the
Sick-Sicker model, PExEasy’s search finds a lower score than mgcv’s for
two of the three comparisons and mgcv’s a lower one (by 1e-4) for the
third; the EVPPIs differ by 0.7%. The check allows 1%, as for one
parameter. With voi 1.0.3’s default (the same tensor product with mgcv’s
own knot placement and GCV without the factor of 1.4) on the same
samples, the nine EVPPIs agree with PExEasy’s within 2%.

mgcv’s search can also go to penalties of about 1e11 times the scale of
the data, where rounding in the penalty (about 1e-16 of its size) starts
to penalise the products of straight lines in each parameter, which have
no penalty in exact arithmetic; PExEasy keeps the penalties below 1e7
times the scale, where rounding is negligible. At HIV’s own threshold of
20,000, where the EVPI is about 1.6 per person and every EVPPI rests on
a few samples, the two then differ for the three state costs: 0.026 with
mgcv and 0.071 with PExEasy. There, both also give 2.09 for the
treatment effect and the cost in state A together, above the EVPI: such
estimates are imprecise, and the app and the report say so when an
estimate is more than 1% above the EVPI or a group’s is more than 1%
below that of one of its parameters.

### Groups of five or more parameters

A group of five or more parameters would need too many coefficients for
the tensor product (1,024 for five), so
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md)
estimates it by Gaussian process regression (Strong, Oakley and Brennan
2014), as voi does: the same model, priors, optimiser and samples,
written with Cholesky factors instead of inverses. The check runs voi’s
`evppi(method = "gp")` on the same 1,000 samples for a group of five of
each example, near its ICER as above, and a group of nine of the hip
replacement model, whose hyperparameters come from 250 samples rather
than 30 per parameter.

| Model | WTP | Group | Parameters | PExEasy | voi | Difference | Allowed |
|:---|---:|:---|:---|---:|---:|---:|---:|
| HIV | 6,300 | Effect, costs and transitions from A | rr_comb, c_med_A, c_med_B, c_med_C, n_AA | 852.6495969 | 852.6495969 | -4.9e-11 | 8.5e-7 |
| Total hip replacement | 2,200 | Revision risk, utilities and cost | lngamma, cons, ageC, maleC, lnrrNP1, u_successP, u_revisionTHR, u_successR, c_revisionTHR | 20.44882106 | 20.44882106 | -3.5e-13 | 2e-8 |
| Total hip replacement | 2,200 | Revision risk | lngamma, cons, ageC, maleC, lnrrNP1 | 15.7872961 | 15.7872961 | 1.3e-13 | 1.6e-8 |
| Sick-Sicker | 100,000 | Utilities and treatment costs | u_S1, u_S2, u_trtA, c_trtA, c_trtB | 973.3196197 | 973.3196197 | 0 | 9.7e-7 |

The largest difference is 6e-14 of the EVPPI. voi’s `evppi()` fits every
sample: its documentation gives 5,000 as the default of `maxSample`, but
`evppi()` passes none to `gp()`, and a smaller value stops with an
error. PExEasy fits the first 5,000 at most, the default of voi’s
`gp()`: for 6,000 HIV samples at 6,300 per life year, the group of five
above gives 844.29 per person with PExEasy and with voi’s `gp()`, to
1e-13 of it.

### Sample information

[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
estimates the expected value of sample information (EVSI) of a study of
a given design and size by the regression of Strong, Oakley, Brennan and
Breeze (2015), the default of voi’s `evsi()`: for each PSA sample, it
simulates the study’s data from the sample’s parameter values, summed up
in a statistic (the number of people with an event, or the mean of
normal observations), and regresses each strategy’s incremental net
benefit on the statistic with the EVPPI’s regressions, on two statistics
as on a group of two parameters. The check makes the statistics by the
rule in
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)’s help
and fits the same regressions to them with mgcv itself, on the 5,000
samples of the EVPPI checks, for five studies of seven sizes from 10 to
1,000 people (per group for the trial). For the hip replacement model at
2,200 per QALY: a study of the operative mortality of the primary
procedure (`omrPTHR`, whose statistic is the number of deaths), a trial
of it and of the operative mortality of a revision (`omrRTHR`), and a
study of the utility after a successful operation (`u_successP`, with a
standard deviation of 0.2 per person). For the Sick-Sicker model at its
threshold: studies of the cost of treatment A (`c_trtA`, standard
deviation 5,000) and of the utility of Sick (`u_S1`, 0.2). The table
shows each study’s EVSI at three of its sizes and the EVPPI of its
parameters, which the EVSI approaches as the study grows.

| Model | WTP | Study | 10 people | 100 people | 1,000 people | EVPPI | Largest relative difference |
|:---|---:|:---|---:|---:|---:|---:|---:|
| Total hip replacement | 2,200 | binary (omrPTHR) | 0.4038 | 0.9105 | 1.243 | 1.188 | 1e-4 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 0.8571 | 2.148 | 2.853 | 3.174 | 5e-5 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 2.567 | 5.363 | 6.402 | 6.575 | 2e-6 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 6.596 | 133.9 | 191.7 | 196.4 | 7e-5 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 0 | 0 | 4.657 | 3.584 | 5e-5 |

The 35 EVSIs agree within 1.5e-4 of their value; the check allows 1%, as
for the EVPPI. The reference fits are not simply mgcv’s own, because of
the study of `c_trtA` with 250 people: for strategy B, whose net benefit
does not depend on `c_trtA`, the GCV score has two minima, one at the
straight line and a lower one (by 4e-5 of the score) at about five
degrees of freedom, which follows noise in the samples. PExEasy’s
search, which covers the whole range of penalties, finds the lower one,
but mgcv’s search stops at the straight line from any starting value,
and the EVSI is then 174.29 instead of 159.87. So the reference is
mgcv’s fit at the penalty with the lowest score on a grid from 1e-4 to
1e14, refined by [`optimize()`](https://rdrr.io/r/stats/optimize.html),
or mgcv’s own fit if that scores lower.

Every EVSI

| Model | WTP | Study | People | PExEasy | mgcv | Difference | Allowed |
|:---|---:|:---|---:|---:|---:|---:|---:|
| Total hip replacement | 2,200 | binary (omrPTHR) | 10 | 0.4038315766 | 0.4037718972 | 6e-5 | 0.004 |
| Total hip replacement | 2,200 | binary (omrPTHR) | 25 | 1.123653177 | 1.12376901 | -0.00012 | 0.011 |
| Total hip replacement | 2,200 | binary (omrPTHR) | 50 | 1.058278942 | 1.058332458 | -5.4e-5 | 0.011 |
| Total hip replacement | 2,200 | binary (omrPTHR) | 100 | 0.9105121133 | 0.910512114 | -6.6e-10 | 0.0091 |
| Total hip replacement | 2,200 | binary (omrPTHR) | 250 | 1.114388394 | 1.114388395 | -1.8e-10 | 0.011 |
| Total hip replacement | 2,200 | binary (omrPTHR) | 500 | 1.207673702 | 1.207673702 | 1.8e-14 | 0.012 |
| Total hip replacement | 2,200 | binary (omrPTHR) | 1,000 | 1.242949901 | 1.242949901 | -8.6e-11 | 0.012 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 10 | 0.857076639 | 0.8571160356 | -3.9e-5 | 0.0086 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 25 | 1.401750273 | 1.401747862 | 2.4e-6 | 0.014 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 50 | 1.889212351 | 1.889183695 | 2.9e-5 | 0.019 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 100 | 2.147597143 | 2.14759981 | -2.7e-6 | 0.021 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 250 | 2.55180426 | 2.551804353 | -9.2e-8 | 0.026 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 500 | 2.772619121 | 2.772619241 | -1.2e-7 | 0.028 |
| Total hip replacement | 2,200 | trial_binary (omrPTHR, omrRTHR) | 1,000 | 2.852675849 | 2.852675915 | -6.6e-8 | 0.029 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 10 | 2.567053321 | 2.567053321 | -1.6e-10 | 0.026 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 25 | 3.740167582 | 3.740167582 | 5.3e-10 | 0.037 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 50 | 4.624709191 | 4.624709191 | -6.3e-10 | 0.046 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 100 | 5.362879133 | 5.362879133 | -3.3e-10 | 0.054 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 250 | 5.995777255 | 5.995769518 | 7.7e-6 | 0.06 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 500 | 6.256722542 | 6.256735368 | -1.3e-5 | 0.063 |
| Total hip replacement | 2,200 | normal_known (u_successP; sd 0.2) | 1,000 | 6.401755241 | 6.401759372 | -4.1e-6 | 0.064 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 10 | 6.595752259 | 6.595984272 | -0.00023 | 0.066 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 25 | 47.42727896 | 47.43075855 | -0.0035 | 0.47 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 50 | 89.80264566 | 89.80246173 | 0.00018 | 0.9 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 100 | 133.8991713 | 133.8933104 | 0.0059 | 1.3 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 250 | 159.8683574 | 159.8656009 | 0.0028 | 1.6 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 500 | 186.9437179 | 186.9437178 | 1.1e-7 | 1.9 |
| Sick-Sicker | 100,000 | normal_known (c_trtA; sd 5000) | 1,000 | 191.7154345 | 191.7154345 | 4.8e-8 | 1.9 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 10 | 0 | 0 | 0 | 1.3e-6 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 25 | 0 | 0 | 0 | 1.3e-6 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 50 | 0 | 0 | 0 | 1.3e-6 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 100 | 0 | 0 | 0 | 1.3e-6 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 250 | 2.386891269 | 2.38680291 | 8.8e-5 | 0.024 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 500 | 4.135220578 | 4.135189477 | 3.1e-5 | 0.041 |
| Sick-Sicker | 100,000 | normal_known (u_S1; sd 0.2) | 1,000 | 4.65731622 | 4.657101151 | 0.00022 | 0.047 |

Agreement with mgcv shows that the regressions are fitted as specified,
not that the estimates are precise. The EVSI rests on the same samples
as the EVPPI and is as imprecise where few samples change the best
strategy, and more so for a small study of a rare event, whose counts
take few values, some of them in a few samples only. Two of the studies
show it. The EVSI of the study of `omrPTHR`, a risk of 2% on average,
falls from 1.12 with 25 people to 0.911 with 100, and with 500 and 1,000
people it exceeds the EVPPI (1.19). So do the EVSIs of the same sizes of
the study of `u_S1`, a parameter whose EVPPI comes from a few samples.
True values can do neither. With three PSAs of 50,000 samples of the hip
replacement model (seeds 1 to 3), the study of `omrPTHR` gives 0.03 to
0.21 with 25 people, rising with the size of the study to 0.57 to 0.76
with 1,000, below the EVPPIs of the same samples (0.60 to 0.80). voi
1.0.3’s default regression on the same 5,000 samples, with its own
simulated counts (seeds 1 to 3), gives 0.03 to 0.96 with 25 people and
1.28 to 1.35 with 1,000, above the EVPPI, and stops with mgcv’s error
with 10 people, whose counts take fewer distinct values than its five
knots. An EVSI that falls as the study grows, or exceeds the EVPPI,
calls for more samples.

The method itself is checked against closed forms. In a model of one
cycle, the incremental net benefit of B against A, *w u* (*p*_(A) −
*p*_(B)) − *c*_(B) (1 − *p*_(B)), is linear in each of three independent
parameters: the probabilities of death *p*_(A) and *p*_(B) (beta, with
means 0.3 and 0.2 and standard errors 0.05 and 0.06) and the utility *u*
(normal, mean 0.7 and standard deviation 0.3), with *w* = 20,000 and
*c*_(B) = 1,300. Its expectation given a study’s data then depends only
on the parameters’ posterior means, so the EVSI has an exact value: from
beta-binomial distributions for a study of *p*_(B) and a trial of
*p*_(A) and *p*_(B), and from a normal distribution for a study of *u*
with a standard deviation of 1 per person.

| Study | People | PExEasy, mean of 12 | Exact | Difference | Standard errors | Allowed (4 SE) |
|:---|---:|---:|---:|---:|---:|---:|
| binary (p_B) | 10 | 31.5993361 | 31.8997393 | -0.3 | -0.6 | 1.9 |
| binary (p_B) | 100 | 122.7585465 | 122.3905815 | 0.37 | 0.4 | 3.5 |
| binary (p_B) | 1,000 | 161.9275063 | 161.1385191 | 0.79 | 0.8 | 4 |
| normal_known (u; sd 1) | 10 | 44.81989956 | 43.6619348 | 1.2 | 2.5 | 1.9 |
| normal_known (u; sd 1) | 100 | 91.49546124 | 91.04289085 | 0.45 | 0.8 | 2.4 |
| normal_known (u; sd 1) | 1,000 | 100.7689603 | 100.1031598 | 0.67 | 1.4 | 1.9 |
| trial_binary (p_A, p_B) | 10 | 46.32655957 | 45.2080285 | 1.1 | 1.4 | 3.3 |
| trial_binary (p_A, p_B) | 100 | 182.6429309 | 181.4064687 | 1.2 | 1.0 | 4.9 |
| trial_binary (p_A, p_B) | 1,000 | 249.6130039 | 248.5661082 | 1 | 0.9 | 4.9 |

The mean of 12 PSAs of 20,000 samples (seeds 1 to 12) is within three
standard errors of each exact EVSI. It is above it for 8 of the 9, as
the regression’s estimate is slightly too high (Strong et al. 2015),
most for the study of 10 people with a normal outcome (2.5 standard
errors).

### Net benefit of sampling

[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) weighs a
study’s value against its cost: the expected net benefit of sampling
(ENBS) of each size is its EVSI times the population the decision
affects, minus the study’s cost, a setup cost plus a cost per person in
the study. The check gives voi’s `enbs()` the same EVSIs, costs and
population, with no discounting of its population (`dis = 0`,
`time = 1`), for two of the studies above: the Sick-Sicker study of the
cost of treatment A, for 10,000 people a year over 10 years discounted
at 3.5% a year, with a setup cost of 500,000 and 5,000 per person, and
again with a setup cost of 20,000,000, above the value of every size;
and the hip replacement trial, for 40,000 operations a year over the
same 10 years, with 50,000 and 200 per person. voi’s `n` is the size of
one group of a trial, and its cost per participant multiplies it, so voi
is given twice the trial’s cost per person.

| Model | Study | Best size | Highest ENBS | Sizes within 5% |
|:---|:---|---:|---:|---:|
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 500 | 13,091,529.18 | 500 to 500 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 500 | -6,408,470.817 | 500 to 500 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 250 | 728,605.2442 | 250 to 500 |

All 33 numbers are the same with both: each size’s ENBS, the highest,
its size and the smallest and largest sizes whose ENBS is within 5% of
the highest (sizes are per group for the trial). With the higher setup
cost no size is worth its cost, and the highest ENBS is below 0. voi
counts a size as near the best when its ENBS is above the highest minus
5% of it; PExEasy counts one at that bound too, so that the best size is
always in the range, but no ENBS here is at the bound.

Every number

| Model | Study | Size or result | PExEasy | voi | Difference |
|:---|:---|:---|---:|---:|---:|
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 10 | 17,741.67737 | 17,741.67737 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 25 | 3,457,391.493 | 3,457,391.493 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 50 | 6,979,930.215 | 6,979,930.215 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 100 | 10,525,620.9 | 10,525,620.9 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 250 | 12,010,967.03 | 12,010,967.03 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 500 | 13,091,529.18 | 13,091,529.18 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | 1,000 | 11,002,263.59 | 11,002,263.59 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | Highest ENBS | 13,091,529.18 | 13,091,529.18 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | Best size | 500 | 500 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | Smallest size near the best | 500 | 500 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 500,000, cost per person 5,000, population 86,077 | Largest size near the best | 500 | 500 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 10 | -19,482,258.32 | -19,482,258.32 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 25 | -16,042,608.51 | -16,042,608.51 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 50 | -12,520,069.79 | -12,520,069.79 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 100 | -8,974,379.095 | -8,974,379.095 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 250 | -7,489,032.967 | -7,489,032.967 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 500 | -6,408,470.817 | -6,408,470.817 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | 1,000 | -8,497,736.405 | -8,497,736.405 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | Highest ENBS | -6,408,470.817 | -6,408,470.817 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | Best size | 500 | 500 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | Smallest size near the best | 500 | 500 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 20,000,000, cost per person 5,000, population 86,077 | Largest size near the best | 500 | 500 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 10 | 241,097.8809 | 241,097.8809 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 25 | 422,633.0766 | 422,633.0766 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 50 | 580,469.9067 | 580,469.9067 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 100 | 649,433.718 | 649,433.718 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 250 | 728,605.2442 | 728,605.2442 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 500 | 704,633.448 | 704,633.448 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | 1,000 | 532,197.5767 | 532,197.5767 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | Highest ENBS | 728,605.2442 | 728,605.2442 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | Best size | 250 | 250 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | Smallest size near the best | 250 | 250 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 50,000, cost per person 200, population 344,307 | Largest size near the best | 500 | 500 | 0 |

### Standard errors

How precise is an EVPPI or an EVSI? With `se = TRUE`,
[`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) and
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) give the
standard error of each estimate, as voi’s `evppi()` and `evsi()` do
(Strong, Oakley and Brennan 2014): the fitted values of each strategy’s
regression are drawn 1,000 times from their posterior distribution, and
the standard error is the standard deviation of the value of information
that the draws give. PExEasy writes the posterior of each of its fits
(the spline, the straight line, the means at each value and the tensor
product) as a design matrix times a factor of the coefficients’
covariance.

The check has two parts, on the 5,000-sample PSAs above: EVPPIs of one
parameter and of two, and each kind of study, including a binary study
of 2 people, whose count takes three values, and a trial of 10 people
per group, in which one group’s count takes four values. PExEasy fits
that trial’s other count separately at each of the four values, with one
residual variance for the four fits, as one model with a fit for each
value would have, and mgcv’s four fits are given the same variance.
First, the posterior standard deviation of each strategy’s fitted
incremental net benefit, as a root mean square over the samples, is
compared with mgcv’s `predict(se.fit = TRUE)` for the same regression.
Second, each standard error is compared with that of voi’s own draws:
voi’s internal function `fitted_rep_gam()` on mgcv’s fits, 20,000 draws,
each giving the value that voi’s `calc_evppi()` computes. PExEasy’s
standard errors come from 20,000 draws and from its default 1,000, and
agree if they are within four Monte Carlo standard errors: the standard
deviation *s* of *B* draws varies by *s*² (*κ* − 1) / (4*B*), with *κ*
the kurtosis of voi’s values. The pairs of parameters are ones for which
mgcv’s search and PExEasy’s stop at the same penalties. For the two
operative mortalities of the hip replacement model, the searches stop at
different minima of the GCV score (see *Groups of parameters*), and the
posterior standard deviations differ by 4%.

| Model | WTP | Estimate | voi (20,000 draws) | PExEasy (20,000) | Allowed | PExEasy (1,000) | Allowed (1,000) |
|:---|---:|:---|---:|---:|---:|---:|---:|
| HIV | 6,300 | EVPPI of rr_comb | 20.3 | 20.3 | 0.56 | 19.8 | 1.8 |
| HIV | 6,300 | EVPPI of rr_comb and c_med_A | 11.3 | 11.2 | 0.32 | 10.6 | 1 |
| Total hip replacement | 2,200 | EVPPI of omrPTHR | 0.349 | 0.35 | 0.0096 | 0.35 | 0.031 |
| Total hip replacement | 2,200 | EVPPI of cons | 0.413 | 0.412 | 0.012 | 0.408 | 0.038 |
| Total hip replacement | 2,200 | EVPPI of u_successP | 0.443 | 0.441 | 0.013 | 0.458 | 0.042 |
| Total hip replacement | 2,200 | EVPPI of cons and lnrrNP1 | 0.365 | 0.36 | 0.011 | 0.358 | 0.034 |
| Total hip replacement | 2,200 | EVSI of binary (omrPTHR), 2 people | 0.0967 | 0.0964 | 0.0041 | 0.101 | 0.013 |
| Total hip replacement | 2,200 | EVSI of binary (omrPTHR), 25 people | 0.472 | 0.477 | 0.012 | 0.463 | 0.038 |
| Total hip replacement | 2,200 | EVSI of normal_known (u_successP; sd 0.2), 100 people | 0.423 | 0.428 | 0.012 | 0.431 | 0.039 |
| Total hip replacement | 2,200 | EVSI of trial_binary (omrPTHR, omrRTHR), 10 people | 0.305 | 0.307 | 0.0085 | 0.294 | 0.027 |
| Total hip replacement | 2,200 | EVSI of trial_binary (omrPTHR, omrRTHR), 250 people | 0.4 | 0.401 | 0.011 | 0.401 | 0.037 |
| Sick-Sicker | 100,000 | EVPPI of c_trtA | 38.9 | 38.6 | 1.1 | 40.5 | 3.7 |
| Sick-Sicker | 100,000 | EVPPI of u_S1 | 7.59 | 7.54 | 0.46 | 7.95 | 1.5 |
| Sick-Sicker | 100,000 | EVPPI of c_trtA and u_S1 | 73.9 | 73.5 | 2.1 | 73 | 6.9 |
| Sick-Sicker | 100,000 | EVSI of normal_known (c_trtA; sd 5000), 100 people | 37.9 | 37.5 | 1.1 | 36.7 | 3.6 |

All 30 standard errors agree, and so do the 23 posterior standard
deviations: to rounding for the 4 straight lines and means (the largest
relative difference is 2e-13), and within 9e-5 for the splines and
tensor products, whose penalties the two searches find to a tolerance.

Every posterior standard deviation

| Model | Estimate | Strategy | PExEasy | mgcv | Difference | Allowed |
|:---|:---|:---|---:|---:|---:|---:|
| HIV | EVPPI of rr_comb | Combination vs Monotherapy | 46.62124268 | 46.62124269 | -5e-9 | 0.047 |
| HIV | EVPPI of rr_comb and c_med_A | Combination vs Monotherapy | 42.16487919 | 42.16490561 | -2.6e-5 | 0.042 |
| Total hip replacement | EVPPI of omrPTHR | NP1 vs Standard | 2.018269108 | 2.018183703 | 8.5e-5 | 0.002 |
| Total hip replacement | EVPPI of cons | NP1 vs Standard | 1.507791148 | 1.507829223 | -3.8e-5 | 0.0015 |
| Total hip replacement | EVPPI of u_successP | NP1 vs Standard | 1.586553433 | 1.586634925 | -8.1e-5 | 0.0016 |
| Total hip replacement | EVPPI of cons and lnrrNP1 | NP1 vs Standard | 2.354851671 | 2.354849546 | 2.1e-6 | 0.0024 |
| Total hip replacement | EVSI of binary (omrPTHR), 2 people | NP1 vs Standard | 1.5244158 | 1.5244158 | -2.5e-14 | 1.5e-9 |
| Total hip replacement | EVSI of binary (omrPTHR), 25 people | NP1 vs Standard | 1.541918737 | 1.542036436 | -0.00012 | 0.0015 |
| Total hip replacement | EVSI of normal_known (u_successP; sd 0.2), 100 people | NP1 vs Standard | 1.21409006 | 1.21409006 | -4.1e-10 | 0.0012 |
| Total hip replacement | EVSI of trial_binary (omrPTHR, omrRTHR), 10 people | NP1 vs Standard | 2.775056878 | 2.77510569 | -4.9e-5 | 0.0028 |
| Total hip replacement | EVSI of trial_binary (omrPTHR, omrRTHR), 250 people | NP1 vs Standard | 1.749970601 | 1.749969338 | 1.3e-6 | 0.0017 |
| Sick-Sicker | EVPPI of c_trtA | A vs SoC | 291.9562583 | 291.9562584 | -6.3e-8 | 0.29 |
| Sick-Sicker | EVPPI of c_trtA | B vs SoC | 363.4433733 | 363.4433733 | -4.6e-12 | 3.6e-7 |
| Sick-Sicker | EVPPI of c_trtA | AB vs SoC | 481.9583667 | 481.9583668 | -1.2e-7 | 0.48 |
| Sick-Sicker | EVPPI of u_S1 | A vs SoC | 482.525621 | 482.4811318 | 0.044 | 0.48 |
| Sick-Sicker | EVPPI of u_S1 | B vs SoC | 362.6803659 | 362.6803659 | 7.7e-11 | 3.6e-7 |
| Sick-Sicker | EVPPI of u_S1 | AB vs SoC | 650.4530957 | 650.4223586 | 0.031 | 0.65 |
| Sick-Sicker | EVPPI of c_trtA and u_S1 | A vs SoC | 377.0387953 | 377.0400185 | -0.0012 | 0.38 |
| Sick-Sicker | EVPPI of c_trtA and u_S1 | B vs SoC | 513.0025256 | 513.0021322 | 0.00039 | 0.51 |
| Sick-Sicker | EVPPI of c_trtA and u_S1 | AB vs SoC | 693.0876652 | 693.0865921 | 0.0011 | 0.69 |
| Sick-Sicker | EVSI of normal_known (c_trtA; sd 5000), 100 people | A vs SoC | 332.4373261 | 332.4445374 | -0.0072 | 0.33 |
| Sick-Sicker | EVSI of normal_known (c_trtA; sd 5000), 100 people | B vs SoC | 363.4393441 | 363.4393441 | -5.7e-13 | 3.6e-7 |
| Sick-Sicker | EVSI of normal_known (c_trtA; sd 5000), 100 people | AB vs SoC | 578.7337145 | 578.7761003 | -0.042 | 0.58 |

A standard error shows how precisely the samples determine the
regression, not how far the estimate can be from the true value; as
voi’s documentation says, it does not represent uncertainty about the
form of the regression. The study of `omrPTHR` with 25 people (see
*Sample information*) has an EVSI of 1.12 per person with a standard
error of 0.46, where three PSAs of 50,000 samples give 0.03 to 0.21,
about two standard errors lower: few samples have the counts that change
the decision, and the regression’s estimate is too high. An EVSI that
falls as the study grows, or exceeds the EVPPI, calls for more samples
whatever its standard error.

### Uncertain costs of a study

A study’s costs are seldom known exactly. Given a 95% interval for its
setup cost or its cost per person (`setup_cost_range`,
`cost_per_person_range`),
[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) takes
the cost as normal, with a standard deviation of the interval’s width
over 2 × 1.96, and gives the standard deviation of each size’s ENBS,
from those of the costs and, where it has them, the standard errors of
the population EVSI, and the probability that a study of that size is
worth its cost: that its ENBS is above 0 under a normal distribution.
voi’s `enbs()` works these out in the same way from three numbers for
each cost, the middle one the cost and their range over 4 its standard
deviation, so that the same interval gives it a standard deviation 2%
smaller. The check gives voi each interval widened about its midpoint by
4 / (2 × 1.96), with the cost as the middle number, and a trial’s cost
per person doubled, as above. It has three studies: the Sick-Sicker
study of the cost of treatment A and the hip replacement trial, for the
populations above, with costs near the value of each size; and the same
Sick-Sicker study with the standard errors of its EVSI (see *Standard
errors*), for a population of one.

| Model | Study | Costs (95% intervals) | Probability worth its cost | Largest relative difference |
|:---|:---|:---|---:|---:|
| Sick-Sicker | normal_known (c_trtA) | setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | 3% to 61% | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR) | setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | 19% to 69% | 3e-16 |
| Sick-Sicker | normal_known (c_trtA) | setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | 1% to 41% | 3e-16 |

All 63 numbers are the same with both: each size’s ENBS, its standard
deviation and the probability that the study is worth its cost. The
third study is for a population of one because of two quirks of voi
1.0.3. Its `enbs()` reads the EVSI’s standard errors from a column `sd`,
where its own `evsi(se = TRUE)` names them `se`, so that `enbs()` given
the results of `evsi()` leaves them out; the check gives them to voi as
a column `sd`. And it multiplies each standard error by the square of
the population multiplier, where that of the population EVSI is the
standard error times the multiplier: for 1,000 people and a standard
error of 0.5 per person, with costs whose standard deviation is 500, its
standard deviation of the ENBS is 500,000 where it is 707. For a
population of one, the two are the same.

Every number

| Model | Study | Size and result | PExEasy | voi | Difference |
|:---|:---|:---|---:|---:|---:|
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | ENBS, 10 | -11,482,258.32 | -11,482,258.32 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | ENBS, 25 | -8,042,608.507 | -8,042,608.507 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | ENBS, 50 | -4,520,069.785 | -4,520,069.785 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | ENBS, 100 | -974,379.0951 | -974,379.0951 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | ENBS, 250 | 510,967.0325 | 510,967.0325 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | ENBS, 500 | 1,591,529.183 | 1,591,529.183 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | ENBS, 1,000 | -497,736.4054 | -497,736.4054 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | SD of the ENBS, 10 | 5,867,459.746 | 5,867,459.746 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | SD of the ENBS, 25 | 5,867,485.95 | 5,867,485.95 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | SD of the ENBS, 50 | 5,867,579.534 | 5,867,579.534 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | SD of the ENBS, 100 | 5,867,953.855 | 5,867,953.855 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | SD of the ENBS, 250 | 5,870,573.437 | 5,870,573.437 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | SD of the ENBS, 500 | 5,879,919.561 | 5,879,919.561 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | SD of the ENBS, 1,000 | 5,917,156.436 | 5,917,156.436 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | Probability worth its cost, 10 | 0.0251773452 | 0.0251773452 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | Probability worth its cost, 25 | 0.08523303782 | 0.08523303782 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | Probability worth its cost, 50 | 0.2205471683 | 0.2205471683 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | Probability worth its cost, 100 | 0.4340584418 | 0.4340584418 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | Probability worth its cost, 250 | 0.5346796214 | 0.5346796214 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | Probability worth its cost, 500 | 0.6066783166 | 0.6066783166 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 12,000,000 (2,000,000 to 25,000,000), cost per person 5,000 (3,000 to 6,000), population 86,077 | Probability worth its cost, 1,000 | 0.4664815056 | 0.4664815056 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | ENBS, 10 | -308,902.1191 | -308,902.1191 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | ENBS, 25 | -127,366.9234 | -127,366.9234 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | ENBS, 50 | 30,469.90674 | 30,469.90674 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | ENBS, 100 | 99,433.71804 | 99,433.71804 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | ENBS, 250 | 178,605.2442 | 178,605.2442 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | ENBS, 500 | 154,633.448 | 154,633.448 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | ENBS, 1,000 | -17,802.42327 | -17,802.42327 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | SD of the ENBS, 10 | 357,150.2398 | 357,150.2398 | -5.8e-11 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | SD of the ENBS, 25 | 357,154.5447 | 357,154.5447 | -5.8e-11 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | SD of the ENBS, 50 | 357,169.9189 | 357,169.9189 | -5.8e-11 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | SD of the ENBS, 100 | 357,231.409 | 357,231.409 | -5.8e-11 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | SD of the ENBS, 250 | 357,661.5439 | 357,661.5439 | -1.2e-10 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | SD of the ENBS, 500 | 359,193.535 | 359,193.535 | -5.8e-11 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | SD of the ENBS, 1,000 | 365,257.249 | 365,257.249 | -1.2e-10 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | Probability worth its cost, 10 | 0.1935446282 | 0.1935446282 | -2.8e-17 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | Probability worth its cost, 25 | 0.3606897556 | 0.3606897556 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | Probability worth its cost, 50 | 0.5339922409 | 0.5339922409 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | Probability worth its cost, 100 | 0.6096263843 | 0.6096263843 | 1.1e-16 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | Probability worth its cost, 250 | 0.6912404273 | 0.6912404273 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | Probability worth its cost, 500 | 0.6665846557 | 0.6665846557 | 0 |
| Total hip replacement | trial_binary (omrPTHR, omrRTHR); setup cost 600,000 (100,000 to 1,500,000), cost per person 200 (150 to 300), population 344,307 | Probability worth its cost, 1,000 | 0.4805634838 | 0.4805634838 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | ENBS, 10 | -53.40424774 | -53.40424774 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | ENBS, 25 | -27.57272104 | -27.57272104 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | ENBS, 50 | -10.19735434 | -10.19735434 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | ENBS, 100 | -16.10082868 | -16.10082868 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | ENBS, 250 | -140.1316426 | -140.1316426 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | ENBS, 500 | -363.0562821 | -363.0562821 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | ENBS, 1,000 | -858.2845655 | -858.2845655 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | SD of the ENBS, 10 | 23.0102756 | 23.0102756 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | SD of the ENBS, 25 | 32.57260159 | 32.57260159 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | SD of the ENBS, 50 | 42.81389209 | 42.81389209 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | SD of the ENBS, 100 | 56.7850625 | 56.7850625 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | SD of the ENBS, 250 | 109.3453437 | 109.3453437 | -2.8e-14 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | SD of the ENBS, 500 | 196.3569086 | 196.3569086 | -2.8e-14 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | SD of the ENBS, 1,000 | 385.2636899 | 385.2636899 | -5.7e-14 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | Probability worth its cost, 10 | 0.01014647375 | 0.01014647375 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | Probability worth its cost, 25 | 0.1986368189 | 0.1986368189 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | Probability worth its cost, 50 | 0.4058712739 | 0.4058712739 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | Probability worth its cost, 100 | 0.3883815154 | 0.3883815154 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | Probability worth its cost, 250 | 0.1000000864 | 0.1000000864 | -9.7e-17 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | Probability worth its cost, 500 | 0.03223171627 | 0.03223171627 | 0 |
| Sick-Sicker | normal_known (c_trtA); setup cost 50 (20 to 100), cost per person 1 (0.5 to 2), population 1, with the EVSI’s standard errors | Probability worth its cost, 1,000 | 0.0129474368 | 0.0129474368 | -1.2e-17 |

### voi’s overview vignette

voi’s vignette “voi for Value of Information calculation: package
overview” (Jackson and Heath 2024) explains its methods with a model of
two strategies and two independent parameters: p1, normal with mean 1
and standard deviation 1, and p2, normal with mean 0 and standard
deviation 2, of which it draws 10,000 samples after `set.seed(1)`. The
second strategy’s net benefit against the first is p1 − p2, or, with p1
as its effects and p2 as its costs, *k* p1 − p2 at a willingness to pay
*k* of 1, 2 and 3. The check draws the same samples with the vignette’s
code, makes them a PSA with
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) (effects 0
and p1, costs 0 and p2, and the values of p1 and p2) and compares
PExEasy’s estimates with the vignette’s.

The EVPI is the same with both, for the net benefit and for the costs
and effects at each *k*, the net benefit’s being that of *k* = 1. The
vignette also works out the exact EVPI of the net benefit p1 − p2, which
is normal with mean 1 and standard deviation √5. At a willingness to pay
*k* the net benefit is normal with mean *k* and standard deviation *s* =
√(*k*² + 4), so the EVPI is *k* Φ(*k*/*s*) + *s* φ(*k*/*s*) − *k*. The
second strategy is the better one on average, so the estimate is the
samples’ mean opportunity loss, whose standard error is the loss’s
standard deviation over √10,000; it is within 0.71 standard errors of
the exact EVPI.

| k | PExEasy | voi | Exact | Standard error | Difference (standard errors) |
|---:|---:|---:|---:|---:|---:|
| 1 | 0.4759885093 | 0.4759885093 | 0.4798107063 | 0.0097 | -0.40 |
| 2 | 0.4028003104 | 0.4028003104 | 0.3992824567 | 0.0099 | 0.36 |
| 3 | 0.4174207292 | 0.4174207292 | 0.409463416 | 0.011 | 0.71 |

voi’s chemotherapy example, whose `chemo_nb` holds the net benefits at
20,000 of the costs and effects in `chemo_cea`, has the same EVPI too:
368.6050962 per person.

For the EVPPI, voi’s default regression of one parameter is mgcv’s
`te(p1, bs = "cr")`, a cubic regression spline with five knots rather
than PExEasy’s 10, its penalty chosen by GCV without the factor of 1.4,
and that of two parameters the tensor product of their splines, which
PExEasy fits with the factor. The regressions differ slightly, and each
EVPPI is allowed 1% of voi’s, as for mgcv above. The EVPPIs of p2 and of
both parameters are the same to rounding: for p2 both regressions are
the straight line, and for both parameters both fit the net benefit
itself, so that the EVPPI is the EVPI. That of p1 differs by at most
0.12%:

| Outputs | k | Parameters | PExEasy | voi | Difference | Allowed |
|:---|---:|:---|---:|---:|---:|---:|
| net benefit | 1 | p1 | 0.08219179273 | 0.08210074493 | 9.1e-5 | 0.00082 |
| net benefit | 1 | p2 | 0.390298275 | 0.390298275 | 1.3e-11 | 0.0039 |
| net benefit | 1 | p1 and p2 | 0.4759885093 | 0.4759885093 | 9.5e-15 | 0.0048 |
| costs and effects | 1 | p1 | 0.08219179273 | 0.08210074493 | 9.1e-5 | 0.00082 |
| costs and effects | 1 | p1 and p2 | 0.4759885093 | 0.4759885093 | 5.1e-15 | 0.0048 |
| costs and effects | 2 | p1 | 0.1706171887 | 0.1705256412 | 9.2e-5 | 0.0017 |
| costs and effects | 2 | p1 and p2 | 0.4028003104 | 0.4028003104 | 6.2e-15 | 0.004 |
| costs and effects | 3 | p1 | 0.2590426414 | 0.2589508492 | 9.2e-5 | 0.0026 |
| costs and effects | 3 | p1 and p2 | 0.4174207292 | 0.4174207292 | 2.2e-15 | 0.0042 |

For the EVSI the vignette studies p1: *n* people whose outcome is normal
with mean p1 and standard deviation 1, the study’s statistic being their
mean. voi draws each sample’s data at random, with its design
`"normal_known"` or with a data-generating function of one’s own, such
as the vignette’s `datagen_normal()`, so the check gives voi PExEasy’s
statistics, drawn by the rule of *Sample information* above, through
such a function. The PSA’s seed, from which
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) draws
them, is 1,000 more than the samples’ seed: after
[`set.seed()`](https://rdrr.io/r/base/Random.html) it skips one random
number per sample and parameter, as PExEasy’s own PSAs draw them, but
[`rnorm()`](https://rdrr.io/r/stats/Normal.html) takes two, so with the
samples’ seed the study’s data would reuse the random numbers that drew
p2. The estimates then differ only by the regression, by at most 0.35%
(for 10 people at *k* = 1), within the same allowance of 1%:

| Outputs | k | People in the study | PExEasy | voi | Difference | Allowed |
|:---|---:|---:|---:|---:|---:|---:|
| net benefit | 1 | 10 | 0.07734595026 | 0.07707944183 | 0.00027 | 0.00077 |
| net benefit | 1 | 100 | 0.08249043906 | 0.08242243281 | 6.8e-5 | 0.00082 |
| net benefit | 1 | 1,000 | 0.08252322302 | 0.08245228755 | 7.1e-5 | 0.00082 |
| costs and effects | 1 | 100 | 0.08249043906 | 0.08262812334 | -0.00014 | 0.00083 |
| costs and effects | 1 | 1,000 | 0.08252322302 | 0.08253246405 | -9.2e-6 | 0.00083 |
| costs and effects | 2 | 100 | 0.1698035965 | 0.1701660043 | -0.00036 | 0.0017 |
| costs and effects | 2 | 1,000 | 0.1708630327 | 0.1709575845 | -9.5e-5 | 0.0017 |
| costs and effects | 3 | 100 | 0.257120985 | 0.2577072619 | -0.00059 | 0.0026 |
| costs and effects | 3 | 1,000 | 0.2592027696 | 0.2593841322 | -0.00018 | 0.0026 |

The model has closed forms of the EVPPI and the EVSI too. Given p1, the
expected net benefit is *k* p1, so the EVPPI of p1 is *k* (Φ(1) + φ(1) −
1); given p2 it is *k* − p2, so that of p2 is *k* Φ(*k*/2) + 2 φ(*k*/2)
− *k*. After a study of *n* people it is *k* times p1’s posterior mean,
which is normal with mean 1 and standard deviation *v* = √(*n* / (*n* +
1)), so the EVSI is *k* (Φ(1/*v*) + *v* φ(1/*v*) − 1). The means of
PExEasy’s estimates over 100 PSAs of the vignette’s design (seeds 1 to
100, and 1,001 to 1,100 for the study’s data) agree with them within
0.69 standard errors of the mean, and within 0.65% of each value:

| Quantity | k | PExEasy (mean of 100 PSAs) | Exact | Relative difference | Difference (standard errors) |
|:---|---:|---:|---:|---:|---:|
| EVPPI of p1 | 1 | 0.08339630407 | 0.08331547059 | 0.00097 | 0.13 |
| EVPPI of p2 | 1 | 0.3959204551 | 0.3955931148 | 0.00083 | 0.33 |
| EVPPI of p1 | 2 | 0.1666435426 | 0.1666309412 | 7.6e-5 | 0.02 |
| EVPPI of p2 | 2 | 0.1664831357 | 0.1666309412 | -0.00089 | -0.18 |
| EVPPI of p1 | 3 | 0.2499197815 | 0.2499464118 | -0.00011 | -0.03 |
| EVPPI of p2 | 3 | 0.05823600221 | 0.05861358753 | -0.0064 | -0.69 |
| EVSI, 10 people | 1 | 0.07210342079 | 0.07232512026 | -0.0031 | -0.39 |
| EVSI, 100 people | 1 | 0.08216071638 | 0.0821176056 | 0.00052 | 0.07 |
| EVSI, 1,000 people | 1 | 0.0832372296 | 0.0831946061 | 0.00051 | 0.07 |
| EVSI, 10 people | 2 | 0.1442269807 | 0.1446502405 | -0.0029 | -0.59 |
| EVSI, 100 people | 2 | 0.1641757408 | 0.1642352112 | -0.00036 | -0.08 |
| EVSI, 1,000 people | 2 | 0.1663511964 | 0.1663892122 | -0.00023 | -0.05 |
| EVSI, 10 people | 3 | 0.2164054778 | 0.2169753608 | -0.0026 | -0.63 |
| EVSI, 100 people | 3 | 0.2462253535 | 0.2463528168 | -0.00052 | -0.13 |
| EVSI, 1,000 people | 3 | 0.2494949805 | 0.2495838183 | -0.00036 | -0.09 |

The vignette’s other estimates have no counterpart in PExEasy and are
not compared: the EVPI computed from the samples with the expected net
benefit under current information known to be 1 rather than estimated by
their mean; the EVPPI by voi’s other methods (Gaussian process
regression of one parameter, earth, INLA, BART, a regression formula of
one’s own, the single-parameter methods `"so"` and `"sal"`, and Monte
Carlo); the EVSI by importance sampling and by moment matching; and the
value of information for estimation (`evppivar()` and `evsivar()`). Nor
is the standard error of p1’s EVPPI from 100 draws of voi’s regression
(*Standard errors* above compares them on the same regression), or the
EVPPI of all 14 parameters of the chemotherapy example, which the
vignette estimates by BART: PExEasy would use Gaussian process
regression, compared with voi’s for groups of 5 and 9 parameters in
*Groups of five or more parameters*.

### voi’s plots vignette

voi’s vignette “Plots of Value of Information measures” draws the value
of information of voi’s chemotherapy example, the running example of the
book of Heath, Kunst and Jackson (2024): the EVPI by willingness to pay
of 5,000 samples of the costs and effects of the standard of care and of
a new treatment (`chemo_cea_501`), the EVPPI of the log odds ratio of
side effects and the EVSI of a trial of 50 to 1,500 people per group
(`chemo_evsi_or`), and the trial’s expected net benefit of sampling from
`enbs()`. Both data sets hold thresholds of 0 to 50,000 by 100: voi’s
help gives those of `chemo_cea_501` as 10,000 to 50,000, and its samples
as 10,000, and the vignette gives those of `chemo_evsi_or` as 10,000 to
50,000.

The EVPPI needs the samples’ parameters, which voi’s data do not hold.
voi installs the book’s code of the model (in its folder
`Chemotherapy_Book`): the check sources its inputs and functions, draws
the 14 parameters with its `generate_psa_parameters(5000)` after
`set.seed(123)`, as the book’s model run does, and stops unless the
book’s model gives `chemo_cea_501`’s costs and effects from them, which
it does to within 7e-13.
[`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) makes them
a PSA, with the standard of care as the comparator and its own seed,
12345, from which the standard errors are drawn.

The EVPI is voi’s at each of the 51 thresholds of the book’s model run,
0 to 50,000 by 1,000. For the EVPPI, voi regresses the incremental costs
and the incremental effects on the parameter once each, by mgcv’s `te()`
(a cubic regression spline with five knots, its penalty chosen by GCV
without PExEasy’s factor of 1.4), and combines the two fits at each
threshold, where PExEasy regresses the incremental net benefit at each
threshold. Both are 0 up to 7,000. From 15,000 on they differ by at most
0.27%, but below, where the EVPPI is a small share of the EVPI, the
difference is a larger share of a small value, up to 44.60% at 8,000
(0.0198 per person with PExEasy and 0.0137 with voi), beyond the 1%
allowed above for the same kind of regression. Each estimate is
therefore allowed two of PExEasy’s standard errors (`se = TRUE`), as
dampack’s are, and all are within 0.63 of them:

| k | EVPI | EVPPI, PExEasy | EVPPI, voi | Standard error | Difference (standard errors) |
|---:|---:|---:|---:|---:|---:|
| 6,000 | 0.0173349 | 0 | 0 | 0 | 0.00 |
| 7,000 | 0.331178 | 0 | 0 | 0 | 0.00 |
| 8,000 | 1.1831 | 0.019783 | 0.0136812 | 0.012 | 0.51 |
| 9,000 | 3.57214 | 0.323058 | 0.274125 | 0.078 | 0.63 |
| 10,000 | 9.21719 | 1.49187 | 1.41184 | 0.21 | 0.38 |
| 11,000 | 19.3349 | 5.18781 | 5.18409 | 0.47 | 0.01 |
| 12,000 | 34.8079 | 13.7514 | 13.9851 | 0.8 | -0.29 |
| 13,000 | 56.5541 | 29.4908 | 29.9923 | 1.2 | -0.41 |
| 14,000 | 85.3446 | 53.8595 | 54.3643 | 1.7 | -0.30 |
| 15,000 | 122.034 | 86.689 | 86.9202 | 2.1 | -0.11 |
| 20,000 | 367.181 | 329.394 | 328.985 | 3.9 | 0.10 |
| 30,000 | 203.716 | 183.364 | 183.208 | 3.9 | 0.04 |
| 40,000 | 144.644 | 132.411 | 132.223 | 3.9 | 0.05 |
| 50,000 | 120.981 | 112.594 | 112.432 | 4 | 0.04 |

PExEasy cannot estimate the EVSI in `chemo_evsi_or`: voi estimated it by
moment matching, with JAGS, for a trial whose analysis updates the log
odds ratio alone, while the trial of
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
(`"trial_binary"`) regresses the net benefit on both groups’ counts, and
so values what they say of the risk of side effects with the standard of
care too. The check gives
[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) voi’s
EVSI per person at each threshold, in the form
[`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) returns,
as a trial of two groups of *n* people, with voi’s EVPI and EVPPI, and
matches three conventions:

- voi’s cost per participant, 28,000 to 42,000, is the cost of each *n*,
  two people (one in each group, as the vignette says), so PExEasy’s
  cost per person is half: 14,000 to 21,000, 17,500 on average;
- voi takes two costs as a range, the cost at its midpoint with a
  standard deviation of a quarter of the range, and PExEasy a 95%
  interval, with a standard deviation of its width over 2 × 1.96, so
  PExEasy is given voi’s ranges narrowed about their midpoints to 1.96 /
  2, 98%, of their width;
- voi discounts the population, 46,000 people a year for 10 years,
  continuously at 3.5% (`pop_voi()`): 46,000 (1 − e^(−0.35)) / 0.035 =
  388,124 people, where `pex_population(46000, years = 10)` discounts
  each year’s people by whole years from the first, 395,954 (2% more),
  so PExEasy is given voi’s population.

The ENBS, its standard deviation and the probability that the study is
worth its cost are then voi’s at 20,000 for each of the 30 sizes, as are
the highest ENBS, its size and the smallest and largest sizes whose ENBS
is within 5% of it at each of the 51 thresholds. At 20,000, the sizes
the vignette prints:

| People per group | ENBS, PExEasy | ENBS, voi | SD, PExEasy | SD, voi | Probability, PExEasy | Probability, voi |
|---:|---:|---:|---:|---:|---:|---:|
| 50 | 48,163,756.3 | 48,163,756.3 | 1,262,190.556 | 1,262,190.556 | 1 | 1 |
| 100 | 63,770,724.6 | 63,770,724.6 | 1,298,075.499 | 1,298,075.499 | 1 | 1 |
| 150 | 72,116,178.47 | 72,116,178.47 | 1,355,774.686 | 1,355,774.686 | 1 | 1 |
| 200 | 77,115,463.02 | 77,115,463.02 | 1,432,654.878 | 1,432,654.878 | 1 | 1 |
| 250 | 80,233,181.73 | 80,233,181.73 | 1,525,819.452 | 1,525,819.452 | 1 | 1 |
| 300 | 82,172,795.13 | 82,172,795.13 | 1,632,482.772 | 1,632,482.772 | 1 | 1 |

and the best sizes at the thresholds it prints:

| k | Highest ENBS, PExEasy | Highest ENBS, voi | Best size, both | Within 5%, both |
|---:|---:|---:|---:|---:|
| 20,000 | 84,091,443.25 | 84,091,443.25 | 450 | 250 to 750 |
| 30,000 | 24,976,901.62 | 24,976,901.62 | 450 | 350 to 600 |
| 40,000 | 7,291,455.765 | 7,291,455.765 | 400 | 350 to 500 |
| 50,000 | 406,604.115 | 406,604.115 | 400 | 400 to 400 |

Up to 14,000 no size is worth its cost, the highest ENBS being below 0;
from 15,000 the best size is 300 to 500 people per group.

The vignette’s other results are not compared: the EVSI itself, as
above; the best sizes found by smoothing (`enbs_opt()` and
`enbs(smooth = TRUE)` fit mgcv’s `gam()` to the ENBS by size and search
every whole number of people), which PExEasy does not offer, taking the
best of the sizes estimated; and the probability that a trial of 400
people per group is worth its cost over a grid of populations (0 to
60,000 a year) and horizons (0 to 10 years), the same arithmetic as at
20,000 for other populations, where a population or a horizon of 0 makes
a population of 0, which
[`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) refuses.

## Why results differ between tools

The same model gives different numbers when tools count or discount the
cohort differently. These are the conventions that had to be matched
above:

| Convention | PExEasy | Elsewhere |
|----|----|----|
| When in the cycle the cohort is counted | `correction`: `"trapezoid"` (default), `"start"` or `"end"` | heemod: `method = "life-table"`, `"beginning"` or `"end"`; hesim: `integrate_method`; the DARTH tutorial: its own weights at the cycle boundaries; WARDEN: continuously, between events; dampack’s sensitivity analysis vignette: at the end of each cycle, and for life years at time 0 too; rdecision: at the end of each cycle, or with the half-cycle correction of `cycles()` (`hcc.pop`, `hcc.cost` and `hcc.QALY`, each on by default) the mean of the start and the end |
| When a cycle is discounted | `discount_timing`: `"start"` (default) or `"end"`, by exact time | heemod: by whole periods unless `linear = TRUE`; hesim and the DARTH tutorial: at each counted point; WARDEN: continuously; rdecision: at the end of each cycle, or at its middle with the half-cycle correction |
| How the discount rate is read | annual: (1 + *r*)^(−*t*) | hesim: a continuous rate, so log(1 + *r*); WARDEN: annual, applied continuously |
| How a simulation’s random numbers are drawn | from the simulation’s seed, a stream of its own for each patient (L’Ecuyer-CMRG), the same in each strategy, so that the strategies are compared on the same draws | hesim: the session’s random numbers, one after another, strategy by strategy and patient by patient; WARDEN 2.0.6 from CRAN: a seed for each patient made from the simulation’s seed, which makes the first numbers of consecutive patients related (see *Individual patients in continuous time*) |
| Ties between strategies in a PSA sample | exact maximum (the first strategy if values are equal) | BCEA: the same; dampack: random among values within 1e-5 |
| How the EVPPI regression is fitted | of the net benefit at each threshold: a cubic regression spline with 10 knots, or the straight line if its GCV score is lower; GCV with a factor of 1.4 | mgcv: as set in `gam()`; voi: a cubic regression spline with five knots, GCV without the factor; given costs and effects, one regression of each, combined at each threshold |
| How the EVPPI regression of a group is fitted | the tensor product of the parameters’ cubic regression splines, five knots each (four for four parameters); GCV with a factor of 1.4, penalties between 1e-5 and 1e7 times the scale of the data; for five or more parameters, voi’s Gaussian process on the first 5,000 samples at most | mgcv: as set in `gam()`, penalties without bounds; voi: the same tensor product with mgcv’s knot placement, GCV without the factor; for more than four parameters the same Gaussian process, on every sample; dampack: mgcv’s thin plate spline of each parameter and one interaction of all of them (`s()` and `ti()`), `k` basis functions each (at least 3, the number in its vignette), GCV without the factor, of each strategy’s net benefit less that of the strategy with the highest mean |
| How the EVSI is estimated | from simulated data: each sample’s study data, summed up in a statistic, and the EVPPI’s regressions on it (Strong et al. 2015) | voi: the same, its default; dampack: the Gaussian approximation of Jalal and Alarid-Escudero (2018), the EVPPI’s regression with each parameter’s basis shrunk towards its mean by the square root of *n* / (*n* + *n*₀), given each parameter’s prior sample size *n*₀ (*a* + *b* for a beta prior and binomial data) |
| How a study’s data are simulated for the EVSI | from uniforms by inverse CDF ([`qbinom()`](https://rdrr.io/r/stats/Binomial.html), [`qnorm()`](https://rdrr.io/r/stats/Normal.html)), the same for every size of the study and following the PSA’s own in its seeded stream; for a trial, when one count takes fewer than five values, the regression on the other count for each of its values | voi: [`rbinom()`](https://rdrr.io/r/stats/Binomial.html) or [`rnorm()`](https://rdrr.io/r/stats/Normal.html) from the session’s random numbers, new for each size; its default regression stops with mgcv’s error when a count takes fewer distinct values than its five knots |
| How the standard error of an EVPPI or an EVSI is estimated | with `se = TRUE`: the standard deviation of the values of 1,000 draws of the fitted values from their posterior, from the seed (the PSA’s by default) past the PSA’s uniforms and the study’s, with the session’s random numbers restored; none (`NA`) for a group of five or more parameters | voi: the same from `B` draws (1,000 for the EVPPI, 500 for the EVSI) by [`mvtnorm::rmvnorm()`](https://rdrr.io/pkg/mvtnorm/man/Mvnorm.html) from the session’s random numbers, for its methods `"gam"`, `"earth"` and `"bart"` |
| What a study costs | the setup cost plus the cost per person times the people in the study, both groups of a trial | voi: the cost per participant times `n`, the size of one group of a trial |
| What a study’s uncertain costs are | a 95% interval around each cost, taken as normal, with a standard deviation of its width over 2 × 1.96 | voi: two numbers, their midpoint the cost, or three, the middle one the cost, and their range over 4 its standard deviation; the standard errors of the EVSI from a column `sd`, each multiplied by the square of the population multiplier |
| The population a study’s value is for | given: from [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md), each year’s people discounted by whole years, the first year not discounted | voi: `pop` people a year over `time` years, discounted continuously: `pop / dis * (1 - exp(-dis * time))`; but with `dis = 0`, `pop` whatever `time` is, rather than `pop * time`, the limit of that formula (the first checks use `time = 1`, where the two agree; that of voi’s plots vignette gives voi’s population to PExEasy) |
| How the time in a state is counted | `cycle_in_state`: 1 in the first cycle in the state; `time_in_state` = (`cycle_in_state` − 1) × cycle length | heemod: `state_time`, as `cycle_in_state`; the DARTH tutorial: tunnel states, one per cycle; WARDEN: as the model keeps it (here a count per person) |
| One-off values when people move | `entry_values`: counted in the cycle in which people arrive and discounted with it | heemod: none (a value can depend on `state_time`, which counts those in the state rather than those arriving); WARDEN: instant rewards, discounted to the moment they happen; rdecision: costs on transitions, counted in the cycle of the transition and discounted with it |
| How correlated parameters are sampled | `correlations`: a Gaussian copula, so normal parameters are multivariate normal and other distributions keep their own shape | hesim: `multi_normal_rng()` for normal parameters; heemod: the same Gaussian copula (`define_correlation()`) |
| How a lognormal input is given | its median (`value`) and the standard deviation of its logarithm (`se`) | rdecision: `LogNormModVar` in one of seven parametrisations, which its HIV vignette gives by the mean and standard deviation (“LN7”) |
| How a row of transition probabilities is drawn | gamma counts, each divided by the total of its row (PExEasy has no Dirichlet distribution) | rdecision: a `DirichletDistribution` of counts, or one from `dirichletify()` with the probabilities times a population as its parameters |
| Who counts in a year of a budget impact | each year’s starters, followed from their own start; costs not discounted | heemod: an open cohort (`define_inflow()`) on one clock, `model_time`, which starts with the first people; with `"life-table"` or `"end"` it also counts people who join at the start of a cycle at the end of the cycle before |
| How a curve’s median and restricted mean are worked out | from the curve at the ends of cycles: the median by straight lines between them, the mean by the trapezoid rule ([`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md), and [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)’s life years with the default `correction`) | flexsurv: the quantile function and, for most distributions, [`integrate()`](https://rdrr.io/r/stats/integrate.html) of the curve; `standsurv()`: Gauss-Legendre quadrature of 100 points |
| How people leave a state with two or more ways out | once a cycle at most; a cycle’s probability of leaving is shared between the ways by their cumulative hazards ([`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)), or by the shares that left by each way over a period ([`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md); see *Two or more ways out of a state*) | flexsurv: in continuous time, from the Kolmogorov forward equations (`pmatrix.fs()`) or by simulation (`pmatrix.simfs()`); hesim: the matrix exponential of constant rates (`expmat()`); Gidwani and Russell’s Table 3, panel C: each share made a cycle’s probability on its own, with the formula for one way out |
| How the standard errors of a fitted curve are worked out | from the Hessian of the log-likelihood by finite differences with Richardson’s extrapolation, with a step scaled to each parameter | flexsurv: analytic Hessians for its own distributions; flexsurvcure: optim’s Hessian by finite differences with steps of 0.001 |
| Where a cost of a decision tree sits | on the node, counted for everyone who reaches it; `paths` give each path’s probability and values | rdecision: on the edge into the node, which is the same; its results by path are weighted by the probability of the path |
| How a calibration searches | the sum of the squared differences between the shares and the targets (each times its weight, 1 by default), by [`optim()`](https://rdrr.io/r/stats/optim.html): Nelder-Mead with its default settings, or Brent’s method for one parameter, to a tolerance of 1.5e-8 | heemod: the sum of the squared differences between the values `fn_values` returns (counts in its vignette) and the targets, by the same Nelder-Mead through optimx, or for one parameter by [`optimise()`](https://rdrr.io/r/stats/optimize.html), to its default tolerance of 1.2e-4 |

## Rerunning the checks

From the root of the source repository, with the packages to compare
against installed:

``` bash
Rscript tools/pex_crossvalidate.R
```

The script skips any package that is not installed, writes
`vignettes/articles/pexeasy-validation.csv` and stops with an error if
any number disagrees. The results above were produced with WARDEN 2.0.6,
flexsurv 2.4.0, hesim 0.5.8, heemod 1.1.1, flexsurvcure 1.3.3, survival
3.8.13, survHE 2.0.52, dampack 1.0.2.1000, BCEA 2.4.83, mgcv 1.9.1, voi
1.0.3, rdecision 1.3.1.

## References

Alarid-Escudero F, Enns EA, Kuntz KM, Michaud TL, Jalal H. “Time
traveling is just too dangerous” but some methods are worth revisiting:
the advantages of expected loss curves over cost-effectiveness
acceptability curves and frontier. *Value in Health*.
2019;22(5):611-618. <https://doi.org/10.1016/j.jval.2019.02.008>

Alarid-Escudero F, Krijkamp E, Enns EA, Yang A, Hunink MGM,
Pechlivanoglou P, Jalal H. An introductory tutorial on cohort
state-transition models in R using a cost-effectiveness analysis
example. *Medical Decision Making*. 2023a;43(1):3-20.
<https://doi.org/10.1177/0272989X221103163>

Alarid-Escudero F, Krijkamp E, Enns EA, Yang A, Hunink MGM,
Pechlivanoglou P, Jalal H. A tutorial on time-dependent cohort
state-transition models in R using a cost-effectiveness analysis
example. *Medical Decision Making*. 2023b;43(1):21-41.
<https://doi.org/10.1177/0272989X221121747>

Alarid-Escudero F, Knowlton G, Easterly C, Enns E. *dampack:
Decision-Analytic Modeling Package*. R package version 1.0.2.1000; 2024.

Amdahl J. *flexsurvcure: Flexible Parametric Cure Models*. R package
version 1.3.3; 2025.

Baio G, Berardi A, Heath A. *Bayesian Cost-Effectiveness Analysis with
the R package BCEA*. Springer; 2017.
<https://doi.org/10.1007/978-3-319-55718-2>

Bonner JA, Harari PM, Giralt J, et al. Radiotherapy plus cetuximab for
squamous-cell carcinoma of the head and neck. *New England Journal of
Medicine*. 2006;354(6):567-578. <https://doi.org/10.1056/NEJMoa053422>

Briggs A, Claxton K, Sculpher M. *Decision Modelling for Health Economic
Evaluation*. Oxford University Press; 2006.

Briggs AH, Weinstein MC, Fenwick EAL, Karnon J, Sculpher MJ, Paltiel AD.
Model parameter estimation and uncertainty: a report of the ISPOR-SMDM
Modeling Good Research Practices Task Force-6. *Value in Health*.
2012;15(6):835-842. <https://doi.org/10.1016/j.jval.2012.04.014>

Chancellor JV, Hill AM, Sabin CA, Simpson KN, Youle M. Modelling the
cost effectiveness of lamivudine/zidovudine combination therapy in HIV
infection. *PharmacoEconomics*. 1997;12(1):54-66.

Degeling K, Karnon J, van de Ven M, Brennan A, Koffijberg H. Discrete
event simulation in R using the ‘simmer’ package for health economic
modelling: a tutorial and illustration in colon cancer. *Applied Health
Economics and Health Policy*. 2025;23(6):961-975.
<https://doi.org/10.1007/s40258-025-00983-8>

Dong H, Buxton M. Early assessment of the likely cost-effectiveness of a
new technology: a Markov model with probabilistic sensitivity analysis
of computer-assisted total knee replacement. *International Journal of
Technology Assessment in Health Care*. 2006;22(2):191-202.
<https://doi.org/10.1017/S0266462306051014>

Evans KW, Boan JA, Evans JL, Shuaib A. Economic evaluation of oral
sumatriptan compared with oral caffeine/ergotamine for migraine.
*PharmacoEconomics*. 1997;12(5):565-577.
<https://doi.org/10.2165/00019053-199712050-00007>

Filipović-Pierucci A, Zarca K, Durand-Zaleski I. Markov models for
health economic evaluation: the R package heemod. arXiv:1702.03252;
2017. <https://arxiv.org/abs/1702.03252>

Gidwani R, Russell LB. Estimating transition probabilities from
published evidence: a tutorial for decision modelers.
*PharmacoEconomics*. 2020;38(11):1153-1164.
<https://doi.org/10.1007/s40273-020-00937-z> Correction:
*PharmacoEconomics*. 2020;38(11):1277.
<https://doi.org/10.1007/s40273-020-00958-8>

Gilbert P, Varadhan R. *numDeriv: Accurate Numerical Derivatives*. R
package version 2016.8-1.1; 2019.

Guyot P, Ades AE, Ouwens MJNM, Welton NJ. Enhanced secondary analysis of
survival data: reconstructing the data from published Kaplan-Meier
survival curves. *BMC Medical Research Methodology*. 2012;12:9.
<https://doi.org/10.1186/1471-2288-12-9>

Heath A, Kunst N, Jackson C, eds. *Value of Information for Healthcare
Decision-Making*. Chapman and Hall/CRC; 2024.
<https://doi.org/10.1201/9781003156109>

Incerti D, Jansen JP. hesim: health economic simulation modeling and
decision analysis. arXiv:2102.09437; 2021.
<https://arxiv.org/abs/2102.09437>

Jackson C. flexsurv: a platform for parametric survival modeling in R.
*Journal of Statistical Software*. 2016;70(8):1-33.
<https://doi.org/10.18637/jss.v070.i08>

Jackson C, Heath A. *voi: Expected Value of Information*. R package
version 1.0.3; 2024.

Jalal H, Alarid-Escudero F. A Gaussian approximation approach for value
of information analysis. *Medical Decision Making*. 2018;38(2):174-188.
<https://doi.org/10.1177/0272989X17715627>

Jenks M, Craig J, Green W, Hewitt N, Arber M, Sims AJ. Tegaderm CHG IV
securement dressing for central venous and arterial catheter insertion
sites: a NICE medical technology guidance. *Applied Health Economics and
Health Policy*. 2016;14(2):135-149.
<https://doi.org/10.1007/s40258-015-0202-5>

Kalbfleisch JD, Prentice RL. *The Statistical Analysis of Failure Time
Data*. Wiley; 1980.

Lin Z, Briggs A. Beyond the states: developing a discrete event
simulation model using R. *PharmacoEconomics*. 2026;44(4):389-408.
<https://doi.org/10.1007/s40273-025-01560-6>

Liu N, Zhou Y, Lee JJ. IPDfromKM: reconstruct individual patient data
from published Kaplan-Meier survival curves. *BMC Medical Research
Methodology*. 2021;21:111. <https://doi.org/10.1186/s12874-021-01308-8>

Loprinzi CL, Laurie JA, Wieand HS, et al. Prospective evaluation of
prognostic variables from patient-completed questionnaires. *Journal of
Clinical Oncology*. 1994;12(3):601-607.
<https://doi.org/10.1200/JCO.1994.12.3.601>

Moertel CG, Fleming TR, Macdonald JS, et al. Levamisole and fluorouracil
for adjuvant therapy of resected colon carcinoma. *New England Journal
of Medicine*. 1990;322(6):352-358.
<https://doi.org/10.1056/NEJM199002083220602>

Royston P, Parmar MKB. Flexible parametric proportional-hazards and
proportional-odds models for censored survival data, with application to
prognostic modelling and estimation of treatment effects. *Statistics in
Medicine*. 2002;21(15):2175-2197. <https://doi.org/10.1002/sim.1203>

Sims A, Fairbairn K, Cognigni P. *rdecision: Decision Analytic Modelling
in Health Economics*. R package version 1.3.1; 2026.

Sonnenberg FA, Beck JR. Markov models in medical decision making: a
practical guide. *Medical Decision Making*. 1993;13(4):322-338.
<https://doi.org/10.1177/0272989X9301300409>

Strong M, Oakley JE, Brennan A. Estimating multiparameter partial
expected value of perfect information from a probabilistic sensitivity
analysis sample: a nonparametric regression approach. *Medical Decision
Making*. 2014;34(3):311-326. <https://doi.org/10.1177/0272989X13505910>

Strong M, Oakley JE, Brennan A, Breeze P. Estimating the expected value
of sample information using the probabilistic sensitivity analysis
sample: a fast, nonparametric regression-based method. *Medical Decision
Making*. 2015;35(5):570-583. <https://doi.org/10.1177/0272989X15575286>

Sullivan SD, Mauskopf JA, Augustovski F, Caro JJ, Lee KM, Minchin M,
Orlewska E, Penna P, Rodriguez Barrios JM, Shau WY. Budget impact
analysis—principles of good practice: report of the ISPOR 2012 Budget
Impact Analysis Good Practice II Task Force. *Value in Health*.
2014;17(1):5-14. <https://doi.org/10.1016/j.jval.2013.08.2291>

Therneau TM. *A Package for Survival Analysis in R*. R package.
<https://CRAN.R-project.org/package=survival>

Venables WN, Ripley BD. *Modern Applied Statistics with S*. 4th ed.
Springer; 2002. <https://doi.org/10.1007/978-0-387-21706-2>

Wood SN. *Generalized Additive Models: An Introduction with R*. 2nd ed.
Chapman and Hall/CRC; 2017.
