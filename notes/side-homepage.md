# Side chat: the website's story (branch `claude/side-homepage`)

Started 28 Dec 2026 from `claude/magical-faraday-im7csx`. Status (29 Dec): step 1, second draft. The owner asked for a rethink from scratch before reading draft 1; this file now holds the rethink (draft 2), what changed from draft 1, and the choices waiting for the owner. Nothing on the site has been built or changed.

A picture of draft 2's first screens is a private Design canvas (link in the chat); it is a preview of the copy, not the site.

## Evidence the copy rests on (checked 29 Dec)

- **Validation** (`vignettes/articles/pexeasy_validation.Rmd`): 7,354 results agree with 11 established R packages; the HIV model of Chancellor et al. gives the published 6,276 per life year gained, the hip replacement model 2,199 per QALY.
- **Examples**: 35 (`pex_example()`; the main chat's count, two added on 27 Dec).
- **Tools survey 2** (`notes/tools-survey-2/REPORT.md`, `results.md`, `matrix.csv`; snapshot of 26 Dec 2026): 26 other tools, 476 features between them, read from each tool's public documentation.
  - PExEasy: 365 in full or in part (77%), 259 in full. The next tool: 194 (41%). The next free tool: 102 (21%). No other tool documents more than 41%.
  - In full features PExEasy is first in 7 of the 14 areas (cohort models, simulation, probabilistic analysis, outcomes, outputs, interface, quality assurance), second in 3 (survival analysis, value of information, licensing and support), and behind specialists in decision-tree editing, inputs and optimization. The leader of each area is a different tool.
  - All four kinds of model in full (features A01, B01, B02, C04): 1 of the 26, a licensed program, and none of the free tools (no count given: 16 by the survey's groups, 17 by its feature "free and open-source license", which also marks a commercial web platform with an open-source engine); counting features in part, a second tool would qualify, so the copy says "in full". All four with the value of sample information (I17 to I25): none.
  - The report's own limits, which decide the wording: PExEasy was rated by its developer from code and documentation, the others from documentation alone, so their counts are lower bounds and "not comparable on equal terms"; the counts are "not a ranking of quality"; a tool's share says "how much of the whole field it covers"; the survey was carried out by an AI system; it cannot show what only PExEasy has. With the report's checks applied to every tool, the next tool rises to about 243 (51%) and PExEasy keeps first place.
  - After the snapshot: `pexeasy-updates.csv` puts PExEasy at 450 of 476 (432 in full). Those marks are the developer's, not blind, and the features' tests have not run yet. Draft 2 uses the snapshot (365); the larger number is a choice for the release, after the testing pass.
  - Still missing today by that log, so safe to state as limits: a live spreadsheet model, several people editing one model at once with access rights, an interface in other languages, a vendor's support, training courses, video tutorials, a user community.
- **Wording that follows from this**: "documents" for the other tools, "covers more of the field" for PExEasy, never "best" or "strongest" (strength is not a count).

## Context from www.IPEN.Page (the owner's other site; context only)

PExEasy is opened from that site's card and menu, so many first visitors arrive from there, some new to the field. Two things to keep consistent: the card writes "Modelling" while this project's rule is US English ("modeling"); and that site says PExEasy is live, so the limits say "PExEasy is new" and not "not released".

## Draft 2: the rethink

### The idea

Three readers, a few seconds each: someone outside the field (what is this about?), someone who wants to build a model (can I do this?), an expert (is this serious, and can I check it?). One sentence for each on the first screen. The page's headings, read alone, are the argument:

1. The hard part should be the health economics, not the code.
2. Why this matters, in four sentences.
3. Three ways to build a model, each with a catch.
4. PExEasy takes away the programming, not the thinking.
5. Most tools do part of the job.
6. Who it is for.
7. (existing) From question to report, in one place; four kinds of model; the three feature rows; built for HTA submissions.
8. Do not take our word for it.
9. When another tool is the better choice.
10. (existing) Your data, the R package, learning; try it with a published model; fine print.

### Homepage copy

**Menu**: "Why PExEasy" added as the first item.

**1. Hero**

- Label above the headline: PExEasy · Health economic models without code
- Headline (owner's choice, see Choices): The hard part should be the health economics, not the code.
- Lead: Deciding whether a treatment is worth its cost takes a model. PExEasy builds it with you in your browser: you bring the clinical question, the evidence and the methods; it does the programming, checks your work and writes the R code behind every number.
- Buttons: Open PExEasy · Why PExEasy. Link: Browse the examples. Later: Watch the story (75 seconds).
- Line under the buttons: Free and open source · Nothing to install · Works offline after the first visit
- Existing note kept: Your model never leaves your computer: R runs inside the web page.
- Existing screenshot kept.

**2. Why this matters, in four sentences** (four small panels)

1. A new treatment arrives, and a health system must decide whether to pay for it.
2. The decision rests on a model: what the treatment costs, how much health it gains, and how sure we can be.
3. Building that model has taken a programmer, or a license for special software.
4. PExEasy removes that barrier. What remains is the part that needs your judgment.

**3. Three ways to build a model, each with a catch** (three cards, then PExEasy's)

- **Excel or other spreadsheets.** Good at: familiar to everyone, and many HTA bodies ask for them. The catch: a large model is thousands of formulas that are hard to check, and patient-level simulations or the value of information need macros or add-ons.
- **R or other programming languages and their packages.** Good at: flexible, transparent and free, with the newest methods. The catch: only for people who program; colleagues and reviewers who do not cannot build the model or check it.
- **Licensed point-and-click desktop programs.** Good at: no programming for standard models, polished and long established, with training and support. The catch: a paid license for every user, an installation on every computer, and files that usually open only in the same program.
- **PExEasy.** Point and click, like the desktop programs. Code you can read and rerun, like R. Tables and an Excel workbook anyone can open. Free, with nothing to install. The catch: it is new, and it does not yet export a live spreadsheet model. (Link: when another tool is the better choice.)

**4. PExEasy takes away the programming, not the thinking** (two columns)

You bring:
- The decision: which patients, which treatments, compared with what.
- The clinical picture: the health states and events that matter.
- The evidence: trial results, costs, quality of life.
- The judgment: which methods and assumptions fit the question.

PExEasy does:
- Builds the model from your answers or your tables, and draws it as you go.
- Checks it as you type, in plain words, and warns about likely mistakes.
- Runs the analyses, from the base case to the value of further research.
- Writes the report, the methods, the CHEERS 2022 checklist, and the R script that rebuilds every number.

Line under both: A model is only as good as its structure and its inputs. Those stay with you.

**5. Most tools do part of the job** (four numbers)

We read the public documentation of 26 tools used for health economic models and listed every feature they describe: 476 in all.

- 26 tools surveyed
- 476 features between them
- 41%: the most that any one of them documents
- 77%: PExEasy

Small print: Features in full or in part, on 26 December 2026. PExEasy was rated by its own developers, the other tools from their public documentation, which can leave features out. The survey was carried out by an AI system. Link: method, data and limits (Why page).

One more line: Decision trees, Markov models, partitioned survival and patient-level simulation in one tool: 1 of the 26, a licensed program. With the value of sample information as well: none.

**6. Who it is for** (five short cards)

- **Clinicians and clinical researchers.** You know the disease and the evidence. The step-by-step builder asks plain questions and builds the model.
- **Health economists and HTA analysts.** Time for the structure and the evidence, not for debugging formulas. Every analysis a submission needs, with its R script.
- **Students and teachers.** 35 worked examples, exercises checked step by step, nothing to install in a computer room.
- **Agencies and teams with small budgets.** No license, no server, no installation, and it works offline.
- **Reviewers.** Open the model file, rerun every number, compare two versions, or rebuild it in R.

**7. Existing sections, unchanged**: From question to report (Build, Check, Analyze and report); four kinds of model; the three feature rows; built for HTA submissions.

**8. Do not take our word for it** (the existing "Checked, and open to check" panel, kept, plus one link per claim)

- 7,354 results agree with 11 established R packages. Link: see every number.
- Published models, reproduced. The HIV model of Chancellor and colleagues gives 6,276 per life year gained, the published figure. Link: open it and check.
- The code and the decisions behind it are public. Link: read the code.
- Every result comes with the R script that rebuilds it. Link: see how.
- The existing four numbers move here: 4 kinds of model, 35 worked examples, 7,354 results checked, 0 things to install.

**9. When another tool is the better choice**

- Your HTA body asks for a live spreadsheet model. PExEasy exports an Excel workbook of the inputs and results, not yet a working spreadsheet model.
- Your simulation is very large. It runs faster in R on a desktop than in a browser; PExEasy is also an R package, so the same model runs there.
- Several people must edit one model at the same time, with access rights. PExEasy shares models as files and links.
- You need a vendor's helpdesk, training courses or years of track record. PExEasy is new; help comes from its developers.
- You need the interface in a language other than English.

**10. Existing sections, unchanged**: your data stays yours, also an R package, learn it; "Try it with a published model"; the fine print with the credit link, exactly as it is.

### Choices waiting for the owner

**Headline**

1. "The hard part should be the health economics, not the code." Recommended. It is the owner's own point (people focus on the health economics, not the coding) as one sentence; a stance, not a feature. The current line stays as the label above it.
2. "Health economic models that need your expertise, not your code." Says what the product is and the shift in one line; less memorable.
3. "Health economic models, without code." Today's line (D174). Clear, but it describes a feature and reads as "simple tool" to some experts.

**The strength claim** (each with the small print of section 5)

1. "Covers more of the field than any other tool we surveyed: 77% of 476 features; none of the 26 documents more than 41%." Recommended: it is what the survey measured, in the report's own words, and it is not limited to free tools.
2. "The most complete free health economic modeling tool." Safe (the next free tool documents 21%), but narrower than the evidence, and "complete" suggests nothing is missing.
3. Numbers only: "365 of 476 features; the next tool documents 194."
- Not proposed: "the strongest". Strength is not something the survey counts, and the report says its counts are not a ranking of quality.

**Additions beyond the brief** (recommended; say no to any)

- A. PExEasy's own catch on its card, and section 9 on the homepage itself, not only on the Why page.
- B. One "check it" link on every claim.
- C. A fourth kind of tool named on the Why page: free point-and-click tools. They exist; those surveyed build decision trees and Markov models, and none documents partitioned survival, discrete event simulation, survival fitting or the value of sample information.
- D. The video tells the four sentences of section 2 in motion, ending on the headline.

**Small defaults** (done this way unless told otherwise): US spelling; the limits do not mention models of how infections spread (the brief says no such content); the survey number stays at the snapshot's 365 until the testing pass.

## Why PExEasy page (outline, draft 2)

1. The question every health system asks. 2. Three ways to build a model, and what each costs you (long form, each kind's strengths first). 3. What changes: the programming goes, the thinking stays. 4. If you come from spreadsheets, from R, from a licensed program, or are new: what you keep, what you gain, what you give up. 5. The comparison, row by row (cost, installation, learning curve, model types, patient-level simulation, uncertainty analyses, value of information, validation, reproducibility and audit trail, open source, sharing, privacy, HTA file formats), in words, by kind of tool. 6. What we measured: the survey's numbers, the picture by area including where specialists lead, the method in brief, its limits, and the footnote (ratings by the project, others from documentation, done by an AI system, features built since the snapshot logged apart), with a link to the report and data. 7. What we checked: the validation. 8. Questions a skeptic asks: is a model built without code a black box; will my HTA body accept it; what if the project stops (open source, the model is a plain file and an R script); is it only for simple models; who checks the tool; where is my data. 9. When another tool is the better choice. 10. Try it.

## Launch video (concept, draft 2)

About 75 seconds, seven scenes, the homepage's story in motion: the question; the model (costs, health, uncertainty); the three ways and their catches; plain questions become a model that draws itself; checks and analyses; the proof (7,354 results, the R script); the end card with the headline. Script and storyboard after the homepage is approved; then the Motion artifact.

## What changed from draft 1

| Part | Draft 1 (28 Dec) | Draft 2 | Why |
|---|---|---|---|
| Headline | Kept "Health economic models, without code" | A stance; the old line becomes the label | The owner's main point is the shift, and the first look should say it |
| The field, for outsiders | One sentence inside the problem band | Four sentences right under the hero | First look for people who do not know the field |
| The comparison | Three bullets, mostly the catch | "Good at" and "the catch" for each, and PExEasy's own catch | Fair to each kind, so more convincing |
| The shift | One closing sentence | Its own section: you bring, PExEasy does | The core message; it also answers "easy tools make bad models" |
| The strength claim | "Most complete free tool" plus "365 of 476" | "Covers more of the field": 77% against at most 41% | The survey's own wording; not limited to free tools |
| Limits | On the Why page only | Also on the homepage | Skeptical readers trust a page that states limits |
| Proof | Existing panel and one number | A "check it" link on every claim | The page does what the tool promises |
| Kinds of tool | Three | Three, plus free point-and-click tools on the Why page | Leaving them out is the first gap an expert sees |
| Kept | The existing sections and the credit note untouched, the five groups, the Why page and menu entry, the video after approval, 35 examples, "usually open only in the same program" | | |

## Changed files

Only this file. No site file has changed.
