# The hard part should be the health economics, not the code.

[![](img/ipen-mark.svg)A tool of **Indian PharmacoEcoNomics
(IPEN)**](https://www.ipen.page/)

PExEasy · Health economic models without code

Deciding whether a treatment is worth its cost takes a model. PExEasy
builds it with you in your browser: you bring the clinical question, the
evidence and the methods; it does the programming, checks your work, and
hands you the R code behind every number and a live Excel model.

[Open PExEasy](https://pexeasy.ipen.page/app/index.md) [Why
PExEasy](https://pexeasy.ipen.page/articles/why.md)

The strongest health economic modelling software. [Why we say
so](#pieces)

Free and open source · Nothing to install · [A live Excel model in one
click](#excel) · [Browse the
examples](https://pexeasy.ipen.page/articles/examples.md)

Your model never leaves your computer: R runs inside the web page.

![PExEasy showing the results of a Markov model: what the results say in
plain words, the total costs and QALYs of each strategy, and the
efficiency frontier.](img/app-results.webp)

## Why this matters, in four sentences

1.  A new treatment arrives, and a health system must decide whether to
    pay for it.
2.  The decision rests on a model: what the treatment costs, how much
    health it gains, and how sure we can be.
3.  Building that model has taken a programmer, or a licence for special
    software.
4.  PExEasy removes that barrier. What remains is the part that needs
    your judgement.

## Three ways to build a model, each with a catch

### Excel or other spreadsheets

Good at

Familiar to almost every modeller, quick for a simple model, and the
file many HTA bodies expect.

The catch

Fine for a simple model. For a complex one, a paper in Value in Health
says such tools “put unnecessary constraints on the analysis that may
ultimately limit its credibility and relevance”. A reader may have to
trace the logic cell by cell; patient-level simulations can take very
long or become infeasible; the value of information needs macros or
other software.

### R or other programming languages and their packages

Good at

Flexible, transparent and reproducible, free, with the newest methods.

The catch

Only for people who program. For many modellers, coding a model “can be
a large jump”, a published tutorial says, and a reviewer has to know the
language to check the model.

### Licensed point-and-click desktop programs

Good at

No programming for standard models; polished and long established, with
training and support.

The catch

A paid licence and an installation for everyone who builds models. To
open a model, others need the program or the vendor’s own sharing
service.

### PExEasy keeps what each kind does well, and goes beyond each tool

- **A live Excel model** to hand over, like spreadsheets.
- **An R script behind every number**, like code.
- **Point and click**, like the desktop programs.
- **One engine, checked** against 11 established R packages.
- **Free**, with nothing to install.
- [Beyond each tool: see the numbers](#pieces)

The catch It is new, with no years of track record yet. [When another
tool is the better choice](#limits)

What is said here about other tools comes from published papers. [The
papers and what they
say](https://pexeasy.ipen.page/articles/why.html#papers)

## PExEasy takes away the programming, not the thinking

You bring

- **The decision:** which patients, which treatments, compared with
  what.
- **The clinical picture:** the health states and events that matter.
- **The evidence:** trial results, costs, quality of life.
- **The judgement:** which methods and assumptions fit the question.

PExEasy does

- **Builds the model** from your answers or your tables, and draws it as
  you go.
- **Checks it as you type**, in plain words, and warns about likely
  mistakes.
- **Runs the analyses**, from the base case to the value of further
  research.
- **Writes** the report, the methods, the reporting checklist and the R
  script that rebuilds every number.

A model is only as good as its structure and its inputs. Those stay with
you.

Four kinds of model and the value of sample information

## Nowhere else together.

We read the public documentation of 26 tools used for health economic
models and listed every feature they describe: 476 in all. Here is how
many of them document each piece of an analysis.

How many of the 26 tools document each piece

- Markov models9 of 26
- Patient-level simulation, event by event7 of 26
- Decision trees6 of 26
- Partitioned survival models5 of 26
- Survival curves fitted to data4 of 26
- Value of sample information2 of 26
- Budget impact1 of 26
- A step-by-step model builder1 of 26

Decision trees, Markov models, partitioned survival, patient-level
simulation and the value of sample information.

All five in one tool: none of the 26.

PExEasy has all five, and much more around them

- Survival curves fitted in the browser
- Published curves read off their figure
- Calibration
- Budget impact
- Severity and equity
- Checks as you build
- The report, the R script and a live Excel model

### The strongest health economic modelling software.

Why we say so

77%of the 476 features are in PExEasy. No other tool documents more than
41%.

194 to 350features that PExEasy has and a tool does not document, for
each of the 26 in turn.

8things that none of the 26 has built in. They are listed below.

None of the 26 has these built in

- Distributional cost-effectiveness analysis
- Severity weighting from the QALY shortfall
- Adjustment for treatment switching
- The reference cases of 20 HTA bodies in one click
- Quality-of-life norms by age
- Inflation and currency conversion
- The reporting checklist filled in from your model
- Treatment sequences built in one step

Features in full or in part, on 26 December 2026. PExEasy was rated by
its own developers, the other tools from their public documentation,
which can leave features out. The eight are not documented as built-in
features by any of the 26, though a spreadsheet or code can be
programmed to do them. Each tool has specialities of its own: up to 33
features that PExEasy lacks. The survey was carried out by an AI system.
[Method, data and
limits](https://pexeasy.ipen.page/articles/why.html#measured)

The file your client or HTA body expects

## Need the model in Excel? One click.

PExEasy writes your model as a live Excel workbook. Its live sheets
compute every result with formulas linked to the inputs: a reviewer
changes a number in Excel and the results follow, without PExEasy.

- The whole calculation in cells: every cycle, every cost and QALY, the
  ICER
- The one-way and probabilistic analyses you ran, run again by Excel’s
  own data tables
- A patient-level simulation, run again by a macro in the workbook

Apart from the spreadsheet tools themselves, 2 of the 26 tools we
surveyed document writing a model out as a working spreadsheet, one of
them for Markov models only. [The
survey](https://pexeasy.ipen.page/articles/why.html#measured)

D29fx=**C28**\*\$K29+**D28**\*\$Q29

ABCDEF26CycleTimeIn MildIn ModerateIn SevereIn
Dead2701.0000000.0000000.0000000.00000028100.8608820.1139270.0000000.02519029210.7404440.1897120.0157220.05412230320.6362250.2367830.0390480.08794531430.5460830.2625060.0645980.12681332540.4681600.2726130.0889670.170260

Live parametersLive cyclesLive Current careLive New treatmentLive
resultsLive PSALive DSA

From the live workbook of an example model. The selected cell is a
formula: the people who move from Mild to Moderate in the cycle, plus
those who stay in Moderate.

## Who it is for

### Clinicians and clinical researchers

You know the disease and the evidence. The step-by-step builder asks
plain questions and builds the model.

### Health economists and HTA analysts

Time for the structure and the evidence, not for debugging formulas.
Every analysis a submission needs, with its R script. [See what is
inside](#inside)

### Students and teachers

35 worked examples, exercises checked step by step, nothing to install
in a computer room.

### Agencies and teams with small budgets

No licence, no server, no installation, and it works offline.

### Reviewers

Open the model file, rerun every number, compare two versions, or
rebuild it in R.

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
behaviour, and a checklist says what to do next. Every result can be
rebuilt in R from a script PExEasy writes.

3

### Analyse and report

Run the incremental analysis, one-way, two-way and scenario analyses,
the probabilistic analysis and the value of information, then export a
report in HTML or Word, the methods with the reporting checklist, a live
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

If you know the field

## For health economists: what is inside

The methods you would look for, in the app and in R.

### Model structures

- Markov cohort models, with probabilities per cycle or yearly rates
- Transitions that change with time and with time in state
- Partitioned survival from parametric, spline, cure or Kaplan-Meier
  curves
- Decision trees, with copied subtrees and test accuracy
- Discrete event simulation: repeated events, resources and queues
- Treatment sequences, subgroups and competing risks
- Within-cycle correction

### Survival analysis

- Seven parametric distributions fitted in the browser
- Mixture cure models and splines
- AIC, BIC and model averaging
- Patient data rebuilt from a published Kaplan-Meier figure
- Curves from published parameters and hazard ratios
- Treatment-effect waning
- Treatment switching: RPSFTM or the two-stage method

### Uncertainty

- One-way analyses, with tornado and spider diagrams
- Threshold analysis
- Two-way and multi-way analyses
- Scenarios
- Probabilistic analysis by Monte Carlo or Latin hypercube sampling
- Correlations and Dirichlet groups
- Acceptability curves and frontier, expected loss curves

### Value of information

- EVPI
- EVPPI for parameters and groups of parameters
- Standard errors, and EVPPI across thresholds
- EVSI for study designs
- Expected net benefit of sampling
- The optimal study size
- Per person or for a population

### HTA and policy

- The reference cases of 20 HTA bodies in one click
- Budget impact with market shares and price changes
- The severity modifier, from the QALY shortfall
- Distributional cost-effectiveness analysis
- Threshold prices and headroom
- Life tables of 237 countries
- Quality-of-life norms by age; inflation and currency conversion

### Quality and reporting

- Checks as you build, in plain words
- Black-box verification tests
- The model against observed data
- Calibration to targets, also Bayesian
- Two versions of a model compared
- The methods, with the CHEERS 2022 checklist filled in
- HTML and Word reports, slides, a live Excel workbook, the R script

[Everything PExEasy does
](https://pexeasy.ipen.page/articles/features.md)

##  Built for HTA submissions

- A live Excel workbook of the model: formulas linked to the inputs,
  with the sensitivity analyses run again in Excel
- An R script that rebuilds the model and every analysis, and a model
  file that keeps every number exactly
- Reports in HTML and Word, with the methods written out and the CHEERS
  2022 checklist filled in from the model
- The reference cases of 20 HTA bodies in one click, and budget impact
  analysis
- Survival analysis: curves fitted to patient data, flexsurv fits, cure
  and spline models, and published curves rebuilt from their figures
- Calibration to targets, treatment switching adjustments, NICE’s
  severity modifier

## Do not take our word for it

[](https://pexeasy.ipen.page/articles/pexeasy_validation.md)

### It agrees with established software

7,354 results agree with 11 established R packages. Every one of them is
listed.

See every number

[](https://pexeasy.ipen.page/app/index.html#example=hiv)

### It reproduces published models

The HIV model of Chancellor and colleagues gives 6,276 per life year
gained, the published figure. The hip replacement model and the
Sick-Sicker tutorial are reproduced too.

Open it and check

[](https://github.com/aaqibsh/PExEasy)

### Its code is open

The code and the decisions behind it are public, under a free software
licence.

Read the code

[](https://pexeasy.ipen.page/articles/r-users.md)

### Nothing is hidden in a result

Every result comes with the R script that rebuilds it and a live Excel
workbook that recalculates it, so analysts who prefer code or a
spreadsheet can check every number.

See how

## When another tool is the better choice

- **Your simulation is very large.** It runs faster in R on a desktop
  than in a browser. PExEasy is also an R package, so the same model
  runs there.
- **Several people must edit one model at the same time, with access
  rights.** PExEasy shares models as files and links.
- **You need a vendor’s helpdesk, training courses or years of track
  record.** PExEasy is new; help comes from its developers.

[The whole argument, the comparison and the sources: Why
PExEasy](https://pexeasy.ipen.page/articles/why.md)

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

[![IPEN.Page, Indian
PharmacoEcoNomics](img/ipen-logo.svg)](https://www.ipen.page/)

PExEasy is a tool of **Indian PharmacoEcoNomics (IPEN)**.

Developed in India, for the World.Developedin Indiafor the World

Also from IPEN

[**ESEasy**  
Evidence Synthesis Made Easy](https://www.ipen.page/ESEasy)

PExEasy comes with no warranty: its results are only as good as the
model and its inputs, so have them checked by someone who knows the
methods before they inform a decision. [Report a
problem](https://pexeasy.ipen.page/articles/about.html#report-a-problem)
· [Cite
PExEasy](https://pexeasy.ipen.page/articles/about.html#cite-pexeasy) ·
[Licence](https://pexeasy.ipen.page/articles/about.html#licence) · [Who
made
PExEasy](https://pexeasy.ipen.page/articles/about.html#who-made-pexeasy)
