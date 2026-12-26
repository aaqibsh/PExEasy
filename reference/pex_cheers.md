# The CHEERS 2022 checklist filled in from a model

Lists the 28 items of the CHEERS 2022 reporting checklist for health
economic evaluations (Husereau et al., 2022), each with what the model
gives for it: the comparators, time horizon, discount rates, outcomes,
structure, inputs and sensitivity analyses come from the model, and
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) and
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
report them. What a model does not record, such as the perspective, the
population, the price year of the costs, the reasons for the choices
made or the funding, is left for the authors.
[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
ends with this checklist.

## Usage

``` r
pex_cheers(model)
```

## Arguments

- model:

  A `pex_model`.

## Value

A data frame of class `pex_cheers`, one row per item: `item` (its
number), `section`, `topic`, `source` and `note`. `source` is `"model"`
where the model gives the item, `"partly"` where it gives part of it,
`"results"` where the results of the analyses do, and `"authors"` where
the authors give it; `note` says what the model gives and what to add.

## References

Husereau D, Drummond M, Augustovski F, et al. Consolidated Health
Economic Evaluation Reporting Standards 2022 (CHEERS 2022) statement:
updated reporting guidance for health economic evaluations. Value
Health. 2022;25(1):3-9.
[doi:10.1016/j.jval.2021.11.1351](https://doi.org/10.1016/j.jval.2021.11.1351)

## See also

[`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md),
[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)

## Examples

``` r
pex_cheers(pex_example("thr"))
#> CHEERS 2022 checklist (Husereau et al., 2022): what the model gives
#> 1. Title [authors]: Name the study an economic evaluation of Standard and
#>     NP1.
#> 2. Abstract [authors]: Summarize the context, methods and results.
#> 3. Background and objectives [authors]: The model's description: Hip
#>     replacement model of Briggs, Claxton and Sculpher (2006). Women aged 60
#>     receive a standard or a new (NP1) prosthesis. The risk of revision
#>     increases with time since surgery (Weibull regression), and background
#>     mortality depends on age (lookup table). The PSA distributions are
#>     those of hesim's version of the model: the five regression coefficients
#>     are drawn together from a multivariate normal distribution with their
#>     published covariance matrix (see the correlations between parameters).
#>     The calibration targets are illustrative: those of heemod's calibration
#>     vignette.
#> 4. Health economic analysis plan [authors]: Say whether a plan was written,
#>     and where it is.
#> 5. Study population [authors]: Give the population's characteristics, such
#>     as age and sex.
#> 6. Setting and location [authors]: Give the setting and country (the
#>     currency is GBP).
#> 7. Comparators [partly]: Standard and NP1, against Standard; give why they
#>     were chosen.
#> 8. Perspective [authors]: Give the perspective and why (the costs counted:
#>     cost).
#> 9. Time horizon [partly]: 60 cycles of 1 year, a time horizon of 60 years;
#>     give why this is long enough.
#> 10. Discount rate [partly]: Costs at 6%, effects at 1.5% a year, each cycle
#>     from its start (the first cycle was not discounted); give the reason
#>     for these rates.
#> 11. Selection of outcomes [model]: Costs, QALYs and life years.
#> 12. Measurement of outcomes [partly]: The effects and utilities are the
#>     model's inputs; give their sources.
#> 13. Valuation of outcomes [authors]: Give how the utilities were valued,
#>     such as EQ-5D with a country's value set.
#> 14. Measurement and valuation of resources and costs [partly]: Cost
#>     categories: cost; give the resource use and the sources of the unit
#>     costs.
#> 15. Currency, price date, and conversion [partly]: Currency: GBP; give the
#>     price year and any conversion.
#> 16. Rationale and description of model [partly]: A Markov cohort model with
#>     5 health states (PrimaryTHR, SuccessP, RevisionTHR, SuccessR and
#>     Death), built in PExEasy 1.0.0; its model file holds the whole model
#>     and can be shared. Give why this structure was used.
#> 17. Analytics and assumptions [partly]: People counted at the start of each
#>     cycle; calibrated to 2 targets; give how the data were analyzed and how
#>     the model was validated.
#> 18. Characterizing heterogeneity [authors]: The model has no subgroups.
#> 19. Characterizing distributional effects [authors]: Give how effects are
#>     distributed across people, if studied.
#> 20. Characterizing uncertainty [model]: 12 of 16 parameters have
#>     distributions for the probabilistic analysis, with 10 correlations; 12
#>     have ranges for the one-way analysis; scenarios: Men, Time horizon 20
#>     years and Discount rates 3.5%.
#> 21. Approach to engagement with patients and others affected by the study
#>     [authors]: Give how patients, the public or others took part, if they
#>     did.
#> 22. Study parameters [model]: 16 parameters with their values, ranges,
#>     distributions and sources, in the inputs of the report and the methods.
#> 23. Summary of main results [results]: The report gives each strategy's
#>     mean costs, QALYs and life years, with the incremental results.
#> 24. Effect of uncertainty [results]: The report gives the sensitivity
#>     analyses run. The scenarios vary the discount rates and time horizon.
#> 25. Effect of engagement with patients and others affected by the study
#>     [authors]: Give what their taking part changed, if they did.
#> 26. Study findings, limitations, generalizability, and current knowledge
#>     [authors]: Give the findings, limitations and their meaning for
#>     patients and policy.
#> 27. Source of funding [authors]: Give the funding and the funder's role.
#> 28. Conflicts of interest [authors]: Give the authors' conflicts of
#>     interest.
```
