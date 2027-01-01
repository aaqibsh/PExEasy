---
title: 'PExEasy: health economic decision models in the browser, reproducible in R'
tags:
  - R
  - health economics
  - health technology assessment
  - decision analysis
  - Markov models
  - discrete event simulation
authors:
  - name: "[Authors' names, T18]"
    affiliation: 1
affiliations:
  - name: Lab of Pharmacoeconomics, Department of Pharmacology, All India Institute of Medical Sciences, Jodhpur, India
    index: 1
date: "[The release date]"
bibliography: paper.bib
---

<!-- Draft of 1 January 2027 (MASTER item 104), for the authors to revise.
Placeholders in square brackets: the authors (T18), the DOI of the release
(T20) and the numbers of the last cross-check before the release (T3). The
journal is the authors' choice; this follows the Journal of Open Source
Software's form (a summary, the statement of need, about 1,000 words). -->

# Summary

PExEasy is a free R package and point-and-click application for the decision
models that health technology assessment (HTA) needs: decision trees, Markov
cohort models, partitioned survival models and patient-level simulations,
and also Bayesian networks and influence diagrams, system dynamics models and
access to care. The same application runs on a computer through R
[@R] and shiny [@shiny], and as a static website in the browser through
webR and Shinylive, so that a model never leaves the user's computer. Every
result of the application can be reproduced in R: a model is a plain data
structure that saves to a file, and the package writes an R script that
rebuilds and runs it. PExEasy also writes a live Excel workbook whose
formulas, data tables and macros compute the model as the package does,
for reviewers who check models in spreadsheets.

# Statement of need

HTA bodies ask for decision models that are transparent, probabilistic and
easy to check [@nice]. Analysts build them in commercial software, in
spreadsheets or in R packages such as heemod [@heemod], hesim [@hesim],
dampack, rdecision, WARDEN [@warden], flexsurv [@flexsurv], voi [@voi] and
BCEA [@bcea]. The packages are free and reproducible but need programming;
the commercial tools and spreadsheets need licences or hide their
calculations. PExEasy gives analysts without programming a free tool with
the analyses the packages offer: deterministic and probabilistic
sensitivity analyses, scenarios and subgroups, the value of information
(EVPI, EVPPI, EVSI and the expected net benefit of sampling), threshold and
budget impact analyses, distributional cost-effectiveness, survival curves
fitted to patient data or reconstructed from published Kaplan-Meier curves
[@guyot], calibration and reports in HTA bodies' formats; while R users
keep every model as code.

Patient-level simulations run on PExEasy's simulation engine, adapted with
credit from WARDEN 2.0.6 [@warden]: patients with characteristics of their
own, events, resources they share and wait for, batches, stocks with flows,
patients who move between places, and decisions learned by reinforcement
learning. A guided builder writes models from answers to plain questions.

# Validation

A cross-check compares PExEasy with eleven other packages and with published
models on [7,354] numbers, among them WARDEN's articles, heemod's and hesim's
vignettes, rdecision's examples [@briggs], flexsurv's fits, voi's and BCEA's
value of information and the simulation of @linbriggs; all agree, to
rounding where the methods are the same and within Monte Carlo error where
they draw differently. A survey of 26 HTA and simulation tools over 476
documented features found PExEasy with [446] in full at [the release].
The live workbook is checked cell by cell in LibreOffice against the
package for every model type.

# Availability

PExEasy is open source under the GPL (version 3 or later), at
https://github.com/aaqibsh/PExEasy, with its website and application at
https://pexeasy.ipen.page. Version 1.0.0 is archived at [the Zenodo DOI].

# Acknowledgements

PExEasy was made by Claude, an AI model by Anthropic, under the ideas of the
Lab of Pharmacoeconomics (Dr. Pradeep Dwivedi), Department of Pharmacology,
All India Institute of Medical Sciences, Jodhpur. The authors directed its
design, reviewed its results and take responsibility for it. Its simulation
engine is adapted from WARDEN 2.0.6 by Javier Sanchez Alvarez, Gabriel Lemyre
and Valerie Aponte Ribero [@warden].

# References
