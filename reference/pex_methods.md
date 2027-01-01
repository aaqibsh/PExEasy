# Write the methods of a PExEasy model

Writes the methods of a model, and of the analyses run on it, in the
words and equations of a methods section: the type of model and its
structure, the time horizon, the within-cycle correction and the
discounting, how the costs, QALYs and life years of each cycle were
counted, the inputs and every formula, how each sensitivity analysis and
the subgroup analysis were run, the base-case results and the references
of the methods used.

## Usage

``` r
pex_methods(
  model,
  file = NULL,
  dsa = NULL,
  scenarios = NULL,
  psa = NULL,
  wtp = NULL,
  threshold = NULL,
  twoway = NULL,
  population = 1,
  format = NULL,
  replicate = NULL,
  subgroups = NULL,
  calibration = NULL,
  evsi = NULL,
  enbs = NULL,
  evppi_se = FALSE,
  oneway = NULL,
  verify = NULL,
  psa_scenarios = NULL,
  psa_subgroups = NULL,
  dcea = NULL,
  price_curve = NULL,
  headroom = NULL,
  implementation = NULL,
  evppi_curve = NULL
)
```

## Arguments

- model:

  A `pex_model` without errors.

- file:

  Path of the file to write, or `NULL` to only return the text.

- dsa, scenarios, psa:

  Optional results of
  [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md),
  [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  and
  [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  for this model, whose methods are described. Results that were run on
  another version of the model are refused, as by
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md).

- wtp:

  Thresholds of the acceptability and expected loss curves and the EVPI
  of the PSA, as for
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md):
  by default 101 values from 0 to five times the model's threshold.

- threshold, twoway:

  Optional results of
  [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  and
  [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md)
  for this model, each one result or a list of them.

- population:

  Number of people the decision affects, for the value of information of
  the PSA (see
  [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md));
  the default 1 gives values per person.

- format:

  `"markdown"`, `"html"` or `"docx"` (a Word document, whose equations
  are text rather than Word equations). By default `"html"` when `file`
  ends in `.html` or `.htm`, `"docx"` when it ends in `.docx`, and
  `"markdown"` otherwise.

- replicate:

  Optional result of
  [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  for this simulation, whose repeated runs are described in a section on
  Monte Carlo error (refused, as for `dsa`, when run on another version
  of the model).

- subgroups:

  Optional result of
  [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  for this model (refused, as for `dsa`, when run on another version of
  the model): how the subgroups and the population were computed, in a
  section of its own, as a subgroup analysis describes heterogeneity
  rather than uncertainty.

- calibration:

  Optional result of
  [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  for this model, whose base case may or may not use the calibrated
  values (refused, as by
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  when the model differs otherwise): the targets, the measure of fit,
  the search and its result, and whether the base case uses the
  calibrated values, in a section before the sensitivity analyses.

- evsi:

  Optional result of
  [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md)
  estimated from `psa`, or a list of them (refused, as by
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  when estimated from another PSA): how the value of each study was
  estimated, with a table of the studies, in the section on the PSA.

- enbs:

  Optional result of
  [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md), or a
  list of them (refused, as by
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md),
  when its EVSI was estimated from another PSA or when it is for another
  population or per person): how the net benefit of each study was
  worked out, with a table of the studies' costs, after the EVSI; the
  study of each is described with those of `evsi`.

- evppi_se:

  `TRUE` when the EVPPIs of the PSA were estimated with their standard
  errors, as by
  [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)
  with `evppi_se = TRUE`: how they were estimated is described with
  those of the studies in `evsi` and `enbs` that have them.

- oneway:

  Optional results of
  [`pex_oneway()`](https://pexeasy.ipen.page/reference/pex_oneway.md)
  for this model, one result or a list of them.

- verify:

  Optional result of
  [`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)
  for this model: the black-box checks made and what they found.

- psa_scenarios, psa_subgroups:

  Optional results of
  [`pex_run_psa_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_psa_scenarios.md)
  and
  [`pex_run_psa_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_psa_subgroups.md)
  for this model: how the PSA of every scenario, or of every subgroup
  and their population, was run.

- dcea:

  Optional result of
  [`pex_dcea()`](https://pexeasy.ipen.page/reference/pex_dcea.md) for
  this model: how the health gained and lost was shared among the
  groups, and the measures of inequality.

- price_curve, headroom, implementation:

  Optional results of
  [`pex_price_curve()`](https://pexeasy.ipen.page/reference/pex_price_curve.md),
  [`pex_headroom()`](https://pexeasy.ipen.page/reference/pex_headroom.md)
  and
  [`pex_implementation()`](https://pexeasy.ipen.page/reference/pex_implementation.md)
  for this model: how the prices, the headroom and the value of
  implementation were worked out.

- evppi_curve:

  Optional result of
  [`pex_evppi_curve()`](https://pexeasy.ipen.page/reference/pex_evppi_curve.md)
  estimated from `psa` (D246): the thresholds at which the EVPPI was
  estimated again.

## Value

The text, invisibly when it is written to a file; for a Word document,
its bytes (a raw vector), invisibly.

## Details

Every sentence and equation follows from the model and the analyses by
fixed rules, so the same model and analyses always give the same text,
but for the date: nothing is written freely. What a model does not
record is for the authors to add: the decision problem, the perspective,
the population and setting, the price year of the costs and the reasons
for the choices made (the CHEERS 2022 checklist lists what to report).
The results of the sensitivity analyses are in the report of the model
([`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md)),
which takes the same analyses.

Markdown has the equations in LaTeX between dollar signs, for Quarto, R
Markdown, GitHub or pandoc (which turns the file into a Word document,
with Word equations, or into LaTeX). The web page has them in HTML: it
opens in a browser and pastes into a word processor.

## References

Husereau D, Drummond M, Augustovski F, et al. Consolidated Health
Economic Evaluation Reporting Standards 2022 (CHEERS 2022) statement:
updated reporting guidance for health economic evaluations. Value
Health. 2022;25(1):3-9.
[doi:10.1016/j.jval.2021.11.1351](https://doi.org/10.1016/j.jval.2021.11.1351)

## See also

[`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) for
the results of the analyses, and
[`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
to share the model itself.

## Examples

``` r
m <- pex_example("hiv")
md <- pex_methods(m)
writeLines(strsplit(md, "\n")[[1]][1:20])
#> # Methods: HIV: combination versus monotherapy
#> 
#> Written on 2027-01-01 with PExEasy 1.0.0.
#> 
#> This text follows from the model and the analyses run on it by fixed rules, so the same model and analyses give the same text. What a model does not record is for the authors to add: the decision problem, the perspective, the population and setting, the price year of the costs and the reasons for the choices made, as the CHEERS 2022 checklist asks (Husereau et al., 2022).
#> 
#> ## Model description
#> 
#> As entered in the model:
#> 
#> Zidovudine monotherapy versus zidovudine plus lamivudine in HIV (Chancellor et al. 1997), as in Briggs, Claxton and Sculpher (2006). Transition probabilities come from counts of annual transitions (sampled as a Dirichlet distribution in the PSA). Lamivudine is given for 2 years, during which combination therapy reduces the risk of progression. Effects are life years (utility 1 in every living state). Costs and SEs of the cost parameters are illustrative for the PSA, and so is the budget table (the people who start each strategy each year).
#> 
#> ## Key points
#> 
#> - A Markov cohort model with 4 health states (CD4 200-500, CD4 below 200, AIDS and Death) compared 2 strategies: Monotherapy (the comparator) and Combination.
#> - The model ran 20 cycles of 1 year, a time horizon of 20 years.
#> - No within-cycle correction was applied: people were counted in the state they were in at the end of each cycle.
#> - Costs were discounted at 6% per year and QALYs and life years at 0% per year, each cycle from its end.
#> - Outcomes: costs in GBP (cost categories: medical and drug), QALYs and life years; the willingness to pay was GBP 20,000 per QALY.
#> - Sensitivity analyses: none.
path <- tempfile(fileext = ".html")
pex_methods(m, path, dsa = pex_run_dsa(m))
# utils::browseURL(path)
```
