# Side chat: the website's story (branch `claude/side-homepage`)

Started 28 Dec 2026 from `claude/magical-faraday-im7csx`. Status (29 Dec, after the owner's second message): the owner answered the five questions on draft 3 (listed under "The owner's answers of 29 Dec"); this file holds the copy with those answers worked in, and the list of what to update after the testing pass. The exact published sentences behind what the pages say about other kinds of tool are in `notes/side-homepage-references.md`.

A picture of the draft is a private Design canvas (link in the chat); it is a preview of the copy, not the site.

The copy below is in UK spelling, as the owner asked on 29 Dec. The main chat reports (29 Dec) that the owner settled the scope with it: UK spelling for everything people read (website, articles, the app's labels and help, messages, reports, methods text); function and argument names, file keys and CSS stay as they are; the main chat makes the sweep in a pull request of its own. The side chat's suggestion for the suffix, where IPEN.Page has no precedent: -ise and -yse (analyse, organise, generalised), "program" for software, "licence" as a noun, "judgement".

## The owner's changes of 29 Dec

1. UK spelling may become the rule, here and on www.IPEN.Page.
2. Say more strongly that spreadsheet models are limited and less robust than script-based ones, if that is right.
3. The live Excel model is to be built now, before the pre-release work (relayed to the main chat, 29 Dec; it reports that the owner confirmed: every model type, before the testing pass; the limit stays in this draft until the main chat says it is built).
4. PExEasy keeps the advantages of each kind of tool (spreadsheet, script, point and click) and goes beyond each specific tool; say which features no other tool has.
5. "CHEERS 2022" becomes "reporting" in the story.
6. The combination fact names all five at once (four kinds of model and the value of sample information), says "none", and shows that there is much more.
7. A section for people who know health economics, with a longer, good-looking list.
8. A proper note of what needs updating after the testing pass (below).
9. Ask every doubt first, with the pros and cons of each option in simple words.

## The owner's answers of 29 Dec (second message)

1. Section 5's heading keeps its second sentence only: "Nowhere else together." The first, "Every piece exists somewhere.", goes. (It also said too much: eight things in the same section are built into none of the 26.)
2. The exact sentences on the limits of other tools are to be kept where they can be found again: `notes/side-homepage-references.md` (20 published sources, 64 quotations compared word for word with PubMed or the free full text; the facts from our own surveys; what the sources do not say).
3. Question 2, the strength line: the owner chose "The strongest health economic modelling software." The side chat had recommended "The most comprehensive of the 27 tools we compared." and had said that the survey does not measure "strongest" and that its report calls its counts "not a ranking of quality". The decision is the owner's, taken with that in view. The line stands above the survey's numbers, under it the label "Why we say so", and the small print stays as it was.
4. The other questions as recommended: the headline "The hard part should be the health economics, not the code."; spreadsheets firm and referenced; the eight on the homepage with their small print; CHEERS 2022 by name in the list for health economists and in the existing "Built for HTA submissions" panel, "the reporting checklist" elsewhere.
5. Ask every doubt first, as before.

What the check of the references changed in the copy (the cards of section 3): "errors are easy to make and hard to find" went (no source measures it for spreadsheet models); the spreadsheet card now quotes the strongest published sentence instead; "a large jump for most modellers" became "for many modellers" (the source's word); "files that usually open only in the same program" became "others need the program or the vendor's own sharing service" (four of the six licensed tools in our survey document a way to share with people who have no licence).

## Evidence the copy rests on

### Validation and counts

- **Validation** (`vignettes/articles/pexeasy_validation.Rmd`): 7,354 results agree with 11 established R packages; the HIV model of Chancellor et al. gives the published 6,276 per life year gained, the hip replacement model 2,199 per QALY.
- **Examples**: 35 (`pex_example()`).

### Tools survey 2 (`notes/tools-survey-2/`, `dev/surveys/tools-survey-2/` on main; snapshot of 26 Dec 2026; the files are the same on main)

26 other tools, 476 features between them, read from each tool's public documentation. All counts below are "in full or in part" unless they say "in full", and come from `matrix.csv` (scripts in the side chat's scratchpad; each is a few lines of Python and can be rerun).

- **Totals.** PExEasy 365 (77%), 259 in full. The next tool 194 (41%). The next free tool 102 (21%).
- **By area**, in full features: first in 7 of 14 (cohort models, simulation, probabilistic analysis, outcomes, outputs, interface, quality assurance), second in 3 (survival analysis, value of information, licensing and support), behind specialists in decision-tree editing, inputs and optimisation. The leader of each area is a different tool.
- **Against each tool in turn** (checked 29 Dec). For every one of the 26, PExEasy has between 194 and 350 features that the tool does not document (194 against the largest tool). The other way round, a tool documents at most 33 features that PExEasy lacks; four tools document nothing that PExEasy lacks.
- **Against each kind of tool taken together** (the side chat's grouping, 29 Dec):

  | Kind (tools) | They document together | PExEasy has of those | PExEasy has beyond them | They have beyond PExEasy |
  |---|---|---|---|---|
  | Spreadsheets, add-ins and a spreadsheet framework (4) | 173 | 135 | 230 | 38 |
  | R packages (12) | 303 | 265 | 100 | 38 |
  | Licensed point-and-click programs: one for decision analysis, three for general simulation, two web platforms (6) | 293 | 232 | 133 | 61 |
  | Free point-and-click tools (4) | 166 | 141 | 224 | 25 |

  PExEasy's 365 is more than any kind documents together. These group numbers are more fragile than the per-tool ones: the others' marks are lower bounds, and a missed feature in any one tool of a group changes the group. For the Why page with that caveat, not for the homepage.
- **The pieces** (tools of the 26 that document each in full): probabilistic analysis 13, Markov cohort models 9, discrete event simulation 7, decision trees 6, partitioned survival models 5, calibration 5, survival curves fitted to data 4, patient data rebuilt from Kaplan-Meier curves 2, value of sample information 2 (any of its features, in full or in part), budget impact 1, expected net benefit of sampling 1, a model-building wizard 1.
- **Combinations.** All four kinds of model in full (A01, B01, B02, C04): 1 of the 26, a licensed program, none of the free tools. All four with the value of sample information (I17 to I25): none, even counting features in part.
- **Rare features.** 122 of the 476 are documented by one tool only; PExEasy has 70 of them. In the model itself, features PExEasy has that one other tool documents: probabilities from rate matrices, several or no absorbing states, a cohort of a set size, correlated patient characteristics, event times updated when a risk changes, repeated events from a Poisson process, questions put to the simulation while it runs (the simulation ones come with the engine adapted from WARDEN).
- **Found in none of the 26.** The survey's list is the union of what the others document, so by construction it "cannot show what only PExEasy has" (REPORT.md, limits); inside it, only the model review checklist has no other tool. The check for features outside it (29 Dec): a search of all 2,745 features the 26 tools document (`merge-log.csv`) and of the exclusions, together with the first survey (`notes/tools-comparison.md`, 25 tools, 88 features, where a tool that only allows something by programming is "Partial"). Both find no other tool that documents, as a built-in feature:
  1. distributional cost-effectiveness analysis (`pex_dcea()`);
  2. severity weighting from the QALY shortfall (`pex_severity()`);
  3. adjustment for treatment switching (`pex_rpsftm()`, `pex_two_stage()`);
  4. the reference cases of HTA bodies as presets (`pex_apply_preset()`, 20 bodies);
  5. age-related quality-of-life norms (`pex_utility_norms()`);
  6. inflation and currency conversion of costs (`pex_inflate()`, `pex_convert_currency()`);
  7. the reporting checklist filled in from the model (CHEERS 2022, `pex_methods()`), and a model review checklist (`pex_checklist()`);
  8. treatment sequences built in one step (`pex_sequence_model()`; two tools allow them by programming);
  9. trial-based cost-effectiveness analysis (`pex_trial_cea()`; not on the features page today, so not in the copy).

  Outside the 26, separate specialised packages exist for some of these (treatment switching, for one); the claim is only that none of the 26 modelling tools has them built in, and the Why page says so.

  Not claimed: discount rates that change after some years (one tool documents discounting by formulas of one's own), verification tests, plain-language summaries and budget impact with market shares (other tools document something close).
- **The report's limits, which decide the wording.** PExEasy was rated by its developer from code and documentation, the others from documentation alone, so their counts are lower bounds and "not comparable on equal terms"; the counts are "not a ranking of quality"; general-purpose tools "can do much more with programming than their documentation of health economic features shows"; the survey was carried out by an AI system. With the report's checks applied to every tool, the next tool rises to about 243 (51%) and PExEasy keeps first place.
- **After the snapshot.** `pexeasy-updates.csv` puts PExEasy at 450 of 476 (432 in full); those marks are the developer's and the features' tests have not run. The copy uses the snapshot until the testing pass (see "To update after the testing pass").
- **Wording that follows.** "Documents" for the other tools; "that we surveyed" on every comparison; "built in" for the none-of-the-26 list; never "best" or "strongest" without a measure (see question 2).

### Spreadsheets and scripts: what is published (PubMed, searched 29 Dec)

- Incerti D, Thom H, Baio G, Jansen JP. Value Health 2019;22(5):575-579. doi:10.1016/j.jval.2019.01.003. Spreadsheets and specialised commercial software "may be sufficient for relatively simple analyses", but "put unnecessary constraints on the analysis that may ultimately limit its credibility and relevance"; programming languages help build models that are clinically realistic, able to quantify decision uncertainty, "transparent and reproducible", and "reusable and adaptable".
- Hollman C, Paulden M, Pechlivanoglou P, McCabe C. PharmacoEconomics 2017;35(8):817-830. doi:10.1007/s40273-017-0510-8. A spreadsheet and a decision-analysis program are "good programs for educational purposes and for producing the types of analyses typically required by health technology assessment agencies"; "the efficiency and transparency advantages of programming languages ... become increasingly valuable when more complex analyses are required".
- Hart R, Burns D, Ramaekers B, et al. PharmacoEconomics 2020;38(7):765-776. doi:10.1007/s40273-020-00903-9. Models "are typically built in Microsoft Excel owing to its wide familiarity, accessibility and perceived transparency"; the demands of analyses "may be better met by the programming language R"; the choice depends on the audience, the complexity, the updates and the run time.
- Green N, Lamrock F, Naylor N, Williams J, Briggs A. PharmacoEconomics 2023;41(1):5-19. doi:10.1007/s40273-022-01199-7. Interest in "other software that is better suited to more complex problems, methods, and data, as well as improved reproducibility and transparency"; for many modellers "coding a cost-effectiveness model in R can be a large jump".
- Radeva D, Hopkin G, Mossialos E, et al. Int J Technol Assess Health Care 2020 (online 3 July 2020). doi:10.1017/S0266462320000422. Of the 41 single technology appraisals NICE completed in 2017, 2 had no reported errors in the company's model; transcription, logic and computational errors were the most common. (The abstract does not say which software the models used, so the copy does not tie these errors to spreadsheets.)
- Alarid-Escudero F, Krijkamp EM, Pechlivanoglou P, et al. PharmacoEconomics 2019;37(11):1329-1339. doi:10.1007/s40273-019-00837-x. Code is "often neither well documented nor systematically organized"; "many decision modelers are not formally trained in computer programming".
- Pouwels XGLV, Sampson CJ, Arnold RJG. Value Health 2022;25(4):473-479. doi:10.1016/j.jval.2021.10.001. Models "are often considered 'black boxes' that may be prone to error and bias"; of 230 ISPOR members, 92% agreed that open-source models would improve transparency.
- From the first survey's notes: a spreadsheet is the default file almost everywhere, and some HTA bodies require one; one of them states that a submitted model must run without access to a web platform (PExEasy's model also runs in R on a computer).

What this supports: spreadsheets suit simple models and the analyses HTA bodies usually ask for; they constrain complex ones; script-based models are judged more transparent, more reproducible and better suited to complex analyses. What it does not support: a measured difference in error rates between spreadsheet and script models (no such comparison was found), so the copy does not say "less robust" as a fact about every spreadsheet model.

## Context from www.IPEN.Page (the owner's other site; context only, read-only)

PExEasy is opened from that site's card and menu, so many first visitors arrive from there, some new to the field. That site writes "Modelling" and says PExEasy is live, so the limits say "PExEasy is new" and not "not released".

## Draft 3

### The idea

Three readers, a few seconds each: someone outside the field (what is this about?), someone who wants to build a model (can I do this?), an expert (is this serious, and can I check it?). The page's headings, read alone, are the argument:

1. The hard part should be the health economics, not the code.
2. Why this matters, in four sentences.
3. Three ways to build a model, each with a catch.
4. PExEasy takes away the programming, not the thinking.
5. Nowhere else together.
6. Who it is for.
7. (existing) From question to report, in one place; four kinds of model; the three feature rows.
8. For health economists: what is inside.
9. (existing) Built for HTA submissions. Then: do not take our word for it.
10. When another tool is the better choice.
11. (existing) Your data, the R package, learning; try it with a published model; fine print.

### Homepage copy

**Menu**: "Why PExEasy" added as the first item.

**1. Hero**

- Label above the headline: PExEasy · Health economic models without code
- Headline (owner's choice, question 1): The hard part should be the health economics, not the code.
- Lead: Deciding whether a treatment is worth its cost takes a model. PExEasy builds it with you in your browser: you bring the clinical question, the evidence and the methods; it does the programming, checks your work and writes the R code behind every number.
- Buttons: Open PExEasy · Why PExEasy. Link: Browse the examples. Later: Watch the story (75 seconds).
- Line under the buttons: Free and open source · Nothing to install · Works offline after the first visit
- Existing note kept: Your model never leaves your computer: R runs inside the web page.
- Existing screenshot kept.

**2. Why this matters, in four sentences** (four small panels)

1. A new treatment arrives, and a health system must decide whether to pay for it.
2. The decision rests on a model: what the treatment costs, how much health it gains, and how sure we can be.
3. Building that model has taken a programmer, or a licence for special software.
4. PExEasy removes that barrier. What remains is the part that needs your judgement.

**3. Three ways to build a model, each with a catch** (three cards, then PExEasy's)

- **Excel or other spreadsheets.** Good at: familiar to almost every modeller, quick for a simple model, and the file many HTA bodies expect. The catch: fine for a simple model. For a complex one, a paper in Value in Health says such tools "put unnecessary constraints on the analysis that may ultimately limit its credibility and relevance". A reader may have to trace the logic cell by cell; patient-level simulations can take very long or become infeasible; the value of information needs macros or other software.
- **R or other programming languages and their packages.** Good at: flexible, transparent and reproducible, free, with the newest methods. The catch: only for people who program. For many modellers, coding a model "can be a large jump", a published tutorial says, and a reviewer has to know the language to check the model.
- **Licensed point-and-click desktop programs.** Good at: no programming for standard models; polished and long established, with training and support. The catch: a paid licence and an installation for everyone who builds models. To open a model, others need the program or the vendor's own sharing service.
- **PExEasy keeps what each kind does well, and goes beyond each tool.** Point and click, like the desktop programs. An R script behind every number, like code. One engine, checked against 11 established R packages. Tables and an Excel workbook anyone can open. Free, with nothing to install. Link: beyond each tool, see the numbers (section 5). The catch: it is new, and it does not yet write a live spreadsheet model. (Link: when another tool is the better choice.)

Every clause of the three cards is traced to its source in `notes/side-homepage-references.md`, section 1.

Under the cards, small: What is said here about other tools comes from published papers. Link: the papers and what they say (Why page).

**4. PExEasy takes away the programming, not the thinking** (two columns)

You bring:
- The decision: which patients, which treatments, compared with what.
- The clinical picture: the health states and events that matter.
- The evidence: trial results, costs, quality of life.
- The judgement: which methods and assumptions fit the question.

PExEasy does:
- Builds the model from your answers or your tables, and draws it as you go.
- Checks it as you type, in plain words, and warns about likely mistakes.
- Runs the analyses, from the base case to the value of further research.
- Writes the report, the methods, the reporting checklist and the R script that rebuilds every number.

Line under both: A model is only as good as its structure and its inputs. Those stay with you.

**5. Nowhere else together.** (small label above the heading, saying what is together: Four kinds of model and the value of sample information)

Intro: We read the public documentation of 26 tools used for health economic models and listed every feature they describe: 476 in all. Here is how many of them document each piece of an analysis.

A row of bars, "tools of the 26 that document it":

- Markov models: 9
- Patient-level simulation, event by event: 7
- Decision trees: 6
- Partitioned survival models: 5
- Survival curves fitted to data: 4
- Value of sample information: 2
- Budget impact: 1
- A step-by-step model builder: 1

Then, large: Decision trees, Markov models, partitioned survival, patient-level simulation and the value of sample information, all five in one tool: none of the 26. PExEasy has all five, and much more around them: survival curves fitted in the browser, published curves read off their figure, calibration, budget impact, severity and equity, the checks, the report and the R script.

The strength line (the owner's choice, 29 Dec): The strongest health economic modelling software. Under it the small label "Why we say so", then three numbers:

- 77% of the 476 features are in PExEasy. No other tool documents more than 41%.
- 194 to 350: the features PExEasy has that a tool does not document, for each of the 26 in turn.
- 8 things that none of the 26 has built in.

The eight (chips): distributional cost-effectiveness analysis · severity weighting from the QALY shortfall · adjustment for treatment switching · the reference cases of 20 HTA bodies in one click · quality-of-life norms by age · inflation and currency conversion · the reporting checklist filled in from your model · treatment sequences built in one step.

Small print: Features in full or in part, on 26 December 2026. PExEasy was rated by its own developers, the other tools from their public documentation, which can leave features out; the eight are not documented as built-in features by any of the 26, though a spreadsheet or code can be programmed to do them. Each tool has specialities of its own, up to 33 features that PExEasy lacks. The survey was carried out by an AI system. Link: method, data and limits (Why page).

**6. Who it is for** (five short cards)

- **Clinicians and clinical researchers.** You know the disease and the evidence. The step-by-step builder asks plain questions and builds the model.
- **Health economists and HTA analysts.** Time for the structure and the evidence, not for debugging formulas. Every analysis a submission needs, with its R script. (Link: what is inside.)
- **Students and teachers.** 35 worked examples, exercises checked step by step, nothing to install in a computer room.
- **Agencies and teams with small budgets.** No licence, no server, no installation, and it works offline.
- **Reviewers.** Open the model file, rerun every number, compare two versions, or rebuild it in R.

**7. Existing sections, unchanged**: From question to report (Build, Check, Analyse and report); four kinds of model; the three feature rows.

**8. For health economists: what is inside** (new; six groups of seven in a dark band, three across; every item is on the features page today, except within-cycle correction, which is the engine's, D193)

Label above: If you know the field. Line under the title: The methods you would look for, in the app and in R.

- **Model structures.** Markov cohort models, with probabilities per cycle or yearly rates · Transitions that change with time and with time in state · Partitioned survival from parametric, spline, cure or Kaplan-Meier curves · Decision trees, with copied subtrees and test accuracy · Discrete event simulation: repeated events, resources and queues · Treatment sequences, subgroups and competing risks · Within-cycle correction.
- **Survival analysis.** Seven parametric distributions fitted in the browser · Mixture cure models and splines · AIC, BIC and model averaging · Patient data rebuilt from a published Kaplan-Meier figure · Curves from published parameters and hazard ratios · Treatment-effect waning · Treatment switching: RPSFTM or the two-stage method.
- **Uncertainty.** One-way analyses, with tornado and spider diagrams · Threshold analysis · Two-way and multi-way analyses · Scenarios · Probabilistic analysis by Monte Carlo or Latin hypercube sampling · Correlations and Dirichlet groups · Acceptability curves and frontier, expected loss curves.
- **Value of information.** EVPI · EVPPI for parameters and groups of parameters · Standard errors, and EVPPI across thresholds · EVSI for study designs · Expected net benefit of sampling · The optimal study size · Per person or for a population.
- **HTA and policy.** The reference cases of 20 HTA bodies in one click · Budget impact with market shares and price changes · The severity modifier, from the QALY shortfall · Distributional cost-effectiveness analysis · Threshold prices and headroom · Life tables of 237 countries · Quality-of-life norms by age; inflation and currency conversion.
- **Quality and reporting.** Checks as you build, in plain words · Black-box verification tests · The model against observed data · Calibration to targets, also Bayesian · Two versions of a model compared · The methods, with the CHEERS 2022 checklist filled in · HTML and Word reports, slides, an Excel workbook, the R script.

Link under the band: Everything PExEasy does (features page).

**9. Existing "Built for HTA submissions" panel, then: do not take our word for it** (the existing "Checked, and open to check" panel, kept, plus one link per claim)

- 7,354 results agree with 11 established R packages. Link: see every number.
- Published models, reproduced. The HIV model of Chancellor and colleagues gives 6,276 per life year gained, the published figure. Link: open it and check.
- The code and the decisions behind it are public. Link: read the code.
- Every result comes with the R script that rebuilds it. Link: see how.
- The existing four numbers move here: 4 kinds of model, 35 worked examples, 7,354 results checked, 0 things to install.

**10. When another tool is the better choice**

- Your HTA body asks for a live spreadsheet model. PExEasy writes an Excel workbook of the inputs and results, not yet a working spreadsheet model. (To change when the live Excel model is built; see the list below.)
- Your simulation is very large. It runs faster in R on a desktop than in a browser; PExEasy is also an R package, so the same model runs there.
- Several people must edit one model at the same time, with access rights. PExEasy shares models as files and links.
- You need a vendor's helpdesk, training courses or years of track record. PExEasy is new; help comes from its developers.
- You need the interface in a language other than English.

**11. Existing sections, unchanged**: your data stays yours, also an R package, learn it; "Try it with a published model"; the fine print with the credit link, exactly as it is.

### Questions for the owner

Answered on 29 Dec (see "The owner's answers of 29 Dec"): the headline (1), the strength line (3, the owner's own wording), spreadsheets (1), the eight on the homepage (1), CHEERS 2022 by name in the two places for experts (1).

Asked after that, in the chat:

1. **Section 5's heading, now without its first sentence.** (1) "Nowhere else together." with a small label above it that says what is together (as built; recommended). (2) The heading with no label. (3) One full sentence: "Four kinds of model and the value of sample information: nowhere else together."
2. **Where the strength line appears.** (1) Once, above the survey's numbers (as built; recommended). (2) Also in the hero, under the buttons. (3) Also as the video's last line.

Done this way unless the owner says no: PExEasy's own catch and the limits on the homepage; a "check it" link on every claim; free point-and-click tools named as a fourth kind on the Why page; the video ends on the headline; the limits do not mention models of how infections spread; the survey number stays at the snapshot's 77% until the testing pass; the -ise suffix; the homepage is built with the Excel limit stated, and the lines are swapped the day the main chat says the live Excel model is built; the numbers against each kind of tool taken together go on the Why page only, with their caveat; the Why page names no tool, and its method note links to the survey's report in the repository, where the 26 are listed.

### With the main chat (29 Dec)

- Told: the owner's Excel and spelling instructions; it confirmed both with the owner (above).
- Answered its question on IPEN.Page's conventions: no -ise or -ize precedent there, only "Modelling"; no precedent for per cent, dates or quotation marks; its one public wording rule is no em dashes and no authoring notes; it writes "www.IPEN.Page".
- Asked, no answer yet: whether any of the eight, or anything else on the features page, still waits for its tests in a way that should keep it off the homepage.

## Why PExEasy page (outline, draft 3)

1. The question every health system asks.
2. Three ways to build a model, and what each costs you (long form, each kind's strengths first), with a fourth kind named: free point-and-click tools.
3. What the published comparisons say about spreadsheets and scripts (the references above, quoted; the fair reading: simple models and what HTA bodies ask for on one side, complex analyses, transparency and reproducibility on the other; code needs good practice too).
4. What changes: the programming goes, the thinking stays.
5. If you come from spreadsheets, from R, from a licensed program, or are new: what you keep, what you gain, what you give up.
6. The comparison, row by row (cost, installation, learning curve, model types, patient-level simulation, uncertainty analyses, value of information, validation, reproducibility and audit trail, open source, sharing, privacy, HTA file formats), in words, by kind of tool.
7. What we measured: the survey's numbers; the pieces and how many tools document each; all five together in none; PExEasy against each tool in turn (194 to 350 beyond, at most 33 the other way) and against each kind taken together (the table above, with its caveat); the 122 features that one tool only documents, of which PExEasy has 70; the picture by area, including where specialists lead; the eight that none of the 26 has built in, each with how it was checked, and the note that separate specialised packages exist for some of them; the method in brief, its limits, and the footnote (ratings by the project, others from documentation, done by an AI system, features built since the snapshot logged apart); link to the report and data.
8. What we checked: the validation.
9. Questions a sceptic asks: is a model built without code a black box; will my HTA body accept it; what if the project stops (open source, the model is a plain file and an R script); is it only for simple models; who checks the tool; where is my data.
10. When another tool is the better choice.
11. Try it.

## Launch video (concept, draft 3)

About 75 seconds, seven scenes: the question; the model (costs, health, uncertainty); the three ways and their catches; the pieces (each exists somewhere, the bars; all five together: none); plain questions become a model that draws itself, checked as it grows; the proof (7,354 results, the R script); the end card with the headline. Script and storyboard after the homepage is approved; then the Motion artifact.

## To update after the testing pass (and after the live Excel model)

The main chat folds this into its plan when it merges the branch. Each line names the place in the copy and what decides the new value.

| What | Where in the copy | Today | Changes when | New value from |
|---|---|---|---|---|
| Share of the survey's features | Section 5, the 77% and "no more than 41%"; the Why page | 365 of 476 (snapshot of 26 Dec) | The features built since the snapshot pass their tests | `pexeasy-updates.csv` (450 of 476 today, 95%); then rerun the counts |
| PExEasy against each tool | Section 5, "194 to 350"; small print "up to 33" | Snapshot | Same | The per-tool counts rerun with the updated marks (today they would be 268 to 435, and at most 13) |
| PExEasy against each kind | Why page table | Snapshot | Same | The group counts rerun |
| By area, where specialists lead | Why page | 7 first, 3 second | Same | The area counts rerun |
| Date in the small print | Section 5 | 26 December 2026 | Any rerun | The rerun's date |
| The eight found in none of the 26 | Section 5 chips; Why page | 8 | Features built since the snapshot are tested, or a tool's documentation changes | Candidates to check the same way: Bayesian and poly-Weibull fits, decision processes, group sessions, locked files; trial-based analysis once it is on the features page |
| Live spreadsheet model | PExEasy's card (section 3); the first limit (section 10); the comparison row "HTA file formats" | "Not yet" | The main chat builds and checks it | Remove both limits; the card says it writes the spreadsheet an HTA body asks for; the spreadsheet card and the Why page say PExEasy gives the spreadsheet as an output |
| Other limits | Section 10 | Several people editing one model; vendor support; English only; very large simulations | Group sessions and locked files pass their tests; any new language | Reword or remove each |
| "PExEasy is new" | PExEasy's card; section 10 | New | Version 1.0 is released | Add the version and date |
| Kinds of model | Hero area, section 9's four numbers, the existing cards | 4 | The models of the "More models" menu pass their tests | "4 main kinds" and what else |
| Worked examples | Sections 6 and 9 | 35 | Examples are added or dropped | `pex_example()` |
| Results checked | Sections 3, 9 | 7,354 against 11 packages | The cross-check is rerun | The validation article |
| The list for health economists | Section 8 | Only items on the features page | Features built since pass their tests and join the features page | The features page |
| First download and offline | Hero line; Why page | Works offline after the first visit | The web checks of the release | `check_pexeasy_live.js` |
| Spelling | All new copy is UK; the existing sections, the app's text and the screenshots are US | Mixed | The main chat's spelling sweep is merged | Existing sections reworded by the sweep; screenshots retaken with `tools/pex_site_shots.js` once the app's text has changed |
| The video | Its numbers and scenes | Not made | Any number above changes | The same sources |

## What changed

| Part | Draft 2 | Draft 3 | Why |
|---|---|---|---|
| Spelling | US | UK | The owner, 29 Dec |
| Spreadsheets' catch | A large model is hard to check; add-ons needed | Not made for complex models; errors easy to make and hard to find; published comparisons cited | The owner asked for stronger, if right; the references back this much |
| Code's catch | Only for people who program | The same, with the published "a large jump" | The same sources say it |
| PExEasy's card | Lists what it shares with each kind | "Keeps what each kind does well", and "goes beyond each tool" | The owner's two-level point: kinds and specific tools |
| Section 5 | Four numbers | The pieces as bars, all five together in none, three numbers, the eight found in none | The owner's narration: in a few tools, never together |
| Combination fact | Four kinds: 1 of 26; with sample information: none | All five at once: none; and much more | The owner |
| "CHEERS 2022" | In the story | "The reporting checklist" in the story; the name once in the experts' list | The owner |
| Experts' list | None | Section 8, six groups | The owner |
| After the testing pass | One line | A table | The owner |

After the owner's answers (29 Dec): section 5's heading lost its first sentence; the strength line is the owner's; the three cards were reworded where the check of the references showed a clause with no source (see "The owner's answers of 29 Dec").

Draft 1 to draft 2 (28 to 29 Dec): the headline became a stance; four sentences for outsiders; "good at" and "the catch" for each kind; "you bring, PExEasy does"; the limits on the homepage; a link on every claim.

## Changed files

- `notes/side-homepage.md` (this file)
- `notes/side-homepage-references.md` (new, 29 Dec: the sources and their exact sentences)
