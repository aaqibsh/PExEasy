# Examples

PExEasy comes with 35 worked examples: published models, models from
other R packages’ tutorials, and templates to make your own. Each opens
in the app with one click, ready to run and to change; in R,
[`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)
gives the same model.

## Markov models

#### HIV: combination versus monotherapy

Zidovudine monotherapy versus zidovudine plus lamivudine in HIV
(Chancellor et al. 1997), as in Briggs, Claxton and Sculpher (2006).

`pex_example("hiv")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=hiv)

#### Prosthetic heart valve (Sonnenberg and Beck 1993)

The Markov model of a patient with a prosthetic heart valve from
Sonnenberg and Beck’s (1993) primer on Markov models in medical decision
making: patients start well, may become disabled, and die at a higher
rate once disabled. 25 yearly cycles, counted at their ends, without
discounting; QALYs only.

`pex_example("heart_valve")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=heart_valve)

#### Total hip replacement: NP1 versus standard prosthesis

Hip replacement model of Briggs, Claxton and Sculpher (2006). Women aged
60 receive a standard or a new (NP1) prosthesis.

`pex_example("thr")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=thr)

#### Knee replacement: computer-assisted surgery (Dong and Buxton 2006)

The Markov model of Dong and Buxton (2006), who assessed
computer-assisted surgery for total knee replacement early in its
development: after the operation, a patient may have minor or serious
complications, revisions and other treatments, or die, over 10 years in
monthly cycles.

`pex_example("tkr")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=tkr)

#### Sick-Sicker: four treatment strategies

The Sick-Sicker model (Alarid-Escudero et al. 2023), time-independent
version. A cohort aged 25 is followed to age 100.

`pex_example("sick_sicker")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=sick_sicker)

#### Sick-Sicker: progression depends on time spent Sick

The Sick-Sicker model (Alarid-Escudero et al. 2023) in which the risk of
becoming Sicker grows with the time spent Sick, following the Weibull
hazard of the time-dependent tutorial (scale 0.08, shape 1.1); treatment
B multiplies it by its hazard ratio.

`pex_example("sick_sicker_time")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=sick_sicker_time)

#### Vaccination: protection that wanes (illustrative)

A template of a vaccine given once at age 65, with made-up values to
replace with your own. Each year, people who are Well may fall ill: an
illness costs money and QALYs, a few people die of it and some are left
with long-term effects.

`pex_example("vaccination")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=vaccination)

## Partitioned survival models

#### Advanced cancer: partitioned survival (illustrative)

An illustrative partitioned survival model of a new drug for advanced
cancer; the inputs are made up.

`pex_example("cancer_psm")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=cancer_psm)

#### Advanced cancer: severity weight and distributional analysis (illustrative)

An illustrative partitioned survival model of a new drug for advanced
cancer; the inputs are made up.

`pex_example("cancer_severity")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=cancer_severity)

#### Two lines of cancer treatment: partitioned survival (hesim)

The partitioned survival model of hesim’s vignette: three strategies for
a cancer treated in two lines.

`pex_example("lines_psm")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=lines_psm)

## Decision trees

#### Diet or exercise: a first decision tree

A first decision tree, with made-up numbers: people with vascular
disease are offered a diet or an exercise programme; those whose
programme fails need a stent, which costs 5,000 and 0.05 QALYs.

`pex_example("diet_tree")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=diet_tree)

#### Migraine: sumatriptan versus caffeine/ergotamine

A decision tree of a migraine attack treated with oral sumatriptan or
with caffeine/ergotamine (Evans et al. 1997), as in Briggs, Claxton and
Sculpher (2006), Box 2.3.

`pex_example("migraine_tree")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=migraine_tree)

#### Tegaderm dressings for catheters (Jenks et al. 2016)

The decision tree of Jenks et al. (2016), who compared a chlorhexidine
gluconate dressing (Tegaderm CHG) with a standard dressing for central
venous and arterial catheters, for NICE: a catheter may cause a
bloodstream infection (CRBSI), a local infection (LSI) and dermatitis,
and Tegaderm lowers the rates of the infections.

`pex_example("tegaderm_tree")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=tegaderm_tree)

#### Screening: a test that finds a disease early (illustrative)

A template of a one-off screening test, with made-up values to replace
with your own.

`pex_example("screening_tree")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=screening_tree)

## Patient-level simulations

#### Sick-Sicker-Dead simulation

A discrete event simulation of a Sick-Sicker-Dead model: patients start
sick and may become sicker, which shortens their remaining life by 20%;
the intervention lowers the hazard of becoming sicker and costs 1,000 a
year.

`pex_example("ssd_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=ssd_sim)

#### Sick-Sicker microsimulation (Krijkamp et al. 2018)

The simple Sick-Sicker microsimulation of Krijkamp et al.’s (2018)
tutorial, for healthy people aged 25: each year a person’s next state
(Healthy, Sick, Sicker or Dead) is drawn from the row of the transition
matrix for the person’s state, and the costs and QALYs of the person’s
state are counted at the start of each year, from year 0 to year 30,
discounted at 3% a year.

`pex_example("sick_sicker_microsim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=sick_sicker_microsim)

#### A Markov model run as a simulation

A cohort Markov model run by the simulation engine: one patient carries
the share of the cohort in each of four states (the trace) through 30
annual cycles, and the cost of the intervention is paid in the
comparator.

`pex_example("markov_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=markov_sim)

#### Hip replacement: NP1 versus standard, patient by patient

The hip replacement model of Briggs, Claxton and Sculpher (2006), the
standard prosthesis against NP1, simulated patient by patient in
continuous time for women aged 60, with the parameters at their expected
values.

`pex_example("thr_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=thr_sim)

#### Cancer: stable disease, progression and death, patient by patient

A model of cancer with three states (stable disease, progression and
death) that compares two new first-line treatments, New 1 and New 2,
with standard of care (SOC), patient by patient in continuous time: the
worked example of Incerti and Jansen (2021).

`pex_example("cancer_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=cancer_sim)

#### Exacerbations: recurring events (illustrative)

An illustrative simulation with made-up inputs: over 10 years, each
patient’s exacerbations come at the patient’s own rate, drawn from a
gamma distribution, so some patients have many more than others.

`pex_example("exacerbations")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=exacerbations)

#### Kidney disease: eGFR that falls continuously (illustrative)

An illustrative simulation with made-up inputs of a value that changes
between events: each patient’s eGFR falls along a straight line at a
slope of their own, which the new drug slows by 40%.

`pex_example("ckd_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=ckd_sim)

#### Dementia: people and their carers, linked (illustrative)

An illustrative simulation with made-up inputs of linked patients: each
person with dementia has a carer, whose quality of life falls while they
care. A support programme for carers halves that loss and delays moves
into care homes.

`pex_example("carers_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=carers_sim)

#### Early breast cancer

Early breast cancer: patients start disease-free on treatment and go
into remission, followed by a possible recurrence, or have an early
metastasis; metastatic disease progresses to a second line of treatment,
and each adverse event brings death forward by 1.5 months.

`pex_example("ebc_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=ebc_sim)

#### Patients drawn from trial data

A model that simulates the patients of a trial, taken from the WARDEN
package’s article “Example with IPD trial data”, with thanks to its
authors: each patient’s sex and age come from the patient data, the
times to progression and death from Weibull curves fitted to the trial
with flexsurv, and an adverse event redraws the time to progression.

`pex_example("ipd_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=ipd_sim)

#### Colon cancer (Degeling et al. 2025)

The colon cancer model of Degeling et al. (2025), written with simmer:
after surgery, up to 10 cycles of adjuvant treatment of 3 weeks, each
with a chance of a toxicity that adds a cost and lowers the utility for
that cycle, then up to 5 yearly monitoring visits.

`pex_example("colon_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=colon_sim)

#### Colon cancer (Degeling et al. 2025): costs per cycle and PSA

The colon cancer model of the example colon_sim, reworked as in the
article it comes from (below): the treatment, toxicity and monitoring
costs are counted per cycle (10 cycles of 3 weeks from the start, 5
yearly cycles from the start of monitoring), and the toxicity cost and
disutility follow the share of the 10 cycles with a toxicity.

`pex_example("colon_cycles_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=colon_cycles_sim)

#### Scottish cardiovascular disease (Lin and Briggs 2026)

The Scottish cardiovascular disease (CVD) model of Lin and Briggs
(2026): patients aged 60, half of them men, have a first event, a
nonfatal coronary heart disease (CHD) or cerebrovascular disease (CBVD)
event, a CVD death or a non-CVD death, whose times follow Gompertz
curves of their risk factors; after a nonfatal event they die from a
second Gompertz curve.

`pex_example("scotcvd_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=scotcvd_sim)

#### Rates that change over time: with yearly cycles

Rates and values that change over time: the risk of death grows each
year with a covariate of the patient, the utility falls with age and the
treatment costs a yearly amount for five years.

`pex_example("cycles_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=cycles_sim)

#### Rates that change over time: without cycles

Rates and values that change over time: the risk of death grows each
year with a covariate of the patient, the utility falls with age and the
treatment costs a yearly amount for five years.

`pex_example("no_cycles_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=no_cycles_sim)

#### One-way ranges and scenarios in a simulation

Seven parameters with base values, PSA distributions (the first four
vary), one-way ranges and two scenarios, used by five patients who are
sick for two years.

`pex_example("ranges_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=ranges_sim)

#### Sick-Sicker-Dead with random number streams

A Sick-Sicker-Dead model with random number streams: each patient draws
the time to becoming sicker and the time to death from streams of random
numbers of their own.

`pex_example("ssd_streams_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=ssd_streams_sim)

#### Early breast cancer: repeated runs and PSA

The early breast cancer simulation of the example ebc_sim, oddities
included, whose utilities, costs and coefficients of the times to events
are items that draw their own values in a PSA: the six utilities
together from a multivariate normal (standard error 0.02), the ten costs
from gammas (standard error a fifth of the mean) and the coefficients
from normals.

`pex_example("ebc_psa_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=ebc_psa_sim)

#### Shared beds: patients wait for a resource

A Sick-Sicker-Dead model whose patients share a resource: the patients
of a strategy share 650 beds.

`pex_example("beds_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=beds_sim)

#### Chronic disease, person by person (template)

A template of a patient-level simulation with illustrative numbers:
replace them with those of your own question.

`pex_example("chronic_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=chronic_sim)

#### Clinic patient flow: doctors, waits and nurse triage

An operations example: 1,400 patients arrive at a clinic over a week and
wait for one of its doctors, each consultation lasting 20 minutes on
average. A patient who has waited an hour leaves unseen and costs a
later visit.

`pex_example("clinic_sim")`[Open in
PExEasy](https://pexeasy.ipen.page/app/index.html#example=clinic_sim)
