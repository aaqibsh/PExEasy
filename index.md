# Health economic models, without code

Free · In your browser · Reproducible in R

Build, check and analyze the decision models that health technology
assessment needs: Markov and partitioned survival models, decision trees
and patient-level simulations. Nothing to install, and every result is
reproducible in R.

[Open PExEasy](https://pexeasy.ipen.page/app/index.md) [Browse the
examples](https://pexeasy.ipen.page/articles/examples.md)

Your model never leaves your computer: R runs inside the web page.

![PExEasy showing the results of a Markov model: what the results say in
plain words, the total costs and QALYs of each strategy, and the
efficiency frontier.](img/app-results.webp)

4kinds of model

32worked examples

7,354results checked against 11 R packages

0things to install

## From question to report, in one place

1

### Build

Answer plain questions and PExEasy builds the model for you, or fill in
its tables directly: health states, strategies, parameters with their
uncertainty, formulas and survival curves. Draw arrows on the state
diagram, fit curves to patient data, or read a published Kaplan-Meier
curve off its figure.

2

### Check

The model is checked as you type, with messages that name the table and
row. Warnings flag likely mistakes, black-box checks test the model’s
behavior, and a checklist says what to do next. Every result can be
rebuilt in R from a script PExEasy writes.

3

### Analyze and report

Run the incremental analysis, one-way, two-way and scenario analyses,
the probabilistic analysis and the value of information, then export a
report in HTML or Word, the methods with the CHEERS 2022 checklist, an
Excel workbook or slides.

## Four kinds of model

[](https://pexeasy.ipen.page/app/index.html#example=hiv)

### Markov models

A cohort moving between health states each cycle, with probabilities or
rates, time spent in a state and death from other causes from life
tables.

Open the HIV example

[](https://pexeasy.ipen.page/app/index.html#example=cancer_psm)

### Partitioned survival

The share of people in each state read from survival curves, as in most
cancer appraisals, with parametric, spline and cure curves.

Open the cancer example

[](https://pexeasy.ipen.page/app/index.html#example=diet_tree)

### Decision trees

Chance events and their paths, with probabilities, costs and effects at
each node, and Bayes’ revision for the branches of a test.

Open the diet example

[](https://pexeasy.ipen.page/app/index.html#example=sick_sicker_microsim)

### Patient-level simulations

Individual patients with their own characteristics, events and
histories, and resources such as beds that they share, on PExEasy’s
simulation engine.

Open the Sick-Sicker example

## Draw the model, or let questions build it

The step-by-step builder asks about the decision, the health states, the
strategies and the evidence in plain words, and turns the answers into a
working model. The state diagram is drawn as you go: click an arrow to
set its probability, or draw a new one.

- Markov, partitioned survival and decision tree models from questions,
  and simulations too
- Death from other causes from the life tables of 237 countries
- Formulas with survival, conversion and distribution functions, checked
  as you type

![The state diagram of the HIV model: four health states with the
probabilities on their arrows.](img/app-diagram.webp)

## See what drives the decision

One-way analyses and tornado diagrams, threshold analyses, the optimal
strategy across each parameter’s range, two-way maps and multi-way
grids, scenarios and subgroups. Discount rates and time horizons are
inputs like any other.

- Spider diagrams and two-way maps of the net benefit
- Scenarios and subgroups, each with its own probabilistic analysis
- Reference cases of 20 HTA bodies in one click

![A tornado diagram of the HIV model: the incremental net monetary
benefit as each parameter moves from its low to its high
value.](img/app-tornado.webp)

## Put numbers on the uncertainty

The probabilistic analysis draws every uncertain parameter, with
correlations and Dirichlet groups, and runs thousands of samples in
seconds. From it come the cost-effectiveness plane, acceptability curves
and the value of further research.

- EVPI, EVPPI and EVSI, the expected net benefit of sampling and the
  optimal study size
- Budget impact with market shares, price changes and people already
  treated
- Severity weights and distributional cost-effectiveness analysis

![The cost-effectiveness plane of 1,000 samples and the
cost-effectiveness acceptability curves of the HIV
model.](img/app-psa.webp)

[See everything PExEasy does
](https://pexeasy.ipen.page/articles/features.md)

##  Built for HTA submissions

- Reports in HTML and Word, with the methods written out and the CHEERS
  2022 checklist filled in from the model
- An R script that rebuilds the model and every analysis, and a model
  file that keeps every number exactly
- Survival analysis: curves fitted to patient data, flexsurv fits, cure
  and spline models, and published curves rebuilt from their figures
- Calibration to targets, treatment switching adjustments, NICE’s
  severity modifier

##  Checked, and open to check

PExEasy reproduces the published HIV and hip replacement models of
Briggs, Claxton and Sculpher and the Sick-Sicker tutorial, and agrees
with 11 R packages: BCEA, dampack, flexsurv, flexsurvcure, heemod,
hesim, mgcv, rdecision, survHE, voi and WARDEN. All 7,354 results
compared are listed in [the validation
article](https://pexeasy.ipen.page/articles/pexeasy_validation.md).

Its code is open, its decisions are written down, and every model it
builds is also an R object, so analysts who prefer code get exactly the
same results.

###  Your data stays yours

In the browser, R and the app run inside the web page: the models and
files you open are not sent anywhere. [More about your
data](https://pexeasy.ipen.page/articles/about.html#your-data).

###  Also an R package

Install it from R-universe, open the app on your own computer, or write
models in code. [PExEasy for R
users](https://pexeasy.ipen.page/articles/r-users.md).

###  Learn it

The [guide](https://pexeasy.ipen.page/articles/pexeasy.md) walks through
the app and the same models in R; [the
examples](https://pexeasy.ipen.page/articles/examples.md) open in one
click.

## Try it with a published model

Open the app, pick an example such as the HIV model of Chancellor and
colleagues, and run its probabilistic analysis. The first visit
downloads about 65 MB; after that it works offline.

[Open PExEasy](https://pexeasy.ipen.page/app/index.md)

PExEasy comes with no warranty: its results are only as good as the
model and its inputs, so have them checked by someone who knows the
methods before they inform a decision. [Report a
problem](https://pexeasy.ipen.page/articles/about.html#report-a-problem)
· [Cite
PExEasy](https://pexeasy.ipen.page/articles/about.html#cite-pexeasy) ·
[License](https://pexeasy.ipen.page/articles/about.html#license) · [Who
made
PExEasy](https://pexeasy.ipen.page/articles/about.html#who-made-pexeasy)
