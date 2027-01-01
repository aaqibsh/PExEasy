# About PExEasy

## What PExEasy is

Health economic models without code: PExEasy builds, checks and analyses
the decision models that health technology assessment (HTA) needs, in
your browser, free, with every result reproducible in R. Today a
credible model means a spreadsheet (hard to check, limited analyses) or
programming in R (out of reach for most analysts and reviewers); PExEasy
closes that gap.

It covers Markov models, partitioned survival models, decision trees and
patient-level simulations. It is an app that runs in the web browser
with nothing to install, and an R package whose functions give the same
results, so that analysts who prefer code can review, script and extend
every model. The app has a guided view, which explains each step for
researchers new to these models, and an expert view, which shows every
option.

## How finished it is

This is version 1.0.0, the first public release.

- **Markov models, partitioned survival models and decision trees** are
  complete in the web version and in R. Their results agree, number by
  number, with published models and with 11 other R packages: see [the
  validation
  article](https://pexeasy.ipen.page/articles/pexeasy_validation.md).
- **Patient-level simulations** run in both versions, on PExEasy’s
  simulation engine (adapted from WARDEN), checked against exact results
  and against hesim and flexsurv. In the web version, the first run of a
  visit installs the engine from the website itself, after showing its
  size; for a long run, *Run simulation* also gives the model file and
  an R script to run on your computer.

Known limitations:

- Large analyses, such as a probabilistic analysis of thousands of
  samples of a large model, take longer in the web version than in R on
  your computer.
- The simulation engine’s own functions, used directly in R, keep two
  behaviours of WARDEN 2.0.6: the normal draws of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) and
  the direction of its `beta_tx`. PExEasy’s own models warn about the
  first, and the help of
  [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) says
  what `beta_tx` does for each distribution. The decision D114 in the
  repository (`dev/decisions/D114.md`) describes them.

Each version’s changes are listed in the
[news](https://pexeasy.ipen.page/news/index.md).

## Your data

**The web version** runs in your browser: R and the app run inside the
page. The models, files and figures you open (model files, patient data,
a figure of a Kaplan-Meier curve) are read in your browser and are not
sent anywhere. The browser keeps a copy of the model you work on
(without the patient data of page 6a) and offers it when the app opens
again, and the versions you keep on the *Changes* card; on a shared
computer, remove them with *Forget what this browser keeps* on the *Save
the model* card, and save your model as a file to keep it. The browser
also keeps the website’s own files, so that the app opens without a
network after the first visit. The app keeps one cookie, `pexeasy_view`,
for your choice of the guided or the expert view.

A link to a model holds the whole model, including any patient data in
it, after the `#` sign, which browsers do not send to the website.
Anyone who has the link can open the model, and the app says so before
you copy one.

Cloudflare serves this website. Like any web host, it sees the IP
address of each visit, as its [privacy
policy](https://www.cloudflare.com/privacypolicy/) describes. It also
counts the visits to each page with [Cloudflare Web
Analytics](https://www.cloudflare.com/web-analytics/), which keeps
nothing in your browser: no cookie and no other stored data.

**In R on your computer**, PExEasy and its app run there, and nothing is
sent anywhere. **When an organisation hosts PExEasy on its own server**,
the models are computed on that server, under that organisation’s rules.

## Using the results

PExEasy comes with no warranty, as its licence says. Its results are
only as good as the model and its inputs. The app’s checks, warnings and
checklist find common mistakes, not every mistake: check the model, its
inputs and its results, and have them checked by someone who knows the
methods, before they inform a decision such as a submission to an HTA
body. [The validation
article](https://pexeasy.ipen.page/articles/pexeasy_validation.md) shows
what has been checked and how.

PExEasy models populations for health technology assessment. It is not
meant for decisions about the care of individual patients.

## Report a problem

**In public**, in [GitHub’s
Issues](https://github.com/aaqibsh/PExEasy/issues): choose *Report a
problem* or *Suggest an improvement*. Anyone can read them, and writing
one needs a free GitHub account. Never post patient data, confidential
prices or confidential models there: show the problem with an example
([`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md))
or with a copy of the model whose numbers are made up.

**In private**, for anything that cannot be public: Write to
<support@ipen.page>.

Please give the version (in the app, *Help* \> *About PExEasy*; in R,
`packageVersion("PExEasy")`), whether you used the web version, the app
in R or the R functions, and the steps that lead to the problem.

## Who made PExEasy

PExEasy was made by Claude, under the ideas of the Lab of
Pharmacoeconomics (Dr. Pradeep Dwivedi), Department of Pharmacology, All
India Institute of Medical Sciences, Jodhpur.

## Licence

PExEasy is free software under the [GNU General Public
Licence](https://pexeasy.ipen.page/LICENSE.md), version 3 or later: you
can use, share and change it under its terms.

## Built with

- **The app:** shiny, bslib and jsonlite. **The web version:**
  [webR](https://docs.r-wasm.org/webr/) and
  [Shinylive](https://posit-dev.github.io/r-shinylive/).
- **The simulation engine:** adapted from
  [WARDEN](https://jsanchezalv.github.io/WARDEN/) 2.0.6, by Javier
  Sanchez Alvarez, with contributions from Gabriel Lemyre and Valerie
  Aponte Ribero (see below).
- **Computing:** Rcpp; future, foreach, doFuture, parallelly and
  progressr, to run on several cores; data.table, purrr, zoo, MASS,
  flexsurv and lifecycle.
- **Published methods**, written anew so that they also run in a
  browser: the reconstruction of patient data from Kaplan-Meier curves
  of Guyot and colleagues (2012); the EVPPI by regression of Strong and
  colleagues (2014), with the splines of mgcv and the settings of voi;
  the correlated draws of heemod; the survival distributions of
  flexsurv.
- **Checked against** published models and eleven R packages: BCEA,
  dampack, flexsurv, flexsurvcure, heemod, hesim, mgcv, rdecision,
  survHE, voi and WARDEN (see [the validation
  article](https://pexeasy.ipen.page/articles/pexeasy_validation.md)).
- **Examples** from published models and from the documentation of
  rdecision, hesim, WARDEN and the Sick-Sicker tutorials, each crediting
  its source
  ([`?pex_example`](https://pexeasy.ipen.page/reference/pex_example.md)).

### The simulation engine

Patient-level simulation is one of the things PExEasy does. For it,
PExEasy built its own model format, checks, app pages, step-by-step
builder and analyses, and to run the events it adapted WARDEN’s engine
rather than writing one. PExEasy corrected errors in the engine’s draws
of times to events, in
[`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) and
[`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) and in
its summaries of probabilistic results; gave each simulated patient a
random number stream of its own; checks values before they reach the
engine; and stops a simulation when a patient has more than 100,000
events in a strategy. WARDEN’s authors are listed as copyright holder
and contributors of the code PExEasy includes; they have not reviewed
PExEasy. PExEasy builds on tested tools wherever it can, and credits
each one.
[COPYRIGHTS](https://github.com/aaqibsh/PExEasy/blob/main/inst/COPYRIGHTS)
lists the files that come from WARDEN, what changed in them, and the
methods PExEasy reimplements.

## Cite PExEasy

`citation("PExEasy")` in R gives the citations of PExEasy and, for its
patient-level simulations, WARDEN, as does the [authors
page](https://pexeasy.ipen.page/authors.md).

## Running PExEasy on a server

The web version needs no server: it is a folder of files that any web
host can serve (`tools/build_pexeasy_web.R` in the repository builds
it). To run the app in R on a Shiny server instead, deploy
`inst/pexeasy/app.R`, which calls
[`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md),
where PExEasy is installed.

Anyone who can open the app can open a model file or a link. PExEasy
refuses files and links that are malformed, nested too deeply or too
large once unpacked, and stops a simulation with an error when a patient
has more than 100,000 events in a strategy. A model can still be large
enough to compute for minutes, such as hundreds of states over thousands
of cycles, or ask for more memory than the server has. Set a limit on
the time and the memory of each R process, and give each session a
process of its own where the server allows it (at most one connection
per process), so that one model cannot slow down the others.
