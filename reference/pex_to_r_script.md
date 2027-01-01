# Export a PExEasy model as an R script

Writes R code that rebuilds the model with
[`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md),
checks it and runs the base case. The script documents the model in a
form that can be reviewed, version-controlled and extended in R.

## Usage

``` r
pex_to_r_script(model, path = NULL, all = FALSE)
```

## Arguments

- model:

  A `pex_model`.

- path:

  Optional file path; if given, the script is also written there.

- all:

  `TRUE` for a script that runs every analysis and writes the figures,
  report, methods and workbook (item 128); `FALSE` leaves the analyses
  commented.

## Value

The script as a single string (invisibly if `path` is given).

## Details

The script of a patient-level simulation runs its base case with the
simulation engine: its parameters and calculations at their base-case
values, its items, events, reactions and outcomes as the engine's
inputs, and
[`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md), which
gives the results of
[`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md), with the
same patients. The script also runs with WARDEN (Sanchez Alvarez), from
which the simulation engine is adapted, when
[`library(WARDEN)`](https://jsanchezalv.github.io/WARDEN/) replaces its
[`library(PExEasy)`](https://github.com/aaqibsh/PExEasy); WARDEN
installed from CRAN draws other numbers, and its results differ from
PExEasy's.

With `all = TRUE` the script is one script that regenerates every result
(item 128): it runs every analysis the model's settings name instead of
leaving them commented, draws their figures into one PDF file and writes
the report, the methods and the Excel workbook of inputs and results
into the folder it names (`pexeasy-results`, made where the script
runs). The analyses that need a choice of the user's, such as the
parameter that is the price, stay commented. A model with expected
results
([`pex_check_expected()`](https://pexeasy.ipen.page/reference/pex_check_expected.md))
has them checked after its base case either way.

Numbers are written in decimal notation, with up to 17 significant
digits. On a Mac with an Apple processor, R can read a number of 16 or
17 digits one unit off in its last place, so the model and the results
of the script can differ from the original's in the 16th significant
digit there. Files saved with
[`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
keep every number exactly.

## Examples

``` r
cat(pex_to_r_script(pex_example("hiv")))
#> # PExEasy model: HIV: combination versus monotherapy
#> # Exported from PExEasy 1.0.0.
#> 
#> library(PExEasy)
#> 
#> model <- pex_model(
#>   name = "HIV: combination versus monotherapy",
#>   description = "Zidovudine monotherapy versus zidovudine plus lamivudine in HIV (Chancellor et al. 1997), as in Briggs, Claxton and Sculpher (2006). Transition probabilities come from counts of annual transitions (sampled as a Dirichlet distribution in the PSA). Lamivudine is given for 2 years, during which combination therapy reduces the risk of progression. Effects are life years (utility 1 in every living state). Costs and SEs of the cost parameters are illustrative for the PSA, and so is the budget table (the people who start each strategy each year).",
#>   settings = pex_settings(
#>     cycle_length = 1,
#>     cycle_unit = "years",
#>     n_cycles = 20L,
#>     discount_costs = 0.06,
#>     discount_effects = 0,
#>     discount_timing = "end",
#>     correction = "end",
#>     wtp = 20000,
#>     currency = "GBP",
#>     comparator = "Monotherapy",
#>     group_item = NA,
#>     perspective = "payer",
#>     psa_copula = "gaussian",
#>     psa_copula_df = 4,
#>     psa_rng = "Mersenne-Twister",
#>     time_unit = "years",
#>     start_date = NA
#>   ),
#>   states = data.frame(
#>     name = c("CD4 200-500", "CD4 below 200", "AIDS", "Death"),
#>     description = c("State A: CD4 count between 200 and 500 cells/mm3",
#>         "State B: CD4 count below 200 cells/mm3", "State C: AIDS",
#>         "State D: death"),
#>     initial = c(1, 0, 0, 0),
#>     dead = c(FALSE, FALSE, FALSE, TRUE),
#>     max_cycle_in_state = c(NA, NA, NA, NA)
#>   ),
#>   strategies = data.frame(
#>     name = c("Monotherapy", "Combination"),
#>     description = c("Zidovudine alone", "Zidovudine plus lamivudine for the first 2 years"),
#>     excluded = c(FALSE, FALSE)
#>   ),
#>   cost_categories = data.frame(
#>     name = c("medical", "drug"),
#>     description = c("Direct medical and community care costs per year",
#>         "Drug costs per year"),
#>     unit = c("cycle", "cycle"),
#>     perspective = c("payer", "payer")
#>   ),
#>   parameters = data.frame(
#>     name = c("n_AA", "n_AB", "n_AC", "n_AD", "n_BB", "n_BC", "n_BD", "n_CC", "n_CD",
#>         "rr_comb", "c_med_A", "c_med_B", "c_med_C", "c_zido", "c_lami"),
#>     description = c("Annual transitions observed from A to A (of 1734 from A)",
#>         "Annual transitions observed from A to B",
#>         "Annual transitions observed from A to C",
#>         "Annual transitions observed from A to death",
#>         "Annual transitions observed from B to B (of 1258 from B)",
#>         "Annual transitions observed from B to C",
#>         "Annual transitions observed from B to death",
#>         "Annual transitions observed from C to C (of 1749 from C)",
#>         "Annual transitions observed from C to death",
#>         "Relative risk of progression with combination therapy (95% CI 0.365 to 0.710)",
#>         "Medical and community costs in state A per year (1701 + 1055)",
#>         "Medical and community costs in state B per year (1774 + 1278)",
#>         "Medical and community costs in state C per year (6948 + 2059)",
#>         "Annual cost of zidovudine", "Annual cost of lamivudine"),
#>     value = c(1251, 350, 116, 17, 731, 512, 15, 1312, 437, 0.509, 2756, 3052, 9007,
#>         2278, 2086.5),
#>     dist = c("gamma", "gamma", "gamma", "gamma", "gamma", "gamma", "gamma", "gamma",
#>         "gamma", "lognormal", "gamma", "gamma", "gamma", "fixed", "fixed"),
#>     se = c(35.369478367654786, 18.708286933869708, 10.770329614269007,
#>         4.1231056256176606, 27.03701166919155, 22.627416997969522,
#>         3.872983346207417, 36.221540552549669, 20.904544960366874,
#>         0.16973975585806797, 2756, 3052, 9007, NA, NA),
#>     min = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA),
#>     max = c(NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA, NA),
#>     dsa_low = c(1182.6290558288492, 314.2885760495999, 95.85304450141345,
#>         9.9031264696072885, 678.96184910939417, 468.60569419793768,
#>         8.3953861327833135, 1241.9589328510331, 396.98306402012389,
#>         0.36495140521583708, 69.775878804702955, 77.269949968052771,
#>         228.03749651449911, NA, NA),
#>     dsa_high = c(1321.2651411482655, 387.60534029219195, 138.0400836189406,
#>         25.982997597560953, 784.932270360892, 557.288345482525,
#>         23.489621121835576, 1383.9352691908055, 478.9109299363945,
#>         0.70990547315957342, 10166.551775538006, 11258.460093955731,
#>         33225.737243204218, NA, NA),
#>     source = c("Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative",
#>         "Chancellor et al. (1997), as in Briggs, Claxton and Sculpher (2006); the standard errors of the costs are illustrative"),
#>     unit = c("", "", "", "", "", "", "", "", "", "", "", "", "", "", ""),
#>     confidential = c(FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE,
#>         FALSE, FALSE, FALSE, FALSE, FALSE)
#>   ),
#>   calculations = data.frame(
#>     name = c("tot_A", "p_AB", "p_AC", "p_AD", "tot_B", "p_BC", "p_BD", "p_CD", "rr",
#>         "c_lami_t"),
#>     description = c("Transitions observed from A", "Probability A to B (monotherapy)",
#>         "Probability A to C (monotherapy)",
#>         "Probability A to death (monotherapy)", "Transitions observed from B",
#>         "Probability B to C (monotherapy)",
#>         "Probability B to death (monotherapy)",
#>         "Probability C to death (monotherapy)",
#>         "Relative risk applied in this cycle (only during the first 2 years)",
#>         "Lamivudine cost in this cycle (only during the first 2 years)"),
#>     expression = c("n_AA + n_AB + n_AC + n_AD", "n_AB / tot_A", "n_AC / tot_A",
#>         "n_AD / tot_A", "n_BB + n_BC + n_BD", "n_BC / tot_B", "n_BD / tot_B",
#>         "n_CD / (n_CC + n_CD)", "ifelse(cycle <= 2, rr_comb, 1)",
#>         "ifelse(cycle <= 2, c_lami, 0)")
#>   ),
#>   transitions = data.frame(
#>     strategy = c("Monotherapy", "Monotherapy", "Monotherapy", "Monotherapy",
#>         "Monotherapy", "Monotherapy", "Monotherapy", "Monotherapy",
#>         "Monotherapy", "Monotherapy", "Combination", "Combination",
#>         "Combination", "Combination", "Combination", "Combination",
#>         "Combination", "Combination", "Combination", "Combination"),
#>     from = c("CD4 200-500", "CD4 200-500", "CD4 200-500", "CD4 200-500",
#>         "CD4 below 200", "CD4 below 200", "CD4 below 200", "AIDS", "AIDS",
#>         "Death", "CD4 200-500", "CD4 200-500", "CD4 200-500", "CD4 200-500",
#>         "CD4 below 200", "CD4 below 200", "CD4 below 200", "AIDS", "AIDS",
#>         "Death"),
#>     to = c("CD4 200-500", "CD4 below 200", "AIDS", "Death", "CD4 below 200",
#>         "AIDS", "Death", "AIDS", "Death", "Death", "CD4 200-500",
#>         "CD4 below 200", "AIDS", "Death", "CD4 below 200", "AIDS", "Death",
#>         "AIDS", "Death", "Death"),
#>     expression = c("C", "p_AB", "p_AC", "p_AD", "C", "p_BC", "p_BD", "C", "p_CD", "1",
#>         "C", "p_AB * rr", "p_AC * rr", "p_AD * rr", "C", "p_BC * rr",
#>         "p_BD * rr", "C", "p_CD * rr", "1")
#>   ),
#>   state_values = data.frame(
#>     strategy = c("Monotherapy", "Monotherapy", "Monotherapy", "Monotherapy",
#>         "Monotherapy", "Monotherapy", "Monotherapy", "Monotherapy",
#>         "Monotherapy", "Combination", "Combination", "Combination",
#>         "Combination", "Combination", "Combination", "Combination",
#>         "Combination", "Combination"),
#>     state = c("CD4 200-500", "CD4 200-500", "CD4 200-500", "CD4 below 200",
#>         "CD4 below 200", "CD4 below 200", "AIDS", "AIDS", "AIDS",
#>         "CD4 200-500", "CD4 200-500", "CD4 200-500", "CD4 below 200",
#>         "CD4 below 200", "CD4 below 200", "AIDS", "AIDS", "AIDS"),
#>     value = c("utility", "medical", "drug", "utility", "medical", "drug", "utility",
#>         "medical", "drug", "utility", "medical", "drug", "utility", "medical",
#>         "drug", "utility", "medical", "drug"),
#>     expression = c("1", "c_med_A", "c_zido", "1", "c_med_B", "c_zido", "1", "c_med_C",
#>         "c_zido", "1", "c_med_A", "c_zido + c_lami_t", "1", "c_med_B",
#>         "c_zido + c_lami_t", "1", "c_med_C", "c_zido + c_lami_t")
#>   ),
#>   scenarios = data.frame(
#>     scenario = c("Time horizon 10 years", "Lamivudine for 3 years",
#>         "Lamivudine for 3 years", "Discount rates 3.5%", "Discount rates 3.5%"),
#>     input = c("time_horizon", "rr", "c_lami_t", "discount_costs", "discount_effects"),
#>     value = c("10", "ifelse(cycle <= 3, rr_comb, 1)",
#>         "ifelse(cycle <= 3, c_lami, 0)", "0.035", "0.035")
#>   ),
#>   budget = data.frame(
#>     year = c(1, 1, 2, 2, 3, 3, 4, 4, 5, 5),
#>     strategy = c("Monotherapy", "Combination", "Monotherapy", "Combination",
#>         "Monotherapy", "Combination", "Monotherapy", "Combination",
#>         "Monotherapy", "Combination"),
#>     current = c(1000, 0, 250, 0, 250, 0, 250, 0, 250, 0),
#>     new = c(750, 250, 125, 125, 75, 175, 50, 200, 50, 200)
#>   )
#> )
#> 
#> # Check the model, run the base case and show the incremental results
#> print(pex_validate(model))
#> results <- pex_run(model)
#> print(summary(results))
#> 
#> # Sensitivity analyses (uncomment to run)
#> # dsa <- pex_run_dsa(model)
#> # pex_plot_tornado(pex_tornado(dsa, intervention = model$strategies$name[2]))
#> # oneway <- pex_oneway(model)
#> # pex_plot_oneway(oneway)
#> # psa <- pex_run_psa(model, n_sim = 1000, seed = 12345)
#> # print(summary(psa))
#> # pex_plot_ceac(pex_ceac(psa, wtp = seq(0, 100000, length.out = 101)))
#> # print(pex_evppi(psa))
#> # pex_plot_evppi_curve(pex_evppi_curve(psa, wtp = seq(0, 100000, length.out = 11)))
#> # scenarios <- pex_run_scenarios(model)
#> # print(scenarios)
#> # psa_all <- pex_run_psa_scenarios(model, n_sim = 1000, seed = 12345)
#> # print(psa_all)
#> # dcea <- pex_dcea(model, groups = pex_dcea_england(), patients = 1000)
#> # print(dcea)
#> # Prices: write the name of the parameter that is the price.
#> # price <- pex_price_curve(psa, "price parameter")
#> # print(pex_headroom(model, "price parameter"))
#> # print(pex_implementation(psa, c("Monotherapy" = 1)))
#> # budget <- pex_budget_impact(results)
#> # print(budget)
#> # print(pex_budget_impact(psa))
#> # print(pex_budget_impact(scenarios))
```
