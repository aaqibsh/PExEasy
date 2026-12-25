# Status data part 1: commercial and GUI tools. Codes: Y, P, N, ? (Not verified).

# Shared sources
HOLLMAN = "https://doi.org/10.1007/s40273-017-0510-8"
MENN = "https://doi.org/10.2165/11313760-000000000-00000"
HTADOC = "https://dark-peak-analytics.github.io/HTA_acceptance_living_document"
TSD15 = "https://sheffield.ac.uk/nice-dsu/tsds/patient-level-simulation"
DESNETS = "https://doi.org/10.3390/math11071602"
SHINYTUT = "https://doi.org/10.12688/wellcomeopenres.15807.2"
ZIN = "https://www.zorginstituutnederland.nl/binaries/zinl/documenten/publicatie/2022/12/15/bijlage-richtlijn-kosteneffectiviteitsmodellen-in-r/Bijlage+bij+richtlijn+kosteneffectiviteitsmodellen+in+R+-+specificaties+packages+en+versies.pdf"

S = {}

# ---------------------------------------------------------------- TreeAge
TA = "https://www.treeage.com/help/Content/"
ta_whatsnew = TA + "1-Introduction-Topics/Whats-New.htm"
ta_pricing = "https://www.treeage.com/pricing/"
ta_sysreq = "https://www.treeage.com/products/system-requirements/"
ta_markov = "https://www.treeage.com/hc-features/markov/"
ta_dt = TA + "2-Build-Decision-Trees-Topics/0-Intro-Build-Decision-Trees.htm"
ta_cea = TA + "13-Cost-Effectiveness-Analysis/3-Identifying-Optimal-Strategy.htm"
ta_nmb = TA + "13-Cost-Effectiveness-Analysis/4-Net-Benefits-Calculations.htm"
ta_thr = TA + "63-Sensitivity-Analysis-on-CEA-Models/8-Threshold-analysis.htm"
ta_stab = TA + "63-Sensitivity-Analysis-on-CEA-Models/10-Sensitivity-Tables.htm"
ta_psaout = TA + "66-Probabilistic-Sensitivty-Analysis-on-CE-Models/4-PSA-Outputs.htm"
ta_evpi = TA + "66-Probabilistic-Sensitivty-Analysis-on-CE-Models/8-ExpectedVaueOfPerfectInformation.htm"
ta_distwiz = TA + "66-Probabilistic-Sensitivty-Analysis-on-CE-Models/1a-Creating-and-referencing-distributions-Wizard.htm"
ta_dist = TA + "88-Distributions-creating-editing-using/6-Distribution-formulas-2024.htm"
ta_corr = TA + "88-Distributions-creating-editing-using/8-Multinormal-Distrributions-and-Correlated-Inputs.htm"
ta_fit = TA + "89-Tables-creating-editing-using/4a-FitDistToTable.htm"
ta_psm = TA + "91-Partitioned-Survival-Analysis/0-Intro-Partitioned-Survival-Analysis.htm"
ta_psmsurv = TA + "91-Partitioned-Survival-Analysis/5-Survival-Functions.htm"
ta_comp = TA + "87b-CompoundCurves/0-CompCurves-Intro.htm"
ta_calib = TA + "97-Calibration/0-Intro-Calibration.htm"
ta_wcc = TA + "70-Markov-Model-Tools/21-Within-cycle-correction.htm"
ta_disc = TA + "70-Markov-Model-Tools/2-Discounting-Rewards.htm"
ta_tunnel = TA + "70-Markov-Model-Tools/25-Counting-time-in-state-tunnels.htm"
ta_des = TA + "92-DES/0-Intro-DES.htm"
ta_pls = TA + "40-Patient-Level-Simulation/0-Intro-Patient-Level-Simulation.htm"
ta_tpweb = TA + "67-TPWeb-and-Model-Sharing/0-Intro-TPWeb.htm"
ta_m2x = TA + "24-Markov-to-Excel/0-Intro-Markov-to-Excel.htm"
ta_excel = TA + "20-Excel-related-topics/0-Intro-Excel-Rated-Topics.htm"
ta_oi = TA + "25-Using-Object-Interface/0-Intro-Using-Object-Interface.htm"
ta_undo = TA + "7-Navigating-TreeAge-Pro/3-Tree-Diagram-Editor.htm"
ta_home = TA + "Home.htm"

S["treeage"] = {
    "A01": ("Y", ta_dt, ""),
    "A02": ("Y", ta_markov, ""),
    "A03": ("Y", ta_markov, "hazard functions for risk that changes over time"),
    "A04": ("Y", ta_tunnel, "tunnel states counted with the _tunnel keyword"),
    "A05": ("P", ta_whatsnew, "hazard/rate-to-probability conversion and hazard models (2023 R2 on); exponentiating a rate matrix not documented"),
    "A06": ("Y", ta_psm, ""),
    "A07": ("Y", ta_pricing, "Patient Simulation (microsimulation), Healthcare edition only"),
    "A08": ("Y", ta_des, ""),
    "A09": ("N", ta_des, "help states that TreeAge Pro does not directly support resource constraints and queues"),
    "A11": ("Y", ta_pricing, "Budget Impact Analysis listed (needs active maintenance)"),
    "B01": ("Y", ta_distwiz, "Distributions view and Add Distribution Wizard"),
    "B02": ("Y", ta_dist, ""), "B03": ("Y", ta_dist, ""), "B04": ("Y", ta_dist, ""),
    "B05": ("Y", ta_dist, ""), "B06": ("Y", ta_dist, ""), "B07": ("Y", ta_dist, ""),
    "B08": ("Y", ta_dist, "PERT (continuous)"), "B09": ("Y", ta_dist, ""),
    "B10": ("P", "https://treeage.zendesk.com/hc/en-us/articles/360002682794", "knowledge-base workaround caps samples with min()/max(); no built-in truncation found"),
    "B11": ("Y", ta_corr, "correlation matrix for existing distributions or MultiNormal (Cholesky)"),
    "B12": ("P", ta_dist, "TableProb (empirical) distribution; parameters can be read from SAS, Stata or R output (2023 R1)"),
    "B13": ("Y", ta_whatsnew, "tables with interpolation, out-of-range and reverse lookups"),
    "B14": ("P", ta_psmsurv, "user-supplied tables (help example uses a CDC hazard table); no built-in life-table data found"),
    "B16": ("Y", ta_fit, "fits exponential, Weibull, generalized gamma and other types to K-M tables (2026 R2); no AIC/BIC mentioned"),
    "B17": ("?", "", "only spline interpolation of tables is documented"),
    "B18": ("Y", ta_psmsurv, "mixture cure curves built from combined survival functions (specified, not fitted)"),
    "B22": ("?", "", "compound curves switch between estimates over time; waning itself not described"),
    "B23": ("Y", ta_calib, "calibration of inputs to K-M target tables with an optimization algorithm"),
    "B25": ("Y", ta_wcc, "half-cycle and within-cycle correction"),
    "B26": ("Y", ta_disc, "one rate per reward set (global discounting) or the Discount() function"),
    "C01": ("Y", ta_cea, "rankings report with absolute and extended dominance; CE graph"),
    "C02": ("Y", ta_nmb, "NMB and NHB"),
    "C03": ("Y", ta_pricing, "1-way and tornado"),
    "C04": ("Y", ta_thr, ""),
    "C05": ("Y", ta_pricing, "2-way"),
    "C06": ("P", ta_stab, "via sensitivity analysis on table columns or Scenario Export to Excel; no dedicated scenario manager found"),
    "C07": ("Y", ta_psaout, "CE and ICE scatterplots"),
    "C08": ("Y", ta_psaout, ""),
    "C09": ("?", "", "not among the PSA outputs listed"),
    "C11": ("Y", ta_evpi, ""),
    "C12": ("Y", ta_evpi, "double parameter-sampling loop (nested Monte Carlo)"),
    "C15": ("Y", ta_whatsnew, "2026 R1"),
    "C16": ("P", ta_pls, "patient characteristics in patient simulation; subgroup reporting not checked"),
    "C19": ("?", "", "budget impact feature exists (A11); market-share and uptake inputs not checked"),
    "C20": ("Y", ta_pricing, "Price Threshold Analysis (needs active maintenance)"),
    "C23": ("P", ta_pricing, "prediction intervals and simulation batches for run-to-run stability"),
    "C24": ("P", ta_pricing, "tools to review internal calculations, Markov cycle plots, model search; no automatic checks found"),
    "D01": ("Y", ta_psaout, "Markov plot, tornado, CE/ICE scatter, acceptability curve"),
    "D02": ("Y", ta_pricing, "export model results to PDF; dashboards"),
    "D03": ("Y", ta_pricing, "Excel reports; Scenario Export to Excel"),
    "D04": ("P", TA + "4-Printing-Presenting-Saving/4-Exporting-Graph-Images-from-TP.htm", "graphs and model images copied or saved as images for documents; no direct PowerPoint export found"),
    "D05": ("P", ta_m2x, "Markov cohort models convert to stand-alone Excel workbooks with live formulas"),
    "D09": ("Y", ta_pricing, "visual model editor; state transition diagrams"),
    "E01": ("Y", ta_pricing, "visual design, no coding required"),
    "E02": ("Y", ta_oi, "Object Interface (Java, VBA, C++); Python inside models"),
    "E03": ("P", ta_tpweb, "TPWeb runs shared models and analyses in a browser; building is on the desktop"),
    "E04": ("P", ta_sysreq, "Windows and macOS; Linux not listed"),
    "E05": ("N", ta_pricing, "proprietary commercial software"),
    "E06": ("N", ta_pricing, "annual US$660 academic/non-profit, US$760 commercial; perpetual US$2,050/2,300; student US$75-400"),
    "E07": ("Y", ta_tpweb, "TPWeb sharing with reviewers (limits on model size and number)"),
    "E08": ("Y", ta_undo, "undo and redo"),
    "E09": ("P", ta_excel, "inputs linked from Excel; importing other tools' models not documented"),
    "E10": ("Y", HOLLMAN, "agreement with Excel, R and MATLAB (Hollman 2017) and with Excel and Arena (Menn & Holle 2009)"),
    "E11": ("Y", ta_home, "online user guide, tutorials and example models"),
    "E12": ("Y", ta_pricing, "student coursework license; free training"),
    "E14": ("Y", ta_sysreq, "system requirements: multiple processors/cores supported"),
    "E15": ("Y", HTADOC, "NICE lists DATA/TreeAge; PBAC, PHARMAC and AIFA accept TreeAge without pre-arrangement"),
}

# ---------------------------------------------------------------- Excel
MS = "https://support.microsoft.com/en-us/office/"
xl_dt = MS + "calculate-multiple-results-by-using-a-data-table-e95e2487-6ca6-4413-ad12-77542a5ea50b"
xl_goal = MS + "use-goal-seek-to-find-the-result-you-want-by-adjusting-an-input-value-320cb99e-f4a4-417f-b1c3-4f369d6e66c7"
xl_scen = "https://support.microsoft.com/en-us/excel/switch-between-various-sets-of-values-by-using-scenarios"
xl_solver = MS + "define-and-solve-a-problem-by-using-solver-5d1a388f-079d-43ac-a7eb-f63e45925040"
xl_beta = MS + "beta-inv-function-e84cb8aa-8df0-4cf6-9892-83a341d252eb"
xl_gamma = MS + "gamma-inv-function-74991443-c2b0-4be5-aaab-1aa4d71fbb18"
xl_lnorm = MS + "lognorm-inv-function-fe79751a-f1f2-4af8-a0a1-e151b2d4f600"
xl_norm = MS + "norm-inv-function-54b30935-fee7-493c-bedb-2278a9db7e13"
xl_rand = MS + "rand-function-4cbfa695-8869-4788-8d90-021ea9f5be73"
xl_mt = "https://learn.microsoft.com/en-us/office/client-developer/excel/multithreaded-recalculation-in-excel"
xl_coauth = MS + "collaborate-on-excel-workbooks-at-the-same-time-with-co-authoring-7152aa8b-b791-414c-a3bb-3024e46fb104"
xl_vers = MS + "5c1e076f-a9c9-41b8-8ace-f77b9642e2c2"
xl_audit = MS + "display-the-relationships-between-formulas-and-cells-a59bef2b-3701-46bf-8ff1-d3518771d507"
xl_lang = MS + "language-accessory-pack-for-microsoft-365-82ee1236-0f9a-45ee-9c72-05b026ee809f"
xl_vba = "https://learn.microsoft.com/en-us/office/vba/api/overview/excel"
xl_webvba = "https://support.microsoft.com/en-us/excel/work-with-vba-macros-in-excel-for-the-web"
xl_look = "https://support.microsoft.com/office/xlookup-function-b7fd680e-6d10-43e6-84f9-88eae8bf5929"
xl_toolpak = MS + "use-the-analysis-toolpak-to-perform-complex-data-analysis-6c67ccf0-f4a9-487c-8dec-bdb5a2cefab6"
xl_import = MS + "import-or-export-text-txt-or-csv-files-5250ac4c-663c-47ce-937b-339e391393ba"
xl_m365 = "https://www.microsoft.com/en-us/microsoft-365/excel"
BRIGGS = "https://doi.org/10.17037/DATA.00002980"

S["excel"] = {
    "A01": ("P", BRIGGS, "built by hand in worksheets (textbook templates)"),
    "A02": ("P", BRIGGS, "built by hand; the usual spreadsheet model in HTA submissions"),
    "A03": ("P", BRIGGS, "time-dependent probabilities by formulas and lookups"),
    "A04": ("P", BRIGGS, "tunnel states built by hand"),
    "A05": ("P", xl_vba, "no matrix exponential function; needs VBA"),
    "A06": ("P", xl_vba, "built by hand"),
    "A07": ("P", TSD15, "patient-level simulation in Excel/VBA (NICE DSU TSD 15 example)"),
    "A08": ("P", TSD15, "DES in VBA (NICE DSU TSD 15 example)"),
    "A09": ("P", xl_vba, "custom VBA"),
    "A10": ("P", xl_vba, "custom formulas or VBA"),
    "A11": ("P", HTADOC, "built by hand; some agencies (e.g. Danish Medicines Council) require the budget impact analysis in Excel"),
    "A12": ("P", xl_vba, "built by hand"),
    "A13": ("P", xl_vba, "built by hand"),
    "B01": ("P", BRIGGS, "parameter sheets with distribution formulas built by hand"),
    "B02": ("Y", xl_norm, "NORM.INV(RAND(), ...)"),
    "B03": ("Y", xl_beta, "BETA.INV"),
    "B04": ("Y", xl_gamma, "GAMMA.INV"),
    "B05": ("Y", xl_lnorm, "LOGNORM.INV"),
    "B06": ("Y", xl_rand, "RAND()"),
    "B07": ("P", xl_rand, "formula from RAND(); no built-in function"),
    "B08": ("P", xl_beta, "via BETA.INV with PERT parameters"),
    "B09": ("P", xl_gamma, "normalized GAMMA.INV draws"),
    "B10": ("P", xl_norm, "inverse-CDF formulas on a restricted range"),
    "B11": ("P", xl_vba, "Cholesky decomposition in formulas or VBA"),
    "B12": ("P", xl_import, "sample sets pasted or imported into sheets"),
    "B13": ("Y", xl_look, "XLOOKUP, VLOOKUP, INDEX/MATCH"),
    "B14": ("P", xl_look, "user-supplied life tables with lookups; no built-in data"),
    "B15": ("P", xl_look, "user-supplied norms with lookups"),
    "B16": ("P", xl_solver, "maximum likelihood with Solver, by hand"),
    "B17": ("P", xl_solver, "by hand"),
    "B18": ("P", xl_solver, "by hand"),
    "B19": ("P", xl_vba, "by hand"),
    "B21": ("P", xl_vba, "algorithm can be programmed in VBA; not built in"),
    "B22": ("P", xl_vba, "by hand"),
    "B23": ("Y", xl_solver, "Solver (optimization); Bayesian calibration needs VBA"),
    "B24": ("P", xl_vba, "indices and exchange rates in sheets"),
    "B25": ("P", BRIGGS, "by hand"),
    "B26": ("P", BRIGGS, "by hand"),
    "B27": ("P", BRIGGS, "by hand"),
    "C01": ("P", BRIGGS, "by hand (textbook exercises)"),
    "C02": ("P", BRIGGS, "by hand"),
    "C03": ("P", xl_dt, "one-variable data tables; tornado chart built by hand"),
    "C04": ("Y", xl_goal, "Goal Seek"),
    "C05": ("Y", xl_dt, "two-variable data tables"),
    "C06": ("Y", xl_scen, "Scenario Manager"),
    "C07": ("P", BRIGGS, "VBA or data-table loops and scatter charts (textbook exercises)"),
    "C08": ("P", BRIGGS, "by hand"),
    "C09": ("P", BRIGGS, "by hand (textbook exercise 6.6)"),
    "C10": ("P", xl_vba, "by hand"),
    "C11": ("P", BRIGGS, "by hand"),
    "C12": ("P", xl_vba, "nested VBA loops (slow) or external tools such as SAVI"),
    "C13": ("P", xl_vba, "by hand"),
    "C14": ("P", xl_vba, "by hand"),
    "C15": ("P", xl_vba, "VBA"),
    "C16": ("P", xl_vba, "by hand"),
    "C17": ("P", xl_vba, "by hand"),
    "C18": ("P", xl_vba, "by hand"),
    "C19": ("P", HTADOC, "budget impact sheets built by hand"),
    "C20": ("Y", xl_goal, "Goal Seek on price"),
    "C21": ("P", xl_vba, "by hand"),
    "C22": ("P", xl_toolpak, "Analysis ToolPak regression; bootstrapping needs VBA"),
    "C23": ("P", xl_vba, "by hand"),
    "C24": ("P", xl_audit, "generic formula auditing (trace precedents, error checking); no health-economic checks"),
    "D01": ("P", xl_vba, "charts built by hand"),
    "D02": ("P", xl_vba, "by hand or VBA"),
    "D03": ("Y", xl_vba, "native format"),
    "D04": ("P", xl_vba, "copy and paste or VBA automation"),
    "D05": ("P", xl_vba, "the workbook is the stand-alone model; no export to code"),
    "D06": ("P", xl_vba, "checklist sheets made by hand"),
    "D07": ("P", xl_vba, "by hand"),
    "D08": ("P", xl_vba, "by hand"),
    "D09": ("P", xl_vba, "shapes drawn by hand"),
    "E01": ("Y", xl_dt, "spreadsheet formulas and What-If Analysis without code"),
    "E02": ("Y", xl_vba, "VBA; also Office Scripts and Python in Excel"),
    "E03": ("P", xl_webvba, "Excel for the web edits workbooks but cannot run VBA macros"),
    "E04": ("P", xl_coauth, "Windows and macOS desktop; other systems only through Excel for the web"),
    "E05": ("N", xl_m365, "proprietary"),
    "E06": ("N", xl_m365, "commercial license; price varies by plan and region"),
    "E07": ("Y", xl_coauth, "co-authoring in OneDrive or SharePoint"),
    "E08": ("Y", xl_vers, "undo; version history for files in OneDrive or SharePoint"),
    "E09": ("Y", xl_import, "imports CSV, text and other data formats"),
    "E10": ("Y", HOLLMAN, "agreement with TreeAge (Hollman 2017; Menn & Holle 2009)"),
    "E11": ("Y", xl_vba, "vendor documentation; health-economics textbooks"),
    "E12": ("Y", BRIGGS, "exercise templates for Briggs, Claxton & Sculpher's textbook"),
    "E13": ("Y", xl_lang, "language accessory packs"),
    "E14": ("Y", xl_mt, "multithreaded recalculation"),
    "E15": ("Y", HTADOC, "accepted by NICE; required by CDA-AMC, the Danish Medicines Council and (for medicines) HAS; preferred by NCPE; accepted without pre-arrangement by PBAC"),
}

# ---------------------------------------------------------------- @RISK / DecisionTools Suite
RK = "https://help-risk.lumivero.com/v8/en/@RISK/"
rk_shop = "https://shop.lumivero.com/risk-and-decision/at-risk"
dts_shop = "https://shop.lumivero.com/risk-and-decision/decisiontools-suite"
rk_prod = "https://lumivero.com/products/atrisk/"
rk_samp = RK + "2-Simulation/1-Settings/Sampling-Settings.htm"
rk_sens = RK + "Analysis/Sensitivity-Analysis.htm"
rk_asa = RK + "2-Simulation/2-Simulate/Advanced-Sensitivity-Analysis.htm"
rk_goal = RK + "2-Simulation/2-Simulate/Goal-Seek-Simulations.htm"
rk_dist = RK + "Function/Distribution-Functions.htm"
rk_fn = RK + "Function/1-Distribution/"
rk_es = "https://help-risk.lumivero.com/v8_2/es/@RISK/2-Simulation/2-Simulate/Goal-Seek-Simulations.htm"

_built = "built in Excel worksheets; @RISK adds the simulation"
S["atrisk"] = {
    "A01": ("Y", dts_shop, "with PrecisionTree (DecisionTools Suite), not @RISK alone"),
    **{k: ("P", rk_prod, _built) for k in ["A02", "A03", "A04", "A05", "A06", "A07", "A08", "A10", "A11", "A12", "A13"]},
    "B01": ("Y", rk_dist, "distribution functions entered in cells"),
    "B02": ("Y", rk_dist, "RiskNormal"),
    "B03": ("Y", rk_fn + "RiskBeta.htm", "RiskBeta"),
    "B04": ("Y", rk_dist, "RiskGamma"),
    "B05": ("Y", rk_fn + "RiskLognorm.htm", "RiskLognorm"),
    "B06": ("Y", rk_dist, "RiskUniform"),
    "B07": ("Y", rk_fn + "RiskTriang.htm", "RiskTriang"),
    "B08": ("Y", rk_fn + "RiskPert.htm", "RiskPert"),
    "B09": ("?", "", "no RiskDirichlet function found"),
    "B10": ("Y", rk_dist, "RiskTruncate property functions"),
    "B11": ("Y", rk_dist, "RiskCorrmat and RiskCopula"),
    "B12": ("P", rk_dist, "empirical distributions (e.g. RiskDiscrete, RiskCumul, RiskGeneral)"),
    "B13": ("Y", xl_look, "Excel lookup functions"),
    "B14": ("P", xl_look, "user-supplied tables (Excel)"),
    "B15": ("P", xl_look, "user-supplied tables (Excel)"),
    "B16": ("?", "", "distribution fitting (RiskFit) found; fitting censored survival data not documented"),
    "B22": ("P", rk_prod, "Excel formulas"),
    "B23": ("P", rk_shop, "RISKOptimizer (Industrial) for optimization"),
    "B24": ("P", rk_prod, "Excel formulas"),
    "B25": ("P", rk_prod, "Excel formulas"),
    "B26": ("P", rk_prod, "Excel formulas"),
    "B27": ("P", rk_prod, "Excel formulas"),
    "C01": ("P", rk_prod, "Excel formulas"),
    "C02": ("P", rk_prod, "Excel formulas"),
    "C03": ("Y", rk_asa, "Advanced Sensitivity Analysis; tornado and spider graphs"),
    "C04": ("Y", rk_goal, "Goal Seek on a simulated statistic"),
    "C05": ("Y", rk_shop, "multi-way analysis (unlimited in Industrial)"),
    "C06": ("Y", rk_shop, "scenario analysis"),
    "C07": ("P", rk_prod, "Monte Carlo simulation and scatter plots; CE plane built by the user"),
    "C08": ("P", rk_prod, "built from simulation output"),
    "C09": ("P", rk_prod, "built from simulation output"),
    "C10": ("P", rk_prod, "built from simulation output"),
    "C11": ("P", rk_prod, "built from simulation output"),
    "C15": ("Y", rk_samp, "Latin Hypercube is the default"),
    "C16": ("P", rk_prod, "Excel formulas"),
    "C19": ("P", rk_prod, "Excel formulas"),
    "C20": ("Y", rk_goal, "Goal Seek on price"),
    "C23": ("Y", rk_dist, "RiskConvergence; convergence monitoring"),
    "D01": ("P", rk_sens, "tornado, spider, scatter and histograms; CE plane and CEAC built by the user"),
    "D02": ("Y", rk_shop, "one-click export to Word"),
    "D03": ("Y", rk_shop, "one-click export to Excel"),
    "D04": ("Y", rk_shop, "one-click export to PowerPoint"),
    "D05": ("P", rk_prod, "the workbook (needs @RISK to simulate)"),
    "D09": ("Y", dts_shop, "decision-tree diagrams with PrecisionTree (Suite)"),
    "E01": ("Y", rk_prod, "Excel ribbon, dialogs and graphs"),
    "E02": ("Y", rk_shop, "Excel Developer Kit (XDK); Excel VBA"),
    "E03": ("N", rk_prod, "product FAQ: not compatible with Excel for the web"),
    "E04": ("P", rk_prod, "Windows only"),
    "E05": ("N", rk_shop, "proprietary"),
    "E06": ("N", rk_shop, "@RISK US$2,900-3,500 a year; DecisionTools Suite US$3,680-4,790 a year; student Suite US$115 a year"),
    "E08": ("P", xl_vers, "Excel undo and version history"),
    "E11": ("Y", rk_dist, "online help"),
    "E12": ("Y", dts_shop, "student license"),
    "E13": ("P", rk_es, "help available in Spanish; interface languages not checked"),
    "E14": ("Y", rk_shop, "multi-core and multiple-CPU simulation (Industrial)"),
    "E15": ("?", "", "Excel models are standard; agencies' position on add-in-dependent models not documented"),
}

# ---------------------------------------------------------------- Crystal Ball
cb_user = "https://docs.oracle.com/cd/E36352_01/epm.1112/cb_user.pdf"
cb_index = "https://docs.oracle.com/cd/F54702_01/index.htm"
_cbbuilt = "built in Excel worksheets; Crystal Ball adds the simulation"
S["crystal"] = {
    **{k: ("P", cb_user, _cbbuilt) for k in ["A01", "A02", "A03", "A04", "A05", "A06", "A07", "A08", "A10", "A11", "A12", "A13"]},
    "B01": ("Y", cb_user, "assumption cells with distributions"),
    "B02": ("Y", cb_user, ""), "B03": ("Y", cb_user, ""), "B04": ("Y", cb_user, ""),
    "B05": ("Y", cb_user, ""), "B06": ("Y", cb_user, ""), "B07": ("Y", cb_user, ""),
    "B08": ("Y", cb_user, "BetaPERT"),
    "B09": ("?", "", "not in the distribution gallery"),
    "B10": ("Y", cb_user, "truncating distributions"),
    "B11": ("Y", cb_user, "correlations between assumptions; Correlation Matrix tool"),
    "B12": ("P", cb_user, "Custom distribution can load data"),
    "B13": ("Y", xl_look, "Excel lookup functions"),
    "B14": ("P", xl_look, "user-supplied tables (Excel)"),
    "B15": ("P", xl_look, "user-supplied tables (Excel)"),
    "B16": ("?", "", "Batch Fit fits distributions to data; censored survival data not documented"),
    "B22": ("P", cb_user, "Excel formulas"),
    "B23": ("P", cb_user, "OptQuest optimization (Decision Optimizer)"),
    "B24": ("P", cb_user, "Excel formulas"), "B25": ("P", cb_user, "Excel formulas"),
    "B26": ("P", cb_user, "Excel formulas"), "B27": ("P", cb_user, "Excel formulas"),
    "C01": ("P", cb_user, "Excel formulas"), "C02": ("P", cb_user, "Excel formulas"),
    "C03": ("Y", cb_user, "Tornado Chart tool (one input at a time)"),
    "C04": ("P", xl_goal, "Excel Goal Seek"),
    "C05": ("Y", cb_user, "Decision Table tool (two decision variables)"),
    "C06": ("P", cb_user, "Scenario Analysis tool (input values behind output ranges); Excel Scenario Manager"),
    "C07": ("P", cb_user, "Monte Carlo with forecast, overlay and scatter charts; CE plane built by the user"),
    "C08": ("P", cb_user, "built from forecasts"), "C09": ("P", cb_user, "built from forecasts"),
    "C10": ("P", cb_user, "built from forecasts"), "C11": ("P", cb_user, "built from forecasts"),
    "C15": ("Y", cb_user, "Latin Hypercube sampling option"),
    "C16": ("P", cb_user, "Excel formulas"), "C19": ("P", cb_user, "Excel formulas"),
    "C20": ("P", xl_goal, "Excel Goal Seek"),
    "C23": ("Y", cb_user, "Precision Control"),
    "C24": ("P", cb_user, "cell error checking"),
    "D01": ("P", cb_user, "forecast, sensitivity, overlay and scatter charts; CEAC built by the user"),
    "D02": ("P", cb_user, "Create Report writes reports to Excel"),
    "D03": ("Y", cb_user, "Extract Data and reports in Excel"),
    "D05": ("P", cb_user, "the workbook (needs Crystal Ball to simulate)"),
    "E01": ("Y", cb_user, "Excel menus and dialogs"),
    "E02": ("Y", cb_user, "Crystal Ball Developer Kit; user-defined macros"),
    "E03": ("?", "", "browser use not documented"),
    "E04": ("P", cb_user, "Windows only"),
    "E05": ("N", cb_index, "proprietary"),
    "E06": ("N", cb_index, "commercial; price on request"),
    "E08": ("P", xl_vers, "Excel undo and version history"),
    "E11": ("Y", cb_index, "User's Guide and reference guides"),
    "E14": ("Y", cb_user, "multiple processors and multi-threading sections"),
    "E15": ("?", "", "Excel models are standard; agencies' position on add-in-dependent models not documented"),
}

# ---------------------------------------------------------------- Simul8
SH = "https://support.minitab.com/en-us/simul8/help-and-how-to/"
s8_shop = "https://www.simul8.com/shop/"
s8_req = "https://www.simul8.com/software/system-requirements"
s8_dist = SH + "build-a-simulation/distributions/distributions/"
s8_bound = SH + "build-a-simulation/distributions/bounded-distribution/"
s8_ext = SH + "build-a-simulation/distributions/external-distributions/"
s8_trials = SH + "simulation-key-concepts/trials/"
s8_com = SH + "advanced/integrations/simul8-com/vba-and-simul8-com/"
s8_xl = SH + "advanced/integrations/spreadsheets/excel-connections/"
s8_exp = SH + "build-a-simulation/experiment-builder/"
s8_scen = SH + "results-and-validation/scenario-manager/"

S["simul8"] = {
    "A01": ("?", "", "no decision-tree feature documented; probabilistic routing possible"),
    "A07": ("P", TSD15, "patient-level simulation built on the DES engine (NICE DSU TSD 15 Simul8 example)"),
    "A08": ("Y", TSD15, "NICE DSU TSD 15 Simul8 DES example; GUI flow graph (Yago & Díez 2023)"),
    "A09": ("Y", s8_scen, "resources and queues are core objects"),
    "A13": ("Y", s8_ext, "entities arrive through Start Points"),
    "B01": ("P", s8_dist, "distributions attached to objects; parameter uncertainty for PSA set up by the user"),
    "B02": ("Y", s8_dist, ""), "B03": ("Y", s8_dist, ""), "B04": ("Y", s8_dist, ""),
    "B05": ("Y", s8_dist, ""), "B06": ("Y", s8_dist, ""), "B07": ("Y", s8_dist, ""),
    "B08": ("?", "", "not in the distribution list"),
    "B09": ("?", "", "not in the distribution list"),
    "B10": ("Y", s8_bound, "bounded distributions"),
    "B12": ("P", s8_ext, "external distributions draw values from Excel"),
    "B13": ("P", s8_xl, "data held in Simul8 spreadsheets or Excel"),
    "B23": ("P", s8_shop, "OptQuest integration (bought separately)"),
    "B26": ("P", DESNETS, "payoffs and discounting coded by the modeler"),
    "C01": ("P", DESNETS, "payoffs and ICERs coded by the modeler"),
    "C03": ("P", s8_exp, "Experiment Builder runs parameter changes; no tornado"),
    "C05": ("P", s8_exp, "Experiment Builder"),
    "C06": ("Y", s8_exp, "Experiment Builder (replaced the Scenario Manager)"),
    "C07": ("P", s8_trials, "trials of runs; parameter sampling for PSA coded by the user"),
    "C23": ("P", s8_trials, "trials report confidence intervals (stochastic uncertainty)"),
    "D03": ("Y", s8_xl, "Set in Excel; Excel connections"),
    "D09": ("Y", DESNETS, "models are drawn as flow graphs"),
    "E01": ("Y", DESNETS, "GUI flow graph"),
    "E02": ("Y", s8_com, "Visual Logic; COM automation from VBA or Python"),
    "E03": ("Y", s8_req, "Simul8 for the web: build, run and share in a browser"),
    "E04": ("P", s8_req, "Windows desktop; macOS and others through Simul8 for the web"),
    "E05": ("N", s8_shop, "proprietary"),
    "E06": ("N", s8_shop, "subscription plans; price on request; education pricing"),
    "E07": ("Y", s8_shop, "share simulations; version control and audit logs (Business plan); Decision Cloud"),
    "E08": ("Y", s8_shop, "version control (Business plan)"),
    "E09": ("Y", s8_shop, "import from Visio, BPMN and Minitab Workspace (Business plan)"),
    "E11": ("Y", s8_trials, "online help"),
    "E12": ("Y", s8_shop, "education pricing and resources"),
    "E14": ("Y", s8_shop, "multi-core and parallel processing (Twin plan)"),
    "E15": ("P", TSD15, "NICE DSU TSD 15 includes a Simul8 example; agencies usually need prior agreement for other software"),
}

# ---------------------------------------------------------------- AnyLogic
AL = "https://anylogic.help/anylogic/"
al_dist = AL + "stochastic/probability-distributions.html"
al_ed = AL + "ui/editions.html"
al_sens = AL + "experiments/sensitivity-analysis-experiment.html"
al_req = AL + "ui/system-requirements.html"
al_cal = AL + "experiments/calibration.html"
al_mc = AL + "experiments/monte-carlo-experiment.html"
al_pv = AL + "experiments/parameter-variation.html"
al_sd = AL + "system-dynamics/index.html"
al_npv = AL + "system-dynamics/npv.html"
al_rn = AL + "introduction/release-notes.html"

S["anylogic"] = {
    "A01": ("?", "", "no decision-tree feature documented"),
    "A02": ("P", al_sd, "aggregate stock-and-flow (system dynamics) cohorts"),
    "A03": ("P", al_sd, "time-varying flows in system dynamics"),
    "A05": ("P", al_sd, "continuous-time flows (system dynamics); no Markov rate-matrix tool"),
    "A07": ("Y", al_ed, "agent-based models with statecharts"),
    "A08": ("Y", al_ed, "Process Modeling Library"),
    "A09": ("Y", al_ed, "Process Modeling Library (resources, queues)"),
    "A10": ("Y", al_sd, "system dynamics and agent-based methods, used for transmission models"),
    "A13": ("P", al_ed, "agent populations can grow and shrink"),
    "B01": ("P", al_pv, "parameters varied in experiments; Monte Carlo experiment for stochastic parameters"),
    "B02": ("Y", al_dist, ""), "B03": ("Y", al_dist, ""), "B04": ("Y", al_dist, ""),
    "B05": ("Y", al_dist, ""), "B06": ("Y", al_dist, ""), "B07": ("Y", al_dist, ""),
    "B08": ("Y", al_dist, "pert"),
    "B09": ("?", "", "not in the distribution list"),
    "B10": ("Y", al_dist, "truncated normal, beta, gamma, triangular and others"),
    "B12": ("P", al_dist, "custom (empirical) distribution"),
    "B13": ("P", al_ed, "built-in database; Excel and text files"),
    "B23": ("Y", al_cal, "calibration experiment (genetic or OptQuest optimizer)"),
    "B26": ("P", al_npv, "npv() system-dynamics function; cost and QALY discounting coded by the user"),
    "C03": ("P", al_sens, "one-parameter sensitivity experiment; no tornado"),
    "C05": ("P", al_pv, "parameter variation over several parameters"),
    "C06": ("P", al_pv, "parameter variation and multiple experiments"),
    "C07": ("P", al_mc, "Monte Carlo experiment (histograms); CE plane built by the user"),
    "D01": ("P", al_ed, "business graphics; health-economic plots built by the user"),
    "D03": ("P", al_ed, "integration with Excel files"),
    "D05": ("P", al_ed, "export to stand-alone Java applications"),
    "D09": ("Y", al_ed, "visual notation (statecharts, process flowcharts, stock-and-flow diagrams)"),
    "E01": ("Y", al_ed, "visual notation for model development"),
    "E02": ("Y", al_ed, "Java code"),
    "E03": ("P", al_dist, "models run in AnyLogic Cloud in a browser; building on the desktop"),
    "E04": ("Y", al_req, "Windows, macOS, Ubuntu Linux"),
    "E05": ("N", al_ed, "proprietary"),
    "E06": ("P", al_ed, "free Personal Learning Edition for education only; paid Researcher and Professional editions"),
    "E07": ("Y", al_ed, "teamwork through Git (Researcher, Professional) and SVN (Professional) integration"),
    "E08": ("Y", al_ed, "undo and redo; Git or SVN integration in paid editions"),
    "E09": ("Y", al_ed, "databases, Excel and text files; CAD import"),
    "E11": ("Y", al_rn, "help, demo models and tutorials"),
    "E12": ("Y", al_ed, "Personal Learning Edition for education"),
    "E14": ("Y", al_sens, "experiments run iterations in parallel on available cores"),
}

# ---------------------------------------------------------------- Arena
ar_req = "https://www.rockwellautomation.com/en-ca/products/software/arena-simulation/support/system-requirements.html"
ar_acad = "https://www.rockwellautomation.com/en-ca/products/software/arena-simulation/academic.html"
S["arena"] = {
    "A01": ("?", "", "no decision-tree feature documented"),
    "A02": ("P", MENN, "a Markov model was implemented as a simulation in Arena"),
    "A07": ("P", MENN, "patient-level Monte Carlo simulation"),
    "A08": ("Y", DESNETS, "DES from GUI building blocks"),
    "A09": ("Y", DESNETS, "queues and resources (production-oriented options)"),
    "B01": ("?", "", "Rockwell documentation refused automated access"),
    "B23": ("P", ar_acad, "OptQuest optimization add-on (page text seen through a search engine)"),
    "C01": ("P", DESNETS, "payoffs, ICERs and sensitivity analyses written by the modeler"),
    "C03": ("P", DESNETS, "written by the modeler"),
    "C07": ("P", DESNETS, "batch runs collect statistics; PSA written by the modeler"),
    "D09": ("Y", DESNETS, "flowchart of building blocks"),
    "E01": ("Y", DESNETS, "GUI with building blocks"),
    "E04": ("P", ar_req, "Windows 10/11 and Windows Server only (page text seen through a search engine)"),
    "E05": ("N", DESNETS, "commercial licenses"),
    "E06": ("P", ar_acad, "free size-limited student version; commercial and academic licenses paid"),
    "E10": ("Y", MENN, "simulated results agreed with TreeAge and Excel (Menn & Holle 2009)"),
    "E12": ("Y", ar_acad, "student version and academic lab license"),
}

# ---------------------------------------------------------------- Amua
AW = "https://github.com/zward/Amua/wiki/"
am_readme = "https://github.com/zward/Amua"
am_sens = AW + "Sensitivity-Analysis"
am_voi = AW + "Value-of-Information"
am_cal = AW + "Model-Calibration"
am_export = AW + "Export"
am_markov = AW + "Markov-Models"
am_props = AW + "Model-Properties"
am_dist = AW + "Distributions"
am_tables = AW + "Tables"
am_doc = AW + "Document-Model"
am_cluster = AW + "Cluster-Run"
am_scen = AW + "Scenarios"
am_ws = AW + "Workspace"
am_tut = AW + "Tutorials"
am_base = AW + "Base-Case"
am_batch = AW + "Batch-Runs"
am_faq = AW + "FAQ"
am_params = AW + "Parameters"
am_start = AW + "Getting-Started"
am_lang = "https://github.com/zward/Amua/tree/master/src/lang"
am_cea = "https://github.com/zward/Amua/blob/master/src/main/CEAHelper.java"

S["amua"] = {
    "A01": ("Y", am_readme, ""),
    "A02": ("Y", am_markov, ""),
    "A03": ("Y", am_markov, "cycle variable t; rewards and values by cycle from tables"),
    "A04": ("P", am_markov, "time in state through variable updates (counters)"),
    "A05": ("?", "", "matrix functions listed, no matrix exponential"),
    "A07": ("Y", am_props, "Markov models can run as individual-level Monte Carlo simulation"),
    "A08": ("N", am_readme, "listed as planned"),
    "A09": ("N", am_readme, "DES listed as planned"),
    "B01": ("Y", am_params, "parameters with distributions"),
    "B02": ("Y", am_dist, ""), "B03": ("Y", am_dist, ""), "B04": ("Y", am_dist, ""),
    "B05": ("Y", am_dist, ""), "B06": ("Y", am_dist, ""), "B07": ("Y", am_dist, ""),
    "B08": ("Y", am_dist, ""), "B09": ("Y", am_dist, ""),
    "B10": ("Y", am_dist, "truncated normal; constraints between parameters"),
    "B11": ("Y", am_dist, "multivariate normal"),
    "B12": ("P", am_base, "calibrated parameter sets can be sampled"),
    "B13": ("Y", am_tables, "lookup tables with interpolation"),
    "B23": ("Y", am_cal, "random search and approximate Bayesian computation"),
    "B25": ("Y", am_props, "half-cycle correction option"),
    "B26": ("Y", am_props, "a discount rate for each model dimension"),
    "B27": ("?", "", "a first discounting cycle can be set; changing rates not documented"),
    "C01": ("Y", am_cea, "strongly and weakly (extended) dominated strategies flagged; CE plane"),
    "C02": ("Y", am_props, "benefit-cost analysis gives NMB"),
    "C03": ("Y", am_sens, "one-way and tornado"),
    "C04": ("Y", am_sens, ""),
    "C05": ("Y", am_sens, ""),
    "C06": ("Y", am_scen, ""),
    "C07": ("Y", am_sens, "PSA with CE scatter plots"),
    "C08": ("Y", am_sens, ""),
    "C11": ("Y", am_voi, ""),
    "C12": ("Y", am_voi, "Strong & Oakley (2013) binning method"),
    "C13": ("N", am_voi, "listed as coming soon"),
    "C16": ("Y", am_props, "subgroups in Monte Carlo simulations"),
    "C17": ("P", am_props, "subgroup results for extended cost-effectiveness analysis (ECEA analysis type)"),
    "C23": ("P", am_batch, "batch runs show first-order (stochastic) uncertainty"),
    "C24": ("Y", am_faq, "checks that branch probabilities sum to 1"),
    "D01": ("Y", am_sens, "sensitivity, PSA and CEAC charts; Markov trace"),
    "D02": ("Y", am_doc, "R Markdown model documentation (HTML, PDF or Word)"),
    "D05": ("Y", am_export, "export to R, Python, C++ and Java"),
    "D09": ("Y", am_readme, "graphical tree and Markov diagrams"),
    "E01": ("Y", am_readme, ""),
    "E02": ("Y", am_readme, "expression language"),
    "E03": ("N", am_start, "desktop Java application"),
    "E04": ("Y", am_readme, "any OS with a Java VM"),
    "E05": ("Y", am_readme, "GPL-3"),
    "E06": ("Y", am_readme, ""),
    "E08": ("Y", am_ws, "undo and redo"),
    "E09": ("P", am_tables, "table data imported from CSV or pasted from spreadsheets"),
    "E11": ("Y", am_tut, "wiki and video tutorials"),
    "E12": ("Y", am_tut, "self-paced teaching pack"),
    "E13": ("Y", am_lang, "translation files for Spanish, French, Portuguese, Chinese and Khmer"),
    "E14": ("Y", am_cluster, "multi-threaded simulation; PSA on a computing cluster"),
}

# ---------------------------------------------------------------- OpenMarkov
om_home = "https://www.openmarkov.org/"
om_users = "https://www.openmarkov.org/users.html"
om_tut = "https://www.openmarkov.org/docs/tutorial/tutorial-OpenMarkov-0.4.0.pdf"
om_mid = "https://doi.org/10.1177/0272989X16685088"
S["openmarkov"] = {
    "A01": ("Y", om_tut, "decision trees, influence diagrams and decision analysis networks"),
    "A02": ("Y", om_tut, "Markov influence diagrams evaluated as cohorts"),
    "A03": ("Y", om_tut, "time-in-treatment variables"),
    "A04": ("Y", om_mid, "patient history represented without tunnel states"),
    "B01": ("Y", om_tut, "distributions on parameters for PSA"),
    "B04": ("Y", om_tut, ""),
    "B09": ("Y", om_tut, "transition probabilities as Dirichlet"),
    "B25": ("Y", om_tut, "transitions at the beginning, middle or end of a cycle"),
    "B26": ("Y", om_tut, "a discount for each criterion"),
    "C01": ("Y", om_tut, "frontier interventions with ICERs"),
    "C03": ("P", om_users, "deterministic sensitivity analysis plug-in (types not checked)"),
    "C07": ("Y", om_tut, "PSA with CE plane"),
    "C08": ("Y", om_tut, ""),
    "C11": ("Y", om_tut, ""),
    "D01": ("Y", om_tut, "CE plane, CEAC, EVPI and state-evolution plots"),
    "D09": ("Y", om_tut, "graphical network diagrams"),
    "E01": ("Y", om_mid, "graphical interface without writing code"),
    "E03": ("N", om_users, "desktop Java application"),
    "E04": ("Y", om_users, "Java 17 application (macOS guide provided)"),
    "E05": ("P", om_users, "open source except the bundled sensitivity-analysis plug-in"),
    "E06": ("Y", om_users, ""),
    "E11": ("Y", om_tut, "tutorial"),
    "E12": ("P", om_home, "courses through the spin-off DeciSupport"),
}

# ---------------------------------------------------------------- SilverDecisions
SW = "https://github.com/SilverDecisions/SilverDecisions/wiki/"
sd_site = "http://silverdecisions.pl/"
sd_sens = SW + "7.-Sensitivity-analysis"
sd_mcda = SW + "8.-Multiple-criteria-decision-analysis"
sd_vars = SW + "6.-Working-with-variables"
S["silverdec"] = {
    "A01": ("Y", sd_site, ""),
    "A02": ("?", "", "decision-tree software; Markov cycles not documented"),
    "B01": ("Y", sd_sens, "global variables with random generators for PSA"),
    "B02": ("Y", sd_sens, ""), "B04": ("Y", sd_sens, ""), "B05": ("Y", sd_sens, ""),
    "B06": ("Y", sd_sens, ""), "B07": ("Y", sd_sens, ""),
    "C01": ("Y", sd_mcda, "league table marks dominated and extended-dominated strategies; ICERs"),
    "C02": ("P", sd_mcda, "a WTP weight turns two criteria into one"),
    "C03": ("Y", sd_sens, "tornado and spider plots"),
    "C05": ("Y", sd_sens, "N-way sensitivity analysis"),
    "C07": ("P", sd_sens, "PSA summary and probability each policy is optimal; CE plane in the deterministic two-criteria view"),
    "C08": ("P", sd_sens, "probability optimal at the chosen weight; no curve"),
    "C21": ("P", sd_mcda, "more than two criteria through weighted payoffs"),
    "D01": ("P", sd_sens, "tornado, spider and CE plane"),
    "D03": ("P", sd_sens, "results export to CSV"),
    "D09": ("Y", sd_site, "tree diagrams"),
    "E01": ("Y", sd_site, ""),
    "E02": ("P", sd_vars, "mathjs expressions and code blocks"),
    "E03": ("Y", sd_site, ""),
    "E04": ("Y", sd_site, "browser-based"),
    "E05": ("Y", sd_site, "LGPL-3"),
    "E06": ("Y", sd_site, ""),
    "E07": ("P", SW + "3.-Actions-supported-by-application", "trees shared as links that load a JSON file (editable or read-only)"),
    "E08": ("Y", SW + "3.-Actions-supported-by-application", "undo and redo"),
    "E09": ("P", SW + "3.-Actions-supported-by-application", "opens its own JSON files; PNG/SVG image export"),
    "E11": ("Y", sd_site, "manual and book"),
    "E12": ("Y", sd_site, "used for teaching; book"),
    "E13": ("Y", sd_site, "English, French, German, Italian, Polish, Portuguese (Brazilian)"),
}

# ---------------------------------------------------------------- hēRo3
hr_site = "https://heroapps.io/"
hr_av = "https://avalerehealth.com/thought-leadership/the-hero3-revolution-accelerating-and-empowering-heor-analytics-with-cutting-edge-digital-solutions/"
hr_gh = "https://github.com/PolicyAnalysisInc/heRoMod"
hr_ns = "https://github.com/PolicyAnalysisInc/heRoMod/blob/master/NAMESPACE"
hs_gh = "https://github.com/PolicyAnalysisInc/herosurv"
hr_icer = "https://www.prnewswire.com/news-releases/institute-for-clinical-and-economic-review-to-expand-deployment-of-new-health-economics-modeling-platform-300736923.html"
_eng = "in the hēRomod engine; whether the web interface exposes it was not checked"
S["hero3"] = {
    "A02": ("Y", hr_av, "Markov cohort models"),
    "A03": ("P", hr_gh, "engine is a heemod fork with model-time dependency; " + _eng),
    "A04": ("P", hr_gh, "state-time dependency " + _eng),
    "A06": ("Y", hr_av, "partitioned survival models"),
    "A11": ("P", hr_ns, "define_inflow() " + _eng),
    "A13": ("P", hr_ns, "inflows of new patients " + _eng),
    "B01": ("Y", hr_ns, "PSA definitions (run_hero_psa)"),
    "B11": ("P", hr_ns, "define_correlation() " + _eng),
    "B12": ("P", hr_ns, "use_distribution() " + _eng),
    "B13": ("P", hr_ns, "look_up() " + _eng),
    "B14": ("P", hr_ns, "get_who_mr() WHO mortality and herosurv life tables " + _eng),
    "B16": ("P", hr_gh, "accepts flexsurvreg fits; in-platform fitting not checked"),
    "B17": ("P", hs_gh, "herosurv define_surv_spline() " + _eng),
    "B18": ("P", hs_gh, "herosurv define_surv_cure() " + _eng),
    "B19": ("P", hs_gh, "herosurv mix() " + _eng),
    "B23": ("P", hr_ns, "calibrate_model() " + _eng),
    "B26": ("P", hr_ns, "discount() " + _eng),
    "C01": ("P", hr_gh, "efficiency frontier code " + _eng),
    "C03": ("Y", hr_ns, "run_hero_dsa (platform analysis)"),
    "C04": ("Y", hr_ns, "run_hero_threshold (platform analysis)"),
    "C05": ("Y", hr_ns, "run_hero_twsa (platform analysis)"),
    "C06": ("Y", hr_ns, "run_hero_scen (platform analysis)"),
    "C07": ("Y", hr_ns, "run_hero_psa (platform analysis)"),
    "C08": ("P", hr_gh, "acceptability curve code " + _eng),
    "C11": ("P", hr_gh, "EVPI code " + _eng),
    "C12": ("P", hr_gh, "compute_evppi(): GAM regression metamodel " + _eng),
    "C20": ("Y", hr_ns, "run_hero_vbp value-based pricing (platform analysis)"),
    "D02": ("P", hr_ns, "run_markdown() " + _eng),
    "D03": ("P", hr_ns, "export_hero_xlsx(); site says results can be exported"),
    "E01": ("Y", hr_site, "models created, populated and run in a web browser"),
    "E02": ("P", hr_gh, "open-source engine R package"),
    "E03": ("Y", hr_site, ""),
    "E04": ("Y", hr_site, "browser-based"),
    "E05": ("P", hr_gh, "engine open source (GPL >= 3); platform proprietary"),
    "E06": ("N", hr_site, "commercial; request a demo"),
    "E07": ("Y", hr_av, "cloud platform for building, running and sharing models"),
    "E11": ("P", hr_site, "user guide for customers (behind login)"),
    "E14": ("P", hr_ns, "use_cluster()/mclapply " + _eng),
    "E15": ("P", hr_icer, "used by ICER (US) in evidence reports; CDA-AMC requires models that run without a web platform"),
}

# ---------------------------------------------------------------- BaseCase
bc_fs = "https://www.certara.com/wp-content/uploads/2026/04/BaseCase-Fact-Sheet-8_5x11_DIGITAL_Rev_Final-2026.pdf"
bc_ds = "https://www.biospace.com/certara-launches-basecase-data-studio-enabling-pharma-and-medtech-clients-to-conduct-advanced-data-analyses-during-value-based-product-discussions"
bc_blog = "https://www.certara.com/blog/how-interactive-value-communication-tools-strengthen-the-value-proposition-in-healthcare/"
_ds = "Data Studio add-on with R scripts (2019 announcement)"
S["basecase"] = {
    "A02": ("P", bc_ds, "Markov chains; " + _ds),
    "A08": ("P", bc_ds, "DES; " + _ds),
    "A11": ("Y", bc_ds, "budget impact models"),
    "C03": ("P", bc_fs, "sensitivity analyses in interactive business cases"),
    "C07": ("P", bc_ds, "PSA; " + _ds),
    "C21": ("P", bc_ds, "MCDA; " + _ds),
    "E01": ("Y", bc_fs, "no-code drag-and-drop builder"),
    "E02": ("P", bc_ds, "R scripts in Data Studio"),
    "E03": ("Y", bc_fs, "web, mobile and desktop apps; offline access"),
    "E04": ("Y", bc_fs, "browser-based, plus iOS, Android and Windows apps"),
    "E05": ("N", bc_fs, "proprietary"),
    "E06": ("N", bc_fs, "commercial; price on request"),
    "E07": ("Y", bc_fs, "portals, public links, central content management"),
    "E08": ("Y", bc_fs, "version control"),
    "E09": ("P", bc_blog, "turns Excel-based models into interactive tools"),
    "E13": ("P", bc_fs, "content localization"),
}
