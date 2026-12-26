# Step 3a for group g3: candidate master features and the map of every tool feature.
import collections
import csv
import os
import re
import sys

WORK = sys.argv[1]
POOL_G = os.path.join(WORK, "pool_g3.csv")
POOL = os.path.join(WORK, "pool.csv")
TOOLS = os.path.join(WORK, "tools.csv")

# (short key, area, feature, description), in the order of the local ids.
CANDIDATES = [
    # Survival model fitting
    ("F0", "Survival model fitting", "Parametric survival model fitting",
     "Fits parametric survival distributions to observed survival data, either patient-level "
     "event times or a Kaplan-Meier table, and returns the estimated parameters."),
    ("F0b", "Survival model fitting", "Fit several survival distributions in one step",
     "Fits a set of survival distributions to the same data in one call and keeps all fits "
     "together so that they can be compared."),
    ("FBAYES", "Survival model fitting", "Bayesian survival model fitting",
     "Fits survival models by Bayesian inference, for example Hamiltonian Monte Carlo or "
     "integrated nested Laplace approximation, with priors the user can set."),
    ("EXP", "Survival model fitting", "Exponential survival fit",
     "Fits the exponential (constant hazard) distribution to survival data."),
    ("WEIB", "Survival model fitting", "Weibull survival fit",
     "Fits the Weibull distribution to survival data, in accelerated failure time or "
     "proportional hazards parameterization."),
    ("GAMMA", "Survival model fitting", "Gamma survival fit",
     "Fits the gamma distribution to survival data."),
    ("LLOGIS", "Survival model fitting", "Log-logistic survival fit",
     "Fits the log-logistic distribution to survival data."),
    ("LNORM", "Survival model fitting", "Log-normal survival fit",
     "Fits the log-normal distribution to survival data."),
    ("GOMP", "Survival model fitting", "Gompertz survival fit",
     "Fits the Gompertz distribution to survival data."),
    ("GENGAMMA", "Survival model fitting", "Generalized gamma survival fit",
     "Fits the three-parameter generalized gamma distribution, which includes the Weibull, "
     "gamma and log-normal as special cases, to survival data."),
    ("GENF", "Survival model fitting", "Generalized F survival fit",
     "Fits the four-parameter generalized F distribution to survival data."),
    ("SPLINEFIT", "Survival model fitting", "Royston-Parmar spline survival fit",
     "Fits flexible spline models of the log cumulative hazard, log cumulative odds or probit "
     "survival against log time, with a chosen number and placement of knots."),
    ("PEXPFIT", "Survival model fitting", "Piecewise exponential survival fit",
     "Fits a survival model whose hazard is constant between chosen cut times."),
    ("POLYWEIB", "Survival model fitting", "Poly-Weibull survival fit",
     "Fits a mixture of several independent Weibull components, for example one per cause "
     "of the event."),
    ("CUSTOMFIT", "Survival model fitting", "Fit user-defined survival distributions",
     "Fits any survival distribution that the user defines by its density or hazard function."),
    ("MIXCURE", "Survival model fitting", "Mixture cure model fit",
     "Fits mixture cure models, with a cured fraction and a parametric distribution for the "
     "uncured, with a choice of link function and covariates on either part."),
    ("NMIXCURE", "Survival model fitting", "Non-mixture cure model fit",
     "Fits non-mixture cure models, which rescale a distribution so that survival tends to "
     "the cure fraction."),
    ("CV1", "Survival model fitting", "Survival regression with covariates",
     "Includes treatment and other covariates in a fitted survival model through a regression "
     "formula on its location parameter, giving accelerated failure time or proportional "
     "hazards effects."),
    ("CV2", "Survival model fitting", "Non-proportional covariate effects on shape parameters",
     "Lets covariates act on ancillary parameters such as shape or spline terms, so that "
     "covariate effects can change over time (non-proportional hazards)."),
    ("CV3", "Survival model fitting", "Survival predictions for covariate profiles",
     "Produces survival or hazard curves from a fitted model for chosen covariate values, or "
     "averaged over a set of covariate profiles for a heterogeneous cohort."),
    ("LEFTTRUNC", "Survival model fitting", "Left-truncated (delayed entry) survival data",
     "Fits survival models to data in which people enter observation some time after time "
     "zero."),
    ("INTERVAL", "Survival model fitting", "Interval-censored survival data",
     "Fits survival models to data in which event times are known only to lie within an "
     "interval."),
    ("RIGHTTRUNC", "Survival model fitting", "Right-truncated survival data",
     "Fits survival models to data observed only when the event happened before a given date "
     "(retrospective ascertainment)."),
    ("WEIGHTS", "Survival model fitting", "Case weights with robust standard errors",
     "Fits survival models with case weights by weighted likelihood and reports robust "
     "(sandwich) standard errors."),
    ("FITCTRL", "Survival model fitting", "Fixed parameters and initial values in fits",
     "Lets the user hold chosen parameters at set values, or supply starting values, when a "
     "distribution or survival model is fitted."),
    ("RS1", "Survival model fitting", "Relative survival models with background mortality",
     "Fits survival or cure models on the relative survival scale by supplying expected "
     "population hazards, giving excess hazards and relative and all-cause survival."),
    ("RS2", "Survival model fitting", "Expected general-population survival from rate tables",
     "Computes the expected survival and hazard of a matched general population from "
     "population rate tables, to compare with fitted curves."),
    # Survival diagnostics and plots
    ("P1", "Survival diagnostics and plots", "Fitted survival curves plotted against Kaplan-Meier",
     "Plots several fitted or specified survival curves together over the observed "
     "Kaplan-Meier estimate to compare their fit and extrapolation."),
    ("P2", "Survival diagnostics and plots", "Hazard and cumulative hazard plots",
     "Plots the hazard or cumulative hazard of fitted survival models instead of survival."),
    ("P3", "Survival diagnostics and plots", "Proportional hazards diagnostic plot",
     "Plots two or more survival tables or distributions on a log-based scale to check "
     "whether their hazards are proportional."),
    ("P4", "Survival diagnostics and plots", "Survival curve plots with probabilistic uncertainty",
     "Plots the survival curves used in a model together with their variability across "
     "probabilistic sensitivity analysis draws."),
    # Survival data and reconstruction
    ("IPD1", "Survival data and reconstruction", "Digitize survival curves from images",
     "Reads a published survival curve image, calibrates its axes from known points and "
     "collects curve coordinates by clicking on it."),
    ("IPD2", "Survival data and reconstruction", "Reconstruct patient data from Kaplan-Meier curves",
     "Reconstructs individual patient data (event times and status by arm) from digitized "
     "Kaplan-Meier coordinates and numbers at risk, including cleaning of the points and the "
     "estimated events and censoring per interval."),
    ("K1", "Survival data and reconstruction", "Kaplan-Meier curves and at-risk tables",
     "Estimates Kaplan-Meier survival and cumulative hazard from patient-level data and shows "
     "them as plots or numbers-at-risk tables."),
    ("K2", "Survival data and reconstruction", "Survival summaries with confidence intervals",
     "Reports survival probabilities at chosen times and survival times for chosen "
     "probabilities, such as the median, with confidence intervals."),
    ("M2", "Survival data and reconstruction", "Reshape data between survival and multi-state formats",
     "Converts progression and death times into multi-state data with one row per possible "
     "transition, or multi-state data into progression-free and overall survival times."),
    # Survival curves in models
    ("D1", "Survival curves in models", "Parametric survival curves from given parameters",
     "Defines survival curves from standard parametric distributions (such as exponential, "
     "Weibull, log-normal or Gompertz) with parameter values the user enters, for use in a "
     "model."),
    ("SPLINECOEF", "Survival curves in models", "Spline survival curves from given coefficients",
     "Defines Royston-Parmar spline survival curves from given spline coefficients and knots, "
     "for use in a model."),
    ("CUREPARAM", "Survival curves in models", "Cure model curves from given parameters",
     "Computes survival, hazard, quantiles and means of mixture or non-mixture cure models "
     "from given parameter values."),
    ("PEXPRATES", "Survival curves in models", "Piecewise constant hazards from given rates",
     "Defines a piecewise exponential survival distribution whose rates change at given "
     "times, such as age-specific background mortality, and draws event times from it."),
    ("FP", "Survival curves in models", "Fractional polynomial survival curves",
     "Defines survival curves from fractional polynomial models of the hazard with chosen "
     "powers and coefficients."),
    ("WEIBNMA", "Survival curves in models", "Weibull parameterized for network meta-analysis",
     "Provides the Weibull parameterization used in network meta-analyses of survival, so "
     "that such estimates can be fitted or used directly."),
    ("T1", "Survival curves in models", "Survival curves from tabulated survival probabilities",
     "Defines a survival curve from a table of times and survival probabilities, such as a "
     "life table, a Kaplan-Meier table or predictions made elsewhere."),
    ("U1", "Survival curves in models", "Fitted survival models used directly in models",
     "Uses fitted survival model objects, parametric fits or Kaplan-Meier estimates, directly "
     "to drive transitions, partitioned survival or simulated event times."),
    ("H1", "Survival curves in models", "Hazard tables or functions as model inputs",
     "Lets hazard tables or hazard expressions, which the user can edit and extend, define "
     "survival curves, time-to-event distributions or per-cycle probabilities."),
    ("H2", "Survival curves in models", "Hazards estimated from survival tables",
     "Converts a survival (Kaplan-Meier) table into a hazard table by standard or smoothed "
     "methods."),
    ("T2", "Survival curves in models", "Transition probabilities from survival curves",
     "Converts a survival distribution or a survival or hazard table into per-cycle event "
     "(transition) probabilities for any cycle length and start time."),
    ("MR1", "Survival curves in models", "Mean and restricted mean survival",
     "Computes the mean, restricted mean and quantiles of survival time from a "
     "distribution's parameters or distribution function."),
    ("EXTRAP", "Survival curves in models", "Extrapolation of survival beyond follow-up",
     "Computes fitted survival curves over any time horizon beyond the observed data, marking "
     "which parts are observed and which are extrapolated."),
    ("J1", "Survival curves in models", "Join survival curves at cut-off times",
     "Builds one survival curve that follows one estimate up to a cut-off time and another "
     "after it, such as Kaplan-Meier data followed by a parametric tail."),
    ("J2", "Survival curves in models", "Weighted mixture of survival curves",
     "Combines two or more survival distributions into one by weighting them."),
    ("J3", "Survival curves in models", "Combine curves as independent hazards",
     "Combines two or more survival distributions as independent competing risks, giving the "
     "survival from the sum of their hazards."),
    ("E1", "Survival curves in models", "Hazard ratio applied to a survival curve",
     "Derives a new survival curve by multiplying the hazard of a reference curve by a hazard "
     "ratio."),
    ("E2", "Survival curves in models", "Odds ratio applied to a survival curve",
     "Derives a new survival curve by proportionally changing the odds of the event in a "
     "reference curve."),
    ("E3", "Survival curves in models", "Acceleration factor applied to a survival curve",
     "Derives a new survival curve by stretching or shrinking the time to event of a "
     "reference curve by an acceleration factor."),
    ("E4", "Survival curves in models", "Time shift of a survival curve",
     "Moves a survival curve along the time axis so that it is evaluated from a later or "
     "earlier time."),
    ("E5", "Survival curves in models", "Waning of treatment effect over time",
     "Gives the effective hazard ratio at each time on treatment when the treatment effect "
     "wanes linearly, exponentially or all at once."),
    ("CROSSOVER", "Survival curves in models", "Handling of crossing survival curves",
     "Detects survival curves that cross in a partitioned survival model and reports them, "
     "stops the analysis or adjusts the state membership."),
    ("PSMALL", "Survival curves in models", "Partitioned survival over all curve combinations",
     "Runs a partitioned survival model for every combination of candidate distributions for "
     "progression-free and overall survival."),
    ("LT1", "Survival curves in models", "National mortality rates from a life-table database",
     "Retrieves age- and sex-specific general population mortality for a chosen country from "
     "a life-table database, for use as background mortality."),
    # Patient-level event simulation
    ("S1", "Patient-level event simulation", "Event-time sampling from distributions",
     "Draws individual times to event from parametric or life-table distributions in a "
     "patient-level simulation, optionally modified by a hazard ratio."),
    ("S2", "Patient-level event simulation", "Conditional event times given time survived",
     "Draws or computes the time to an event conditional on survival up to the current time, "
     "for several parametric distributions."),
    ("S3", "Patient-level event simulation", "Event times updated when risk changes",
     "Keeps simulated event times consistent when a patient's risk changes during the "
     "simulation, by adjusting the patient's random quantile or rescaling the remaining time "
     "by a hazard ratio."),
    ("S4", "Patient-level event simulation", "Event times with time-varying parameters",
     "Draws a time to event from a distribution whose parameters change over time, without "
     "model cycles."),
    ("S5", "Patient-level event simulation", "Recurrent events from Poisson or negative binomial processes",
     "Draws the times of repeated events from Poisson or Poisson-gamma (negative binomial) "
     "processes."),
    ("S6", "Patient-level event simulation", "Fixed (deterministic) event times",
     "Sets a time to event to a fixed value instead of a random draw, such as a set recovery "
     "period."),
    # Multi-state and transition models
    ("M1", "Multi-state and transition models", "Transition models from multi-state model fits",
     "Fits multi-state models to patient-level data, jointly or per transition, or takes a "
     "fitted multi-state model, and uses it to drive transitions in a cohort or individual "
     "simulation."),
    ("M4", "Multi-state and transition models", "Transition probabilities from multinomial logistic regression",
     "Derives transition probabilities from multinomial logistic regressions fitted for each "
     "starting state, as functions of covariates and time."),
    # Calibration
    ("C1", "Calibration", "Calibration to targets by search or optimization",
     "Finds values of unknown parameters whose model outputs best match calibration targets, "
     "by random or grid search or by optimization algorithms that minimize a goodness-of-fit "
     "score, from one or several starting values."),
    ("C2", "Calibration", "Bayesian calibration with posterior distributions",
     "Calibrates unknown parameters by Bayesian methods, such as approximate Bayesian "
     "computation or incremental mixture importance sampling, giving posterior samples and "
     "their summaries."),
    ("FIXWEIB", "Calibration", "Fixed probability converted to Weibull form",
     "Converts a constant event probability into a time-varying probability based on a "
     "Weibull distribution, for example before calibrating its shape."),
    # Distribution fitting and data analysis
    ("DFIT", "Distribution fitting and data analysis", "Fit probability distributions to data",
     "Fits candidate probability distributions to sample data or to density or cumulative "
     "points and links the chosen fit to a model input."),
    ("BATCH", "Distribution fitting and data analysis", "Batch fitting of many data series",
     "Fits distributions to many data series at once and reports the fits for each series and "
     "the correlations between them."),
    ("COPULA", "Distribution fitting and data analysis", "Fit a copula to multivariate data",
     "Fits a copula to multivariate data so that the dependence between correlated inputs can "
     "be reproduced in simulation."),
    ("G1", "Distribution fitting and data analysis", "Goodness-of-fit statistics for fitted distributions",
     "Compares fitted distributions or survival curves with the data by information criteria "
     "or goodness-of-fit statistics and tests, and ranks them."),
    ("B1", "Distribution fitting and data analysis", "Bootstrap uncertainty of fitted models",
     "Resamples the data or the fitted model to give confidence intervals for fitted "
     "parameters and derived quantities such as hazards or hazard ratios."),
    ("SIM1", "Distribution fitting and data analysis", "Simulate synthetic data from a model",
     "Generates a synthetic dataset by sampling from a fitted or specified model, such as "
     "censored time-to-event data or records from a probabilistic network."),
    ("BN1", "Distribution fitting and data analysis", "Learning probabilistic networks from data",
     "Learns the structure and parameters of a Bayesian network from a dataset, with data "
     "preprocessing and user control over the links proposed."),
    ("ST1", "Distribution fitting and data analysis", "Descriptive statistics and hypothesis tests on data",
     "Analyzes data inside the tool with descriptive statistics, charts, correlations, "
     "hypothesis tests and other standard statistical procedures."),
    ("ST2", "Distribution fitting and data analysis", "Regression and prediction models fitted to data",
     "Fits regression or other prediction models, such as linear, exponential, logistic or "
     "neural-network models, to data and predicts outcomes from them."),
    ("ST3", "Distribution fitting and data analysis", "Time-series forecasting from historical data",
     "Fits time-series methods, such as exponential smoothing, moving averages or "
     "autoregressive models, to historical data and projects future values with prediction "
     "intervals."),
    # Optimization
    ("O1", "Optimization", "Optimization of decision variables under constraints",
     "Searches for the values of chosen inputs that maximize or minimize an objective output "
     "subject to constraints, with gradient, linear programming or metaheuristic algorithms."),
    ("O2", "Optimization", "Optimization of uncertain simulation outputs",
     "Optimizes a statistic of an uncertain output, such as its mean over simulation trials or "
     "replications, by simulating each candidate solution repeatedly."),
    ("O3", "Optimization", "Multi-objective optimization (Pareto trade-offs)",
     "Finds trade-off solutions between two or more competing optimization objectives, such "
     "as an efficient frontier traced by repeated optimization."),
    ("O4", "Optimization", "Reinforcement learning on simulation models",
     "Exposes a simulation model as an environment in which reinforcement-learning agents are "
     "trained to learn decision policies."),
    # Budget impact and population
    ("BI1", "Budget impact and population", "Budget impact analysis",
     "Estimates the financial consequences of adopting an intervention for a budget holder, "
     "such as a payer or a hospital, over time and by strategy."),
    ("BI2", "Budget impact and population", "Open cohort with new entrants over time",
     "Adds new individuals to model states in each cycle so that people enter after the start "
     "(a dynamic population), mainly for budget impact analysis."),
    ("BI3", "Budget impact and population", "Cohort of set size reporting totals",
     "Runs a cohort model with a set number of people so that results are reported as counts "
     "and totals, for example for budgets."),
    ("HT1", "Budget impact and population", "Heterogeneity analysis across patient profiles",
     "Reruns the model for each row of a table of patient characteristics or parameter sets "
     "and shows the spread of costs, effects and ICERs."),
    ("HT2", "Budget impact and population", "Population-weighted results across patient profiles",
     "Combines results across patient profiles or subgroups into population-level results, "
     "using weights such as population shares."),
    ("PV1", "Budget impact and population", "Population value of information",
     "Scales per-person value of information to the affected population per year and over a "
     "decision horizon with discounting, for chosen population sizes, horizons and discount "
     "rates."),
    # Other model applications
    ("A1", "Other model applications", "Quantitative benefit-risk models",
     "Builds quantitative models that weigh the benefits and harms of an intervention."),
    ("A2", "Other model applications", "Hospital resource use forecasting",
     "Forecasts health service resource needs, such as ward and critical care beds, from "
     "simulated patient trajectories."),
    ("A3", "Other model applications", "Infectious disease transmission models",
     "Models the spread of an infection between people, for example susceptible, infectious "
     "and recovered states with contact networks."),
    ("A4", "Other model applications", "Carbon emissions and energy use tracking",
     "Attaches energy use and carbon emissions to model activities and reports them as "
     "outcomes."),
]

SOURCE = "source not eligible (protocol, step 2)"
NOT_HE = "general capability that says nothing about health economic modelling"
NOT_MODEL = "general software capability that says nothing about modelling work"
EXCLUDED = {
    "bcea:54": SOURCE,
    "flexsurv:72": SOURCE,
    "survhe:46": SOURCE,
    "arena:18": "duplicate of arena:17",
    "crystal_ball:52": NOT_HE + " (manufacturing process-capability metrics)",
    "risk_decisiontools:56": NOT_HE + " (Six Sigma process statistics)",
    "risk_decisiontools:83": NOT_HE + " (project schedule risk analysis)",
    "arena:44": NOT_HE + " (real-time testing of industrial control logic)",
    "risk_decisiontools:76": NOT_MODEL + " (integration with an enterprise risk register)",
    "crystal_ball:63": NOT_MODEL + " (integration with enterprise performance management systems)",
    "basecase:35": NOT_MODEL + " (usage analytics of published content)",
}

MAP = {
    "amua:37": "C1", "amua:38": "C2",
    "anylogic:10": "A3", "anylogic:47": "O1", "anylogic:48": "O2", "anylogic:49": "O3",
    "anylogic:50": "C1", "anylogic:51": "O4",
    "arena:17": "DFIT", "arena:27": "O1", "arena:28": "O1", "arena:29": "O2", "arena:30": "C1",
    "basecase:9": "BI1", "basecase:11": "BI1",
    "crystal_ball:11": "DFIT", "crystal_ball:12": "G1", "crystal_ball:13": "FITCTRL",
    "crystal_ball:14": "BATCH", "crystal_ball:51": "ST1", "crystal_ball:55": "ST3",
    "crystal_ball:56": "ST3", "crystal_ball:57": "ST3", "crystal_ball:58": "O2",
    "crystal_ball:59": "O2", "crystal_ball:60": "O3", "crystal_ball:61": "O2",
    "darth:10": "PSMALL", "darth:12": "F0b", "darth:13": "MIXCURE", "darth:14": "M1",
    "darth:15": "T2", "darth:17": "B1", "darth:19": "K1", "darth:28": "C2", "darth:29": "C2",
    "darth:56": "S1",
    "dice:15": "A1", "dice:16": "A2",
    "excel:9": "O1", "excel:10": "O1", "excel:11": "O1", "excel:21": "D1", "excel:22": "D1",
    "excel:27": "ST1", "excel:28": "ST2", "excel:29": "ST3", "excel:30": "ST2", "excel:31": "ST2",
    "excel:32": "ST3",
    "flexsurv:1": "F0", "flexsurv:2": "EXP", "flexsurv:3": "WEIB", "flexsurv:4": "WEIB",
    "flexsurv:5": "GAMMA", "flexsurv:6": "LLOGIS", "flexsurv:7": "LNORM", "flexsurv:8": "GOMP",
    "flexsurv:9": "GENGAMMA", "flexsurv:10": "GENGAMMA", "flexsurv:11": "GENF",
    "flexsurv:12": "SPLINEFIT", "flexsurv:13": "PEXPFIT", "flexsurv:14": "CUSTOMFIT",
    "flexsurv:15": "CV1", "flexsurv:16": "CV2", "flexsurv:17": "CV2", "flexsurv:18": "LEFTTRUNC",
    "flexsurv:19": "INTERVAL", "flexsurv:20": "RIGHTTRUNC", "flexsurv:21": "RS1",
    "flexsurv:22": "WEIGHTS", "flexsurv:23": "FITCTRL", "flexsurv:33": "RS2", "flexsurv:34": "RS1",
    "flexsurv:40": "SIM1", "flexsurv:43": "D1", "flexsurv:44": "MR1", "flexsurv:45": "MR1",
    "flexsurv:46": "SPLINECOEF", "flexsurv:59": "RIGHTTRUNC", "flexsurv:60": "MIXCURE",
    "flexsurv:61": "NMIXCURE", "flexsurv:62": "MIXCURE", "flexsurv:63": "MIXCURE",
    "flexsurv:64": "RS1", "flexsurv:65": "CUREPARAM",
    "heemod:28": "U1", "heemod:31": "D1", "heemod:32": "SPLINECOEF", "heemod:33": "U1",
    "heemod:34": "T1", "heemod:35": "CV3", "heemod:36": "E1", "heemod:37": "E2", "heemod:38": "E3",
    "heemod:39": "E4", "heemod:40": "J1", "heemod:41": "J2", "heemod:42": "J3", "heemod:43": "T2",
    "heemod:45": "P4", "heemod:46": "C1", "heemod:47": "C1", "heemod:48": "C1", "heemod:77": "BI2",
    "heemod:78": "HT1", "heemod:79": "HT2",
    "hero3:26": "LT1", "hero3:27": "D1", "hero3:28": "T1", "hero3:29": "U1", "hero3:30": "E1",
    "hero3:31": "J1", "hero3:32": "T2", "hero3:33": "C1", "hero3:44": "BI2",
    "hesim:18": "M1", "hesim:19": "M4", "hesim:29": "D1", "hesim:30": "SPLINECOEF",
    "hesim:31": "FP", "hesim:32": "PEXPRATES", "hesim:33": "S6", "hesim:34": "WEIBNMA",
    "hesim:35": "M1", "hesim:36": "D1", "hesim:40": "T1", "hesim:42": "M2",
    "ipdfromkm:1": "IPD1", "ipdfromkm:3": "IPD2", "ipdfromkm:4": "IPD2", "ipdfromkm:6": "IPD2",
    "ipdfromkm:7": "IPD2", "ipdfromkm:14": "K1", "ipdfromkm:15": "K2", "ipdfromkm:16": "K2",
    "openmarkov:33": "BN1", "openmarkov:34": "BN1", "openmarkov:35": "BN1",
    "openmarkov:36": "BN1", "openmarkov:37": "SIM1",
    "risk_decisiontools:22": "COPULA", "risk_decisiontools:23": "DFIT",
    "risk_decisiontools:24": "DFIT", "risk_decisiontools:25": "G1", "risk_decisiontools:26": "B1",
    "risk_decisiontools:27": "BATCH", "risk_decisiontools:28": "DFIT",
    "risk_decisiontools:29": "ST3", "risk_decisiontools:70": "ST1", "risk_decisiontools:78": "O2",
    "risk_decisiontools:79": "O3", "risk_decisiontools:80": "O2", "risk_decisiontools:81": "O1",
    "risk_decisiontools:82": "O1", "risk_decisiontools:102": "ST1",
    "risk_decisiontools:103": "ST2", "risk_decisiontools:104": "ST1",
    "risk_decisiontools:105": "ST3", "risk_decisiontools:106": "ST1",
    "risk_decisiontools:107": "ST2",
    "savi:15": "PV1", "simmer:36": "O1", "simul8:62": "O1", "simul8:82": "A4",
    "survhe:1": "F0b", "survhe:2": "F0", "survhe:3": "FBAYES", "survhe:4": "FBAYES",
    "survhe:5": "EXP", "survhe:6": "WEIB", "survhe:7": "WEIB", "survhe:8": "GAMMA",
    "survhe:9": "GENGAMMA", "survhe:10": "GENF", "survhe:11": "GOMP", "survhe:12": "LLOGIS",
    "survhe:13": "LNORM", "survhe:14": "SPLINEFIT", "survhe:15": "POLYWEIB", "survhe:16": "CV1",
    "survhe:17": "FITCTRL", "survhe:18": "FBAYES", "survhe:22": "P1", "survhe:23": "P2",
    "survhe:24": "EXTRAP", "survhe:26": "CV3", "survhe:32": "M2", "survhe:35": "IPD2",
    "survhe:36": "IPD2",
    "treeage:32": "BI2", "treeage:52": "T2", "treeage:87": "D1", "treeage:88": "F0",
    "treeage:89": "P1", "treeage:90": "P3", "treeage:91": "H2", "treeage:92": "H1",
    "treeage:93": "H1", "treeage:94": "G1", "treeage:95": "P1", "treeage:96": "J1",
    "treeage:97": "T2", "treeage:98": "C1", "treeage:99": "C1", "treeage:100": "FIXWEIB",
    "treeage:101": "CROSSOVER", "treeage:102": "D1", "treeage:155": "BI1", "treeage:156": "BI3",
    "voi:25": "PV1", "voi:26": "PV1",
    "warden:14": "S1", "warden:15": "S2", "warden:16": "S3", "warden:17": "S4", "warden:18": "E5",
    "warden:19": "S3", "warden:20": "S5", "warden:26": "U1",
}


def read(path):
    with open(path, encoding="utf-8", newline="") as h:
        return list(csv.DictReader(h))


def write(path, rows, fields):
    with open(path, "w", encoding="utf-8", newline="") as h:
        w = csv.DictWriter(h, fieldnames=fields, quoting=csv.QUOTE_NONNUMERIC,
                           lineterminator="\n")
        w.writeheader()
        w.writerows(rows)


pool_g = read(POOL_G)
pool = {r["key"]: r for r in read(POOL)}
problems = []

short = [c[0] for c in CANDIDATES]
if len(set(short)) != len(short):
    problems.append("repeated candidate key")
local = {s: f"g3-{i:03d}" for i, s in enumerate(short, 1)}

# Every pool key exactly once, in exactly one of the two dictionaries.
keys = [r["key"] for r in pool_g]
both = set(MAP) & set(EXCLUDED)
unknown = (set(MAP) | set(EXCLUDED)) - set(keys)
missing = [k for k in keys if k not in MAP and k not in EXCLUDED]
if both or unknown or missing or len(set(keys)) != len(keys):
    problems.append(f"both {sorted(both)}, unknown {sorted(unknown)}, missing {missing}")
bad_target = sorted({v for v in MAP.values() if v not in local})
if bad_target:
    problems.append(f"map targets without a candidate: {bad_target}")
unused = [s for s in short if s not in set(MAP.values())]
if unused:
    problems.append(f"candidates with no tool feature: {unused}")

# Feature names at most 8 words; one-sentence descriptions; no tool named.
tool_words = {"flexsurv", "flexsurvcure", "survhe", "heemod", "hesim", "hero", "herosurv",
              "treeage", "excel", "optquest", "crystal ball", "@risk", "riskoptimizer", "evolver",
              "stattools", "neuraltools", "anylogic", "arena", "simul8", "simmer", "amua",
              "openmarkov", "silverdecisions", "basecase", "dampack", "bcea", "voi", "savi",
              "darth", "darthtools", "darthpack", "warden", "rdecision", "ipdfromkm", "dice",
              "stan", "inla", "msm", "nnet", "solver", "predictor", "who"}
for t in read(TOOLS):
    tool_words.add(t["tool"].lower())
for s, area, feat, desc in CANDIDATES:
    if len(feat.split()) > 8:
        problems.append(f"{s}: feature name over 8 words")
    if not desc.endswith(".") or re.search(r"\.\s+[A-Z]", desc):
        problems.append(f"{s}: description is not one sentence")
    low = desc.lower()
    hit = [w for w in tool_words if re.search(r"(?<![a-z@])" + re.escape(w) + r"(?![a-z])", low)]
    if hit:
        problems.append(f"{s}: description names {hit}")

if problems:
    print("\n".join(problems))
    sys.exit(1)

master = [{"local_id": local[s], "feature": f, "description": d, "area_name": a}
          for s, a, f, d in CANDIDATES]
rows = []
for k in keys:
    if k in MAP:
        rows.append({"key": k, "local_id": local[MAP[k]], "excluded_reason": ""})
    else:
        rows.append({"key": k, "local_id": "", "excluded_reason": EXCLUDED[k]})
write(os.path.join(WORK, "master_g3.csv"), master,
      ["local_id", "feature", "description", "area_name"])
write(os.path.join(WORK, "map_g3.csv"), rows, ["key", "local_id", "excluded_reason"])

tools_by = collections.defaultdict(set)
for k, s in MAP.items():
    tools_by[s].add(pool[k]["tool"])
single = [s for s in short if len(tools_by[s]) == 1]
print(f"written: {len(master)} candidates, {len(rows)} map rows")
print(f"single-tool candidates: {len(single)}")
print("areas:", dict(collections.Counter(c[1] for c in CANDIDATES)))
