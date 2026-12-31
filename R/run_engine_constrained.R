# Changed for PExEasy (December 2026, see inst/COPYRIGHTS): each patient draws
# from a random number stream of its own (pt_stream), kept between its events,
# a patient's events in a strategy stop at .max_events, a plan of changes at set
# times (.pex_capacity_plan) is applied before the events at its times, and the
# engine is split into a run that can stop between events and go on (items 254,
# 258 and 260): engine_run_new(), engine_arm_setup(), engine_run_step(),
# engine_run_output().

#' Run the simulation engine with constrained event processing using event queues
#'
#' This function implements a discrete event simulation engine that processes events
#' in chronological order across all patients within each arm, using shared event queues.
#' Unlike run_engine which processes patients sequentially, this function loads all
#' patients for an arm and then processes events in time order regardless of patient.
#'
#' @param arm_list A vector of the names of the interventions evaluated in the simulation
#' @param common_pt_inputs A list of inputs that change across patients but are not affected by the intervention.
#'   These inputs are loaded into patient-specific environments that are children of the arm-level environment.
#' @param unique_pt_inputs A list of inputs that change across each intervention.
#'   These inputs are loaded into patient-arm specific environments.
#' @param input_list A list of all other inputs including:
#'   \itemize{
#'     \item drc, drq: discount rates for costs and QALYs
#'     \item psa_bool: whether PSA is enabled
#'     \item init_event_list: list of initial events and event times
#'     \item evt_react_list: list of event reactions
#'     \item uc_lists: list containing util_ongoing_list, util_instant_list, etc.
#'     \item input_out: vector of output variable names
#'     \item npats: number of patients
#'     \item simulation: simulation number
#'   }
#' @param pb Progress bar function
#' @param pt_stream The random number state (L'Ecuyer-CMRG) before the first
#'   patient's stream, as in `run_engine()`. A patient's state is kept after
#'   its first events and after each of its reactions, and restored before
#'   its next reaction, so its numbers do not depend on the other patients'.
#'
#' @return A list containing simulation results with the same structure as run_engine
#' 
#' @importFrom stats setNames
#' @importFrom parallel nextRNGStream nextRNGSubStream
#' 
#' @details 
#' The function creates a hierarchical environment structure per arm:
#' \enumerate{
#'   \item Simulation-level environment (cloned per arm)
#'   \item Patient-level environments (children of arm simulation environment)
#'   \item Patient-arm environments (children of patient environment)
#' }
#' 
#' This allows patients within an arm to modify shared inputs (like hospital resources)
#' while maintaining patient-specific inputs (like age) in isolation.
#' 
#' Events are processed using a shared event queue per arm, ensuring chronological
#' ordering across all patients within the arm.
#'
#'
#' @noRd
run_engine_constrained <- function(arm_list,
                                   common_pt_inputs = NULL,
                                   unique_pt_inputs = NULL,
                                   input_list = NULL,
                                   pb = pb,
                                   pt_stream,
                                   .warden_ctx = .warden_ctx) {
  run <- engine_run_new(arm_list, common_pt_inputs, unique_pt_inputs, input_list, pb, pt_stream,
                        .warden_ctx)
  on.exit({
    # If engine exits abnormally, make sure we don’t lose what was in temp_log_pt
    if (isTRUE(input_list$debug)) {
      sink <- get0("log_sink", envir = input_list, inherits = TRUE, ifnotfound = NULL)
      if (!is.null(sink)) {
        sink$entries <- c(sink$entries, lapply(run$temp_log_pt, transform_debug))
      }
    }
  }, add = TRUE)
  engine_run_step(run, cross_arms = TRUE)
  engine_run_output(run)
}

# The engine as a run that can stop between events (PExEasy, items 254, 258,
# 260): engine_run_new() sets the run up, engine_arm_setup() loads the
# patients of a strategy (arm), engine_run_step() processes events, and
# engine_run_output() computes the outputs. run_engine_constrained() calls
# them in turn, so a run that is never stopped is the same run as before.
# The run is an environment that keeps what the engine's local variables kept.
engine_run_new <- function(arm_list, common_pt_inputs, unique_pt_inputs, input_list, pb,
                           pt_stream, .warden_ctx) {
  run <- new.env(parent = emptyenv())
  # Initial set-up --------------------------
  run$arm_list <- arm_list
  run$n_arms <- length(arm_list)
  run$common_pt_inputs <- common_pt_inputs
  run$unique_pt_inputs <- unique_pt_inputs
  run$input_list <- input_list
  run$pb <- pb
  run$pt_stream <- pt_stream
  run$.warden_ctx <- .warden_ctx
  run$debug <- input_list$debug

  if (input_list$accum_backwards) {
    input_list$ongoing_inputs_lu <- paste0(input_list$uc_lists$ongoing_inputs, "_lastupdate", recycle0 = TRUE)
    run$input_out_v <- c(input_list$input_out, input_list$ongoing_inputs_lu)

    # Initialise ongoing_list_temp for backwards accumulation
    if (!is.null(input_list$uc_lists$ongoing_inputs)) {
      input_list$ongoing_list_temp <- setNames(
        rep(0, length(input_list$uc_lists$ongoing_inputs)),
        input_list$uc_lists$ongoing_inputs
      )
    }
  } else {
    run$input_out_v <- c(input_list$input_out)
  }

  if (!is.null(input_list$uc_lists$instant_inputs)) {
    input_list$uc_lists$zero_instant <- setNames(
      as.list(rep(0, length(input_list$uc_lists$instant_inputs))),
      input_list$uc_lists$instant_inputs)
  }
  if (input_list$accum_backwards && !is.null(input_list$uc_lists$ongoing_inputs)) {
    input_list$uc_lists$zero_ongoing_lu <- setNames(
      as.list(rep(0, length(input_list$ongoing_inputs_lu))),
      input_list$ongoing_inputs_lu)
  }

  # Get priority order for event queue (from init_event_list)
  if (!is.null(input_list$init_event_list)) {
    run$priority_order <- input_list$init_event_list[[1]]$evts
  } else {
    run$priority_order <- "start"  # default if no events defined
  }

  run$.pop_buf <- list(patient_id = 0L, event_name = "", time = 0.0)

  # Storage for patient data per arm
  run$patdata <- vector("list", length = input_list$npats) # empty list with npats elements

  run$temp_log_pt <- list()

  list_discrete_resources <- list()
  list_shared_inputs <- list()
  for (obj in ls(input_list)) {
    if (inherits(input_list[[obj]], "resource_discrete")) {
      new_obj <- list(input_list[[obj]])
      names(new_obj) <- obj
      list_discrete_resources <- c(list_discrete_resources, new_obj)
    }

    if (inherits(input_list[[obj]], "shared_input")) {
      new_obj <- list(input_list[[obj]])
      names(new_obj) <- obj
      list_shared_inputs <- c(list_shared_inputs, new_obj)
    }
  }

  run$l_disres <- length(list_discrete_resources)
  run$l_sharedi <- length(list_shared_inputs)
  if (run$l_disres > 0) {
    run$names_disres <- names(list_discrete_resources)
    run$cloned_resources <- list()
    for (obj in 1:run$l_disres) {
      run$cloned_resources[[obj]] <- discrete_resource_clone(list_discrete_resources[[obj]], run$n_arms)
    }
  }

  if (run$l_sharedi > 0) {
    run$names_sharedi <- names(list_shared_inputs)
    run$cloned_sharedi <- list()
    for (obj in 1:run$l_sharedi) {
      run$cloned_sharedi[[obj]] <- list_shared_inputs[[obj]]$fork(run$n_arms)
    }
  }
  # The strategy being run (0 before the first) and its event queue (NULL
  # between strategies).
  run$a <- 0L
  run$event_queue <- NULL
  run$finished <- FALSE
  run
}

# Loads every patient of the `a`-th strategy (arm) and their first events.
engine_arm_setup <- function(run, a) {
  run$patient_envs <- NULL
  input_list <- run$input_list
  arm_list <- run$arm_list
  common_pt_inputs <- run$common_pt_inputs
  unique_pt_inputs <- run$unique_pt_inputs
  .warden_ctx <- run$.warden_ctx
  pb <- run$pb
  priority_order <- run$priority_order
  simulation <- input_list$simulation
  sens <- input_list$sens
  n_sim <- input_list$n_sim
  n_arms <- run$n_arms
  npats <- input_list$npats
  length_sensitivities <- input_list$length_sensitivities
  temp_log_pt <- run$temp_log_pt
  pt_stream <- run$pt_stream

  # 1 Loop per arm ----------------------------------------------------------
  arm <- arm_list[[a]]
  # Clone simulation environment for this arm
  # input_list_arm_base <- rlang::env_clone(input_list, parent.env(input_list))
  input_list_arm_base <- new.env(parent = input_list)
  list2env(as.list(input_list), input_list_arm_base)

  input_list_arm_base$arm <- arm
  which_arm <- which(arm == arm_list)

  if (run$l_disres > 0) {
    for (obj in 1:run$l_disres) {
      input_list_arm_base[[run$names_disres[[obj]]]] <- run$cloned_resources[[obj]][[which_arm]]
    }
  }
  if (run$l_sharedi > 0) {
    for (obj in 1:run$l_sharedi) {
      input_list_arm_base[[run$names_sharedi[[obj]]]] <- run$cloned_sharedi[[obj]][[which_arm]]
    }
  }

  input_list_arm_base$evt_arm_lookup <- setNames(paste(priority_order, arm, sep = "_"), priority_order)
  # The run itself, for PExEasy's helpers that read other patients of the
  # strategy (linked people, item 252); a dot name, so not copied to them.
  input_list_arm_base$.pex_engine_run <- run

  # Create event queue for this arm
  event_queue <- queue_create(priority_order)

  # Storage for patient environments and data
  patient_arm_environments <- vector("list", length = npats)
  # Each patient's random number state between its events
  patient_streams <- vector("list", length = npats)
  arm_pt_stream <- pt_stream


  # 2 Load all patients for this arm and initialise events ---------------
  for (i in 1:npats) {
    arm_pt_stream <- nextRNGStream(arm_pt_stream)
    evt_stream <- nextRNGSubStream(arm_pt_stream)
    assign(".Random.seed", arm_pt_stream, envir = globalenv())

    # Progress update
    if ((((sens - 1) * n_sim * npats * n_arms) + ((simulation - 1) * npats * n_arms) + i) %%
        ceiling(npats * n_arms * n_sim * length_sensitivities / min(npats * n_arms * length_sensitivities * n_sim, 50)) == 0) {
      pb(sprintf("Simulation %g", simulation))
    }

    # Create patient environment (child of arm base environment)
    # input_list_pt <- rlang::env_clone(input_list_arm_base, parent.env(input_list_arm_base))
    input_list_pt <- new.env(parent = input_list_arm_base)
    list2env(as.list(input_list_arm_base), input_list_pt)

    # The patient's number: pat_i (item 90); i, its older name, still works.
    input_list_pt$pat_i <- i
    input_list_pt$i <- i

    .set_last_ctx("Error in setup:common_pt_inputs", sens=input_list$sens,
                  simulation=input_list$simulation, patient_id=i, arm=arm, .warden_ctx = .warden_ctx)

    # Load common patient inputs if they exist

    if (!is.null(common_pt_inputs)) {

        load_inputs(inputs = input_list_pt, list_uneval_inputs = common_pt_inputs)

      if (input_list$debug) {
        dump_info <- debug_inputs(input_list_arm_base, input_list_pt)
        names(dump_info) <- paste0("Analysis: ", input_list_pt$sens, " ", input_list_pt$sens_name_used,
                                   "; Sim: ", input_list_pt$simulation,
                                   "; Arm: ", input_list_pt$arm,
                                   "; Patient: ", input_list_pt$i,
                                   "; Initial Patient Conditions")
        temp_log_pt <- c(temp_log_pt, dump_info)
        log_add(dump_info)

      }
    }


    arm_stream <- evt_stream
    for (step in seq_len(which_arm)) arm_stream <- nextRNGSubStream(arm_stream)
    assign(".Random.seed", arm_stream, envir = globalenv())

    # Create patient-arm environment (child of patient environment)
    # input_list_arm <- rlang::env_clone(input_list_pt, parent.env(input_list_pt))
    input_list_arm <- new.env(parent = input_list_pt)
    list2env(as.list(input_list_pt), input_list_arm)

    .set_last_ctx("Error in setup:unique_pt_inputs", sens=input_list$sens,
                  simulation=input_list$simulation, patient_id=i, arm=arm, .warden_ctx = .warden_ctx)
    # Load unique patient-arm inputs
    if (!is.null(unique_pt_inputs)) {
        load_inputs(inputs = input_list_arm, list_uneval_inputs = unique_pt_inputs)

      if (input_list_pt$debug) {
        dump_info <- debug_inputs(input_list_pt, input_list_arm)
        names(dump_info) <- paste0("Analysis: ", input_list_arm$sens, " ", input_list_arm$sens_name_used,
                                   "; Sim: ", input_list_arm$simulation,
                                   "; Arm: ", input_list_arm$arm,
                                   "; Patient: ", input_list_arm$i,
                                   "; Initial Patient-Arm Conditions")
        temp_log_pt <- c(temp_log_pt, dump_info)
        log_add(dump_info)

      }
    }

    if (i == 1L && arm == arm_list[1L] &&
        length(input_list$categories_for_export) > 0L) {
      for (.cat_nm in input_list$categories_for_export) {
        .cat_val <- input_list_arm[[.cat_nm]]
        if (!is.null(.cat_val) &&
            (length(.cat_val) > 1L || !is.null(names(.cat_val)))) {
          stop("run_sim(): outcome variable '", .cat_nm,
               "' must be a scalar (length 1, unnamed). Got length ",
               length(.cat_val),
               if (!is.null(names(.cat_val))) " with names" else "", ".",
               call. = FALSE)
        }
      }
    }

    # Initialise events for this patient-arm
    assign(".Random.seed", evt_stream, envir = globalenv())

    .set_last_ctx("Error in setup:initiate_evt", sens=input_list$sens,
                  simulation=input_list$simulation, patient_id=i, arm=arm, .warden_ctx = .warden_ctx)

    if (is.null(input_list_arm$init_event_list)) {
      # No events defined, add start event at time 0
      start_events <- setNames(0, "start")
      new_event(start_events, event_queue, i)
    } else {
      # Generate initial events
      evt_list <- do.call("initiate_evt", list(arm, input_list_arm))

      if (input_list_pt$debug) {
        names_input <- names(evt_list$time_data)
        prev_value <- setNames(vector("list", length(names_input)), names_input)
        prev_value[names_input] <- evt_list$time_data[names_input]
        prev_value["cur_evtlist"] <- list(setNames(rep(Inf, length(input_list_arm$init_event_list[[1]]$evts)),
                                                   input_list_arm$init_event_list[[1]]$evts))

        dump_info <- list(
          list(
            prev_value = prev_value,
            cur_value = c(evt_list[["time_data"]], evt_list["cur_evtlist"])
          )
        )
        names(dump_info) <- paste0("Analysis: ", input_list_arm$sens, " ", input_list_arm$sens_name_used,
                                   "; Sim: ", input_list_arm$simulation,
                                   "; Patient: ", input_list_arm$i,
                                   "; Arm: ", arm,
                                   "; Initialise Time to Events for Patient-Arm")
        temp_log_pt <- c(temp_log_pt, dump_info)
        log_add(dump_info)

      }

      # Load time data into patient-arm environment
      list2env(as.list(evt_list$time_data), input_list_arm)

      # Add events to the shared event queue
      if (length(evt_list$cur_evtlist) > 0) {
        new_event(evt_list$cur_evtlist, event_queue, i)
      }
    }

    # Initialise output list for this patient
    input_list_arm$curtime <- 0

    # Set up accumulators if using backwards accumulation
    if (input_list$accum_backwards) {
      # Initialise ongoing_list_temp for backwards accumulation
      if (!is.null(input_list_arm$uc_lists$ongoing_inputs)) {
        input_list_arm$ongoing_list_temp <- input_list$ongoing_list_temp
      }
    }

    input_list_arm$n_evt <- 0
    # Store patient-arm environment
    patient_arm_environments[[i]] <- input_list_arm
    patient_streams[[i]] <- get(".Random.seed", envir = globalenv())
    # With each event's own stream, the first events' state and the events'
    # (PExEasy, D397).
    if (length(input_list$event_streams)) {
      patient_streams[[i]] <- list(start = patient_streams[[i]],
                                   evt = engine_event_streams(evt_stream, n_arms,
                                                              input_list$event_streams))
    }
  }

  # 3 Process all events for this arm in chronological order -------------

  .set_last_ctx("Error in start:event processing", sens=input_list$sens,
                simulation=input_list$simulation, .warden_ctx = .warden_ctx)
  # Changes of the strategy at set times (PExEasy, item 117, D347), such
  # as units of a resource: each is applied before the patients' events at
  # or after its time, and is no patient's event. None in most runs.
  run$plan <- get0(".pex_capacity_plan", envir = input_list_arm_base, inherits = TRUE)
  run$plan_n <- if (is.null(run$plan)) 0L else length(run$plan$times)
  run$plan_k <- 1L
  run$a <- a
  run$arm <- arm
  run$last <- NULL
  run$input_list_arm_base <- input_list_arm_base
  run$event_queue <- event_queue
  run$patient_arm_environments <- patient_arm_environments
  # PExEasy: the patients' environments, which stay the same while the events
  # run, for the functions that read the other patients of a group (item 252).
  run$patient_envs <- patient_arm_environments
  run$patient_streams <- patient_streams
  run$temp_log_pt <- temp_log_pt
  invisible(run)
}

# Processes the run's events: all of them by default, else at most
# `max_events` reactions, or those up to time `until` (a strategy's clock);
# the run then stops before its next event. A strategy whose events are over
# ends; with `cross_arms` the next one is loaded and run, else the run stops
# there. Returns the number of reactions.
engine_run_step <- function(run, max_events = Inf, until = Inf, cross_arms = FALSE) {
  done <- 0
  repeat {
    if (is.null(run$event_queue)) {
      if (run$a >= run$n_arms) {
        run$finished <- TRUE
        break
      }
      engine_arm_setup(run, run$a + 1L)
    }
    status <- engine_arm_events(run, max_events - done, until)
    done <- done + status$n
    if (!status$end) break
    # The strategy's events are over.
    run$event_queue <- NULL
    if (run$a >= run$n_arms) run$finished <- TRUE
    if (!cross_arms || run$finished) break
  }
  done
}

# The event loop of the current strategy, as run_engine_constrained() ran it.
# The lists changed at every event are taken out of the run while it loops,
# so that changing them copies nothing, and put back when it stops.
engine_arm_events <- function(run, max_n = Inf, until = Inf) {
  input_list <- run$input_list
  .warden_ctx <- run$.warden_ctx
  event_queue <- run$event_queue
  input_list_arm_base <- run$input_list_arm_base
  arm <- run$arm
  debug <- run$debug
  input_out_v <- run$input_out_v
  .pop_buf <- run$.pop_buf
  plan <- run$plan
  plan_n <- run$plan_n
  plan_k <- run$plan_k
  temp_log_pt <- run$temp_log_pt
  patdata <- run$patdata
  patient_arm_environments <- run$patient_arm_environments
  patient_streams <- run$patient_streams
  run$patdata <- NULL
  run$patient_streams <- NULL
  run$patient_arm_environments <- NULL
  n <- 0
  end <- TRUE
  on.exit({
    run$patdata <- patdata
    run$patient_streams <- patient_streams
    run$patient_arm_environments <- patient_arm_environments
    run$plan_k <- plan_k
    run$temp_log_pt <- temp_log_pt
    if (n > 0) run$last <- list(patient = current_patient_id, event = current_event,
                                time = current_time)
  }, add = TRUE)
  # Process events while queue is not empty
  while (!queue_empty(event_queue)) {
    while (plan_k <= plan_n) {
      next_time <- next_event(1L, event_queue)$time[1L]
      if (!isTRUE(is.finite(next_time) && plan$times[plan_k] <= next_time)) break
      .set_last_ctx("Error in engine:units over time", sens = input_list$sens,
                    simulation = input_list$simulation, arm = arm,
                    time = plan$times[plan_k], .warden_ctx = .warden_ctx)
      plan$apply(plan_k, input_list_arm_base, event_queue)
      plan_k <- plan_k + 1L
    }
    # A run stopped part way (PExEasy): before the next reaction.
    if (n >= max_n) {
      end <- FALSE
      break
    }
    if (is.finite(until)) {
      next_time <- next_event(1L, event_queue)$time[1L]
      if (is.finite(next_time) && next_time > until) {
        end <- FALSE
        break
      }
    }
    # Get next event into pre-allocated buffer to avoid per-event list allocation
    pop_into(.pop_buf, event_queue)
    if (is.infinite(.pop_buf[[3L]])) break
    current_patient_id <- .pop_buf[[1L]]
    current_event      <- .pop_buf[[2L]]
    current_time       <- .pop_buf[[3L]]

    .set_last_ctx("Error in engine:event reaction", sens=input_list$sens,
                  simulation=input_list$simulation, patient_id=current_patient_id,
                  arm=arm, event=current_event, time=current_time, .warden_ctx = .warden_ctx)
    # Get the appropriate patient-arm environment
    input_list_arm <- patient_arm_environments[[current_patient_id]]

    # Calculate prevtime correctly (current curtime becomes prevtime)
    current_prevtime <- input_list_arm$curtime
    if(is.infinite(current_prevtime)){
      if(!queue_empty(event_queue)){next}else{break}
    }

    # Update the event queue reference for new_event, modify_event, etc.
    # Note that we are only assigning the pointer, so any changes to input_list_arm$cur_evtlist
    # will equally affect event_queue
    assign("cur_evtlist", event_queue, envir = input_list_arm)

    input_list_arm$n_evt <- input_list_arm$n_evt + 1
    if (input_list_arm$n_evt > .max_events) stop_max_events()



    ps <- patient_streams[[current_patient_id]]
    if (is.list(ps)) {
      # The event's own stream, else the first events' (PExEasy, D397).
      k_evt <- match(current_event, names(ps$evt))
      assign(".Random.seed", if (is.na(k_evt)) ps$start else ps$evt[[k_evt]],
             envir = globalenv())
    } else {
      assign(".Random.seed", ps, envir = globalenv())
    }
    input_list_arm <- react_evt(current_event, current_time, arm, input_list_arm)
    if (is.list(ps)) {
      if (is.na(k_evt)) {
        ps$start <- get(".Random.seed", envir = globalenv())
      } else {
        ps$evt[[k_evt]] <- get(".Random.seed", envir = globalenv())
      }
      patient_streams[[current_patient_id]] <- ps
    } else {
      patient_streams[[current_patient_id]] <- get(".Random.seed", envir = globalenv())
    }

    patient_arm_environments[[current_patient_id]] <-  input_list_arm


    #Get extra objects to be exported
    if(is.null(input_out_v)){
      extra_data <- list()
    } else{
      extra_data <-  mget(input_out_v, input_list_arm)
    }
    extra_data <- extra_data[lengths(extra_data) > 0L]


    patdata[[current_patient_id]][[arm]]$evtlist[[input_list_arm$n_evt]] <- c(evtname = current_event,
                                              evttime = current_time,
                                              pat_id = current_patient_id,
                                              arm = arm,
                                              extra_data
    )

    if(debug) {
      if (!is.null(input_list_arm$log_list)) temp_log_pt <- c(temp_log_pt,input_list_arm$log_list)
      if (!is.null(input_list_arm$log_list)) log_add(input_list_arm$log_list)
    }
    n <- n + 1
  }
  list(n = n, end = end)
}

# The outputs of a run whose strategies are all done.
engine_run_output <- function(run) {
  input_list <- run$input_list
  # Return patdata in the same structure as run_engine
  final_output <- compute_outputs(run$patdata, input_list)

  input_list$log_list <- lapply(run$temp_log_pt, transform_debug)

  # Add debugging information if enabled
  if(input_list$debug){
    final_output$log_list <- input_list$log_list
  }


  return(final_output)
}
