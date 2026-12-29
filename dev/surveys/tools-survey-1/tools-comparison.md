# Health economic modelling software: a feature comparison

Checked on 2026-12-25. The same matrix, with the source URL and a short note for every cell, is in `dev/surveys/tools-survey-1/tools-comparison.csv` (one row per tool and feature; header `tool,area,feature,status,source,note`).

## 1. Scope and method

**Purpose.** A careful list of what commonly used health economic (pharmacoeconomic) modelling tools can do, so that a new tool can be compared with them without wrongly saying that another tool lacks a feature. Accuracy was put before coverage: a cell is `No` only with evidence, otherwise `Not verified`.

**Date and versions.** All pages were read on 2026-12-25. The version read for each tool is given in its profile (CRAN versions and dates from the CRAN pages; vendor versions from release notes or system-requirement pages). Prices are list prices shown on that date, in US dollars unless stated.

**How tools were chosen.** The starting list (commercial desktop tools, Excel and its add-ins, general-purpose simulation tools, R packages and R-based web apps) was checked against published comparisons of modelling software (Hollman et al. 2017; Menn & Holle 2009; Yago & Díez 2023), overviews of R in health decision science (Jalal et al. 2017; Incerti et al. 2019), HTA agency guidance on software, community lists of health-economics R packages, and searches for web-based and no-code model builders and for Python and Stata tools. 25 tools are rows:

- Commercial desktop: TreeAge Pro Healthcare; Microsoft Excel with VBA.
- Excel add-ins: @RISK with the DecisionTools Suite (PrecisionTree is covered in this row); Oracle Crystal Ball.
- General-purpose simulation: Simul8; AnyLogic; Arena.
- Free graphical tools: Amua; OpenMarkov (added: open-source tool for decision trees and Markov influence diagrams with cost-effectiveness analysis); SilverDecisions (added: free browser-based decision-tree tool with a two-criteria cost-effectiveness view).
- Commercial web platforms (added): hēRo3 (with its open-source engine hēRomod); BaseCase (Certara).
- R packages and R-based web apps: heemod; hesim; dampack; BCEA with BCEAweb; voi; survHE; flexsurv with flexsurvcure; rdecision; WARDEN; simmer; SAVI; DARTH tools (darthtools, darthpack and the DARTH tutorials, with the companion OpenTree package noted); IPDfromKM with its Shiny app.

Considered and not given a row:

- Python: no established package for health economic models was found. Small or recent projects exist (for example vop_poc_nz, described in arXiv:2512.03596; EDAMAME and econeval on GitHub; the CEAM microsimulation framework), but none has the documentation and use needed for a fair row. Python is still used as a general language, and Excel now runs Python (Python in Excel).
- Stata: used for trial-based CEA and survival analysis rather than model building (for example the user-written `cea` suite presented at the 2025 Stata Conference and the `hcost` command, Stata Journal 15(3), 2015); trial-based CEA is therefore poorly covered by the rows below.
- MATLAB and other general languages (Hollman et al. 2017 compared MATLAB): general-purpose, no health-economic features to compare.
- WinBUGS, OpenBUGS, JAGS and Stan: evidence-synthesis tools whose output feeds BCEA, heemod or hesim; NICE lists WinBUGS as accepted software.
- Small R packages (heRomod2, CEdecisiontree, HEdtree, ArvoRe) and OpenTree: little documentation; OpenTree is noted in the DARTH row.
- Web tools with only marketing pages or no evidence of established use (Helix HEOR bench, Machinations' health-economics page), Normin Health's Disease Model Platform (named with BaseCase in an ISPOR 2025 abstract on online pharmacoeconomic tools; no documentation found), consulting services that convert models to web apps (Digital Health Outcomes), and ICER Analytics (a subscription platform where ICER shares its models, which are mostly built in Excel). A tool called "Think CEA" could not be found.

**Marking rules.**

- `Yes` (`Y`): the tool's own documentation, manual, CRAN reference manual or vignette, official website, or a peer-reviewed paper about the tool says the feature is supported. The page is cited in the CSV.
- `Partial` (`P`): possible only with substantial manual work, an add-on or companion package, or in a limited form (the note says which). For general-purpose platforms (Excel, the Excel add-ins, Simul8, AnyLogic, Arena) built-in or documented support is `Yes` and "can be programmed by the user" is `Partial`.
- `No` (`N`): the documentation says it is not supported (for example TreeAge's DES does not support resource constraints; Amua lists DES and EVSI as planned), or the tool's design excludes it (for example an EVPPI package builds no model). Design-based `No` marks describe scope, not a shortcoming.
- `Not verified` (`?`): everything else. It means the feature was not found in the pages read, not that it is missing.
- In R packages `Yes` means a documented function: the user still writes code. Point-and-click use is in column E01.

**How evidence was gathered.** Vendor help sites and manuals (TreeAge Pro user guide, @RISK help, Crystal Ball user's guide, Simul8 help on support.minitab.com, AnyLogic help); CRAN pages and HTML reference manuals, which were downloaded and searched for each feature; GitHub READMEs, wikis and source code (Amua, SilverDecisions, darthtools, darthpack, OpenTree, heRoMod, herosurv), read as raw files or through `git clone` because GitHub's web pages refused this environment's requests; vendor price pages; PubMed records for papers. Some sites refused automated access: Rockwell Automation (Arena) pages and literature, the hēRo3 user guide (behind a browser check and login), the Oxford HERC download page and Microsoft's Excel product page. For Arena, the system requirements, the student version and the OptQuest add-on come from search-engine extracts of Rockwell's own pages and are marked as such.

**Main sources.**

- Hollman C, Paulden M, Pechlivanoglou P, McCabe C. A comparison of four software programs for implementing decision analytic cost-effectiveness models. PharmacoEconomics 2017;35(8):817-830. doi:10.1007/s40273-017-0510-8 (TreeAge Pro, Excel, R, MATLAB).
- Menn P, Holle R. Comparing three software tools for implementing Markov models for health economic evaluations. PharmacoEconomics 2009;27(9):745-753. doi:10.2165/11313760-000000000-00000 (TreeAge, Excel, Arena; results agreed).
- Yago CM, Díez FJ. DESnets: a graphical representation for discrete event simulation and cost-effectiveness analysis. Mathematics 2023;11(7):1602. doi:10.3390/math11071602 (Arena 16.10, Simul8, TreeAge Pro 2022 R1.2, R and VBA compared for DES).
- Jalal H, Pechlivanoglou P, Krijkamp E, et al. An overview of R in health decision sciences. Med Decis Making 2017;37(7):735-746. doi:10.1177/0272989X16686559.
- Incerti D, Thom H, Baio G, Jansen JP. R you still using Excel? The advantages of modern software tools for health technology assessment. Value Health 2019;22(5):575-579. doi:10.1016/j.jval.2019.01.003.
- Smith R, Schneider P. Making health economic models Shiny: a tutorial. Wellcome Open Res 2020;5:69. doi:10.12688/wellcomeopenres.15807.2 (basis for the "R code can be wrapped in a web app" marks).
- Degeling K, Karnon J, van de Ven M, Brennan A, Koffijberg H. Discrete event simulation in R using the 'simmer' package for health economic modelling. Appl Health Econ Health Policy 2025;23(6):961-975. doi:10.1007/s40258-025-00983-8.
- Díez FJ, Yebra M, Bermejo I, et al. Markov influence diagrams. Med Decis Making 2017;37(2):183-195. doi:10.1177/0272989X16685088 (OpenMarkov).
- Liu N, Zhou Y, Lee JJ. IPDfromKM: reconstruct individual patient data from published Kaplan-Meier survival curves. BMC Med Res Methodol 2021;21:111. doi:10.1186/s12874-021-01308-8.
- NICE Decision Support Unit Technical Support Document 15 (patient-level simulation), with example code in Excel/VBA, R, Simul8 and TreeAge Pro: <https://sheffield.ac.uk/nice-dsu/tsds/patient-level-simulation>.
- Hart R. Use of R models for HTA submission (living document, last updated 8 October 2026). doi:10.5281/zenodo.15056439; <https://dark-peak-analytics.github.io/HTA_acceptance_living_document> (agency positions on Excel, TreeAge and R).
- Zorginstituut Nederland. Guideline for cost-effectiveness models in R, appendix of accepted packages and versions (15 December 2022): BCEA, dampack, flexsurv, flexsurvcure, heemod, hesim, simmer and survHE are on the list; voi, rdecision, WARDEN, darthtools and IPDfromKM are not.
- PubMed was used to confirm the details and DOIs of the papers above.

## 2. Tool profiles

**1. TreeAge Pro Healthcare** (Commercial desktop). Version checked: 2026 R2 (help: What's New).

- Licence and price: Commercial. Store list prices: annual licence US$660 (academic, non-profit, government) or US$760 (commercial); perpetual US$2,050 / US$2,300 plus maintenance US$425 a year; student research US$400; 6-month student coursework US$75.
- Platform: Windows and macOS desktop; TPWeb (tpweb.treeage.com) shares models for review in a browser.
- Interface: Visual tree and Markov editor with wizards; Object Interface (Java, VBA, C++) and Python scripting inside models; Excel links.
- Model types: Decision trees, Markov cohort models, partitioned survival, patient-level microsimulation, discrete event simulation (no resource constraints), budget impact (with maintenance).
- Main documentation: <https://www.treeage.com/help/Content/Home.htm>

**2. Microsoft Excel (with VBA)** (Commercial desktop). Version checked: Microsoft 365 (current documentation).

- Licence and price: Commercial (Microsoft 365 subscription or Office licence); price varies by plan and region.
- Platform: Windows and macOS desktop; Excel for the web (VBA macros cannot run there).
- Interface: Spreadsheet formulas, What-If Analysis (Data Tables, Goal Seek, Scenario Manager), Solver; VBA, Office Scripts and Python in Excel.
- Model types: General-purpose: any cohort, tree, partitioned survival or patient-level model can be programmed; nothing health-economic is built in.
- Main documentation: <https://learn.microsoft.com/en-us/office/vba/api/overview/excel>

**3. @RISK and DecisionTools Suite (Lumivero, formerly Palisade)** (Excel add-in). Version checked: @RISK 8 (online help v8).

- Licence and price: Commercial. Shop list prices (annual): @RISK Professional US$2,900, Industrial US$3,500; DecisionTools Suite Professional US$3,680, Industrial US$4,790; student DecisionTools Suite US$115.
- Platform: Windows only (Excel for Windows; not Excel for Mac or the web).
- Interface: Excel add-in: distribution functions in cells, dialogues and graphs; Excel Developer Kit (XDK); PrecisionTree (in the Suite) draws decision trees.
- Model types: Adds Monte Carlo simulation to any Excel model; decision trees through PrecisionTree.
- Main documentation: <https://help-risk.lumivero.com/v8/en/@RISK/Function/Distribution-Functions.htm>

**4. Oracle Crystal Ball** (Excel add-in). Version checked: 11.1.3 (documentation last published 31 Oct 2025; feature details from the 11.1.2 User's Guide).

- Licence and price: Commercial; price on request.
- Platform: Windows (Microsoft Excel add-in).
- Interface: Excel add-in with assumption/forecast cells, tools (Tornado Chart, Decision Table, Scenario Analysis, Batch Fit, Correlation Matrix, Bootstrap), Developer Kit.
- Model types: Adds Monte Carlo simulation and optimisation (OptQuest) to any Excel model.
- Main documentation: <https://docs.oracle.com/cd/F54702_01/index.htm>

**5. Simul8 (Minitab)** (General-purpose simulation). Version checked: Simul8 2025 (system requirements updated 4 Feb 2025).

- Licence and price: Commercial subscription plans (Project, Business, Twin); price on request; education pricing.
- Platform: Windows desktop; Simul8 for the web (Chrome, Edge or Safari; the route for Mac users).
- Interface: Visual flow-diagram DES builder; Visual Logic scripting; COM automation from VBA or Python; Excel connections.
- Model types: Discrete event simulation with resources and queues; health-economic outcomes are coded by the modeller.
- Main documentation: <https://support.minitab.com/en-us/simul8/help-and-how-to/build-a-simulation/experiment-builder/>

**6. AnyLogic** (General-purpose simulation). Version checked: 8.9.11 (15 Dec 2026).

- Licence and price: Commercial (University Researcher, Professional); free Personal Learning Edition for education and self-education.
- Platform: Windows, macOS, Linux; models can be run in AnyLogic Cloud in a browser.
- Interface: Visual multimethod editor (process flowcharts, statecharts, stock-and-flow) plus Java code.
- Model types: Discrete event, agent-based and system dynamics models (and combinations).
- Main documentation: <https://anylogic.help/anylogic/ui/editions.html>

**7. Arena (Rockwell Automation)** (General-purpose simulation). Version checked: 16.20.02 (system requirements page, read via search-engine extract).

- Licence and price: Commercial; free size-limited student version; academic lab licences.
- Platform: Windows 10/11 and Windows Server.
- Interface: Flowchart of building blocks; OptQuest optimisation add-on.
- Model types: Discrete event simulation with queues and resources; Markov models have been implemented as simulations.
- Main documentation: <https://www.rockwellautomation.com/en-ca/products/software/arena-simulation/support/system-requirements.html>

**8. Amua** (Free desktop GUI). Version checked: 0.3.6 (GitHub release, Aug 2026).

- Licence and price: Free, open source (GPL-3).
- Platform: Java desktop application (any OS with a Java VM).
- Interface: Graphical tree and Markov editor with an expression language; export to R, Python, C++ and Java.
- Model types: Decision trees and Markov models (cohort or individual-level Monte Carlo); DES and multi-method microsimulation listed as planned.
- Main documentation: <https://github.com/zward/Amua/wiki>

**9. OpenMarkov** (Free desktop GUI). Version checked: 0.4.0 (tutorial 0.4.0).

- Licence and price: Free; open source, but the bundled sensitivity-analysis plug-in is free and not open source; described as a research prototype.
- Platform: Java 17 desktop application.
- Interface: Graphical editor for probabilistic graphical models (Bayesian networks, influence diagrams, Markov influence diagrams).
- Model types: Decision trees/influence diagrams and Markov influence diagrams (cohort state-transition) with cost-effectiveness analysis.
- Main documentation: <https://www.openmarkov.org/docs/tutorial/tutorial-OpenMarkov-0.4.0.pdf>

**10. SilverDecisions** (Free web GUI). Version checked: 1.2.1 (GitHub tag).

- Licence and price: Free, open source (LGPL-3); developed at the Warsaw School of Economics (EU Horizon 2020 funding).
- Platform: Runs in a web browser.
- Interface: Point-and-click decision tree editor with mathjs expressions and code blocks.
- Model types: Decision trees only, with single- or two-criteria (cost-effectiveness) evaluation.
- Main documentation: <https://github.com/SilverDecisions/SilverDecisions/wiki>

**11. hēRo3 (with the hēRomod engine)** (Commercial web platform). Version checked: Web platform (site 2024); engine heRomod on GitHub (last commit Feb 2026).

- Licence and price: Commercial cloud service (Avalere Health / Health Economics in R Online, LLC); price on request. Engine R packages heRomod (GPL >= 3) and herosurv (AGPL >= 3) are open source.
- Platform: Web browser; calculations run in R on an AWS virtual private cloud.
- Interface: Models created, populated and run in a browser; results displayed or exported.
- Model types: Markov cohort and partitioned survival models (per Avalere); engine also supports budget-impact inflows.
- Main documentation: <https://heroapps.io/>

**12. BaseCase (Certara)** (Commercial web platform). Version checked: Fact sheet 2026; Data Studio add-on announced Oct 2019.

- Licence and price: Commercial software as a service; price on request.
- Platform: Web, mobile and desktop apps (iOS, Android, Windows), with offline access.
- Interface: No-code drag-and-drop builder of interactive value tools; R scripts in the Data Studio add-on.
- Model types: Interactive value communication tools: budget impact and cost-effectiveness calculators, usually from existing Excel models; Data Studio (2019) adds Markov and DES simulations.
- Main documentation: <https://www.certara.com/wp-content/uploads/2026/04/BaseCase-Fact-Sheet-8_5x11_DIGITAL_Rev_Final-2026.pdf>

**13. heemod (R)** (R package). Version checked: 1.1.1 (CRAN, 2026-12-04).

- Licence and price: Free, open source (GPL >= 3).
- Platform: R (Windows, macOS, Linux).
- Interface: R functions; models can also be specified in CSV/Excel tables (run_model_tabular).
- Model types: Markov cohort models (homogeneous, non-homogeneous, semi-Markov via state time) and partitioned survival models.
- Main documentation: <https://cran.r-project.org/web/packages/heemod/refman/heemod.html>

**14. hesim (R)** (R package). Version checked: 0.5.8 (CRAN, 2026-01-13).

- Licence and price: Free, open source (GPL-3).
- Platform: R (Windows, macOS, Linux); C++ core.
- Interface: R6 classes and functions.
- Model types: Cohort discrete-time state transition, N-state partitioned survival, individual-level continuous-time state transition (Markov and semi-Markov).
- Main documentation: <https://cran.r-project.org/web/packages/hesim/refman/hesim.html>

**15. dampack (R)** (R package). Version checked: 1.0.2.1000 (CRAN, 2024-09-30).

- Licence and price: Free, open source (GPL-3).
- Platform: R (Windows, macOS, Linux).
- Interface: R functions.
- Model types: None: analyses and visualises outputs of a user's model (ICERs, DSA, PSA, VOI).
- Main documentation: <https://cran.r-project.org/web/packages/dampack/refman/dampack.html>

**16. BCEA and BCEAweb (R)** (R package and web app). Version checked: BCEA 2.4.83 (CRAN, 2025-11-26); BCEAweb (book chapter).

- Licence and price: Free, open source (GPL-3).
- Platform: R (Windows, macOS, Linux); BCEAweb online or locally.
- Interface: R functions; BCEAweb point-and-click web interface.
- Model types: None: post-processes simulations of costs and effects (e.g. MCMC output).
- Main documentation: <https://cran.r-project.org/web/packages/BCEA/refman/BCEA.html>

**17. voi (R)** (R package). Version checked: 1.0.3 (CRAN, 2024-09-16).

- Licence and price: Free, open source (GPL-3).
- Platform: R (Windows, macOS, Linux).
- Interface: R functions.
- Model types: None: value-of-information analysis from PSA output or a model function.
- Main documentation: <https://cran.r-project.org/web/packages/voi/refman/voi.html>

**18. survHE (R)** (R package). Version checked: 2.0.52 (CRAN, 2026-11-16).

- Licence and price: Free, open source (GPL >= 3).
- Platform: R (Windows, macOS, Linux); Bayesian modules survHEinla and survHEhmc from R-universe.
- Interface: R functions.
- Model types: Survival analysis for health economic models (frequentist and Bayesian), with PSA of curves and export to Excel; simple three-state multi-state model.
- Main documentation: <https://cran.r-project.org/web/packages/survHE/refman/survHE.html>

**19. flexsurv with flexsurvcure (R)** (R package). Version checked: flexsurv 2.4.0 (CRAN, 2026-12-08); flexsurvcure 1.3.3 (CRAN, 2025-02-15).

- Licence and price: Free, open source (GPL >= 2).
- Platform: R (Windows, macOS, Linux).
- Interface: R functions.
- Model types: Parametric survival and multi-state model estimation and prediction (not a CEA model builder).
- Main documentation: <https://cran.r-project.org/web/packages/flexsurv/refman/flexsurv.html>

**20. rdecision (R)** (R package). Version checked: 1.3.1 (CRAN, 2026-07-31).

- Licence and price: Free, open source (GPL-3).
- Platform: R (Windows, macOS, Linux).
- Interface: R6 classes (graph-theoretic decision trees and semi-Markov models).
- Model types: Decision trees and semi-Markov cohort models (with temporary states).
- Main documentation: <https://cran.r-project.org/web/packages/rdecision/refman/rdecision.html>

**21. WARDEN (R)** (R package). Version checked: 2.0.6 (CRAN, 2026-07-23).

- Licence and price: Free, open source (GPL >= 3).
- Platform: R (Windows, macOS, Linux); C++ event queue.
- Interface: R functions with delayed expressions.
- Model types: Discrete event simulation with or without resource constraints; Markov/semi-Markov and hybrid models in the same framework.
- Main documentation: <https://jsanchezalv.github.io/WARDEN/>

**22. simmer (R)** (R package). Version checked: 4.4.7 (CRAN, 2024-09-28).

- Licence and price: Free, open source (GPL >= 2).
- Platform: R (Windows, macOS, Linux); C++ core.
- Interface: R trajectory API.
- Model types: Generic process-oriented DES (resources, queues, priorities); health-economic outcomes coded by the user.
- Main documentation: <https://r-simmer.org>

**23. SAVI (Sheffield Accelerated Value of Information)** (Free web app). Version checked: 2.2.1 (2025-02-11).

- Licence and price: Free web app; code under the BSD 3-clause licence; R package for local use.
- Platform: Web browser (R Shiny).
- Interface: Upload CSV files of PSA parameters, costs and effects.
- Model types: None: VOI and PSA summaries from any model's PSA output.
- Main documentation: <https://savi.shef.ac.uk/SAVI/>

**24. DARTH tools (darthtools, darthpack and tutorials)** (R packages and tutorials). Version checked: darthtools 0.4.1 (GitHub); darthpack 0.2.0 (GitHub/Zenodo).

- Licence and price: Free, open source (darthtools MIT).
- Platform: R (Windows, macOS, Linux).
- Interface: R functions and a coding framework (darthpack); peer-reviewed tutorials in Medical Decision Making.
- Model types: Cohort state-transition (time-independent and time-dependent), partitioned survival, microsimulation and DES (tutorials); decision trees through the companion OpenTree package.
- Main documentation: <https://github.com/DARTH-git/darthtools>

**25. IPDfromKM (R package and Shiny app)** (R package and web app). Version checked: 0.1.10 (CRAN, 2020-11-11); Shiny app 1.2.3.0 (2022).

- Licence and price: Free, open source (GPL-2).
- Platform: R (Windows, macOS, Linux) and a free web app.
- Interface: R functions; point-and-click Shiny app.
- Model types: None: digitises published Kaplan-Meier curves and reconstructs IPD.
- Main documentation: <https://cran.r-project.org/web/packages/IPDfromKM/refman/IPDfromKM.html>

## 3. Feature matrix

Cells: `Y` Yes, `P` Partial, `N` No, `?` Not verified. 88 features in five areas. Each cell's source and note are in the CSV; the key under each table gives the full feature names. Rows follow the order of the profiles.

### A. Model structures

| Tool | DT | Mkv | TDep | Tun | Rate | PSM | Micro | DES | RDES | Dyn | BIM | Seq | Open |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| TreeAge Pro | Y | Y | Y | Y | P | Y | Y | Y | N | ? | Y | ? | ? |
| Excel + VBA | P | P | P | P | P | P | P | P | P | P | P | P | P |
| @RISK / DTS | Y | P | P | P | P | P | P | P | ? | P | P | P | P |
| Crystal Ball | P | P | P | P | P | P | P | P | ? | P | P | P | P |
| Simul8 | ? | ? | ? | ? | ? | ? | P | Y | Y | ? | ? | ? | Y |
| AnyLogic | ? | P | P | ? | P | ? | Y | Y | Y | Y | ? | ? | P |
| Arena | ? | P | ? | ? | ? | ? | P | Y | Y | ? | ? | ? | ? |
| Amua | Y | Y | Y | P | ? | ? | Y | N | N | ? | ? | ? | ? |
| OpenMarkov | Y | Y | Y | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| SilverDecisions | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| hēRo3 | ? | Y | P | P | ? | Y | ? | ? | ? | ? | P | ? | P |
| BaseCase | ? | P | ? | ? | ? | ? | ? | P | ? | ? | Y | ? | ? |
| heemod | ? | Y | Y | Y | ? | Y | ? | ? | ? | ? | P | ? | P |
| hesim | ? | Y | Y | Y | Y | Y | Y | P | ? | ? | ? | P | ? |
| dampack | N | N | N | N | N | N | N | N | N | N | N | N | N |
| BCEA / BCEAweb | N | N | N | N | N | N | N | N | N | N | N | N | N |
| voi | N | N | N | N | N | N | N | N | N | N | N | N | N |
| survHE | N | P | ? | ? | ? | ? | N | N | N | N | N | N | N |
| flexsurv (+cure) | N | N | N | N | P | N | P | N | N | N | N | N | N |
| rdecision | Y | Y | ? | P | N | ? | ? | ? | ? | ? | ? | ? | ? |
| WARDEN | ? | Y | Y | Y | ? | ? | P | Y | Y | ? | ? | ? | ? |
| simmer | N | N | ? | ? | P | N | P | Y | Y | ? | N | ? | Y |
| SAVI | N | N | N | N | N | N | N | N | N | N | N | N | N |
| DARTH tools | P | Y | Y | Y | ? | Y | Y | Y | ? | ? | ? | ? | ? |
| IPDfromKM | N | N | N | N | N | N | N | N | N | N | N | N | N |

Key: **DT** Decision tree; **Mkv** Markov cohort (state transition) model; **TDep** Time-dependent transitions (model time or age); **Tun** Tunnel states or time in state (semi-Markov); **Rate** Continuous-time rates / matrix exponential; **PSM** Partitioned survival model; **Micro** Individual-level state-transition microsimulation; **DES** Discrete event simulation; **RDES** Resource-constrained DES (queues, capacity); **Dyn** Dynamic transmission / infectious disease model; **BIM** Budget impact model; **Seq** Treatment sequences (lines of therapy); **Open** Multiple cohorts / open population.

### B. Inputs and evidence

| Tool | PTab | Nor | Bet | Gam | LN | Uni | Tri | PERT | Dir | Trc | Cor | Ext | Look | Life | UNrm | SFit | Spl | Cure | SAvg | Dig | IPD | Wane | Cal | Infl | HCC | Disc | DVar |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| TreeAge Pro | Y | Y | Y | Y | Y | Y | Y | Y | Y | P | Y | P | Y | P | ? | Y | ? | Y | ? | ? | ? | ? | Y | ? | Y | Y | ? |
| Excel + VBA | P | Y | Y | Y | Y | Y | P | P | P | P | P | P | Y | P | P | P | P | P | P | ? | P | P | Y | P | P | P | P |
| @RISK / DTS | Y | Y | Y | Y | Y | Y | Y | Y | ? | Y | Y | P | Y | P | P | ? | ? | ? | ? | ? | ? | P | P | P | P | P | P |
| Crystal Ball | Y | Y | Y | Y | Y | Y | Y | Y | ? | Y | Y | P | Y | P | P | ? | ? | ? | ? | ? | ? | P | P | P | P | P | P |
| Simul8 | P | Y | Y | Y | Y | Y | Y | ? | ? | Y | ? | P | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | ? | ? | P | ? |
| AnyLogic | P | Y | Y | Y | Y | Y | Y | Y | ? | Y | ? | P | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | Y | ? | ? | P | ? |
| Arena | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | ? | ? | ? | ? |
| Amua | Y | Y | Y | Y | Y | Y | Y | Y | Y | Y | Y | P | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | Y | ? | Y | Y | ? |
| OpenMarkov | Y | ? | ? | Y | ? | ? | ? | ? | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | Y | Y | ? |
| SilverDecisions | Y | Y | ? | Y | Y | Y | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| hēRo3 | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | P | P | P | ? | P | P | P | P | ? | ? | ? | P | ? | ? | P | ? |
| BaseCase | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| heemod | Y | Y | Y | Y | Y | P | Y | P | Y | P | Y | Y | Y | Y | ? | P | Y | ? | P | ? | ? | P | Y | ? | Y | Y | ? |
| hesim | Y | Y | Y | Y | Y | Y | ? | ? | Y | ? | Y | Y | ? | ? | ? | P | Y | ? | ? | ? | ? | ? | ? | ? | Y | Y | ? |
| dampack | Y | Y | Y | Y | Y | ? | Y | ? | Y | Y | ? | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| BCEA / BCEAweb | N | N | N | N | N | N | N | N | N | N | N | Y | N | N | N | N | N | N | P | N | N | N | N | N | N | N | N |
| voi | N | N | N | N | N | N | N | N | N | N | N | Y | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N |
| survHE | P | N | N | N | N | N | N | N | N | N | N | ? | N | N | N | Y | Y | ? | ? | N | Y | ? | N | N | N | N | N |
| flexsurv (+cure) | N | N | N | N | N | N | N | N | N | N | N | N | N | P | N | Y | Y | Y | ? | N | N | ? | N | N | N | N | N |
| rdecision | Y | Y | Y | Y | Y | ? | ? | ? | Y | ? | ? | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | Y | Y | ? |
| WARDEN | P | ? | Y | Y | ? | ? | ? | ? | Y | ? | P | P | P | ? | ? | P | ? | ? | ? | ? | ? | Y | ? | ? | ? | Y | ? |
| simmer | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | ? |
| SAVI | N | N | N | N | N | N | N | N | N | N | N | Y | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N |
| DARTH tools | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | Y | ? | Y | ? | ? | ? | ? | Y | ? | Y | Y | ? |
| IPDfromKM | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | Y | Y | N | N | N | N | N | N |

Key: **PTab** Parameter table with probability distributions; **Nor** Distribution: normal; **Bet** Distribution: beta; **Gam** Distribution: gamma; **LN** Distribution: lognormal; **Uni** Distribution: uniform; **Tri** Distribution: triangular; **PERT** Distribution: PERT (beta-PERT); **Dir** Distribution: Dirichlet; **Trc** Truncated distributions; **Cor** Correlated parameter sampling; **Ext** External sample sets (e.g. MCMC or NMA output); **Look** Lookup tables; **Life** Built-in life tables / background mortality; **UNrm** Age-adjusted utility norms; **SFit** Parametric survival fitting; **Spl** Royston-Parmar spline survival models; **Cure** Cure models; **SAvg** Survival model averaging; **Dig** Kaplan-Meier curve digitisation (from an image); **IPD** IPD reconstruction from K-M curves (Guyot-type); **Wane** Treatment-effect waning; **Cal** Calibration (optimisation or Bayesian); **Infl** Cost inflation / currency conversion; **HCC** Half-cycle / within-cycle correction options; **Disc** Different discount rates for costs and effects; **DVar** Discount rates that change over time.

### C. Analyses

| Tool | ICER | NMB | DSA | Thr | 2W | Scn | PSA | CEAC | CEAF | ELC | EVPI | EVPPI | EVSI | ENBS | LHS | Sub | DCEA | Sev | Shr | VBP | MCDA | Trial | Conv | Verif |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| TreeAge Pro | Y | Y | Y | Y | Y | P | Y | Y | ? | ? | Y | Y | ? | ? | Y | P | ? | ? | ? | Y | ? | ? | P | P |
| Excel + VBA | P | P | P | Y | Y | Y | P | P | P | P | P | P | P | P | P | P | P | P | P | Y | P | P | P | P |
| @RISK / DTS | P | P | Y | Y | Y | Y | P | P | P | P | P | ? | ? | ? | Y | P | ? | ? | P | Y | ? | ? | Y | ? |
| Crystal Ball | P | P | Y | P | Y | P | P | P | P | P | P | ? | ? | ? | Y | P | ? | ? | P | P | ? | ? | Y | P |
| Simul8 | P | ? | P | ? | P | Y | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | ? |
| AnyLogic | ? | ? | P | ? | P | P | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| Arena | P | ? | P | ? | ? | ? | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| Amua | Y | Y | Y | Y | Y | Y | Y | Y | ? | ? | Y | Y | N | ? | ? | Y | P | ? | ? | ? | ? | ? | P | Y |
| OpenMarkov | Y | ? | P | ? | ? | ? | Y | Y | ? | ? | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| SilverDecisions | Y | P | Y | ? | Y | ? | P | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | ? | ? | ? |
| hēRo3 | P | ? | Y | Y | Y | Y | Y | P | ? | ? | P | P | ? | ? | ? | ? | ? | ? | ? | Y | ? | ? | ? | ? |
| BaseCase | ? | ? | P | ? | ? | ? | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | ? | ? | ? |
| heemod | Y | Y | Y | ? | ? | ? | Y | Y | ? | ? | Y | P | ? | ? | ? | Y | ? | ? | P | ? | ? | ? | ? | Y |
| hesim | P | Y | ? | ? | ? | ? | Y | Y | Y | ? | Y | ? | ? | ? | ? | Y | ? | ? | ? | ? | ? | ? | ? | ? |
| dampack | Y | Y | Y | P | Y | ? | Y | Y | Y | Y | Y | Y | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| BCEA / BCEAweb | Y | Y | N | ? | ? | ? | Y | Y | Y | P | Y | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | P | ? |
| voi | N | N | N | N | N | N | N | N | N | N | Y | Y | Y | Y | N | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| survHE | N | N | N | N | N | N | P | N | N | N | N | N | N | N | N | P | N | N | N | N | N | N | ? | ? |
| flexsurv (+cure) | N | N | N | N | N | N | P | N | N | N | N | N | N | N | N | P | N | N | N | N | N | N | ? | ? |
| rdecision | P | ? | Y | Y | ? | ? | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| WARDEN | P | ? | P | ? | ? | Y | Y | Y | ? | ? | Y | ? | ? | ? | P | P | ? | ? | ? | ? | ? | ? | P | Y |
| simmer | P | ? | ? | ? | ? | ? | P | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| SAVI | ? | Y | N | N | N | N | Y | Y | ? | ? | Y | Y | ? | ? | N | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| DARTH tools | P | ? | ? | ? | ? | ? | P | Y | ? | Y | Y | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | ? | Y |
| IPDfromKM | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N | N |

Key: **ICER** ICERs with dominance, extended dominance and efficiency frontier; **NMB** Net monetary / net health benefit; **DSA** One-way DSA and tornado diagram; **Thr** Threshold analysis; **2W** Two-way sensitivity analysis; **Scn** Scenario analysis; **PSA** PSA with cost-effectiveness plane; **CEAC** Cost-effectiveness acceptability curve (CEAC); **CEAF** Cost-effectiveness acceptability frontier (CEAF); **ELC** Expected loss curves; **EVPI** EVPI; **EVPPI** EVPPI; **EVSI** EVSI; **ENBS** Expected net benefit of sampling / research prioritisation; **LHS** Latin hypercube sampling; **Sub** Subgroup / heterogeneity analysis; **DCEA** Distributional cost-effectiveness analysis (equity); **Sev** NICE severity modifier / QALY shortfall; **Shr** Budget impact with market shares and uptake; **VBP** Value-based pricing / price threshold (headroom); **MCDA** Multi-criteria decision analysis; **Trial** Trial-based CEA (bootstrapping or regression); **Conv** PSA convergence checks; **Verif** Built-in model verification / validation checks.

### D. Outputs and reporting

| Tool | Plot | Rep | XLS | PPT | Code | Chk | STab | Plain | Diag |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| TreeAge Pro | Y | Y | Y | P | P | ? | ? | ? | Y |
| Excel + VBA | P | P | Y | P | P | P | P | P | P |
| @RISK / DTS | P | Y | Y | Y | P | ? | ? | ? | Y |
| Crystal Ball | P | P | Y | ? | P | ? | ? | ? | ? |
| Simul8 | ? | ? | Y | ? | ? | ? | ? | ? | Y |
| AnyLogic | P | ? | P | ? | P | ? | ? | ? | Y |
| Arena | ? | ? | ? | ? | ? | ? | ? | ? | Y |
| Amua | Y | Y | ? | ? | Y | ? | ? | ? | Y |
| OpenMarkov | Y | ? | ? | ? | ? | ? | ? | ? | Y |
| SilverDecisions | P | ? | P | ? | ? | ? | ? | ? | Y |
| hēRo3 | ? | P | P | ? | ? | ? | ? | ? | ? |
| BaseCase | ? | ? | ? | ? | ? | ? | ? | ? | ? |
| heemod | Y | ? | ? | ? | Y | ? | ? | ? | Y |
| hesim | Y | ? | ? | ? | Y | ? | ? | ? | ? |
| dampack | Y | ? | ? | ? | Y | ? | ? | ? | N |
| BCEA / BCEAweb | Y | Y | ? | ? | Y | ? | ? | ? | N |
| voi | Y | ? | ? | ? | Y | ? | ? | ? | N |
| survHE | P | ? | Y | ? | Y | ? | ? | ? | ? |
| flexsurv (+cure) | P | ? | ? | ? | Y | ? | ? | ? | ? |
| rdecision | P | ? | ? | ? | Y | ? | ? | ? | Y |
| WARDEN | P | ? | ? | ? | Y | ? | ? | ? | ? |
| simmer | P | ? | ? | ? | Y | ? | ? | ? | ? |
| SAVI | Y | Y | P | ? | ? | ? | ? | ? | N |
| DARTH tools | Y | ? | ? | ? | Y | ? | ? | ? | ? |
| IPDfromKM | P | ? | ? | ? | Y | ? | ? | ? | N |

Key: **Plot** Standard plots (trace, tornado, CE plane, CEAC, EVPPI); **Rep** Automatic reports (HTML, Word or PDF); **XLS** Export to Excel; **PPT** Export to PowerPoint; **Code** Export of reproducible code or a stand-alone model; **Chk** Reporting checklists (CHEERS 2022, Philips, AdViSHE); **STab** Submission-style results tables (e.g. NICE template); **Plain** Plain-language summaries; **Diag** Model diagrams.

### E. Interface and practicalities

| Tool | GUI | Scr | Web | OS | OSS | Free | Shar | Undo | Imp | XVal | Docs | Tch | Lang | Par | HTA |
|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|
| TreeAge Pro | Y | Y | P | P | N | N | Y | Y | P | Y | Y | Y | ? | Y | Y |
| Excel + VBA | Y | Y | P | P | N | N | Y | Y | Y | Y | Y | Y | Y | Y | Y |
| @RISK / DTS | Y | Y | N | P | N | N | ? | P | ? | ? | Y | Y | P | Y | ? |
| Crystal Ball | Y | Y | ? | P | N | N | ? | P | ? | ? | Y | ? | ? | Y | ? |
| Simul8 | Y | Y | Y | P | N | N | Y | Y | Y | ? | Y | Y | ? | Y | P |
| AnyLogic | Y | Y | P | Y | N | P | Y | Y | Y | ? | Y | Y | ? | Y | ? |
| Arena | Y | ? | ? | P | N | P | ? | ? | ? | Y | ? | Y | ? | ? | ? |
| Amua | Y | Y | N | Y | Y | Y | ? | Y | P | ? | Y | Y | Y | Y | ? |
| OpenMarkov | Y | ? | N | Y | P | Y | ? | ? | ? | ? | Y | P | ? | ? | ? |
| SilverDecisions | Y | P | Y | Y | Y | Y | P | Y | P | ? | Y | Y | Y | ? | ? |
| hēRo3 | Y | P | Y | Y | P | N | Y | ? | ? | ? | P | ? | ? | P | P |
| BaseCase | Y | P | Y | Y | N | N | Y | Y | P | ? | ? | ? | P | ? | ? |
| heemod | N | Y | P | Y | Y | Y | ? | ? | Y | Y | Y | Y | ? | Y | Y |
| hesim | N | Y | P | Y | Y | Y | ? | ? | ? | ? | Y | P | ? | ? | Y |
| dampack | N | Y | P | Y | Y | Y | ? | ? | ? | ? | Y | P | ? | ? | Y |
| BCEA / BCEAweb | Y | Y | Y | Y | Y | Y | ? | ? | Y | ? | Y | Y | ? | ? | Y |
| voi | N | Y | P | Y | Y | Y | ? | ? | ? | ? | Y | Y | ? | ? | P |
| survHE | N | Y | P | Y | Y | Y | ? | ? | ? | ? | Y | P | ? | ? | Y |
| flexsurv (+cure) | N | Y | P | Y | Y | Y | ? | ? | ? | ? | Y | ? | ? | ? | Y |
| rdecision | N | Y | P | Y | Y | Y | ? | ? | ? | P | Y | Y | ? | ? | P |
| WARDEN | N | Y | P | Y | Y | Y | ? | ? | ? | P | Y | P | ? | Y | P |
| simmer | N | Y | P | Y | Y | Y | ? | ? | ? | ? | Y | Y | ? | P | Y |
| SAVI | Y | P | Y | Y | Y | Y | ? | ? | Y | ? | Y | ? | ? | ? | ? |
| DARTH tools | N | Y | P | Y | Y | Y | ? | ? | ? | ? | Y | Y | ? | ? | P |
| IPDfromKM | Y | Y | Y | Y | Y | Y | ? | ? | Y | P | Y | ? | ? | ? | ? |

Key: **GUI** Graphical no-code interface; **Scr** Scripting / programming interface; **Web** Runs in a web browser; **OS** Runs on Windows, macOS and Linux; **OSS** Open source; **Free** Free of charge (licence and price in note); **Shar** Collaboration / cloud sharing; **Undo** Undo, version history or model comparison; **Imp** Import of models or inputs from other tools or files; **XVal** Published cross-validation against other tools; **Docs** Documentation and tutorials; **Tch** Teaching features or materials; **Lang** Interface languages other than English; **Par** Parallel computing; **HTA** Known acceptance by HTA agencies.

### Summary counts

Counts over the 88 features. They show how much was documented and found, not quality: analysis-only packages (dampack, BCEA, voi, SAVI) and estimation packages (survHE, flexsurv, IPDfromKM) have many design-based `No` marks because they are meant to be combined with a modelling tool, and general-purpose platforms have many `Partial` marks because almost anything can be programmed in them.

| Tool | Yes | Partial | No | Not verified |
|---|--:|--:|--:|--:|
| TreeAge Pro | 48 | 13 | 3 | 24 |
| Excel + VBA | 23 | 62 | 2 | 1 |
| @RISK / DTS | 28 | 34 | 3 | 23 |
| Crystal Ball | 20 | 39 | 2 | 27 |
| Simul8 | 22 | 13 | 2 | 51 |
| AnyLogic | 23 | 17 | 1 | 47 |
| Arena | 6 | 8 | 1 | 73 |
| Amua | 45 | 5 | 4 | 34 |
| OpenMarkov | 19 | 3 | 1 | 65 |
| SilverDecisions | 20 | 9 | 0 | 59 |
| hēRo3 | 13 | 25 | 1 | 49 |
| BaseCase | 6 | 8 | 2 | 72 |
| heemod | 40 | 11 | 1 | 36 |
| hesim | 32 | 6 | 1 | 49 |
| dampack | 28 | 3 | 15 | 42 |
| BCEA / BCEAweb | 21 | 3 | 40 | 24 |
| voi | 13 | 2 | 52 | 21 |
| survHE | 11 | 7 | 48 | 22 |
| flexsurv (+cure) | 10 | 7 | 53 | 18 |
| rdecision | 22 | 6 | 2 | 58 |
| WARDEN | 22 | 16 | 1 | 49 |
| simmer | 11 | 8 | 5 | 64 |
| SAVI | 15 | 2 | 45 | 26 |
| DARTH tools | 23 | 6 | 1 | 58 |
| IPDfromKM | 11 | 2 | 63 | 12 |

## 4. Caveats

**Hard to establish.**

- Arena: Rockwell's pages and manuals refused automated access, so most Arena cells are `Not verified`; its distributions, scripting and input-analysis tools could not be checked.
- hēRo3: the user guide is behind a browser check and login. Analyses that hēRomod runs as named platform analyses (`run_hero_dsa`, `run_hero_psa`, `run_hero_twsa`, `run_hero_threshold`, `run_hero_scen`, `run_hero_vbp`) are `Yes`; other engine functions (correlation, EVPPI, survival utilities in herosurv) are `Partial` because it was not possible to check whether the web interface exposes them.
- BaseCase: its public material is marketing; model-building claims for the Data Studio add-on (Markov chains, DES, PSA, MCDA with R scripts) come from a 2019 announcement and are `Partial`.
- TreeAge Pro: the help site is large and was searched by topic. Features not found (CEAF, EVSI, a scenario manager, interface languages) are `Not verified`, not absent; truncation and PowerPoint output are `Partial` because only workarounds were found. Its 2026 releases added survival fitting to K-M tables, Markov calibration, Latin hypercube sampling and correlated inputs, so older reviews understate it.
- SAVI: the app page lists its outputs; CEAF and EVSI were not mentioned and are `Not verified`.
- OpenMarkov: the 0.4.0 tutorial covers CEA, PSA, CEAC and EVPI; the deterministic sensitivity-analysis plug-in was not examined in detail.
- Excel price: Microsoft's product page refused automated access, so the licence note gives no figure.
- Crystal Ball: feature details were read in the 11.1.2 User's Guide (2011); the 11.1.3 documentation index (2025) is current and may add features.

**Where tools differ in how they implement a feature.**

- EVPPI: nested two-loop Monte Carlo (TreeAge); regression metamodels (GAM, Gaussian process, INLA-SPDE, BART, MARS) in voi, BCEA, SAVI and dampack (GAM or polynomial); Strong and Oakley's binning method (Amua); a single-parameter GAM in hēRomod. EVSI: regression, importance sampling and moment matching (voi), a GAM-based Gaussian approximation (dampack).
- Calibration: optimisation in TreeAge (to K-M targets), heemod (Nelder-Mead, BFGS, L-BFGS-B), Excel Solver, AnyLogic (genetic or OptQuest) and the OptQuest add-ons of Simul8, Arena and Crystal Ball; approximate Bayesian computation in Amua; Bayesian calibration with IMIS in darthpack.
- Cycle corrections: half-cycle and within-cycle options (TreeAge), life-table/trapezoid versus beginning/end counting (heemod), trapezoid or Riemann sums (hesim), separate options for populations, costs and QALYs (rdecision), transitions at the beginning, middle or end of a cycle (OpenMarkov), Simpson's 1/3 rule (darthtools).
- Survival: TreeAge fits distributions (exponential, Weibull, generalised gamma and others) to K-M tables and specifies cure curves as combinations; flexsurv and survHE fit many distributions, splines and (flexsurvcure) cure models; heemod, hesim, hēRo3 and WARDEN use fits made elsewhere. "Model averaging" is user-weighted mixing in heemod and herosurv and structural PSA weights in BCEA; none of the tools was found to compute AIC/BIC-weighted survival averages automatically.
- Background mortality: built-in mortality data was found only in heemod (WHO rates, cached for high-income countries) and the hēRomod engine; elsewhere the user supplies tables (TreeAge, Excel) or expected hazards (flexsurv).
- ICERs: TreeAge, dampack, BCEA, heemod, Amua, OpenMarkov and SilverDecisions handle dominance or an efficiency frontier; hesim reports pairwise ICERs against a comparator; WARDEN reports ICERs and rdecision's vignettes compute them, but neither documents dominance or a frontier.
- PSA plots: the Excel add-ins and general simulation tools produce Monte Carlo output and generic scatter plots; a cost-effectiveness plane or CEAC has to be built from it, hence `Partial`.
- "Runs in a web browser" mixes full model building in the browser (hēRo3, SilverDecisions, Simul8 for the web, BaseCase), running or reviewing shared models (TreeAge's TPWeb, AnyLogic Cloud) and analysis-only web apps (SAVI, BCEAweb, the IPDfromKM app). For R packages, `Partial` means the user can write a Shiny app around the code.
- HTA acceptance is per agency and changes. Excel is the default almost everywhere (required by CDA-AMC and the Danish Medicines Council); TreeAge is accepted by PBAC, PHARMAC and AIFA without pre-arrangement and listed by NICE; R models are accepted by NICE, IQWiG, TLV and Zorginstituut Nederland (which lists approved packages), and by others with prior agreement. CDA-AMC states that a submitted model must run without access to a web-based platform, which matters for any browser-based tool. Zorginstituut Nederland's package list dates from a 2022 draft.
- Treatment sequences, open populations, utility norms, cost inflation and currency conversion, time-varying discount rates, severity modifiers, distributional CEA, reporting checklists, submission-style tables and plain-language summaries were rarely documented as built-in features in any tool; most cells there are `Not verified` or `Partial`.
- Dynamic transmission models are covered only for completeness (AnyLogic's system dynamics and agent-based methods are `Yes`); this comparison does not look for transmission-specific features.

## 5. Out of scope

Disease-specific and pre-specified models found during the search were not given rows:

- OCEAN (Online Cost-Effectiveness ANalysis), an R Shiny web app that runs a fixed Markov model for cervical cancer prevention (BMC Med Inform Decis Mak 2020; doi:10.1186/s12911-020-01232-9).
- The Scottish cardiovascular DES of Lin and Briggs (2025), re-implemented as a WARDEN article.
- NICE's 2025 position statement on disease-specific reference models (executable models made available to companies), which concerns such models rather than general tools.
