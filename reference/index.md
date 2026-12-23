# Package index

## PEx Easy (cohort models)

### About the package

- [`PExEasy`](https://pexeasy.ipen.page/reference/PExEasy-package.md)
  [`PExEasy-package`](https://pexeasy.ipen.page/reference/PExEasy-package.md)
  : PExEasy: point-and-click decision models for health technology
  assessment

### Browser app

- [`run_pexeasy()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  [`pexeasy_app()`](https://pexeasy.ipen.page/reference/run_pexeasy.md)
  : Open the PEx Easy app

### Build and check a model

- [`pex_model()`](https://pexeasy.ipen.page/reference/pex_model.md) :
  Create a PEx Easy model
- [`pex_settings()`](https://pexeasy.ipen.page/reference/pex_settings.md)
  : Settings for a PEx Easy model
- [`pex_analysis_settings()`](https://pexeasy.ipen.page/reference/pex_analysis_settings.md)
  : Analysis settings saved with a PEx Easy model
- [`pex_validate()`](https://pexeasy.ipen.page/reference/pex_validate.md)
  : Check a PEx Easy model
- [`pex_checklist()`](https://pexeasy.ipen.page/reference/pex_checklist.md)
  : List what a model needs before its results are used
- [`pex_event_effects()`](https://pexeasy.ipen.page/reference/pex_event_effects.md)
  : What each event of a simulation changes
- [`pex_example()`](https://pexeasy.ipen.page/reference/pex_example.md)
  : Example PEx Easy models
- [`rate_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`prob_to_rate()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`rescale_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`prob_to_odds()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`odds_to_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`apply_hr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`apply_rr()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`apply_or()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`competing_prob()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  [`rescale_competing()`](https://pexeasy.ipen.page/reference/pex_conversions.md)
  : Convert between rates, probabilities and odds
- [`pex_se_from_ci()`](https://pexeasy.ipen.page/reference/pex_se_from_ci.md)
  : Standard error from a confidence interval
- [`pex_set_covariance()`](https://pexeasy.ipen.page/reference/pex_set_covariance.md)
  : Set standard errors and correlations from a covariance matrix
- [`pex_set_samples()`](https://pexeasy.ipen.page/reference/pex_set_samples.md)
  : Put a set of samples of parameters into a model
- [`tp_exponential()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_gompertz()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_loglogistic()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_lognormal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_gamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_gengamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`tp_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_exponential()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_weibull()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_weibull_ph()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_gompertz()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_loglogistic()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_lognormal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_gamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_gengamma()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_spline()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_spline_odds()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  [`surv_spline_normal()`](https://pexeasy.ipen.page/reference/pex_survival.md)
  : Transition probabilities and survival from parametric survival
  curves
- [`pex_fit_survival()`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  [`summary(`*`<pex_survival_fits>`*`)`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  [`plot(`*`<pex_survival_fits>`*`)`](https://pexeasy.ipen.page/reference/pex_fit_survival.md)
  : Fit survival curves to data
- [`pex_reconstruct_ipd()`](https://pexeasy.ipen.page/reference/pex_reconstruct_ipd.md)
  : Patient data from a published Kaplan-Meier curve
- [`pex_survival_fit()`](https://pexeasy.ipen.page/reference/pex_survival_fit.md)
  : Survival curves from fitted models
- [`pex_survival_curve()`](https://pexeasy.ipen.page/reference/pex_survival_curve.md)
  : Survival curves from published parameters
- [`pex_add_survival_fit()`](https://pexeasy.ipen.page/reference/pex_add_survival_fit.md)
  : Add a fitted survival curve to a model

### Run and analyse

- [`summary(`*`<pex_results>`*`)`](https://pexeasy.ipen.page/reference/pex_run.md)
  [`pex_run()`](https://pexeasy.ipen.page/reference/pex_run.md) : Run
  the base case of a PEx Easy model
- [`pex_icer()`](https://pexeasy.ipen.page/reference/pex_icer.md) : Full
  incremental cost-effectiveness analysis
- [`pex_compare()`](https://pexeasy.ipen.page/reference/pex_compare.md)
  : Compare strategies with one comparator
- [`pex_horizon()`](https://pexeasy.ipen.page/reference/pex_horizon.md)
  : Results by time horizon
- [`pex_by_state()`](https://pexeasy.ipen.page/reference/pex_by_state.md)
  : Results by health state
- [`pex_survival_summary()`](https://pexeasy.ipen.page/reference/pex_survival_summary.md)
  : Survival of each strategy
- [`pex_compare_observed()`](https://pexeasy.ipen.page/reference/pex_compare_observed.md)
  : Compare the model's survival with observed survival
- [`pex_run_dsa()`](https://pexeasy.ipen.page/reference/pex_run_dsa.md)
  : Run a deterministic (one-way) sensitivity analysis
- [`pex_dsa_fill_ranges()`](https://pexeasy.ipen.page/reference/pex_dsa_fill_ranges.md)
  : Fill missing DSA ranges from the PSA distributions
- [`pex_tornado()`](https://pexeasy.ipen.page/reference/pex_tornado.md)
  : Tornado diagram data from a DSA
- [`pex_threshold()`](https://pexeasy.ipen.page/reference/pex_threshold.md)
  : Threshold analysis of one parameter
- [`pex_twoway()`](https://pexeasy.ipen.page/reference/pex_twoway.md) :
  Two-way sensitivity analysis
- [`pex_calibrate()`](https://pexeasy.ipen.page/reference/pex_calibrate.md)
  : Calibrate parameters to targets
- [`pex_compare_targets()`](https://pexeasy.ipen.page/reference/pex_compare_targets.md)
  : Compare the model with its calibration targets
- [`pex_run_scenarios()`](https://pexeasy.ipen.page/reference/pex_run_scenarios.md)
  : Run a scenario analysis
- [`pex_apply_scenario()`](https://pexeasy.ipen.page/reference/pex_apply_scenario.md)
  : Apply a scenario to a PEx Easy model
- [`pex_compare_scenarios()`](https://pexeasy.ipen.page/reference/pex_compare_scenarios.md)
  : Compare strategies in every scenario
- [`pex_set_subgroups()`](https://pexeasy.ipen.page/reference/pex_set_subgroups.md)
  : Set the subgroups of a model from a table
- [`pex_run_subgroups()`](https://pexeasy.ipen.page/reference/pex_run_subgroups.md)
  : Run the subgroups of a model and pool them
- [`pex_compare_subgroups()`](https://pexeasy.ipen.page/reference/pex_compare_subgroups.md)
  : Compare strategies in every subgroup and in the population
- [`pex_run_psa()`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  [`as.data.frame(`*`<pex_psa>`*`)`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  [`summary(`*`<pex_psa>`*`)`](https://pexeasy.ipen.page/reference/pex_run_psa.md)
  : Run a probabilistic sensitivity analysis
- [`pex_psa()`](https://pexeasy.ipen.page/reference/pex_psa.md) : A PSA
  made elsewhere
- [`pex_sample_parameters()`](https://pexeasy.ipen.page/reference/pex_sample_parameters.md)
  : Sample parameter values for probabilistic sensitivity analysis
- [`pex_ceac()`](https://pexeasy.ipen.page/reference/pex_ceac.md) :
  Cost-effectiveness acceptability curve
- [`pex_evpi()`](https://pexeasy.ipen.page/reference/pex_evpi.md) :
  Expected value of perfect information
- [`pex_evppi()`](https://pexeasy.ipen.page/reference/pex_evppi.md) :
  Expected value of partial perfect information
- [`pex_evsi()`](https://pexeasy.ipen.page/reference/pex_evsi.md) :
  Expected value of sample information
- [`pex_enbs()`](https://pexeasy.ipen.page/reference/pex_enbs.md) :
  Expected net benefit of sampling
- [`pex_expected_loss()`](https://pexeasy.ipen.page/reference/pex_expected_loss.md)
  : Expected loss curves
- [`pex_population()`](https://pexeasy.ipen.page/reference/pex_population.md)
  : Number of people a decision affects
- [`pex_convergence()`](https://pexeasy.ipen.page/reference/pex_convergence.md)
  : Convergence of a probabilistic sensitivity analysis
- [`pex_replicate()`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  [`summary(`*`<pex_replicate>`*`)`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  [`print(`*`<pex_replicate>`*`)`](https://pexeasy.ipen.page/reference/pex_replicate.md)
  : Repeat a simulation's base case with other patients
- [`pex_budget_impact()`](https://pexeasy.ipen.page/reference/pex_budget_impact.md)
  : Budget impact analysis

### Plots and diagrams

- [`pex_plot_trace()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_survival()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_tornado()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_ce_plane()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_frontier()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_ceac()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_expected_loss()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_evpi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_evppi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_evsi()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_enbs()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_convergence()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_replicate()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_horizon()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_scenarios()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_subgroups()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_threshold()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_twoway()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  [`pex_plot_budget_impact()`](https://pexeasy.ipen.page/reference/pex_plots.md)
  : Plot PEx Easy results
- [`pex_plot_calibration()`](https://pexeasy.ipen.page/reference/pex_plot_calibration.md)
  : Plot the calibration targets over the model's shares
- [`pex_diagram_svg()`](https://pexeasy.ipen.page/reference/pex_diagram_svg.md)
  : State-transition, event or tree diagram as SVG

### Save and export

- [`pex_to_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  [`pex_from_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  [`pex_write_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  [`pex_read_json()`](https://pexeasy.ipen.page/reference/pex_to_json.md)
  : Save and load PEx Easy models as JSON
- [`pex_changes()`](https://pexeasy.ipen.page/reference/pex_changes.md)
  : List the changes between two versions of a model
- [`pex_to_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  [`pex_from_link()`](https://pexeasy.ipen.page/reference/pex_to_link.md)
  : Share PEx Easy models as links
- [`pex_to_r_script()`](https://pexeasy.ipen.page/reference/pex_to_r_script.md)
  : Export a PEx Easy model as an R script
- [`pex_report()`](https://pexeasy.ipen.page/reference/pex_report.md) :
  Write a report of a PEx Easy model
- [`pex_methods()`](https://pexeasy.ipen.page/reference/pex_methods.md)
  : Write the methods of a PEx Easy model

## WARDEN engine: main modelling functions

Functions of the WARDEN package, which PExEasy includes.

### Core Functions

- [`run_sim()`](https://pexeasy.ipen.page/reference/run_sim.md) : Run
  the simulation
- [`run_sim_parallel()`](https://pexeasy.ipen.page/reference/run_sim_parallel.md)
  : Run simulations in parallel mode (at the simulation level)
- [`validate_model()`](https://pexeasy.ipen.page/reference/validate_model.md)
  : Validate model inputs before running
- [`add_item()`](https://pexeasy.ipen.page/reference/add_item.md) :
  Define or append model inputs
- [`add_reactevt()`](https://pexeasy.ipen.page/reference/add_reactevt.md)
  : Define the modifications to other events, costs, utilities, or other
  items affected by the occurrence of the event
- [`add_tte()`](https://pexeasy.ipen.page/reference/add_tte.md) : Define
  events and the initial event time
- [`new_event()`](https://pexeasy.ipen.page/reference/new_event.md) :
  Add events to the queue for a patient
- [`modify_event()`](https://pexeasy.ipen.page/reference/modify_event.md)
  : Modify or add events for a patient
- [`remove_event()`](https://pexeasy.ipen.page/reference/remove_event.md)
  : Remove events for a patient
- [`get_event()`](https://pexeasy.ipen.page/reference/get_event.md) :
  Get a specific event time
- [`has_event()`](https://pexeasy.ipen.page/reference/has_event.md) :
  Check if a patient has a specific event in the queue
- [`next_event()`](https://pexeasy.ipen.page/reference/next_event.md) :
  Get the next events in the queue
- [`next_event_pt()`](https://pexeasy.ipen.page/reference/next_event_pt.md)
  : Get the next events in the queue for a specific patient
- [`queue_empty()`](https://pexeasy.ipen.page/reference/queue_empty.md)
  : Check if the event queue is empty
- [`queue_size()`](https://pexeasy.ipen.page/reference/queue_size.md) :
  Get the Size of the Event Queue
- [`queue_create()`](https://pexeasy.ipen.page/reference/queue_create.md)
  : Create a New Event Queue
- [`pop_event()`](https://pexeasy.ipen.page/reference/pop_event.md) :
  Remove the next event from the queue
- [`pop_and_return_event()`](https://pexeasy.ipen.page/reference/pop_and_return_event.md)
  : Pop and return the next event

### Resource constrained specific functions

- [`resource_discrete()`](https://pexeasy.ipen.page/reference/resource_discrete.md)
  : Create a discrete resource
- [`shared_input()`](https://pexeasy.ipen.page/reference/shared_input.md)
  : Shared input object
- [`discrete_resource_clone()`](https://pexeasy.ipen.page/reference/discrete_resource_clone.md)
  : Clone independent discrete resources
- [`seize()`](https://pexeasy.ipen.page/reference/seize.md) : Seize a
  discrete resource
- [`release()`](https://pexeasy.ipen.page/reference/release.md) :
  Release a discrete resource
- [`release_if_using()`](https://pexeasy.ipen.page/reference/release_if_using.md)
  : Release a discrete resource only if using
- [`seize_all()`](https://pexeasy.ipen.page/reference/seize_all.md) :
  Seize multiple discrete resources atomically
- [`release_all()`](https://pexeasy.ipen.page/reference/release_all.md)
  : Release multiple discrete resources
- [`release_all_if_using()`](https://pexeasy.ipen.page/reference/release_all_if_using.md)
  : Release multiple discrete resources (using only)
- [`shared_incr()`](https://pexeasy.ipen.page/reference/shared_incr.md)
  : Increment a shared counter
- [`shared_decr()`](https://pexeasy.ipen.page/reference/shared_decr.md)
  : Decrement a shared counter

### Auxiliary Functions

- [`create_indicators()`](https://pexeasy.ipen.page/reference/create_indicators.md)
  : Creates a vector of indicators (0 and 1) for sensitivity/DSA
  analysis

- [`sens_iterator()`](https://pexeasy.ipen.page/reference/sens_iterator.md)
  : Create an iterator based on sens of the current iteration within a
  scenario (DSA)

- [`pick_psa()`](https://pexeasy.ipen.page/reference/pick_psa.md) :

  Helper function to create a list with random draws or whenever a
  series of functions needs to be called. Can be implemented within
  `pick_val_v`.

- [`pick_val_v()`](https://pexeasy.ipen.page/reference/pick_val_v.md) :
  Select which values should be applied in the corresponding loop for
  several values (vector or list).

- [`input_block()`](https://pexeasy.ipen.page/reference/input_block.md)
  : Build an input block for automatic parameter selection

- [`replicate_profiles()`](https://pexeasy.ipen.page/reference/replicate_profiles.md)
  : Replicate profiles data.frame

### Summary Functions

- [`ceac_des()`](https://pexeasy.ipen.page/reference/ceac_des.md) :
  Calculate the cost-effectiveness acceptability curve (CEAC) for a DES
  model with a PSA result
- [`evpi_des()`](https://pexeasy.ipen.page/reference/evpi_des.md) :
  Calculate the Expected Value of Perfect Information (EVPI) for a DES
  model with a PSA result
- [`summary_results_det()`](https://pexeasy.ipen.page/reference/summary_results_det.md)
  : Deterministic results for a specific treatment
- [`summary_results_sens()`](https://pexeasy.ipen.page/reference/summary_results_sens.md)
  : Summary of sensitivity outputs for a treatment
- [`summary_results_sim()`](https://pexeasy.ipen.page/reference/summary_results_sim.md)
  : Summary of PSA outputs for a treatment

## WARDEN engine: statistics functions

### Auxiliary Functions

- [`draw_tte()`](https://pexeasy.ipen.page/reference/draw_tte.md) : Draw
  a time to event from a list of parametric survival functions
- [`random_stream()`](https://pexeasy.ipen.page/reference/random_stream.md)
  : Creates an environment (similar to R6 class) of random uniform
  numbers to be drawn from
- [`luck_adj()`](https://pexeasy.ipen.page/reference/luck_adj.md) :
  Perform luck adjustment
- [`qtimecov()`](https://pexeasy.ipen.page/reference/qtimecov.md) : Draw
  time-to-event with time-dependent covariates and luck adjustment
- [`adj_val()`](https://pexeasy.ipen.page/reference/adj_val.md) :
  Adjusted Value Calculation
- [`waning_hr()`](https://pexeasy.ipen.page/reference/waning_hr.md) :
  Compute effective hazard ratio with treatment waning
- [`draw_categorical()`](https://pexeasy.ipen.page/reference/draw_categorical.md)
  : Draw a categorical index from probabilities
- [`qcategorical()`](https://pexeasy.ipen.page/reference/qcategorical.md)
  : Quantile function for categorical distribution
- [`scale_remaining_time()`](https://pexeasy.ipen.page/reference/scale_remaining_time.md)
  : Scale remaining time to an event by a hazard ratio

### Distributions Functions

- [`cond_dirichlet()`](https://pexeasy.ipen.page/reference/cond_dirichlet.md)
  : Calculate conditional dirichlet values
- [`cond_mvn()`](https://pexeasy.ipen.page/reference/cond_mvn.md) :
  Calculate conditional multivariate normal values
- [`rgamma_mse()`](https://pexeasy.ipen.page/reference/rgamma_mse.md) :
  Draw from a gamma distribution based on mean and se
- [`qgamma_mse()`](https://pexeasy.ipen.page/reference/qgamma_mse.md) :
  Use quantiles from a gamma distribution based on mean and se
- [`rpoisgamma()`](https://pexeasy.ipen.page/reference/rpoisgamma.md) :
  Draw time to event (tte) from a Poisson or Poisson-Gamma (PG)
  Mixture/Negative Binomial (NB) Process
- [`rpoisgamma_rcpp()`](https://pexeasy.ipen.page/reference/rpoisgamma_rcpp.md)
  : Draw time to event (tte) from a Poisson or Poisson-Gamma (PG)
  Mixture/Negative Binomial (NB) Process using C++
- [`qbeta_mse()`](https://pexeasy.ipen.page/reference/qbeta_mse.md) :
  Draw from a beta distribution based on mean and se (quantile)
- [`qcond_exp()`](https://pexeasy.ipen.page/reference/qcond_exp.md) :
  Conditional quantile function for exponential distribution
- [`qcond_gamma()`](https://pexeasy.ipen.page/reference/qcond_gamma.md)
  : Conditional quantile function for gamma distribution
- [`qcond_gompertz()`](https://pexeasy.ipen.page/reference/qcond_gompertz.md)
  : Quantile function for conditional Gompertz distribution (lower bound
  only)
- [`qcond_llogis()`](https://pexeasy.ipen.page/reference/qcond_llogis.md)
  : Conditional quantile function for loglogistic distribution
- [`qcond_lnorm()`](https://pexeasy.ipen.page/reference/qcond_lnorm.md)
  : Conditional quantile function for lognormal distribution
- [`qcond_norm()`](https://pexeasy.ipen.page/reference/qcond_norm.md) :
  Conditional quantile function for normal distribution
- [`qcond_weibull()`](https://pexeasy.ipen.page/reference/qcond_weibull.md)
  : Conditional quantile function for weibull distribution
- [`qcond_weibullPH()`](https://pexeasy.ipen.page/reference/qcond_weibullPH.md)
  : Conditional quantile function for WeibullPH (flexsurv)
- [`rbeta_mse()`](https://pexeasy.ipen.page/reference/rbeta_mse.md) :
  Draw from a beta distribution based on mean and se
- [`rcond_gompertz()`](https://pexeasy.ipen.page/reference/rcond_gompertz.md)
  : Draw from a conditional Gompertz distribution (lower bound only)
- [`rcond_gompertz_lu()`](https://pexeasy.ipen.page/reference/rcond_gompertz_lu.md)
  : Draw from a conditional Gompertz distribution (lower and upper
  bound)
- [`rdirichlet()`](https://pexeasy.ipen.page/reference/rdirichlet.md) :
  Draw from a dirichlet distribution based on number of counts in
  transition. Adapted from brms::rdirichlet
- [`rdirichlet_prob()`](https://pexeasy.ipen.page/reference/rdirichlet_prob.md)
  : Draw from a dirichlet distribution based on mean transition
  probabilities and standard errors
- [`pcond_gompertz()`](https://pexeasy.ipen.page/reference/pcond_gompertz.md)
  : Survival Probaility function for conditional Gompertz distribution
  (lower bound only)

## WARDEN engine: other functions and utilities

- [`disc_cycle_v()`](https://pexeasy.ipen.page/reference/disc_cycle_v.md)
  : Cycle discounting for vectors
- [`disc_instant_v()`](https://pexeasy.ipen.page/reference/disc_instant_v.md)
  : Calculate instantaneous discounted costs or qalys for vectors
- [`disc_ongoing_v()`](https://pexeasy.ipen.page/reference/disc_ongoing_v.md)
  : Calculate discounted costs and qalys between events for vectors
- [`ast_as_list()`](https://pexeasy.ipen.page/reference/ast_as_list.md)
  : Transform a substituted expression to its Abstract Syntax Tree (AST)
  as a list
- [`extract_elements_from_list()`](https://pexeasy.ipen.page/reference/extract_elements_from_list.md)
  : Extracts items and events by looking into assignments, modify_event
  and new_event
- [`extract_from_reactions()`](https://pexeasy.ipen.page/reference/extract_from_reactions.md)
  : Extract all items and events and their interactions from the event
  reactions list
- [`extract_psa_result()`](https://pexeasy.ipen.page/reference/extract_psa_result.md)
  : Extract PSA results from a treatment
- [`tte.df`](https://pexeasy.ipen.page/reference/tte.df.md) : Example
  TTE IPD data

## WARDEN engine: deprecated functions

- [`add_item2()`](https://pexeasy.ipen.page/reference/add_item2.md) :
  Define parameters that may be used in model calculations (uses
  expressions)
- [`modify_item()`](https://pexeasy.ipen.page/reference/modify_item.md)
  : Modify the value of existing items
- [`modify_item_seq()`](https://pexeasy.ipen.page/reference/modify_item_seq.md)
  : Modify the value of existing items
- [`disc_cycle()`](https://pexeasy.ipen.page/reference/disc_cycle.md) :
  Cycle discounting
- [`disc_instant()`](https://pexeasy.ipen.page/reference/disc_instant.md)
  : Calculate instantaneous discounted costs or qalys
- [`disc_ongoing()`](https://pexeasy.ipen.page/reference/disc_ongoing.md)
  : Calculate discounted costs and qalys between events
