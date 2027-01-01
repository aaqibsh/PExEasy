# Why PExEasy

Deciding whether a treatment is worth its cost takes a model. Until now,
building one has meant programming it, or buying a licence for special
software. PExEasy takes the programming away: you bring the clinical
question, the evidence and the methods, and it builds the model with you
in your browser, checks your work, and hands you the R code behind every
number and a live Excel model. The hard part should be the health
economics, not the code.

This page gives the argument in full: the ways a model can be built
today and what each costs you, what published papers say about them, a
comparison row by row, what we measured and how, and when another tool
is the better choice. Tools are compared by kind, not by name. Every
number has its source, and [the sources](#sources) are listed at the
end.

## The question every health system asks

A new treatment arrives. It works better than the old one, and it costs
more. A health system with a fixed budget must decide whether to pay for
it, knowing that the same money could buy other care. The decision rests
on a model: a careful calculation of what each choice costs, how much
health it gains, and how sure we can be of both. This is health
technology assessment (HTA), and the bodies that carry it out ask for
such a model before they decide.

A good model needs three kinds of knowledge: of the disease and its
treatment, of the evidence and its weaknesses, and of the methods of
health economics. Building it has needed a fourth: programming, in the
formulas and macros of a spreadsheet or in a language such as R. That
fourth skill has nothing to do with the decision, and it limits who can
build a model and who can check one.

## Three ways to build a model, and what each costs you

### Excel or other spreadsheets

**What they do well.** Almost every modeller knows a spreadsheet, and so
does almost every reader of a model. Models are typically built in one
“owing to its wide familiarity, accessibility and perceived
transparency” ([Hart and colleagues, 2020](#sources)). Every calculation
can be inspected in its cell, a simple model is quick to build, and a
spreadsheet is the file that many HTA bodies expect.

**What it costs you.** As a model grows, its logic spreads over many
sheets, and the links between them can be hard to follow unless they are
annotated with care ([Naylor and colleagues, 2023](#sources)). To
understand a complex model, a reader “may be required to trace the model
calculations cell-by-cell” ([Sampson and colleagues, 2019](#sources)).
Some analyses are out of reach of formulas alone. Patient-level
simulations “can take a very long time to run or become computationally
infeasible”, and some statistical methods, the value of sample
information among them, “can hardly be implemented at all” or depend on
other programs ([Smith and Schneider, 2020](#sources)). In a published
tutorial that runs the same analysis both ways, the partial value of
information was worked out with macros in the spreadsheet and took about
11 times as long as in R ([Naylor and colleagues, 2023](#sources)). A
spreadsheet has nothing for health economics built in: every model is
built by hand, and add-ins that add simulation are sold separately.

### R or other programming languages and their packages

**What they do well.** Code is flexible, free and open. A script is a
complete record of what was done: programming languages “facilitate the
development of models that are (i) clinically realistic, (ii) capable of
quantifying decision uncertainty, (iii) transparent and reproducible,
and (iv) reusable and adaptable” ([Incerti and colleagues,
2019](#sources)). In [our survey](#measured), the other tools with the
most features for survival analysis and for the value of information are
R packages.

**What it costs you.** You must program. R “lacks a simple point and
click user interface and therefore requires some programming ability”
([Smith and Schneider, 2020](#sources)), and for many modellers “coding
a cost-effectiveness model in R can be a large jump” ([Green and
colleagues, 2023](#sources)). The reader pays too: “a user or reviewer
is required to have knowledge of the language in order to validate, use,
or adapt the model” ([Sampson and colleagues, 2019](#sources)), and “few
parties have the skills and resources to review critically or use
models, even if they are openly released” ([Cohen and colleagues,
2017](#sources)). Code is not transparent by itself either: it “is often
neither well documented nor systematically organized” ([Alarid-Escudero
and colleagues, 2019](#sources)). And a model in code has no picture:
“One major limitation is the lack of a graphical user interface that
helps decision analysts to visualize their mathematical models” ([Jalal
and colleagues, 2017](#sources)).

### Licensed point-and-click desktop programs

**What they do well.** No programming for standard models: their appeal
is “a graphical interface that allows a user to point-and-click their
way through an analysis” ([Alarid-Escudero and colleagues,
2019](#sources)). They are polished and long established, and most
vendors offer support and training. When one Markov model was built in
three tools, the licensed decision-analysis program was the easiest to
build it in ([Menn and Holle, 2009](#sources)).

**What it costs you.** A paid licence for each person who builds models.
Of the list prices we read on 25 December 2026, the decision-analysis
program asks US\$660 a year from academic users and US\$760 from
commercial ones; one vendor’s spreadsheet add-ins cost US\$2,900 to
US\$4,790 a year; the simulation programs and web platforms show no list
price or quote on request, and two of them offer a free edition for
learning. An installation on each computer follows, and some programs
run on one operating system only. The reader needs the program too:
proprietary software “may limit access to those with active licenses and
installations” ([Alarid-Escudero and colleagues, 2019](#sources)),
although several vendors now run a service of their own for sharing a
model with people who have no licence. The same paper says of such
programs that “any manual point-and-click steps are not captured or
recorded”. It is from 2019 and programs change, so check what yours
records.

### Free point-and-click programs

They exist, and for a decision tree or a simple Markov model one of them
may be all you need. The four we surveyed are two desktop programs for
decision analysis and Markov models, a web program for decision trees,
and a web app that works out the value of information from the samples
of a model built elsewhere. One of the desktop programs also simulates
single patients through a Markov model. None of the four documents
partitioned survival models, discrete event simulation, survival curves
fitted to data or the value of sample information.

## What the published papers say

The papers agree on more than their titles suggest.

- **Simple models are fine in any tool.** Spreadsheets and specialised
  commercial software “may be sufficient for relatively simple
  analyses”, but “put unnecessary constraints on the analysis that may
  ultimately limit its credibility and relevance” ([Incerti and
  colleagues, 2019](#sources)).
- **The gap opens with complexity.** A comparison of four programs found
  a spreadsheet and a licensed decision-analysis program good “for
  educational purposes and for producing the types of analyses typically
  required by health technology assessment agencies”, while the
  advantages of programming languages “become increasingly valuable when
  more complex analyses are required” ([Hollman and colleagues,
  2017](#sources)).
- **The right tool depends on the job.** The authors who built one model
  twice, in a spreadsheet and in R, concluded that the choice “needs to
  consider case-by-case modelling requirements, particularly (i)
  intended audience, (ii) complexity of analysis, (iii) nature and
  frequency of updates and (iv) anticipated model run time” ([Hart and
  colleagues, 2020](#sources)).
- **Errors are common, whatever the tool.** “Technical errors are common
  in the economic models submitted to NICE”: of 41 appraisals, 2 had no
  reported errors in the company’s model ([Radeva and colleagues,
  2020](#sources)). The paper does not say which software the models
  were built in, so it shows how much checking matters, not which tool
  is at fault.
- **Models are hard to see into.** They “are often considered ‘black
  boxes’ that may be prone to error and bias”; of 230 members of the
  field’s professional society, 92% agreed that open-source models would
  improve transparency ([Pouwels and colleagues, 2022](#sources)).

What the papers do not show, so neither do we claim it:

- No study has counted the errors in spreadsheet models against those in
  scripted models of the same decision. We do not say that a spreadsheet
  model is less reliable than a scripted one.
- Most of these papers are tutorials and commentaries by people who
  build models in code. They are peer reviewed, and their authors are
  also advocates.
- The comparisons that include licensed programs are from 2009 to 2019,
  and programs change.
- Code is not shown to be free of errors. A review of errors in models
  found the literature on programming errors “very narrow” ([Chilcott
  and colleagues, 2010](#sources)).

## What changes: the programming goes, the thinking stays

**You bring** the decision (which patients, which treatments, compared
with what), the clinical picture (the health states and events that
matter), the evidence (trial results, costs, quality of life) and the
judgement (which methods and assumptions fit the question).

**PExEasy** builds the model from your answers or your tables and draws
it as you go; checks it as you type, in plain words, and warns about
likely mistakes; runs the analyses, from the base case to the value of
further research; and writes the report, the methods, the reporting
checklist, the R script that rebuilds every number and a live Excel
workbook of the model.

A model is only as good as its structure and its inputs. Those stay with
you: no tool can tell you whether your model asks the right question.

The limits that the papers name, and what PExEasy does about each:

| The published limit | What PExEasy does | Where to check |
|----|----|----|
| R “requires some programming ability”; coding a model “can be a large jump” (Smith and Schneider; Green and colleagues) | The model is built by pointing and clicking, or by answering plain questions | [The app](https://pexeasy.ipen.page/app/index.md) |
| “a user or reviewer is required to have knowledge of the language in order to validate, use, or adapt the model” (Sampson and colleagues) | A reviewer opens the model file in a browser, reruns it and compares two versions, with no language to learn | [What PExEasy does](https://pexeasy.ipen.page/articles/features.md) |
| “any manual point-and-click steps are not captured or recorded” (Alarid-Escudero and colleagues) | The model is one file that holds every input and formula, and every result comes with the R script that rebuilds it | [PExEasy for R users](https://pexeasy.ipen.page/articles/r-users.md) |
| access limited “to those with active licenses and installations” (Alarid-Escudero and colleagues) | Free, with nothing to install; a link opens a model | [The examples](https://pexeasy.ipen.page/articles/examples.md) |
| a reader “may be required to trace the model calculations cell-by-cell” (Sampson and colleagues) | Inputs are named parameters, formulas sit in tables, the structure is drawn as a diagram, and checks run as you type | [What PExEasy does](https://pexeasy.ipen.page/articles/features.md) |
| patient-level simulations “can take a very long time to run or become computationally infeasible”; the value of sample information “can hardly be implemented at all” (Smith and Schneider) | Both are built in. A very large simulation still runs faster in R on a desktop than in a browser, and the same model runs there | [The examples](https://pexeasy.ipen.page/articles/examples.md) |
| “the lack of a graphical user interface that helps decision analysts to visualize their mathematical models” (Jalal and colleagues) | The diagram is drawn as the model is built | [The app](https://pexeasy.ipen.page/app/index.md) |
| “a concern about deploying highly sensitive data and methods to an external server” (Smith and Schneider) | R runs inside the web page; the model is not uploaded | [Your data](https://pexeasy.ipen.page/articles/about.html#your-data) |
| code “is often neither well documented nor systematically organized” (Alarid-Escudero and colleagues) | The R script is written by the app, in one fixed layout | [PExEasy for R users](https://pexeasy.ipen.page/articles/r-users.md) |
| “Double implementation is a practicable validation technique that should be conducted to ensure correct model implementation” (Menn and Holle) | 7,354 of PExEasy’s results agree with 11 established R packages. A model’s live Excel workbook computes its results a second time, in Excel’s own formulas | [The validation article](https://pexeasy.ipen.page/articles/pexeasy_validation.md) and [what we checked](#checked) |

## If you come from another tool

**From spreadsheets.** You keep tables of named inputs, formulas that
you type yourself, and a spreadsheet to hand over: PExEasy writes your
model as a live Excel workbook, with formulas linked to the inputs and,
for a patient-level simulation, a macro that runs it again. You gain a
model that is drawn and checked as you build it, and probabilistic
analysis, the value of information and patient-level simulation without
writing macros. You give up the freedom to put anything in any cell.

**From R.** You keep R: every model is also an R object, the package’s
functions give the same results as the app, and a script rebuilds every
analysis. You gain an interface that colleagues and reviewers who do not
program can use, a diagram of the model, and the report. You give up the
complete freedom of your own code: what PExEasy does not offer, you
write in R around it.

**From a licensed program.** You keep point and click, the diagram and
the built-in analyses. You gain open code, the R script, no licence and
no installation, and models that open from a link. You give up a
vendor’s helpdesk and courses, and years of track record.

**New to modelling.** Start with the step-by-step builder, which asks
plain questions and builds a first model, and with [the 35 worked
examples](https://pexeasy.ipen.page/articles/examples.md). The guided
view explains each step. A model that informs a decision still needs
checking by someone who knows the methods.

## The comparison, row by row

Each cell describes a kind of tool as a whole; single tools differ. The
first three columns rest on the papers above and on our survey of the
tools’ public documentation in December 2026.

|  | Excel or other spreadsheets | R or other programming languages and their packages | Licensed point-and-click desktop programs | PExEasy |
|----|----|----|----|----|
| **Cost** | A licence that most organisations already hold; add-ins cost extra | Free | A paid licence for each modeller | Free |
| **Installation** | Usually installed already | The language, an editor and packages | On each computer, some for one operating system only; some also have a web edition | None: it runs in the browser, and offline after the first visit |
| **Learning curve** | Familiar to almost every modeller | Programming comes first | No programming for standard models | No programming; a step-by-step builder for a first model |
| **Files for HTA bodies** | The format most bodies expect | Accepted by several bodies, by some only on agreement | Accepted by some bodies | The format most bodies expect: a live Excel workbook of the model. With it, the R script and the reports |
| **Kinds of model** | Any, built by hand; none built in | Any, across several packages | One program documents all four kinds; the others cover fewer | Four built in: Markov, partitioned survival, decision trees, patient-level simulation |
| **Patient-level simulation** | With macros or an add-in; slow for large models | Yes, in dedicated packages; suited to very large models | In the simulation programs and one decision-analysis program | Built in; a very large model runs faster in R |
| **Uncertainty analyses** | One-way and two-way with data tables; probabilistic analysis with macros or add-ins | Yes, in several packages | One-way analysis in 4 of the 6 we surveyed, probabilistic analysis in 3 | Built in: one-way, two-way, scenarios, probabilistic |
| **Value of information** | The partial value with macros; sample information usually with other software | The fullest methods, in dedicated packages | Perfect and partial information in some; sample information in none we surveyed | Perfect, partial and sample information, and the net benefit of sampling |
| **Validation** | Your own checking of each workbook | Most packages document tests or a validation; your own model code is yours to test | Few document a validation against published results | 7,354 results agree with 11 established R packages, each one listed |
| **Reproducibility and audit trail** | Every formula can be inspected, cell by cell | The script is the record | The model file is the record | An R script for every result, and a live Excel workbook whose formulas can be inspected, cell by cell; two versions of a model compared |
| **Open source** | No; your workbook is open to read | Yes | No | Yes (GPL-3) |
| **Sharing** | Send the file; nearly everyone can open it | Send the code; the reader needs the language | The reader needs the program, or the vendor’s sharing service | Send a file or a link, which opens in a browser, or the Excel workbook, which nearly everyone can open |
| **Privacy** | On your computer | On your computer | On your computer; web editions run on the vendor’s servers | In your browser; the model is not sent anywhere |

Free point-and-click programs match PExEasy on cost and on needing no
programming. What they cover is [described above](#ways).

## What we measured

In December 2026 we read the public documentation of 26 tools that are
used for health economic models: a spreadsheet, two spreadsheet add-ins
and a spreadsheet framework, a licensed decision-analysis program, three
general simulation programs, two commercial web platforms, four free
point-and-click tools and 12 R packages. Every feature they document was
listed and merged into 476 features in 14 areas. Each tool then got a
mark for each feature: in full, in part, or not documented. PExEasy was
rated against the same list.

**The whole list.** PExEasy has 365 of the 476 features (77%): 259 in
full and 106 in part. The next tool documents 194 (41%), 190 of them in
full.

**The pieces of an analysis.** The number of the 26 tools that document
each in full:

| Piece                                            | Tools of the 26 |
|--------------------------------------------------|-----------------|
| Markov models                                    | 9               |
| Patient-level simulation, event by event         | 7               |
| Decision trees                                   | 6               |
| Partitioned survival models                      | 5               |
| Survival curves fitted to data                   | 4               |
| Value of sample information (any of its methods) | 2               |
| Budget impact analysis                           | 1               |
| A step-by-step model builder                     | 1               |

One tool, a licensed program, documents all four kinds of model. None
documents all four together with the value of sample information, even
counting features in part. PExEasy has all five.

**The file you hand over.** Apart from the spreadsheet tools themselves,
two of the 26 document writing a model out as a working spreadsheet: the
licensed decision-analysis program, for Markov cohort models and without
their sensitivity analyses, and one of the commercial web platforms,
which exports a model back to a spreadsheet. One of the free
point-and-click tools writes a model out as program code. PExEasy writes
all four kinds of model as a live Excel workbook, and as an R script.

**Against each tool in turn.** For every one of the 26, PExEasy has
between 194 and 350 features that the tool does not document. The other
way round, a tool documents at most 33 features that PExEasy lacks, and
four tools document none.

**Against each kind of tool taken together.** These numbers are more
fragile than the ones above: the other tools’ marks are lower bounds,
and one missed feature in any tool of a group changes the group.

| Kind (tools surveyed) | Features they document together | Of those, in PExEasy | In PExEasy and in none of them | In one of them and not in PExEasy |
|----|----|----|----|----|
| Spreadsheets, add-ins and a spreadsheet framework (4) | 173 | 135 | 230 | 38 |
| R packages (12) | 303 | 265 | 100 | 38 |
| Licensed programs and platforms (6) | 293 | 232 | 133 | 61 |
| Free point-and-click tools (4) | 166 | 141 | 224 | 25 |

**Rare features.** 122 of the 476 features are documented by one tool
only. PExEasy has 70 of them.

**By area**, features in full or in part. PExEasy has the most, or as
many as any other tool, in 11 of the 14 areas; specialists lead in
decision trees, in the value of information and in calibration and
optimisation:

| Area | Features | PExEasy | The most in another tool |
|----|----|----|----|
| Decision trees and decision analysis | 29 | 17 | 19, in a licensed desktop program |
| Cohort state-transition and partitioned survival models | 21 | 19 | 14, in a licensed desktop program and in two R packages |
| Individual-level, discrete event and hybrid simulation | 43 | 33 | 20, in an R package |
| Inputs, parameters and data | 19 | 16 | 13, in a licensed desktop program |
| Survival analysis and distribution fitting | 78 | 60 | 45, in an R package |
| Calibration, optimisation and statistical analysis | 12 | 5 | 6, in two spreadsheet add-ins |
| Deterministic sensitivity and scenario analysis | 19 | 18 | 12, in a licensed desktop program and in a spreadsheet add-in |
| Probability distributions and probabilistic analysis | 53 | 45 | 26, in a licensed desktop program and in a spreadsheet add-in |
| Value of information | 29 | 17 | 23, in an R package |
| Outcomes and economic evaluation results | 26 | 26 | 13, in a licensed desktop program |
| Model outputs, reports and export | 34 | 31 | 17, in a simulation program |
| Interface, integration and computing | 53 | 39 | 25, in a simulation program |
| Quality assurance, collaboration and security | 33 | 24 | 12, in a spreadsheet |
| Licensing, support and learning resources | 27 | 15 | 15, in a licensed desktop program |

Counting only features in full, PExEasy leads 7 of the 14 areas. Other
tools lead the rest: decision trees (19 against 7), inputs (13 against
8), survival analysis (44 against 41), calibration and optimisation (6
against 3), deterministic sensitivity analysis (12 against 11), the
value of information (21 against 15), and licensing and support (15
against 12).

### Eight things that none of the 26 has built in

The survey’s list is made of what the other tools document, so it cannot
show what only PExEasy has. For that we searched all 2,745 features
taken from the 26 tools’ documentation before they were merged, the
features that were set aside, and the project’s first survey of 25
tools. None of them shows another tool that documents any of these as a
built-in feature:

1.  **Distributional cost-effectiveness analysis**: how the health
    gained and lost falls across groups of the population, and what that
    does to inequality.
2.  **Severity weighting from the QALY shortfall**: the absolute and
    proportional shortfall and the weight that follows from them.
3.  **Adjustment for treatment switching**: the rank-preserving
    structural failure time model and the two-stage method.
4.  **The reference cases of 20 HTA bodies in one click**: discount
    rates, perspective and thresholds set as each body asks.
5.  **Quality-of-life norms by age**: utilities that fall with age, from
    published norms of the general population.
6.  **Inflation and currency conversion**: costs from other years and
    countries brought to the model’s own.
7.  **The reporting checklist filled in from your model**: the CHEERS
    2022 checklist, written out together with the methods.
8.  **Treatment sequences built in one step**: each strategy a sequence
    of treatments given one after another, as one model. Two of the 26
    allow sequences by programming.

Read the claim narrowly. A spreadsheet or code can be programmed to do
any of the eight, and specialised packages outside the 26 exist for some
of them, treatment switching for one. The claim is that none of the 26
modelling tools documents them as built in. Each of the eight was
checked when it was built; they are not part of the comparison with the
11 R packages [described below](#checked).

### What the numbers can and cannot show

On the homepage we call PExEasy the strongest health economic modelling
software. The statement rests on the counts above: more of the field’s
features in one tool than in any other we surveyed, features beyond
every single tool, and eight that none of them has built in. Here is
what stands behind those counts, and what does not.

- **PExEasy’s marks are our own.** PExEasy was rated by its developers
  from its code and documentation. The other tools were rated from their
  public documentation alone, which can leave features out, so their
  counts are lower bounds and the comparison is not on equal terms.
- **The survey was carried out by an AI system**: the reading, the
  merging and the rating. The quotations, sources and logs make each
  mark checkable. A second look at a sample found that the sources
  supported 53 of 60 marks in full and 5 in part and did not support 2,
  and that 4 of 49 features marked “not documented” were documented
  after all, with 6 more in part.
- **The order holds when those error rates are applied.** With them, the
  next tool rises from 194 to about 243 features (51%), and at the upper
  end of the range to 291 (61%), against PExEasy’s 365. Counting
  features in full only, the next tool would pass PExEasy (287
  against 259) only at the far end of that range.
- **A count of features is not a measure of quality.** A tool with a
  large manual documents more features than a focused tool that does
  fewer things well. The list is the union of everything the tools
  document, so a share of it says how much of the field a tool covers,
  not how well it serves its purpose.
- **General-purpose tools can do more than their pages say.** A
  spreadsheet or a simulation program can be programmed to do much that
  its documentation of health economic features does not mention.
- **It is a snapshot** of 26 December 2026. Documentation changes, and
  so does PExEasy: features built since then are not yet in the count,
  and the next count comes with version 1.0. The live Excel workbook is
  one of them, so the count has that feature in part only.

The method, every mark with the sentence it rests on, and the checks are
in [the survey’s
report](https://github.com/aaqibsh/PExEasy/blob/main/dev/surveys/tools-survey-2/REPORT.md)
and [its data
files](https://github.com/aaqibsh/PExEasy/tree/main/dev/surveys/tools-survey-2),
where the 26 tools are named.

## What we checked

Counting features says nothing about whether the numbers are right. For
that, PExEasy’s results were compared with published models and with
established software:

- **7,354 results agree with 11 established R packages**: model results,
  survival curves, sensitivity and probabilistic analyses and the value
  of information. [The validation
  article](https://pexeasy.ipen.page/articles/pexeasy_validation.md)
  lists every comparison.
- **Published models are reproduced.** The HIV model of Chancellor and
  colleagues gives 6,276 per life year gained and the hip replacement
  model 2,199 per QALY gained, the published figures. Both open from
  [the examples](https://pexeasy.ipen.page/articles/examples.md), so you
  can run them yourself.
- **Every result can be rebuilt outside the app**, from the R script
  that PExEasy writes for it.
- **The Excel workbooks are checked too.** The live workbooks of the
  cohort and decision-tree examples, and of simulations with up to 1,000
  patients, were recalculated in LibreOffice, a separate spreadsheet
  program. Their results agree with PExEasy’s to at least ten
  significant digits, the simulations patient by patient.

## Questions a sceptic asks

**My client or HTA body wants an Excel model. Can I use PExEasy?** Yes.
Most HTA bodies expect a spreadsheet model, and PExEasy writes your
model as one: a live Excel workbook whose formulas compute the results
from the inputs. A reviewer changes a number in Excel and the results
follow, without PExEasy. For cohort models and decision trees, Excel’s
data tables run the one-way and the probabilistic analysis again; a
patient-level simulation is run again by a macro. You also get the R
script that rebuilds the model and every analysis, which several bodies
accept, some only by agreement, and the report and the methods. As with
any software, check your body’s rules before you build.

**Is a model built without code a black box?** No. The model is one
plain text file that holds every input and formula. Its structure is
drawn as a diagram, its methods are written out in words, an R script
rebuilds every result, and the live Excel workbook shows every formula
in its cell. The code of PExEasy itself is public.

**What if the project stops?** The code is public under the GPL-3
licence, so anyone may keep it, run it and change it. Your model is a
plain text file and an R script, both of which stay readable without
PExEasy, and the R package runs on your own computer.

**Is it only for simple models?** No. Transitions can change with time
and with the time spent in a state; survival curves can be parametric,
spline or cure models; simulations follow single patients through
repeated events, queues and shared resources; the probabilistic analysis
handles correlations. The limit is size: a very large simulation runs
faster in R on a desktop than in a browser.

**Who checks the tool?** [The validation
article](https://pexeasy.ipen.page/articles/pexeasy_validation.md) shows
the comparisons, the code and its tests are public, and anyone can
[report a
problem](https://pexeasy.ipen.page/articles/about.html#report-a-problem).
PExEasy is new. Treat it as you would any new tool, and check its
results on a model you trust.

**Where is my data?** In your browser. R and the app run inside the web
page, and the models and files you open are not sent anywhere. Like any
web host, ours sees that a page was visited. [More about your
data](https://pexeasy.ipen.page/articles/about.html#your-data).

## When another tool is the better choice

- **Your simulation is very large.** It runs faster in R on a desktop
  than in a browser. PExEasy is also an R package, so the same model
  runs there.
- **Several people must edit one model at the same time, with access
  rights.** PExEasy shares models as files and links.
- **You need a vendor’s helpdesk, training courses or years of track
  record.** PExEasy is new; help comes from its developers.

## Try it

[Open PExEasy](https://pexeasy.ipen.page/app/index.md), pick a published
model from [the
examples](https://pexeasy.ipen.page/articles/examples.md) and run its
probabilistic analysis. The first visit downloads about 65 MB; after
that it works offline. [The
guide](https://pexeasy.ipen.page/articles/pexeasy.md) walks through the
app step by step, and [What PExEasy
does](https://pexeasy.ipen.page/articles/features.md) lists everything
in it.

## Sources

The papers were found through PubMed, and each quotation was compared
word for word with the abstract or the free full text. Titles are given
as published.

- Alarid-Escudero F, Krijkamp EM, Pechlivanoglou P, et al. A Need for
  Change! A Coding Framework for Improving Transparency in Decision
  Modeling. Pharmacoeconomics 2019;37(11):1329-1339.
  [doi:10.1007/s40273-019-00837-x](https://doi.org/10.1007/s40273-019-00837-x)
- Chilcott J, Tappenden P, Rawdin A, et al. Avoiding and identifying
  errors in health technology assessment models: qualitative study and
  methodological review. Health Technol Assess 2010;14(25).
  [doi:10.3310/hta14250](https://doi.org/10.3310/hta14250)
- Cohen JT, Neumann PJ, Wong JB. A Call for Open-Source
  Cost-Effectiveness Analysis. Ann Intern Med 2017;167(6):432-433.
  [doi:10.7326/M17-1153](https://doi.org/10.7326/M17-1153)
- Green N, Lamrock F, Naylor N, Williams J, Briggs A. Health Economic
  Evaluation Using Markov Models in R for Microsoft Excel Users: A
  Tutorial. Pharmacoeconomics 2023;41(1):5-19.
  [doi:10.1007/s40273-022-01199-7](https://doi.org/10.1007/s40273-022-01199-7)
- Hart R, Burns D, Ramaekers B, et al. R and Shiny for
  Cost-Effectiveness Analyses: Why and When? A Hypothetical Case Study.
  Pharmacoeconomics 2020;38(7):765-776.
  [doi:10.1007/s40273-020-00903-9](https://doi.org/10.1007/s40273-020-00903-9)
- Hollman C, Paulden M, Pechlivanoglou P, McCabe C. A Comparison of Four
  Software Programs for Implementing Decision Analytic
  Cost-Effectiveness Models. Pharmacoeconomics 2017;35(8):817-830.
  [doi:10.1007/s40273-017-0510-8](https://doi.org/10.1007/s40273-017-0510-8)
- Incerti D, Thom H, Baio G, Jansen JP. R You Still Using Excel? The
  Advantages of Modern Software Tools for Health Technology Assessment.
  Value Health 2019;22(5):575-579.
  [doi:10.1016/j.jval.2019.01.003](https://doi.org/10.1016/j.jval.2019.01.003)
- Jalal H, Pechlivanoglou P, Krijkamp E, Alarid-Escudero F, Enns E,
  Hunink MGM. An Overview of R in Health Decision Sciences. Med Decis
  Making 2017;37(7):735-746.
  [doi:10.1177/0272989X16686559](https://doi.org/10.1177/0272989X16686559)
- Menn P, Holle R. Comparing three software tools for implementing
  markov models for health economic evaluations. Pharmacoeconomics
  2009;27(9):745-753.
  [doi:10.2165/11313760-000000000-00000](https://doi.org/10.2165/11313760-000000000-00000)
- Naylor NR, Williams J, Green N, Lamrock F, Briggs A. Extensions of
  Health Economic Evaluations in R for Microsoft Excel Users: A Tutorial
  for Incorporating Heterogeneity and Conducting Value of Information
  Analyses. Pharmacoeconomics 2023;41(1):21-32.
  [doi:10.1007/s40273-022-01203-0](https://doi.org/10.1007/s40273-022-01203-0)
- Pouwels XGLV, Sampson CJ, Arnold RJG; Open Source Models Special
  Interest Group. Opportunities and Barriers to the Development and Use
  of Open Source Health Economic Models: A Survey. Value Health
  2022;25(4):473-479.
  [doi:10.1016/j.jval.2021.10.001](https://doi.org/10.1016/j.jval.2021.10.001)
- Radeva D, Hopkin G, Mossialos E, Borrill J, Osipenko L, Naci H.
  Assessment of technical errors and validation processes in economic
  models submitted by the company for NICE technology appraisals. Int J
  Technol Assess Health Care 2020 (online 3 July 2020).
  [doi:10.1017/S0266462320000422](https://doi.org/10.1017/S0266462320000422)
- Sampson CJ, Arnold R, Bryan S, et al. Transparency in Decision
  Modelling: What, Why, Who and How? Pharmacoeconomics
  2019;37(11):1355-1369.
  [doi:10.1007/s40273-019-00819-z](https://doi.org/10.1007/s40273-019-00819-z)
- Smith R, Schneider P. Making health economic models Shiny: A tutorial.
  Wellcome Open Res 2020;5:69.
  [doi:10.12688/wellcomeopenres.15807.2](https://doi.org/10.12688/wellcomeopenres.15807.2)

The list prices, the platforms and what each tool documents come from
the project’s two surveys of the tools’ own public pages, read on 25 and
26 December 2026.
