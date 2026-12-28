# Side chat: the website's story (branch `claude/side-homepage`)

Started 28 Dec 2026 from `claude/magical-faraday-im7csx`. Status: step 1, outline and copy waiting for the owner's approval; nothing built yet.

## Evidence the copy rests on

- Validation article: 7,354 results agree with 11 established R packages (named there already; the homepage keeps its existing sentence).
- Tools survey 2 (`notes/tools-survey-2/REPORT.md`, `results.md`, 26 Dec snapshot): 476 features from the documentation of 26 other tools; PExEasy 365 in full or in part (77%; 259 in full), the next tool 194 (41%; 190 in full), the next free tool 102 (21%). Caveats that must travel with the number: PExEasy was rated by its developer from its code and documentation, the others from their public documentation only, so "Not documented" may hide features; the report's sensitivity check keeps PExEasy first in full features unless a third of the others' Not documented features are counted as present. The homepage says "27 tools we compared" (26 + PExEasy) only with a link to the Why page's footnote; it never names a tool.
- Spelling: US English per project rules, so "modeling", not "modelling".

## 1. Narrative outline

1. **The problem.** Decisions about which treatments a health system pays for rest on decision models. Building one today means either a spreadsheet that grows until nobody can check it, code that only programmers can read, or a licensed desktop program few can afford. So the bottleneck is coding and licenses, not clinical or methodological knowledge.
2. **The shift.** PExEasy moves the work to where the expertise is: the clinical question, the evidence and the methods. The code is written for you, and you can still read it.
3. **Who it frees.** Clinicians with a question; HTA researchers and analysts; students and teachers; agencies and teams in low-budget settings; reviewers who must reproduce a submitted model.
4. **What is different.** No single category does all of: free and open source; nothing to install, runs in the browser, works offline, data stays on the computer; four model types including patient-level simulation; the full set of uncertainty and value-of-information analyses; reports, methods and the CHEERS checklist; and every result reproducible as an R script.
5. **The proof.** 7,354 results agree with 11 established packages; 365 of 476 features found across 26 other tools' documentation (next: 194), with the caveats; 35 worked examples, many of them published models, open in one click.
6. **Fair comparison and honest limits** (Why page): each category's strengths; PExEasy's limits (no live spreadsheet model yet; very large simulations faster in R on a desktop; 1.0 not released; no vendor support or training courses).

## 2. Homepage copy (draft)

Changes to the current page: a new hero (problem-led), a new "the problem" band, a "who it is for" row, a short "how it compares" teaser that links to the Why page; everything else stays (four kinds of model, the three features, built for HTA, checked, your data, CTA, fine print, the credit note untouched).

### Hero

- Eyebrow: Free · Open source · In your browser · Reproducible in R
- H1: Health economic models, without code
- Lead: Spend your time on the clinical question and the methods, not on programming. PExEasy builds, checks and analyzes the decision models that health technology assessment needs, in your browser, free, with every result reproducible in R.
- Claim line (owner to choose, see below), with a footnote link to the Why page.
- Buttons: Open PExEasy · Why PExEasy

### Stats (one replaced)

4 kinds of model · 35 worked examples · 7,354 results checked against 11 R packages · 365 of 476 features found across 27 tools (footnote link)

### The problem (new band)

**Good evidence, stuck behind code**

Health systems decide which treatments to pay for with decision models: what a treatment costs, what it gains, and how sure we are. Building one has meant a choice between three compromises.

- **Excel or other spreadsheets.** Familiar, and many HTA bodies ask for them, but large models become hard to check, and simulations and the value of information need add-ons or macros.
- **R or other programming languages and their packages.** Flexible and transparent, but only for those who code, and a model's checks are only as good as its programmer's.
- **Licensed point-and-click desktop programs.** Polished and established, but they cost a license per seat, install on one computer, and their files usually open only in the same program.

PExEasy takes the strengths of each: point and click like the desktop programs, the transparency of code, and files HTA bodies can read, for free. Coding stops being the bottleneck; clinical knowledge and research methods become the skill that matters.

### Who it is for (new row of five)

- **Clinicians** with a question about value: answer plain questions and get a working model.
- **HTA researchers and analysts**: every analysis a submission needs, and the R script behind it.
- **Students and teachers**: 35 published, textbook and illustrative models to open, change and break.
- **Agencies and teams with small budgets**: no license, no installation, no server; it works offline.
- **Reviewers**: open the model, rerun every number, and rebuild it in R.

### How it compares (teaser; table on the Why page)

**What no single kind of tool did before**

Four short rows, each a check or a cross per category (spreadsheet / code / desktop program / PExEasy): free; no programming; patient-level simulation and value of information without add-ons; every result as a script anyone can rerun. Link: "The full comparison, with its limits".

(Then the existing sections unchanged.)

## 3. The headline claim: options for the owner

All checkable against the survey; each carries the footnote "Features found in the documentation of 26 other tools; PExEasy rated by its developer, the others from their public documentation. Method and limits on the Why page."

1. "The most complete free health economic modeling tool." (Safest: next free tool has 102 of 476, PExEasy 365.)
2. "More features than any of the 27 tools we compared." (Strongest; robust to the survey's sensitivity check, but the self-rating caveat matters most here.)
3. "365 of the 476 features we found across 27 modeling tools; the next has 194." (Pure numbers; least likely to annoy skeptics.)
4. A combination: 1 as the claim line, 3 as the stat.

"The strongest health economic modeling software" itself is not checkable (strength is not a count), so not proposed as written.

## 4. Why PExEasy page (outline)

1. The problem (long form of the band). 2. The shift: from coding to clinical and methods knowledge. 3. Who it frees (five groups, a paragraph each). 4. The comparison table: rows cost, installation, learning curve, model types, patient-level simulation, uncertainty analyses, value of information, validation, reproducibility and audit trail, open source, sharing, privacy, HTA file formats; columns the four categories, words not only ticks, each category's strengths stated. 5. The evidence: validation; the survey with method, numbers and caveats in a footnote. 6. Honest limits. 7. Try it.

## 5. Launch video

Script and storyboard after the homepage is approved.

## Changed files

None yet.
