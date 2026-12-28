# Step 3a for group g5 (results and outcomes; reporting and export).
# Writes work/master_g5.csv and work/map_g5.csv, then runs the brief's checks.
import collections
import csv
import sys

WORK = "/home/user/PExEasy/dev/surveys/tools-survey-2/work"

# (code, feature, description, area); local ids are given in this order.
CANDIDATES = [
    # Cost-effectiveness results
    ("icer", "ICER of each strategy against a comparator",
     "Incremental costs, incremental effects and the incremental cost-effectiveness ratio of each strategy are computed against a chosen comparator or reference strategy.",
     "Cost-effectiveness results"),
    ("dominance", "Full incremental analysis with dominance",
     "Strategies are ordered by cost, strongly and extendedly dominated ones are identified, and ICERs are computed between consecutive non-dominated strategies on the efficiency frontier.",
     "Cost-effectiveness results"),
    ("ceplane", "Cost-effectiveness plane and frontier plot",
     "The strategies' expected costs are plotted against their expected effects, in absolute or incremental terms, with the efficient strategies optionally joined as a frontier and a willingness-to-pay line shown.",
     "Cost-effectiveness results"),
    ("nmb", "Net monetary and net health benefit",
     "Each strategy's net monetary benefit (effect valued at a willingness-to-pay threshold minus cost) or net health benefit is computed at one or more thresholds.",
     "Cost-effectiveness results"),
    ("optwtp", "Optimal strategy across willingness-to-pay values",
     "The strategy with the highest expected net benefit is identified at each willingness-to-pay value, with the threshold values at which the optimal choice changes.",
     "Cost-effectiveness results"),
    ("cetable", "Cost-effectiveness summary table for reports",
     "A table of each strategy's costs, effects, increments, ICERs and net benefits is produced and formatted for reports or publications.",
     "Cost-effectiveness results"),
    ("constraints", "Cost or effect constraints on strategy choice",
     "A minimum effect or a maximum cost can be imposed, alongside the willingness-to-pay threshold, when the optimal strategy is chosen.",
     "Cost-effectiveness results"),
    ("exclude", "Exclude strategies from an analysis",
     "Chosen strategies can be marked as excluded so that calculations, rankings and simulations compare only the remaining ones.",
     "Cost-effectiveness results"),
    ("mixed", "Mixed strategy analysis with market shares",
     "The case where several interventions share the market in given proportions is evaluated and compared with adopting only the optimal intervention.",
     "Cost-effectiveness results"),
    ("vbp", "Maximum cost-effective price (value-based pricing)",
     "The highest price at which a technology remains cost-effective is found for a range of willingness-to-pay thresholds.",
     "Cost-effectiveness results"),
    ("ecea", "Extended cost-effectiveness analysis",
     "Extended cost-effectiveness analysis, typically reported by population subgroup, is offered as an analysis type alongside cost-effectiveness and benefit-cost analysis.",
     "Cost-effectiveness results"),
    # Uncertainty in results
    ("intervals", "Cost-effectiveness results with uncertainty intervals",
     "Mean costs, effects and incremental results, including ICERs, are reported with intervals (for example 95%) taken from the probabilistic samples.",
     "Uncertainty in results"),
    ("ceac", "Probability each strategy is most cost-effective",
     "For each willingness-to-pay value, the probability that each strategy has the highest net benefit is computed from the probabilistic samples.",
     "Uncertainty in results"),
    ("inbplot", "Incremental net benefit plotted against willingness to pay",
     "The expected incremental net benefit is plotted against the willingness-to-pay threshold, with its credible interval and the break-even point.",
     "Uncertainty in results"),
    ("itertable", "Table of results for each iteration",
     "The results of each simulation iteration (every input and output value, or net benefits, incremental benefit and opportunity loss) are tabulated for inspection or export.",
     "Uncertainty in results"),
    ("fourpanel", "Combined summary figure of cost-effectiveness results",
     "One multi-panel figure shows the main cost-effectiveness results together: the cost-effectiveness plane, incremental benefit, acceptability curve and expected value of perfect information.",
     "Uncertainty in results"),
    ("payerburden", "Payer uncertainty burden by strategy",
     "The payer's burden for each option, specific to the option chosen and due to decision uncertainty (the latter equal to the expected value of perfect information), is tabulated and charted.",
     "Uncertainty in results"),
    ("evsiplots", "Plots of EVSI and ENBS",
     "The expected value of sample information and the expected net benefit of sampling are plotted against willingness to pay or sample size, with the optimal sample size.",
     "Uncertainty in results"),
    # Decision analysis results
    ("ev1", "Expected value analysis of one outcome",
     "Strategies are compared and ranked on the expected value of a single outcome (such as cost, QALYs or a probability), without a cost-effectiveness comparison.",
     "Decision analysis results"),
    ("rollback", "Decision tree roll-back with expected values",
     "The tree is averaged out and folded back, showing the expected value at each node and the optimal choice at each decision node.",
     "Decision analysis results"),
    ("paths", "Path probabilities and payoffs in decision trees",
     "The probability of reaching each terminal node and the payoff accumulated along its path are reported, by path, strategy or run.",
     "Decision analysis results"),
    ("policy", "Optimal policy as reduced tree or table",
     "The optimal strategy is shown as a reduced tree or as a table giving the best option at each decision node.",
     "Decision analysis results"),
    ("impose", "Impose a non-optimal choice at a decision",
     "A chosen option, optimal or not, can be imposed at a decision node so that the outcomes of that policy are computed.",
     "Decision analysis results"),
    ("multidec", "Analysis of models with several decisions",
     "In models with more than one decision, the combinations of choices (policies) are evaluated and compared, either jointly (including decisions whose order is not fixed) or one decision at a time given earlier choices and findings.",
     "Decision analysis results"),
    ("rules", "Decision rules such as maximin and maximax",
     "Besides maximising or minimising the expected value, the optimal option can be chosen by rules such as maximin, maximax, minimin or minimax.",
     "Decision analysis results"),
    ("riskatt", "Risk attitude through utility functions",
     "Choices are based on expected utility or certainty equivalents from a decision maker's risk preference (utility) function instead of expected values.",
     "Decision analysis results"),
    ("riskprof", "Risk profiles of decision options",
     "The distribution of payoffs of each option is shown as a probability or cumulative risk profile, with its spread, range and chance of exceeding chosen values.",
     "Decision analysis results"),
    ("mcda", "Multi-criteria weighting of outcomes",
     "Several outcomes are combined into one weighted score (multi-attribute or multi-criteria decision analysis) for choosing the optimal strategy.",
     "Decision analysis results"),
    ("evidence", "Comparison of evidence cases in probabilistic networks",
     "Posterior probabilities of a probabilistic network under several sets of findings (evidence cases) are computed and shown side by side.",
     "Decision analysis results"),
    # Outcome calculation
    ("discount", "Discounting of costs and outcomes",
     "Future costs and health outcomes are discounted at chosen rates, separately for costs and effects, per year or per cycle, in discrete or continuous time.",
     "Outcome calculation"),
    ("hcc", "Within-cycle (half-cycle) correction",
     "State membership is corrected for transitions that happen within a cycle, by methods such as half-cycle correction, the life-table (trapezoid) method, Simpson's rule or counting at the start or end of a cycle.",
     "Outcome calculation"),
    ("multiout", "Several outcomes tracked together",
     "Any number of outcomes besides the main cost and effect (such as life years, event counts or other criteria) are defined, calculated and reported for each strategy, with their increments.",
     "Outcome calculation"),
    ("lowerbetter", "Outcomes where lower values are better",
     "The objective can be set to minimise an outcome (such as cost, DALYs or adverse events), including when that outcome is the effect in a cost-effectiveness analysis.",
     "Outcome calculation"),
    ("accrual", "Continuous, one-off and per-cycle outcome accrual",
     "Costs and outcomes can accrue continuously over time, as one-off amounts at events, or per cycle, each discounted accordingly.",
     "Outcome calculation"),
    ("undisc", "Discounted and undiscounted results together",
     "Total costs, life years and QALYs are reported both discounted and undiscounted.",
     "Outcome calculation"),
    ("novalues", "Model run without costs or utilities",
     "A model can be run with no cost or utility values, to obtain state counts or life years only.",
     "Outcome calculation"),
    # Disaggregated model outputs
    ("trace", "Trace of state membership over time",
     "The number or proportion of the cohort (or of simulated individuals) in each state at each cycle or time point is reported as a table or plot.",
     "Disaggregated model outputs"),
    ("overtime", "Costs and outcomes over time",
     "Costs, effects and other values are reported for each cycle or fixed time interval, instantaneous or cumulative, to show how they evolve over time.",
     "Disaggregated model outputs"),
    ("bystate", "Costs and QALYs by state and category",
     "Costs, QALYs and life years are broken down by health state and by cost category, as well as given in total.",
     "Disaggregated model outputs"),
    ("epi", "Survival and prevalence derived from model output",
     "Overall survival, life expectancy, prevalence and state proportions over time are derived from the model's trace or simulated histories, as tables or plots.",
     "Disaggregated model outputs"),
    ("timestate", "Expected time spent in each state",
     "The expected or measured time spent in each state, or between two points of the model (such as length of stay), is reported.",
     "Disaggregated model outputs"),
    ("psmreport", "Partitioned survival model reports",
     "For a partitioned survival model, the survival and hazard curves, the area under each curve (time in each state) with its rewards, and any crossing of curves are reported.",
     "Disaggregated model outputs"),
    ("subgroups", "Results by patient subgroup",
     "Results and the optimal strategy are reported separately for subgroups of patients defined by their characteristics or by observed findings.",
     "Disaggregated model outputs"),
    ("hetero", "Heterogeneity across patient profiles",
     "The model is run for each profile in a table of patient characteristics and the results are combined, optionally weighted, into population results.",
     "Disaggregated model outputs"),
    ("patient", "Patient-level results and event histories",
     "Results for each simulated patient (event histories, times, costs and outcomes) are returned or logged for analysis, not only averages.",
     "Disaggregated model outputs"),
    # Survival outputs
    ("survpred", "Survival and hazard predictions with intervals",
     "Fitted survival, hazard and cumulative hazard, or any function of a fitted model's parameters, are computed at chosen times and covariate values with confidence intervals.",
     "Survival outputs"),
    ("meansurv", "Mean survival as area under curve",
     "Mean (expected) survival is computed as the area under a survival curve, with intervals where available.",
     "Survival outputs"),
    ("quantiles", "Survival quantiles such as the median",
     "Quantiles of survival time, such as the median, are computed from survival curves by group.",
     "Survival outputs"),
    ("rmst", "Restricted mean survival time",
     "The restricted mean survival time up to chosen horizons, optionally discounted, is computed from a survival curve.",
     "Survival outputs"),
    ("condsurv", "Conditional survival given survival to a time",
     "Survival predictions are made conditional on having survived to a given start time.",
     "Survival outputs"),
    ("hrtime", "Hazard ratio over time with intervals",
     "The hazard ratio between covariate values is computed as a function of time, with confidence intervals.",
     "Survival outputs"),
    ("standsurv", "Standardised (marginal) survival over covariates",
     "Survival, hazard, restricted mean or quantiles are averaged over a covariate distribution, with contrasts such as differences or ratios and their intervals.",
     "Survival outputs"),
    ("competing", "Competing-risk and absorbing-state probabilities",
     "The probability of each competing event or absorbing state over time (cumulative incidence) and the time to reach it are computed from a fitted model.",
     "Survival outputs"),
    ("partable", "Standard table of fitted parameter estimates",
     "Estimates, standard errors and intervals of a fitted survival model's parameters are shown in one standard layout whatever the fitting engine.",
     "Survival outputs"),
    ("survexport", "Export of survival extrapolations to other models",
     "Simulated survival curves or parameter draws are written to a file, such as a workbook, for use in a model built elsewhere.",
     "Survival outputs"),
    ("ipdacc", "Accuracy summary of reconstructed survival data",
     "The accuracy with which individual patient data reconstructed from a published curve reproduce that curve is summarised.",
     "Survival outputs"),
    ("ipdtable", "Table of reconstructed individual patient data",
     "The individual patient data reconstructed from a published survival curve are shown as a table.",
     "Survival outputs"),
    # Analysis of simulation output
    ("userout", "User-defined outputs and statistics",
     "The modeller chooses which quantities a simulation collects as outputs (counters, tallies, accumulators, forecast cells or key indicators) and the statistics computed on them.",
     "Analysis of simulation output"),
    ("sumstats", "Summary statistics of outputs across runs",
     "Means, standard deviations, percentiles and confidence intervals of each output are computed across the iterations or replications of a simulation.",
     "Analysis of simulation output"),
    ("distchart", "Distribution chart of a simulated output",
     "The simulated distribution of an output is shown as a histogram, density or cumulative chart, with the probability of values in a chosen range.",
     "Analysis of simulation output"),
    ("compchart", "Charts comparing several outputs or strategies",
     "Several outputs, strategies or models are compared in one chart, as overlaid curves or distributions, trend bands or box plots.",
     "Analysis of simulation output"),
    ("scatter", "Scatter plots of simulated inputs and outputs",
     "Pairs of simulated inputs and outputs are plotted against each other to show how they are related.",
     "Analysis of simulation output"),
    ("filter", "Filtering of simulation iterations",
     "Iterations are filtered by input or output values so that results are analysed for a subset.",
     "Analysis of simulation output"),
    ("fitout", "Distribution fitted to a simulated output",
     "A theoretical probability distribution is fitted to the simulated values of an output.",
     "Analysis of simulation output"),
    ("resources", "Resource use and queue statistics",
     "Use of resources, queue lengths and waiting times are recorded and reported, as tables or charts.",
     "Analysis of simulation output"),
    ("abc", "Costs of resources and activities in processes",
     "Costs attached to resources, activities and entities (fixed, time-based or per use) are accumulated into cost reports of a process simulation.",
     "Analysis of simulation output"),
    ("getters", "Queries of the simulation state during runs",
     "Functions return the current time, resource and queue counts and entity attributes during a run, for use in model logic or monitoring.",
     "Analysis of simulation output"),
    ("animation", "Animated simulation run",
     "A simulation run is shown as an animation, with debugging, to check and communicate the model's behaviour.",
     "Analysis of simulation output"),
    ("cellfuns", "Simulation statistics as worksheet functions",
     "Worksheet functions return simulated statistics (such as means, percentiles or the probability of a target) or graphs into spreadsheet cells after each simulation.",
     "Analysis of simulation output"),
    ("saveres", "Save and reload simulation results",
     "Simulation results are saved with the model or in separate files and reopened later without rerunning.",
     "Analysis of simulation output"),
    # Reports and charts
    ("report", "Results report document",
     "A report of the analysis (tables, figures and brief interpretations, with selectable sections) is generated as a PDF, HTML, word-processor or spreadsheet document.",
     "Reports and charts"),
    ("templates", "Custom report templates",
     "Users design their own report layouts or templates (in the tool, a word processor, spreadsheet or presentation) that are filled with results after each run.",
     "Reports and charts"),
    ("charts", "Built-in charts of model variables and results",
     "Charts of the user's choice (line, bar, pie, time plots, histograms and others) display model variables and results, during or after a run.",
     "Reports and charts"),
    ("custcharts", "Customisable charts for publication",
     "Result charts can be customised (colours, labels, axes, themes, black-and-white or colourblind-safe palettes) and exported as images or copied into other applications.",
     "Reports and charts"),
    ("dashboard", "Interactive results dashboard",
     "Results are shown in an interactive dashboard of charts, tables and key indicators that updates with the analysis.",
     "Reports and charts"),
    ("runcompare", "Comparison of results across scenarios or runs",
     "The results of several saved scenarios or earlier runs are listed side by side, with changes against a base run highlighted.",
     "Reports and charts"),
    ("labels", "Readable labels and currency in results",
     "Results are presented with readable names for strategies and states and with a chosen currency and number format.",
     "Reports and charts"),
    ("tidy", "Results as tidy data for custom outputs",
     "Results are returned as tidy data tables so that users can build their own tables and figures.",
     "Reports and charts"),
    # Model documentation
    ("diagram", "Figure of the model structure",
     "The model's structure (decision tree, state-transition or process diagram) is drawn or exported as a figure (such as PNG, SVG or PDF) or printed.",
     "Model documentation"),
    ("autodoc", "Automatic model documentation",
     "A document describing the model's structure, elements, settings and inputs is generated from the model or project files, for example as PDF, HTML, a word-processor document or a website.",
     "Model documentation"),
    ("notes", "Notes and source references in models",
     "Titles, descriptions, notes and references to sources can be attached to the model or its elements, so that its content and evidence are traceable.",
     "Model documentation"),
    ("inputtable", "Table of model inputs",
     "All inputs, with their values or distributions (mean, spread and interval) and per-state costs and utilities, are listed in a table or report.",
     "Model documentation"),
    # Export and sharing
    ("export", "Export of results to spreadsheet or text files",
     "Results tables (summaries, traces, analysis results) are exported to spreadsheet, CSV or text files, or copied for use elsewhere.",
     "Export and sharing"),
    ("external", "Results sent to external analysis software",
     "Results are passed automatically to external software (a database, business-intelligence tool, statistics package or script) for further analysis or dashboards.",
     "Export and sharing"),
    ("openformat", "Model saved or exported in open format",
     "The model's structure is saved or exported in an openly documented text format (such as XML, JSON, DOT or GML) that other software can read.",
     "Export and sharing"),
    ("translate", "Model translated into code or a spreadsheet",
     "The model is converted into another runnable form, such as source code in a programming language or a working spreadsheet, that runs outside the tool.",
     "Export and sharing"),
    ("share", "Model shared with people without the tool",
     "A model is distributed as a standalone application, player file, embedded web page or public link, so that others can view or run it without the full tool.",
     "Export and sharing"),
    ("precomputed", "Pre-computed results for combinations of inputs",
     "Results are computed in advance for every combination of chosen input values and exported so that others can browse them without the model.",
     "Export and sharing"),
    # Value communication
    ("dossier", "Interactive value dossiers",
     "Interactive, modular value dossiers (such as global value or formulary dossiers) present a technology's evidence and value to stakeholders.",
     "Value communication"),
    ("roi", "Return-on-investment and cost calculators",
     "Interactive calculators show the return on investment or the costs of a technology, updating as inputs and scenarios change.",
     "Value communication"),
    ("scenarios", "Saved input scenarios for stakeholder groups",
     "Sets of inputs and content are saved as named scenarios or workspaces and reused for different stakeholder groups.",
     "Value communication"),
]

# Candidate code -> tool features merged into it.
MERGED = {
    "icer": "amua:60 bcea:8 hesim:64 dampack:8 rdecision:26 warden:35",
    "dominance": "dampack:2 treeage:137 silverdecisions:17 bcea:17 openmarkov:24 heemod:70",
    "ceplane": "openmarkov:23 amua:68 silverdecisions:18 treeage:136 dampack:6 dampack:7 heemod:72 heemod:73 bcea:16 darth:21",
    "nmb": "amua:61 treeage:138 bcea:9 heemod:71 dampack:4 darth:31 savi:11 openmarkov:20",
    "optwtp": "bcea:11 bcea:12 openmarkov:21",
    "cetable": "bcea:13 bcea:14 dampack:5 darth:22 savi:9",
    "constraints": "treeage:139",
    "exclude": "treeage:152",
    "mixed": "bcea:20",
    "vbp": "hero3:35",
    "ecea": "amua:62",
    "intervals": "hesim:65 dampack:3 hesim:66",
    "ceac": "hesim:63",
    "inbplot": "bcea:10",
    "itertable": "bcea:15 risk_decisiontools:50",
    "fourpanel": "bcea:18",
    "payerburden": "savi:20",
    "evsiplots": "voi:33",
    "ev1": "amua:59 treeage:67 treeage:135",
    "rollback": "treeage:134 silverdecisions:12 amua:64",
    "paths": "treeage:147 silverdecisions:13 rdecision:23 treeage:154",
    "policy": "openmarkov:26 risk_decisiontools:92",
    "impose": "treeage:153 openmarkov:27",
    "multidec": "silverdecisions:15 openmarkov:25 openmarkov:22",
    "rules": "silverdecisions:14",
    "riskatt": "treeage:42 risk_decisiontools:96 bcea:19",
    "riskprof": "treeage:148 risk_decisiontools:91",
    "mcda": "treeage:68 silverdecisions:20 dice:25",
    "evidence": "openmarkov:29",
    "discount": "openmarkov:32 amua:70 hero3:23 silverdecisions:21 anylogic:65 warden:30 hesim:60",
    "hcc": "amua:69 darth:2 heemod:74 hero3:22 rdecision:21 hesim:59 openmarkov:31",
    "multiout": "treeage:65 treeage:82 dice:23 dampack:41 openmarkov:19 hesim:67 hesim:61 silverdecisions:16 silverdecisions:19",
    "lowerbetter": "amua:63 treeage:69 risk_decisiontools:90",
    "accrual": "warden:28 warden:31",
    "undisc": "warden:38",
    "novalues": "heemod:76 warden:32",
    "trace": "amua:65 rdecision:24 heemod:68 hesim:55 treeage:140 treeage:141 treeage:142 treeage:143 treeage:151 survhe:34 darth:5 darth:8",
    "overtime": "heemod:69 openmarkov:30 warden:34 simul8:69 anylogic:56",
    "bystate": "hesim:57 hesim:58",
    "epi": "darth:6 darth:45 darth:58 hesim:74 treeage:19",
    "timestate": "flexsurv:50 anylogic:21",
    "psmreport": "treeage:145",
    "subgroups": "hesim:75 amua:67 treeage:149 openmarkov:28",
    "hetero": "hero3:43",
    "patient": "warden:33 hesim:62 hesim:56 amua:66 treeage:150 simul8:80 simul8:81 anylogic:63 simmer:20",
    "survpred": "flexsurv:26 flexsurv:29",
    "meansurv": "flexsurv:27 survhe:27 darth:16",
    "quantiles": "hesim:39",
    "rmst": "flexsurv:28 hesim:38",
    "condsurv": "flexsurv:30",
    "hrtime": "flexsurv:31",
    "standsurv": "flexsurv:32",
    "competing": "flexsurv:52 flexsurv:57",
    "partable": "survhe:19",
    "survexport": "survhe:30",
    "ipdacc": "ipdfromkm:13",
    "ipdtable": "ipdfromkm:17",
    "userout": "arena:34 anylogic:55 anylogic:64 crystal_ball:21 dice:24 simul8:66 anylogic:59",
    "sumstats": "crystal_ball:37 crystal_ball:72 risk_decisiontools:49 excel:25 simul8:63 arena:35",
    "distchart": "crystal_ball:36 risk_decisiontools:54 risk_decisiontools:48 anylogic:57",
    "compchart": "crystal_ball:38 crystal_ball:39 risk_decisiontools:53 anylogic:58 treeage:158",
    "scatter": "crystal_ball:42 risk_decisiontools:52",
    "filter": "risk_decisiontools:51 crystal_ball:23",
    "fitout": "crystal_ball:15",
    "resources": "warden:5 simmer:23 simul8:71 simul8:70",
    "abc": "arena:33 simul8:72 simul8:74 simul8:76",
    "getters": "simmer:22",
    "animation": "anylogic:39",
    "cellfuns": "crystal_ball:34 risk_decisiontools:55 risk_decisiontools:65",
    "saveres": "crystal_ball:33 risk_decisiontools:67",
    "report": "bcea:48 savi:22 ipdfromkm:18 risk_decisiontools:62 crystal_ball:44 simul8:85 crystal_ball:74",
    "templates": "simul8:87 simul8:84 risk_decisiontools:63 basecase:15",
    "charts": "excel:57 anylogic:60 anylogic:61 simul8:77 simul8:78 simul8:79 arena:37",
    "custcharts": "crystal_ball:43 treeage:157 amua:76 amua:77 bcea:45 dampack:42 dampack:43 heemod:80 heemod:81 survhe:38 hero3:47 risk_decisiontools:64",
    "dashboard": "hero3:10 simul8:64 simul8:68",
    "runcompare": "excel:7 simul8:65 anylogic:74",
    "labels": "dampack:10 rdecision:38 hesim:28",
    "tidy": "hesim:77 voi:32",
    "diagram": "rdecision:36 heemod:30 simmer:24 amua:78 silverdecisions:30 treeage:159",
    "autodoc": "simul8:89 amua:73 anylogic:69 darth:38",
    "notes": "anylogic:70 silverdecisions:31 basecase:16",
    "inputtable": "treeage:162 rdecision:12 rdecision:25",
    "export": "savi:21 bcea:47 amua:74 amua:75 amua:79 simul8:83 simul8:51 anylogic:62 anylogic:68 heemod:82 crystal_ball:45",
    "external": "risk_decisiontools:66 arena:36 simul8:90 simul8:91",
    "openformat": "openmarkov:45 silverdecisions:29 rdecision:37",
    "translate": "amua:71 amua:72 treeage:160 basecase:18",
    "share": "anylogic:71 treeage:163 basecase:34 silverdecisions:32",
    "precomputed": "treeage:161",
    "dossier": "basecase:17",
    "roi": "basecase:10",
    "scenarios": "basecase:14",
}

GENERAL = "general software capability ({}); says nothing about modelling work"
EXCLUDED = {
    "dice:26": "source not eligible (protocol, step 2)",
    "simul8:67": "source not eligible (protocol, step 2)",
    "heemod:75": "duplicate of heemod:74",
    "hero3:9": "duplicate of hero3:35",
    "simul8:75": "duplicate of simul8:72",
    "simul8:86": "duplicate of simul8:83",
    "simul8:88": "duplicate of simul8:83",
    "excel:58": "duplicate of excel:57",
    "excel:59": "duplicate of excel:57",
    "excel:26": GENERAL.format("a worksheet function counting values in bins"),
    "excel:51": GENERAL.format("grouped summaries of worksheet data"),
    "excel:52": GENERAL.format("a worksheet aggregation function"),
    "excel:60": GENERAL.format("error bars on charts"),
    "excel:61": GENERAL.format("trendlines on charts"),
    "excel:62": GENERAL.format("in-cell sparkline charts"),
    "excel:63": GENERAL.format("cell formatting rules"),
    "excel:64": GENERAL.format("pivot tables of worksheet data"),
    "excel:106": GENERAL.format("a document accessibility checker"),
    "warden:40": GENERAL.format("a print method for the results object"),
}


def main():
    with open(f"{WORK}/pool_g5.csv", encoding="utf-8", newline="") as h:
        pool = list(csv.DictReader(h))
    keys = [r["key"] for r in pool]
    assert len(keys) == len(set(keys)), "keys repeat in pool_g5.csv"

    codes = [c[0] for c in CANDIDATES]
    assert len(codes) == len(set(codes)), "candidate codes repeat"
    assert set(MERGED) == set(codes), "MERGED and CANDIDATES disagree"
    local_id = {code: f"g5-{i:03d}" for i, code in enumerate(codes, 1)}

    to_code = {}
    for code, members in MERGED.items():
        for k in members.split():
            assert k not in to_code, f"{k} merged twice"
            to_code[k] = code
    both = set(to_code) & set(EXCLUDED)
    assert not both, f"merged and excluded: {both}"
    unknown = (set(to_code) | set(EXCLUDED)) - set(keys)
    assert not unknown, f"keys not in pool_g5.csv: {unknown}"

    for c in CANDIDATES:
        assert len(c[1].split()) <= 8, f"feature longer than 8 words: {c[1]}"

    with open(f"{WORK}/master_g5.csv", "w", encoding="utf-8", newline="") as h:
        w = csv.writer(h, quoting=csv.QUOTE_ALL, lineterminator="\n")
        w.writerow(["local_id", "feature", "description", "area_name"])
        for code, feature, description, area in CANDIDATES:
            w.writerow([local_id[code], feature, description, area])

    with open(f"{WORK}/map_g5.csv", "w", encoding="utf-8", newline="") as h:
        w = csv.writer(h, quoting=csv.QUOTE_ALL, lineterminator="\n")
        w.writerow(["key", "local_id", "excluded_reason"])
        for k in keys:
            if k in to_code:
                w.writerow([k, local_id[to_code[k]], ""])
            else:
                w.writerow([k, "", EXCLUDED.get(k, "")])

    # The brief's checks, run on the files as written.
    with open(f"{WORK}/master_g5.csv", encoding="utf-8", newline="") as h:
        master = list(csv.DictReader(h))
    with open(f"{WORK}/map_g5.csv", encoding="utf-8", newline="") as h:
        mapping = list(csv.DictReader(h))
    ids = {m["local_id"] for m in master}
    seen = collections.Counter(r["key"] for r in mapping)
    problems = []
    problems += [f"{k} not in map" for k in keys if seen[k] == 0]
    problems += [f"{k} in map {n} times" for k, n in seen.items() if n > 1]
    problems += [f"{k} not in pool" for k in seen if k not in set(keys)]
    for r in mapping:
        if bool(r["local_id"]) == bool(r["excluded_reason"]):
            problems.append(f"{r['key']}: needs exactly one of local_id and excluded_reason")
        if r["local_id"] and r["local_id"] not in ids:
            problems.append(f"{r['key']}: unknown local_id {r['local_id']}")
    unused = ids - {r["local_id"] for r in mapping if r["local_id"]}
    problems += [f"{i} has no tool feature" for i in sorted(unused)]
    if problems:
        print("\n".join(problems))
        sys.exit(1)

    mapped = [r for r in mapping if r["local_id"]]
    tools = collections.defaultdict(set)
    for r in mapped:
        tools[r["local_id"]].add(r["key"].split(":")[0])
    single = sorted(i for i, t in tools.items() if len(t) == 1)
    print(f"rows read: {len(pool)}")
    print(f"candidates: {len(master)}")
    print(f"rows mapped: {len(mapped)}")
    print(f"rows excluded: {len(mapping) - len(mapped)}")
    print(f"candidates documented by only one tool: {len(single)}")
    names = {m["local_id"]: m["feature"] for m in master}
    for i in single:
        print("   ", i, names[i], "|", ", ".join(sorted(tools[i])))
    print("areas:", dict(collections.Counter(m["area_name"] for m in master)))


main()
