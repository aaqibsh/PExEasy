# The Philips and AdViSHE checklists filled in from a model

`pex_philips()` lists the items of the Philips framework for judging the
quality of a decision-analytic model in health technology assessment
(structure, data and consistency; Philips et al., 2006); `pex_advishe()`
lists AdViSHE's 13 questions on how a health economic model was
validated (Vemer et al., 2016) (D319). Each item has what the model
gives for it, as in
[`pex_cheers()`](https://pexeasy.ipen.page/reference/pex_cheers.md), and
says what is left for the authors. The items' names are short
paraphrases: the published checklists word them in full.

## Usage

``` r
pex_philips(model)

pex_advishe(model)
```

## Arguments

- model:

  A `pex_model`.

## Value

A data frame of class `pex_quality_checklist`, one row per item: `item`
(its label), `section`, `topic`, `source` (`"model"`, `"partly"`,
`"results"` or `"authors"`, as in
[`pex_cheers()`](https://pexeasy.ipen.page/reference/pex_cheers.md)) and
`note`.

## References

Philips Z, Bojke L, Sculpher M, Claxton K, Golder S. Good practice
guidelines for decision-analytic modelling in health technology
assessment: a review and consolidation of quality assessment.
Pharmacoeconomics. 2006;24(4):355-371.
[doi:10.2165/00019053-200624040-00006](https://doi.org/10.2165/00019053-200624040-00006)

Vemer P, Corro Ramos I, van Voorn GAK, Al MJ, Feenstra TL. AdViSHE: a
validation-assessment tool of health-economic models for decision makers
and model users. Pharmacoeconomics. 2016;34(4):349-361.
[doi:10.1007/s40273-015-0327-2](https://doi.org/10.1007/s40273-015-0327-2)

## See also

[`pex_cheers()`](https://pexeasy.ipen.page/reference/pex_cheers.md),
[`pex_verify()`](https://pexeasy.ipen.page/reference/pex_verify.md)

## Examples

``` r
pex_philips(pex_example("hiv"))
#> Philips framework (Philips et al., 2006): what the model gives
#> S1. Decision problem and objective [authors]: The model's description:
#>     Zidovudine monotherapy versus zidovudine plus lamivudine in HIV
#>     (Chancellor et al. 1997), as in Briggs, Claxton and Sculpher (2006).
#>     Transition probabilities come from counts of annual transitions
#>     (sampled as a Dirichlet distribution in the PSA). Lamivudine is given
#>     for 2 years, during which combination therapy reduces the risk of
#>     progression. Effects are life years (utility 1 in every living state).
#>     Costs and SEs of the cost parameters are illustrative for the PSA, and
#>     so is the budget table (the people who start each strategy each year).
#> S2. Scope and perspective [partly]: The payer's perspective (costs counted:
#>     medical and drug); give the population and why this perspective.
#> S3. Rationale for the structure [authors]: Give why this structure fits the
#>     disease and the decision.
#> S4. Structural assumptions [partly]: people counted at the end of each
#>     cycle; write down the other assumptions and their justification.
#> S5. Strategies and comparators [model]: Monotherapy and Combination,
#>     against Monotherapy; give why these comparators.
#> S6. Model type [model]: A Markov cohort model with 4 health states (CD4
#>     200-500, CD4 below 200, AIDS and Death)
#> S7. Time horizon [partly]: 20 cycles of 1 year, a time horizon of 20 years;
#>     give why this is long enough.
#> S8. Disease states and pathways [model]: 4 health states (CD4 200-500, CD4
#>     below 200, AIDS and Death), joined by 20 transitions over the
#>     strategies
#> S9. Cycle length [model]: 1 years; give why this length.
#> D1. Data identification [partly]: 15 of 15 parameters give a source.
#> D2a. Baseline data [authors]: Give how the baseline risks were estimated
#>     and from which data.
#> D2b. Treatment effects [authors]: Give how the treatment effects were
#>     estimated, such as from which trials or synthesis.
#> D2c. Quality-of-life weights (utilities) [partly]: The utilities are the
#>     model's inputs; give their instrument, tariff and sources.
#> D3. Data incorporation [model]: 13 of 15 parameters have distributions;
#>     formulas convert rates and probabilities where needed.
#> D4a. Methodological uncertainty [partly]: Scenarios vary the discount rates
#>     or the time horizon.
#> D4b. Structural uncertainty [partly]: Scenarios: Time horizon 10 years,
#>     Lamivudine for 3 years and Discount rates 3.5%; pex_structural_psa()
#>     weighs them into one PSA.
#> D4c. Heterogeneity [partly]: No subgroups; give whether results differ
#>     between groups of patients.
#> D4d. Parameter uncertainty [model]: 13 parameters have distributions for
#>     the PSA and 13 have ranges for the one-way analysis.
#> C1. Internal consistency [results]: pex_verify() runs black-box checks
#>     (every utility 1, every cost 0, no discounting, equal treatment
#>     effects); report its results.
#> C2. External consistency [authors]: Compare the model's results with
#>     observed data, such as trial or registry survival.
pex_advishe(pex_example("hiv"))
#> AdViSHE (Vemer et al., 2016): what the model gives
#> A1. Face validity of the conceptual model [authors]: Give who judged the
#>     conceptual model (experts, clinicians) and what they said.
#> A2. Cross validity of the conceptual model [authors]: Compare the structure
#>     with other models of the disease and explain the differences.
#> B1. Face validity of the input data [partly]: 15 of 15 parameters give a
#>     source. Give who judged the inputs.
#> B2. Model fit [partly]: Curves fitted on page 6a or with pex_fit_survival()
#>     report their AIC and BIC; give the fit of any curve or regression used.
#> C1. External review [authors]: Give who reviewed the implemented model; the
#>     model's file and R script let them run it.
#> C2. Extreme values [results]: pex_verify() runs the model with every
#>     utility 1, every cost 0 and no discounting, and compares the results
#>     with what they must be; report its results.
#> C3. Traces [results]: The trace by cycle is in the results; pex_verify()
#>     checks people still alive at the end.
#> C4. Unit testing [partly]: PExEasy's engine has its own tests and is
#>     compared, number by number, with other R packages in its validation
#>     article; the model's formulas are checked as they are typed. Give any
#>     further tests of this model.
#> D1. Face validity of the outcomes [authors]: Give who judged the results
#>     and whether they found them plausible.
#> D2. Cross validity of the outcomes [authors]: Compare the results with
#>     those of other models of the same decision.
#> D3. Outcomes with other input data [partly]: Scenarios give the results
#>     with other inputs: Time horizon 10 years, Lamivudine for 3 years and
#>     Discount rates 3.5%.
#> D4. Validation against empirical data [authors]: Compare the model's
#>     results with observed data, such as trial or registry survival.
#> E1. Other validation techniques [authors]: Give any other validation done.
```
