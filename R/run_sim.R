# Changed for PExEasy (December 2026, see inst/COPYRIGHTS): each simulation and
# each patient draws from a random number stream of its own (rng_states()), and
# `simulations` runs some of the simulations alone, with the same results.

#' Run the simulation
#'
#' @param arm_list A vector of the names of the interventions evaluated in the simulation
#' @param sensitivity_inputs A list of sensitivity inputs that do not change within a sensitivity in a similar fashion to common_all_inputs, etc
#' @param common_all_inputs A list of inputs common across patients that do not change within a simulation
#' @param common_pt_inputs A list of inputs that change across patients but are not affected by the intervention
#' @param unique_pt_inputs A list of inputs that change across each intervention
#' @param init_event_list A list of initial events and event times. If no initial events are given, a "Start" event at time 0 is created automatically
#' @param evt_react_list A list of event reactions
#' @param util_ongoing_list Vector of QALY named variables that are accrued at an ongoing basis (discounted using drq)
#' @param util_instant_list Vector of QALY named variables that are accrued instantaneously at an event (discounted using drq)
#' @param util_cycle_list Vector of QALY named variables that are accrued in cycles (discounted using drq)
#' @param cost_ongoing_list Vector of cost named variables that are accrued at an ongoing basis (discounted using drc)
#' @param cost_instant_list Vector of cost named variables that are accrued instantaneously at an event (discounted using drc)
#' @param cost_cycle_list Vector of cost named variables that are accrued in cycles (discounted using drc)
#' @param other_ongoing_list Vector of other named variables that are accrued at an ongoing basis (discounted using drq)
#' @param other_instant_list Vector of other named variables that are accrued instantaneously at an event (discounted using drq)
#' @param npats The number of patients to be simulated (it will simulate npats * length(arm_list))
#' @param n_sim The number of simulations to run per sensitivity
#' @param psa_bool A boolean to determine if PSA should be conducted. If n_sim > 1 and psa_bool = FALSE, the differences between simulations will be due to sampling
#' @param sensitivity_bool A boolean to determine if Scenarios/DSA should be conducted. 
#' @param sensitivity_names A vector of scenario/DSA names that can be used to select the right sensitivity (e.g., c("Scenario_1", "Scenario_2")). The parameter "sens_name_used" is created from it which corresponds to the one being used for each iteration.
#' @param n_sensitivity Number of sensitivity analysis (DSA or Scenarios) to run. It will be interacted with sensitivity_names argument if not null (n_sensitivityitivity = n_sensitivity * length(sensitivity_names)). For DSA, it should be as many parameters as there are. For scenario, it should be 1.
#' @param input_out A vector of variables to be returned in the output data frame
#' @param ipd Integer taking value 1 for full IPD data returned, and 2 IPD data but aggregating events (returning last value for numeric/character/factor variables. For other objects (e.g., matrices), the IPD will still be returned as the aggregation rule is not clear). Other values mean no IPD data returned (removes non-numerical or length>1 items)
#' @param constrained Boolean, FALSE by default, which runs the simulation with patients not interacting with each other, TRUE if resources are shared within an arm (allows constrained resources)
#' @param timed_freq If NULL, it does not produce any timed outputs. Otherwise should be a number (e.g., every 1 year)
#' @param debug If TRUE, will generate a log file
#' @param accum_backwards If TRUE, the ongoing accumulators will count backwards (i.e., the current value is applied until the previous update). If FALSE, the current value is applied between the current event and the next time it is updated. Recommended for resource-constrained models where queue waits make future event times unpredictable. With TRUE, ongoing values are computed at each event for the interval just completed, avoiding prospective errors from [adj_val()].
#' @param continue_on_error If TRUE, on error it will attempt to continue by skipping the current simulation 
#' @param seed Starting seed of the random numbers of the whole analysis: any
#'   integer that [set.seed()] takes. If NULL, it is 1.
#' @param simulations NULL (every simulation) or the numbers of the
#'   simulations to run, from 1 to `n_sim`. Each keeps its own random numbers,
#'   so its results are those it has when all are run; the results of the
#'   others are left out.
#' @param event_streams NULL, or the names of the model's events: each
#'   patient's reactions to each of these events then draw from a random
#'   number stream of their own (the k-th name's: the patient's substream 1 +
#'   the number of arms + k), the same in every arm, so that a wait for a
#'   resource, or an arm that changes the order of a patient's events, changes
#'   no other event's numbers (PExEasy, D397). The draws of the first events
#'   stay on the patient's first substream, as without it.
#'
#' @return A list of data frames with the simulation results
#' @importFrom progressr with_progress
#' @importFrom progressr handlers
#' @importFrom progressr handler_txtprogressbar
#' @importFrom progressr progressor
#' @importFrom stats setNames
#' 
#' @export
#' @details This function is slightly different from `run_sim_parallel`.
#' `run_sim_parallel` only runs multiple-core at the simulation level.
#' `run_sim` uses only-single core.
#' `run_sim` can be more efficient if using only one simulation (e.g., deterministic),
#'  while `run_sim_parallel` will be more efficient if the number of simulations is >1 (e.g., PSA).
#'  
#'  Event ties are processed in the order declared within the `init_event_list` argument (`evts` argument within the first sublist of that object).
#'  To do so, the program automatically adds a sequence from to 0 to the (number of events - 1) times 1e-10 to add to the event times when selecting the event with minimum time.
#'  This time has been selected as it's relatively small yet not so small as to be ignored by which.min (see .Machine for more details)
#'  
#'  A list of protected objects that should not be used by the user as input names  or in the global environment to avoid the risk of overwriting them is as follows:
#'  c("arm", "arm_list", "categories_for_export", "cur_evtlist", "curtime", "evt", "i", "pat_i", "prevtime", "sens", "simulation", "sens_name_used","list_env","uc_lists","npats","ipd").
#'  
#'  The engine uses the L'Ecuyer-CMRG for the random number generator. 
#'  From the state that `set.seed(seed)` gives, each simulation draws its own
#'  inputs from a substream of its own, and each patient draws from a stream of
#'  its own ([parallel::nextRNGStream()]): its inputs from the stream's start,
#'  its events, the same in every arm, from the stream's first substream, and
#'  its inputs in each arm from the next ones. Patient i of simulation k takes
#'  the ((k - 1) * npats + i)-th stream, so no two simulations or patients
#'  share random numbers, and adding an arm at the end leaves the other arms'
#'  results as they were. PExEasy's simulation engine gives the patients these
#'  streams in place of WARDEN's seeds, which gave consecutive patients related
#'  numbers and let simulations share patients.
#'  
#'  If no `drc` or `drq` parameters are passed within `sensitivity` or `common_all` input lists, these are assigned a default value 0.03 for discounting costs, QALYs and others.
#'  
#'  Ongoing items will look backward to the last time updated when performing the discounting and accumulation.
#'  This means that the user does not necessarily need to keep updating the value, but only add it when the value
#'  changes looking forward (e.g., o_q = utility at event 1, at event 2 utility does not change, but at event 3 it does,
#'  so we want to make sure to add o_q = utility at event 3 before updating utility. The program will automatically 
#'  look back until event 1). Note that in previous versions of the package backward was the default, and now this has switched to forward.
#'  
#'  The requirement to use `modify_item` if using `accum_backwards = TRUE`, is no longer the case thanks to a new method using active bindings, so it can be used normally.
#'   
#'  It is important to note that the QALYs and Costs (ongoing or instant or per cycle) used should be of length 1. 
#'  If they were of length > 1, the model would expand the data,
#'   so instead of having each event as a row, the event would have N rows (equal to the length of the costs/qalys to discount passed). 
#'   This means more processing of the results data would be needed in order for it to provide the correct results.
#'    
#'  If the `cycle` lists are used, then it is expected the user will declare as well the name of the variable
#'   pasted with `cycle_l` and `cycle_starttime` (e.g., c_default_cycle_l and c_default_cycle_starttime) to 
#'   ensure the discounting can be computed using cycles, with cycle_l being the cycle length, and cycle_starttime 
#'   being the starting time in which the variable started counting. Optionally, `max_cycles` must also be added (if no
#'   maximum number of cycles, it should be set equal to NA).
#'   
#'  `debug = TRUE` will export a log file with the timestamp up the error in the main working directory. Note that
#'  using this mode without modify_item or modify_item_seq may lead to inaccuracies if assignments are done in non-standard ways,
#'  as the AST may not catch all the relevant assignments (e.g., an assigment like assign(paste("x_",i),5)
#'   in a loop will not be identified).
#'  
#'  `continue_on_error` will skip the current simulation (so it won't continue for the rest of patient-arms) if TRUE.
#'   Note that this will make the progress bar not correct, as a set of patients that were expected to be run is not.
#'
#' @examples
#' common_all_inputs <-add_item(
#' util.sick = 0.8,
#' util.sicker = 0.5,
#' cost.sick = 3000,
#' cost.sicker = 7000,
#' cost.int = 1000,
#' coef_noint = log(0.2),
#' HR_int = 0.8,
#' drc = 0.035, #different values than what's assumed by default
#' drq = 0.035,
#' random_seed_sicker_i = sample.int(100000,5,replace = FALSE)
#' )
#' 
#' common_pt_inputs <- add_item(death= max(0.0000001,rnorm(n=1, mean=12, sd=3))) 
#' 
#' unique_pt_inputs <- add_item(fl.sick = 1,
#'                              q_default = util.sick,
#'                              c_default = cost.sick + if(arm=="int"){cost.int}else{0}) 
#'                              
#' init_event_list <- 
#' add_tte(arm=c("noint","int"), evts = c("sick","sicker","death") ,input={
#'   sick <- 0
#'   sicker <- draw_tte(1,dist="exp",
#'    coef1=coef_noint, beta_tx = ifelse(arm=="int",HR_int,1),
#'     seed = random_seed_sicker_i[i])
#'   
#' })   
#' 
#' evt_react_list <-
#' add_reactevt(name_evt = "sick",
#'              input = {}) |>
#'   add_reactevt(name_evt = "sicker",
#'                input = {
#'                  q_default <- util.sicker
#'                  c_default <- cost.sicker + if(arm=="int"){cost.int}else{0}
#'                  fl.sick <- 0
#'                }) |>
#'   add_reactevt(name_evt = "death",
#'                input = {
#'                  q_default <- 0
#'                  c_default <- 0
#'                  curtime <- Inf
#'                }) 
#'                
#' util_ongoing <- "q_default"
#' cost_ongoing <- "c_default"
#'                           
#' 
#' run_sim(arm_list=c("int","noint"),
#' common_all_inputs = common_all_inputs,
#' common_pt_inputs = common_pt_inputs,
#' unique_pt_inputs = unique_pt_inputs,
#' init_event_list = init_event_list,
#' evt_react_list = evt_react_list,
#' util_ongoing_list = util_ongoing,
#' cost_ongoing_list = cost_ongoing,
#' npats = 2,
#' n_sim = 1,
#' psa_bool = FALSE,
#' ipd = 1)
#' 

run_sim <- function(arm_list=c("int","noint"),
                   sensitivity_inputs=NULL,
                   common_all_inputs=NULL,
                   common_pt_inputs=NULL,
                   unique_pt_inputs=NULL,
                   init_event_list = NULL,
                   evt_react_list = evt_react_list,
                   util_ongoing_list = NULL,
                   util_instant_list = NULL,
                   util_cycle_list = NULL,
                   cost_ongoing_list = NULL,
                   cost_instant_list = NULL,
                   cost_cycle_list = NULL,
                   other_ongoing_list = NULL,
                   other_instant_list = NULL,
                   npats=500,
                   n_sim=1,
                   psa_bool = NULL,
                   sensitivity_bool = FALSE,
                   sensitivity_names = NULL,
                   n_sensitivity = 1,
                   input_out = character(),
                   ipd = 1,
                   constrained = FALSE,
                   timed_freq = NULL,
                   debug = FALSE,
                   accum_backwards = FALSE,
                   continue_on_error = FALSE,
                   seed = NULL, simulations = NULL, event_streams = NULL){


  # # ---- Error-context beacon (for clean messages; keeps base traceback) ----
  .warden_ctx <- new.env(parent = emptyenv())
  .warden_ctx$last <- NULL
  .set_last_ctx(stage="Error in setup:initial code setup", .warden_ctx = .warden_ctx)
  
  log_sink <- new.env(parent = emptyenv())
  log_sink$entries <- list()
  
  on.exit({
    do.call(RNGkind, as.list(rng_kind_store))
    if (debug) export_log(lapply(log_sink$entries, transform_debug),
                          paste0("log_model_", format(Sys.time(), "%Y_%m_%d_%Hh_%mm_%Ss"), ".txt"))
    ctx <- .warden_ctx$last
    
    message(
      paste0(ctx$stage,"; ",
             ifelse(!is.na(ctx$sens),paste0("Analysis ", ctx$sens,"; "),""),
             ifelse(!is.na(ctx$simulation),paste0("Simulation ", ctx$simulation,"; "),""),
             ifelse(!is.na(ctx$arm),paste0("Arm ", ctx$arm,"; "),""),
             ifelse(!is.na(ctx$patient_id),paste0("Patient ", ctx$patient_id,"; "),""),
             ifelse(!is.na(ctx$event),paste0("Event ", ctx$event,"; "),""),
             ifelse(!is.na(ctx$time),paste0("Time ", ctx$time,"; "),"")
    ))
    
   if(ctx$stage!="Simulation finalized"){message("An error occurred somewhere. Traceback available through traceback()")}
   
  }, add=TRUE)
  
  
# Set-up basics -----------------------------------------------------------

  #Store original rng kind and use L'Ecuyer-CMRG 
  rng_kind_store <- RNGkind()
  RNGkind("L'Ecuyer-CMRG")
  
  #Stop simulation if forbidden objects are used.
  list_forbidden_names <-  c("arm", "arm_list", "categories_for_export", "cur_evtlist", "curtime", "evt", "i", "pat_i", "prevtime", "sens", "simulation", "sens_name_used","list_env","uc_lists","npats","ipd") 
  matched_list_forbidden <- which(list_forbidden_names %in% c(
    ls(parent.frame()),
    names(common_all_inputs),
    names(sensitivity_inputs),
    names(common_pt_inputs),
    names(unique_pt_inputs),
    names(arm_list),
    names(evt_react_list)
  )
  )
  
  if(  length(matched_list_forbidden)>0){
    stop(paste0("Name(s) or object: `", list_forbidden_names[matched_list_forbidden],"` defined belong to the list of forbidden names, which can cause issues in the model.
    This is likely caused by an object being declared in the parent/global environment (e.g., `i`) or in the inputs. 
    You can use functions like find('i') to help you locate them. 
    Please remove or rename those objects. See run_sim or run_sim_parallel for a full list of these names.\n"))
  }
  
  if(length(names(evt_react_list)) != length(init_event_list[[1]][["evts"]])){
    dif <- setdiff(names(evt_react_list),init_event_list[[1]][["evts"]])
    stop(paste0("Number of events defined in init_event_list first sublist `evts` is not equal to the number of events defined in evt_react_list.
         Please ensure both have equal length, ",dif," is/are missing from one of the lists."))
  }

  if (anyDuplicated(names(evt_react_list)) > 0L) {
    dupes <- names(evt_react_list)[duplicated(names(evt_react_list))]
    stop("Duplicate reaction(s) found for event(s): ", paste(dupes, collapse = ", "),
         ". Make sure that only one reaction has been defined for each event")
  }

  arm_list <- arm_list #this is done as otherwise there are problems passing arguments from function to function
  
  #get cost/utility categories
  categories_costs_ongoing <- cost_ongoing_list
  categories_costs_instant <- cost_instant_list
  categories_costs_cycle   <- cost_cycle_list

  categories_utilities_ongoing <- util_ongoing_list
  categories_utilities_instant <- util_instant_list
  categories_utilities_cycle   <- util_cycle_list
 
  categories_other_ongoing <- other_ongoing_list
  categories_other_instant <- other_instant_list
  
  
  #Remove NULL values
  categories_for_export <- unique(
    c(if(!is.null(categories_costs_ongoing)){categories_costs_ongoing},
      if(!is.null(categories_costs_instant)){categories_costs_instant},
      if(!is.null(categories_costs_cycle)){c(categories_costs_cycle,paste0(categories_costs_cycle,"_cycle_l"),paste0(categories_costs_cycle,"_cycle_starttime"),paste0(categories_costs_cycle,"_max_cycles"))},
      if(!is.null(categories_utilities_ongoing)){categories_utilities_ongoing},
      if(!is.null(categories_utilities_instant)){categories_utilities_instant},
      if(!is.null(categories_utilities_cycle)){c(categories_utilities_cycle,paste0(categories_utilities_cycle,"_cycle_l"),paste0(categories_utilities_cycle,"_cycle_starttime"),paste0(categories_utilities_cycle,"_max_cycles"))},
      if(!is.null(categories_other_ongoing)){categories_other_ongoing},
      if(!is.null(categories_other_instant)){categories_other_instant}
    ))
  categories_for_export <- if(is.null(categories_for_export)){character()}else{categories_for_export}
  
  output_sim <- list()
  
  final_log <- list()
  log_list <- list()
  .skip_to_next <- FALSE
  flag_noerr_sim <- TRUE
  
  start_time <-  proc.time()

  

  
# Analysis loop ---------------------------------------------------------

  # Auto-compute n_sensitivity, dsa_names, and per-block n_sens_before offsets
  all_inputs_args     <- list(sensitivity_inputs, common_all_inputs,
                              common_pt_inputs, unique_pt_inputs)
  .all_dsa_names      <- NULL
  .meta_found         <- FALSE
  .n_sensitivity_auto <- 0L
  .n_before_offsets   <- integer(4L)
  .running_n          <- 0L
  for (.k in seq_along(all_inputs_args)) {
    .n_before_offsets[.k] <- .running_n
    .meta_k <- attr(all_inputs_args[[.k]], "warden_block_meta")
    if (!is.null(.meta_k) && !is.null(.meta_k$dsa_names)) {
      if (isTRUE(sensitivity_bool)) {
        .meta_found         <- TRUE
        .all_dsa_names      <- union(.all_dsa_names, .meta_k$dsa_names)
        .n_sensitivity_auto <- .n_sensitivity_auto + .meta_k$n_groups
      }
      .running_n <- .running_n + .meta_k$n_groups
    }
  }
  if (isTRUE(sensitivity_bool) && .n_sensitivity_auto > 0L) {
    n_sensitivity <- .n_sensitivity_auto
    message("n_sensitivity auto-detected as ", n_sensitivity, " from input_block metadata")
  }

  if (.meta_found && is.null(sensitivity_names) && !is.null(.all_dsa_names)) {
    sensitivity_names <- .all_dsa_names
    message("sensitivity_names auto-set to c(", paste0('"', sensitivity_names, '"', collapse = ", "), ") from input_block metadata")
  }

  # Build per-sensitivity iteration schedule
  if (!is.null(sensitivity_names) && !is.null(.all_dsa_names)) {
    # Mixed DSA + scenario: DSA names get n_sensitivity slots, others get 1
    .lens       <- ifelse(sensitivity_names %in% .all_dsa_names, n_sensitivity, 1L)
    .sched_name <- rep(sensitivity_names, .lens)
    .sched_iter <- unlist(lapply(.lens, seq_len))
    length_sensitivities <- length(.sched_name)
  } else if (.meta_found && !is.null(sensitivity_names)) {
    # input_block present but dsa_names = NULL: all names are scenarios (1 each)
    .sched_name          <- sensitivity_names
    .sched_iter          <- rep(1L, length(sensitivity_names))
    length_sensitivities <- length(sensitivity_names)
  } else {
    # No input_block metadata: backward-compatible behaviour
    .sched_name <- NULL
    .sched_iter <- NULL
    if (is.null(sensitivity_names)) {
      length_sensitivities <- n_sensitivity
    } else {
      length_sensitivities <- n_sensitivity * length(sensitivity_names)
    }
  }
  
  # Where each simulation's own random numbers and its first patient's stream
  # start, the same in every analysis
  if(is.null(seed)){
    seed <- 1
  }
  if (!is.null(event_streams) && (!is.character(event_streams) || anyNA(event_streams) ||
                                  anyDuplicated(event_streams))) {
    stop("run_sim(): event_streams must be NULL or the names of events, each once.",
         call. = FALSE)
  }
  .rng <- rng_states(seed, n_sim, npats)
  # The simulations to run: all, or some, each with its own random numbers.
  .run_simulations <- seq_len(n_sim)
  if (!is.null(simulations)) {
    if (!is.numeric(simulations) || length(simulations) == 0L || anyNA(simulations) ||
        any(simulations != round(simulations)) || any(simulations < 1 | simulations > n_sim) ||
        anyDuplicated(simulations)) {
      stop("simulations must be distinct whole numbers from 1 to n_sim (", n_sim, ").")
    }
    .run_simulations <- as.integer(simulations)
  }

    progressr::handlers(progressr::handler_txtprogressbar(width=100))
    #Progress is forced here, because otherwise the user could not see this evolve properly.
    progressr::with_progress(interrupts = FALSE, enable = TRUE, cleanup = TRUE, expr= {
     pb <- progressr::progressor(min(npats*length_sensitivities*n_sim,50)) 
      
  #Need to figure out how to distinguish DSA (as many sensitivities as parameters) and Scenarios (as many sensivities as scenarios)
  for (sens in 1:length_sensitivities) {
    .skip_to_next <- FALSE
    
    message(paste0("Analysis number: ",sens))

    start_time_analysis <-  proc.time()

    output_sim[[sens]] <- list() #initialize sensitivity lists
    
    if (!is.null(.sched_name)) {
      sens_name_used  <- .sched_name[sens]
      sens_iter_local <- .sched_iter[sens]
    } else if (!is.null(sensitivity_names)) {
      sens_name_used  <- sensitivity_names[ceiling(sens/n_sensitivity)]
      sens_iter_local <- sens_iterator(sens, n_sensitivity)
    } else {
      sens_name_used  <- ""
      sens_iter_local <- sens_iterator(sens, n_sensitivity)
    }
    
    
    if(debug){
      for (evt in names(evt_react_list)) {
        evt_react_list[[evt]]$debug_vars <- extract_assignment_targets(evt_react_list[[evt]]$react)
      }
    }
    
    input_list_sens <- list(
                       psa_bool = psa_bool,
                       init_event_list = init_event_list,
                       precision_times = if(!is.null(init_event_list)){setNames((seq_along(init_event_list[[1]][["evts"]])-1)*1e-10,
                                                                                init_event_list[[1]][["evts"]])},
                       evt_react_list = evt_react_list,
                       uc_lists = list(util_ongoing_list = util_ongoing_list,
                                       util_instant_list = util_instant_list,
                                       util_cycle_list = util_cycle_list,
                                       cost_ongoing_list = cost_ongoing_list,
                                       cost_instant_list = cost_instant_list,
                                       cost_cycle_list = cost_cycle_list,
                                       other_ongoing_list = other_ongoing_list,
                                       other_instant_list = other_instant_list,
                                       ongoing_inputs = c(
                                         if(!is.null(categories_costs_ongoing)){categories_costs_ongoing},
                                         if(!is.null(categories_utilities_ongoing)){categories_utilities_ongoing},
                                         if(!is.null(categories_other_ongoing)){categories_other_ongoing}
                                       ),
                                       instant_inputs = c(
                                         if(!is.null(categories_costs_instant)){categories_costs_instant},
                                         if(!is.null(categories_utilities_instant)){categories_utilities_instant},
                                         if(!is.null(categories_other_instant)){categories_other_instant}
                                       ),
                                       cycle_inputs = c(
                                         if(!is.null(categories_costs_cycle)){categories_costs_cycle},
                                         if(!is.null(categories_utilities_cycle)){categories_utilities_cycle}
                                       ),
                                       cost_categories_ongoing = categories_costs_ongoing,
                                       l_cost_categories_ongoing = length(categories_costs_ongoing),
                                       cost_categories_instant = categories_costs_instant,
                                       l_cost_categories_instant = length(categories_costs_instant),
                                       cost_categories_cycle = categories_costs_cycle,
                                       l_cost_categories_cycle = length(categories_costs_cycle),
                                       util_categories_ongoing = categories_utilities_ongoing,
                                       l_util_categories_ongoing = length(categories_utilities_ongoing),
                                       util_categories_instant = categories_utilities_instant,
                                       l_util_categories_instant = length(categories_utilities_instant),
                                       util_categories_cycle = categories_utilities_cycle,
                                       l_util_categories_cycle = length(categories_utilities_cycle),
                                       other_categories_ongoing = categories_other_ongoing,
                                       l_other_categories_ongoing = length(categories_other_ongoing),
                                       other_categories_instant = categories_other_instant,
                                       l_other_categories_instant = length(categories_other_instant)
                       ),
                       input_out = unique(c(input_out,categories_for_export)),
                       categories_for_export = categories_for_export,
                       ipd = ipd,
                       arm_list = arm_list,
                       npats = npats,
                       n_sim = n_sim,
                       sensitivity_bool = sensitivity_bool,
                       n_sensitivity = n_sensitivity,
                       length_sensitivities = length_sensitivities,
                       sens = sens,
                       sensitivity_names = sensitivity_names,
                       sens_name_used = sens_name_used,
                       sens_iter_local = sens_iter_local,
                       timed_freq = timed_freq,
                       debug = debug,
                       accum_backwards = accum_backwards,
                       event_streams = event_streams,
                       continue_on_error = continue_on_error,
                       log_list = list(),
                       log_sink = log_sink
                       
    )
    
    set.seed(seed)
    
    
    # Draw Common parameters  -------------------------------
  input_list_sens <- as.environment(input_list_sens)
  parent.env(input_list_sens) <- environment()
  input_list_sens$n_elem_before <- 0L
  input_list_sens$n_sens_before <- .n_before_offsets[1L]

  .set_last_ctx(stage="Error in setup:sensitivity_inputs", sens=sens, .warden_ctx = .warden_ctx)
  
  # Draw Common parameters  -------------------------------
  if(!is.null(sensitivity_inputs)){
    on_error_check({
      load_inputs(inputs = input_list_sens,list_uneval_inputs = sensitivity_inputs)
    }, continue_on_error = continue_on_error)
    if(.skip_to_next){next}
    
    
    if(input_list_sens$debug){ 
      dump_info <- debug_inputs(NULL,input_list_sens)
      
      names(dump_info) <- paste0("Analysis: ", input_list_sens$sens," ", input_list_sens$sens_name_used,
                                 "; Structural"
      )
      
      log_list <- c(log_list,dump_info)
      
      log_add(dump_info)
      
    }
    
  }

# Simulation loop ---------------------------------------------------------
  
      
    for (simulation in .run_simulations) {
      .skip_to_next <- FALSE
      message(paste0("Simulation number: ",simulation))
      .set_last_ctx(stage="Error in setup:simulation_start", sens=sens, simulation=simulation, .warden_ctx = .warden_ctx)
      
      start_time_sim <-  proc.time()
      
      # input_list <- rlang::env_clone(input_list_sens , parent.env(input_list_sens))
      input_list <- new.env(parent = input_list_sens)
      list2env(as.list(input_list_sens), input_list)
      input_list$simulation <- simulation
      input_list$n_sens_before <- .n_before_offsets[2L]

      assign(".Random.seed", .rng$sim[[simulation]], envir = globalenv())

      .set_last_ctx(stage="setup:common_all_inputs", sens=sens, simulation=simulation, .warden_ctx = .warden_ctx)

      # Draw Common parameters  -------------------------------
      if(!is.null(common_all_inputs)){
        on_error_check({
          load_inputs(inputs = input_list,list_uneval_inputs = common_all_inputs)
        }, continue_on_error = continue_on_error)
        if(.skip_to_next){next}
        
        if(input_list_sens$debug){ 
          dump_info <- debug_inputs(input_list_sens,input_list)
          
          
          names(dump_info) <- paste0("Analysis: ", input_list$sens," ", input_list$sens_name_used,
                                     "; Sim: ", input_list$simulation,
                                     "; Statics"
          )
          
          log_list <- c(log_list,dump_info)
          log_add(dump_info)
          
        }
      }
      
      
      if(is.null(input_list$drc)){input_list$drc <- 0.03}
      if(is.null(input_list$drq)){input_list$drq <- 0.03}
      
      # Run engine ----------------------------------------------------------
      # PExEasy (items 254, 258, 260): a run that stops between events,
      # which pex_simulation_start() makes, takes the engine's arguments here
      # from the option it sets, instead of running the engine.
      .engine_hook <- getOption("pexeasy.engine_hook")
      if (is.function(.engine_hook)) {
        .set_last_ctx(stage="Simulation finalized", .warden_ctx = .warden_ctx)
        return(.engine_hook(list(
          constrained = constrained, arm_list = arm_list, common_pt_inputs = common_pt_inputs,
          unique_pt_inputs = unique_pt_inputs, input_list = input_list,
          pt_stream = .rng$pt[[simulation]], n_sens_before_common_pt = .n_before_offsets[3L],
          n_sens_before_unique_pt = .n_before_offsets[4L], .warden_ctx = .warden_ctx,
          sens_name_used = sens_name_used, sens = sens, simulation = simulation)))
      }
      .set_last_ctx(stage="Error in engine:start", sens=sens, simulation=simulation, .warden_ctx = .warden_ctx)
      on_error_check({
        if(constrained){
          final_output <- run_engine_constrained(arm_list=arm_list,
                                 common_pt_inputs=common_pt_inputs,
                                 unique_pt_inputs=unique_pt_inputs,
                                 input_list = input_list,
                                 pb = pb,
                                 pt_stream = .rng$pt[[simulation]],
                                 .warden_ctx = .warden_ctx)  
        } else{
          final_output <- run_engine(arm_list=arm_list,
                     common_pt_inputs=common_pt_inputs,
                     unique_pt_inputs=unique_pt_inputs,
                     input_list = input_list,
                     pb = pb,
                     pt_stream = .rng$pt[[simulation]],
                     n_sens_before_common_pt = .n_before_offsets[3L],
                     n_sens_before_unique_pt = .n_before_offsets[4L],
                     .warden_ctx = .warden_ctx)
        }
      }, continue_on_error = continue_on_error)
      if(.skip_to_next){next}
      
   

      if (input_list$ipd>0) {
        final_output$merged_df$simulation <- simulation
        final_output$merged_df$sensitivity <- sens
      }
      
      final_output <- c(list(sensitivity_name = sens_name_used), final_output)
      
      
      if (debug) final_output$log_list <- log_sink$entries
      
      output_sim[[sens]][[simulation]] <- final_output
  
      message(paste0("Time to run simulation ", simulation,": ",  round(proc.time()[3]- start_time_sim[3] , 2 ), "s"))
      
    }
    
    message(paste0("Time to run analysis ", sens,": ",  round(proc.time()[3]- start_time_analysis[3] , 2 ), "s"))
    
    
    }
    
     message(paste0("Total time to run: ",  round(proc.time()[3]- start_time[3] , 2), "s"))

  
  results <- output_sim
  class(results) <- c("warden_results", "list")

   })

    .set_last_ctx(stage="Simulation finalized", .warden_ctx = .warden_ctx)

  return(results)
  

}

#' Random number states of the simulations and patients of a run
#'
#' From the state that `set.seed(seed)` gives (with the L'Ecuyer-CMRG generator
#' already set), simulation k draws its own inputs from the k-th substream,
#' and patient i of simulation k takes the ((k - 1) * npats + i)-th stream.
#' The streams before each simulation's patients are found at once rather
#' than by calling `nextRNGStream()` once per patient: each is the one before
#' moved on by `npats` streams.
#'
#' @param seed,n_sim,npats The seed and the numbers of simulations and patients.
#'
#' @return A list of `sim`, the states where the simulations' own draws start,
#'   and `pt`, the streams before each simulation's first patient's.
#'
#' @importFrom parallel nextRNGSubStream
#'
#' @noRd
rng_states <- function(seed, n_sim, npats) {
  set.seed(seed)
  start <- get(".Random.seed", envir = globalenv())
  jump <- rng_jump_matrices(npats)
  sim <- vector("list", n_sim)
  pt <- vector("list", n_sim)
  sim_state <- start
  pt_state <- start
  for (k in seq_len(n_sim)) {
    sim_state <- nextRNGSubStream(sim_state)
    sim[[k]] <- sim_state
    pt[[k]] <- pt_state
    if (k < n_sim) pt_state <- rng_jump(pt_state, jump)
  }
  list(sim = sim, pt = pt)
}

# The state of the L'Ecuyer-CMRG generator (MRG32k3a) has two components of
# three numbers each, below the moduli rng_modulus. nextRNGStream() moves a
# state one stream on by multiplying each component by its matrix of
# rng_stream_matrices, modulo its modulus (the matrices of R's parallel
# package, from L'Ecuyer, Simard, Chen and Kelton, 2002).
rng_modulus <- c(4294967087, 4294944443)
rng_stream_matrices <- list(
  matrix(c(2427906178, 3580155704, 949770784,
           226153695, 1230515664, 3580155704,
           1988835001, 986791581, 1230515664), 3L, byrow = TRUE),
  matrix(c(1464411153, 277697599, 1610723613,
           32183930, 1464411153, 1022607788,
           2824425944, 32183930, 2093834863), 3L, byrow = TRUE))

# a * b modulo m for whole numbers a, b below 2^32, exact in doubles: a is
# split into its high and low 16 bits, so that no product reaches 2^53.
rng_mul_mod <- function(a, b, m) {
  hi <- a %/% 65536
  ((hi * b) %% m * 65536 + (a - hi * 65536) * b) %% m
}

# The product of two 3 x 3 matrices modulo m.
rng_mat_mul_mod <- function(x, y, m) {
  z <- matrix(0, 3L, 3L)
  for (i in 1:3) for (j in 1:3) z[i, j] <- sum(rng_mul_mod(x[i, ], y[, j], m)) %% m
  z
}

# The matrices that move a state n streams on: rng_stream_matrices to the
# power n, modulo the moduli, by squaring. NULL for n = 0: no move.
rng_jump_matrices <- function(n) {
  if (n == 0) return(NULL)
  lapply(1:2, function(g) {
    x <- rng_stream_matrices[[g]]
    m <- rng_modulus[g]
    out <- diag(3L)
    k <- n
    while (k > 0) {
      if (k %% 2 == 1) out <- rng_mat_mul_mod(out, x, m)
      x <- rng_mat_mul_mod(x, x, m)
      k <- k %/% 2
    }
    out
  })
}

# The state (.Random.seed of L'Ecuyer-CMRG) moved on by the matrices of
# rng_jump_matrices(n): the state that n calls of nextRNGStream() give. No
# move leaves the state as it is, as no call does, even a state whose
# numbers are at or above the moduli, which no seed gives. R keeps the six
# numbers as signed integers, and 2^31 as NA_integer_.
rng_jump <- function(state, jump) {
  if (is.null(jump)) return(state)
  u <- as.numeric(state[-1L])
  u[is.na(state[-1L])] <- 2^31
  u[u < 0] <- u[u < 0] + 2^32
  v <- unlist(lapply(1:2, function(g) {
    x <- u[3L * (g - 1L) + 1:3]
    vapply(1:3, \(i) sum(rng_mul_mod(jump[[g]][i, ], x, rng_modulus[g])) %% rng_modulus[g], 0)
  }))
  v[v >= 2^31] <- v[v >= 2^31] - 2^32
  out <- rep(NA_integer_, 6L)
  out[v != -2^31] <- as.integer(v[v != -2^31])
  c(state[1L], out)
}
