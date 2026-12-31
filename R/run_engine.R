# Changed for PExEasy (December 2026, see inst/COPYRIGHTS): each patient draws
# from a random number stream of its own (pt_stream), a patient's events in a
# strategy stop at .max_events, and the engine is split into a run that can
# stop between events and go on (items 254, 258 and 260): engine_pt_new(),
# engine_pt_patient(), engine_pt_arm(), engine_pt_step(), engine_pt_output().

#' Run the simulation engine without using a parallel engine, facilitating debugging
#'
#' @param arm_list A vector of the names of the interventions evaluated in the simulation
#' @param common_pt_inputs A list of inputs that change across patients but are not affected by the intervention
#' @param unique_pt_inputs A list of inputs that change across each intervention
#' @param input_list A list of all other inputs: drc, drq, psa_bool, init_event_list, evt_react_list,
#' uc_lists = list(util_ongoing_list,util_instant_list,util_cycle_list,cost_ongoing_list,cost_instant_list,cost_cycle_list),
#' input_out,ipd,arm_list,simulation,npats,n_sim
#' @param pb progress bar
#' @param pt_stream The random number state (L'Ecuyer-CMRG) before the first
#'   patient's stream: patient i takes the i-th stream after it
#'   ([parallel::nextRNGStream()]). Its inputs draw from the stream, its events
#'   from the stream's first substream, the same in every arm, and its inputs
#'   in the a-th arm from substream 1 + a.
#'
#' @return A data frame with the simulation results
#' 
#' @importFrom stats setNames
#' @importFrom parallel nextRNGStream nextRNGSubStream
#'
#' @noRd



run_engine <- function(arm_list,
                            common_pt_inputs=NULL,
                            unique_pt_inputs=NULL,
                            input_list = NULL,
                            pb = pb,
                            pt_stream,
                            n_sens_before_common_pt = 0L,
                            n_sens_before_unique_pt = 0L,
                       .warden_ctx = .warden_ctx) {
  run <- engine_pt_new(arm_list, common_pt_inputs, unique_pt_inputs, input_list, pb, pt_stream,
                       n_sens_before_common_pt, n_sens_before_unique_pt, .warden_ctx)
  engine_pt_step(run)
  engine_pt_output(run)
}

# The engine as a run that can stop between events (PExEasy, items 254, 258,
# 260), as engine_run_new() and the functions after it do for the engine of
# shared resources: engine_pt_new() sets the run up, engine_pt_patient()
# loads the next patient, engine_pt_arm() starts the patient's next strategy
# (arm), engine_pt_step() processes events and engine_pt_output() computes
# the outputs. run_engine() calls them in turn, so a run that is never
# stopped is the same run as before. The run is an environment that keeps
# what the engine's local variables kept.
engine_pt_new <- function(arm_list, common_pt_inputs, unique_pt_inputs, input_list, pb,
                          pt_stream, n_sens_before_common_pt, n_sens_before_unique_pt,
                          .warden_ctx) {
  run <- new.env(parent = emptyenv())
  # Initial set-up --------------------------
  run$arm_list <- arm_list
  run$n_arms <- length(arm_list)
  run$common_pt_inputs <- common_pt_inputs
  run$unique_pt_inputs <- unique_pt_inputs
  run$input_list <- input_list
  run$pb <- pb
  run$pt_stream <- pt_stream
  run$n_sens_before_common_pt <- n_sens_before_common_pt
  run$n_sens_before_unique_pt <- n_sens_before_unique_pt
  run$.warden_ctx <- .warden_ctx
  run$debug <- input_list$debug

  if(input_list$accum_backwards){
    input_list$ongoing_inputs_lu <- paste0(input_list$uc_lists$ongoing_inputs,"_lastupdate",recycle0 = TRUE)
    run$input_out_v <- c(input_list$input_out,
                     input_list$ongoing_inputs_lu
    )
  }else{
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

  run$.pop_buf <- list(patient_id = 0L, event_name = "", time = 0.0)

  #1 Loop per patient ----------------------------------------------------------
  run$patdata <- vector("list", length=input_list$npats) # empty list with npats elements

  run$temp_log_pt <- list()

  #Get list of discrete resources to be reset
  #Don't need to do this with shared inputs because it handles it by itself automatically
    list_discrete_resources <- list()
    for (obj in ls(input_list)) {
      if(inherits(input_list[[obj]],"resource_discrete")){
        new_obj <- list(input_list[[obj]])
        names(new_obj) <- obj
        list_discrete_resources <- c(list_discrete_resources,new_obj)
      }
    }

    run$l_disres <- length(list_discrete_resources)
    if(run$l_disres>0){
      run$names_disres <- names(list_discrete_resources)
      run$cloned_resources <- list()
      for (obj in 1:run$l_disres) {
        run$cloned_resources[[obj]] <- discrete_resource_clone(list_discrete_resources[[obj]], run$n_arms)
      }
    }
  # The patient being run (0 before the first), the strategy of the patient
  # being run (0 before its first) and that strategy's event queue (NULL
  # between strategies).
  run$i <- 0L
  run$a <- 0L
  run$event_queue <- NULL
  run$finished <- FALSE
  run
}

# Loads the next patient: its random numbers and the inputs common to its
# strategies.
engine_pt_patient <- function(run) {
  input_list <- run$input_list
  .warden_ctx <- run$.warden_ctx
  simulation <- input_list$simulation
  sens <- input_list$sens
  n_sim <- input_list$n_sim
  npats <- input_list$npats
  length_sensitivities <- input_list$length_sensitivities
  i <- run$i + 1L
  temp_log_pt <- run$temp_log_pt

    # The stream before the patient's, which a run loaded from a file needs.
    run$pt_stream_before <- run$pt_stream
    pt_stream <- nextRNGStream(run$pt_stream)
    evt_stream <- nextRNGSubStream(pt_stream)
    arm_stream <- evt_stream
    # Each event's own stream, when the model asks for it (PExEasy, D397).
    run$evt_starts <- engine_event_streams(evt_stream, run$n_arms, input_list$event_streams)
    assign(".Random.seed", pt_stream, envir = globalenv())
    if((((sens - 1) * n_sim * npats) + ((simulation - 1) * npats) + i) %% ceiling(npats*n_sim*length_sensitivities / min(npats*length_sensitivities*n_sim,50)) == 0){
      run$pb(sprintf("Simulation %g", simulation))
      }
    .set_last_ctx("Error in setup:common_pt_inputs", sens=input_list$sens,
                  simulation=input_list$simulation, patient_id=i, .warden_ctx = .warden_ctx)

    #Create empty pat data for each arm
    this_patient <- list()
    # input_list_pt <- rlang::env_clone(input_list , parent.env(input_list))
    input_list_pt <- new.env(parent = input_list)
    list2env(as.list(input_list), input_list_pt)

    # The patient's number: pat_i (item 90); i, its older name, still works.
    input_list_pt$pat_i <- i
    input_list_pt$i <- i
    input_list_pt$n_sens_before <- run$n_sens_before_common_pt

    #Extract the inputs that are common for each patient across interventions
    if(!is.null(run$common_pt_inputs)){
        load_inputs(inputs = input_list_pt,list_uneval_inputs = run$common_pt_inputs)


      if(input_list$debug){
        dump_info <- debug_inputs(input_list,input_list_pt)


        names(dump_info) <- paste0("Analysis: ", input_list_pt$sens," ", input_list_pt$sens_name_used,
                                   "; Sim: ", input_list_pt$simulation,
                                   "; Patient: ", input_list_pt$i,
                                   "; Initial Patient Conditions"
        )

        temp_log_pt <- c(temp_log_pt,dump_info)
        log_add(dump_info, input_list$log_sink)

      }
    }
  run$i <- i
  run$a <- 0L
  run$pt_stream <- pt_stream
  run$evt_stream <- evt_stream
  run$arm_stream <- arm_stream
  run$this_patient <- this_patient
  run$input_list_pt <- input_list_pt
  run$temp_log_pt <- temp_log_pt
  invisible(run)
}

# Starts the patient's next strategy (arm): its inputs, random numbers, event
# queue and first events.
engine_pt_arm <- function(run) {
  input_list <- run$input_list
  .warden_ctx <- run$.warden_ctx
  arm_list <- run$arm_list
  input_list_pt <- run$input_list_pt
  i <- run$i
  temp_log_pt <- run$temp_log_pt
  this_patient <- run$this_patient
  arm_stream <- run$arm_stream
  evt_stream <- run$evt_stream
  a <- run$a + 1L
  arm <- arm_list[[a]]

    #2 Loop per treatment ------------------------------------------------------

      #Extract the inputs that are unique for each patient-intervention
      # input_list_arm <- rlang::env_clone(input_list_pt , parent.env(input_list_pt))

      input_list_arm <- new.env(parent = input_list_pt)
      list2env(as.list(input_list_pt), input_list_arm)


      input_list_arm$arm <- arm
      input_list_arm$n_sens_before <- run$n_sens_before_unique_pt

      which_arm <- which(arm==arm_list)

      if(run$l_disres>0){
        for (obj in 1:run$l_disres) {
          input_list_arm[[run$names_disres[[obj]]]] <-  run$cloned_resources[[obj]][[which_arm]]
        }
      }

      #Unique patient-arm inputs
      run$arm_stream_before <- arm_stream
      arm_stream <- nextRNGSubStream(arm_stream)
      assign(".Random.seed", arm_stream, envir = globalenv())
      # Initialise values to prevent errors
      .set_last_ctx("Error in setup:unique_pt_inputs", sens=input_list$sens,
                    simulation=input_list$simulation, patient_id=i, arm=arm, .warden_ctx = .warden_ctx)

      if(!is.null(run$unique_pt_inputs)){
          load_inputs(inputs = input_list_arm,list_uneval_inputs = run$unique_pt_inputs)

        if(input_list_pt$debug){
          dump_info <- debug_inputs(input_list_pt,input_list_arm)

          names(dump_info) <- paste0("Analysis: ", input_list_arm$sens," ", input_list_arm$sens_name_used,
                                     "; Sim: ", input_list_arm$simulation,
                                     "; Patient: ", input_list_arm$i,
                                     "; Initial Patient-Arm Conditions"
          )

          temp_log_pt <- c(temp_log_pt,dump_info)
          log_add(dump_info, input_list$log_sink)

        }
      }

      if (i == 1L && which_arm == 1L &&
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

      # Generate event list
      assign(".Random.seed", evt_stream, envir = globalenv())
      # Each event's own stream starts afresh in every arm (PExEasy, D397).
      run$evt_states <- run$evt_starts

      .set_last_ctx("Error in setup:initiate_evt", sens=input_list$sens,
                    simulation=input_list$simulation, patient_id=i, arm=arm, .warden_ctx = .warden_ctx)

      if (!is.null(input_list_arm$init_event_list)) {
        priority_order <- input_list_arm$init_event_list[[1]]$evts
      } else {
        priority_order <- "start"  # default if no events defined
      }
      input_list_arm$evt_arm_lookup <- setNames(paste(priority_order, arm, sep="_"), priority_order)
      event_queue <- queue_create(priority_order)

      if (is.null(input_list_arm$init_event_list)) {
        # No events defined, add start event at time 0
        start_events <- setNames(0, "start")
        new_event(start_events, event_queue, i)
      } else {
        # Generate initial events
        evt_list <- do.call("initiate_evt", list(arm, input_list_arm))

        if (input_list_arm$debug) {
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
                                     "; Initialise Time to Events for Patient-Arm")
          temp_log_pt <- c(temp_log_pt, dump_info)
          log_add(dump_info, input_list$log_sink)

        }

        # Load time data into patient-arm environment
        list2env(as.list(evt_list$time_data), input_list_arm)

        # Add events to the shared event queue
        if (length(evt_list$cur_evtlist) > 0) {
          new_event(evt_list$cur_evtlist, event_queue, i)
        }
      }

      # 3 Loop per event --------------------------------------------------------

      this_patient[[arm]]$evtlist <- NULL

      input_list_arm$curtime <- 0

      # Update the event queue reference for new_event, modify_event, etc.
      # Note that we are only assigning the pointer, so any changes to input_list_arm$cur_evtlist
      # will equally affect event_queue
      assign("cur_evtlist", event_queue, envir = input_list_arm)
  run$a <- a
  run$arm <- arm
  run$last <- NULL
  run$arm_stream <- arm_stream
  run$input_list_arm <- input_list_arm
  run$event_queue <- event_queue
  run$n_evt <- 0
  run$this_patient <- this_patient
  run$temp_log_pt <- temp_log_pt
  invisible(run)
}

# Processes the run's events: all of them by default, else at most
# `max_events` reactions, or until patient `patient` is about to start; the
# run then stops before its next event. Returns the number of reactions.
engine_pt_step <- function(run, max_events = Inf, patient = Inf) {
  npats <- run$input_list$npats
  done <- 0
  repeat {
    if (is.null(run$event_queue)) {
      if (run$a >= run$n_arms || run$i == 0L) {
        # The patient's strategies are done: the next patient, if any.
        if (run$i >= npats) {
          run$finished <- TRUE
          break
        }
        if (run$i + 1L >= patient) break
        engine_pt_patient(run)
      }
      engine_pt_arm(run)
    }
    status <- engine_pt_events(run, max_events - done)
    done <- done + status$n
    if (!status$end) break
    run$event_queue <- NULL
    if (run$a >= run$n_arms) {
      # The list is taken out of the run so that adding the patient copies
      # nothing.
      patdata <- run$patdata
      run$patdata <- NULL
      patdata[[run$i]] <- run$this_patient
      run$patdata <- patdata
      rm(patdata)
      run$this_patient <- NULL
      if (run$i >= npats) {
        run$finished <- TRUE
        break
      }
    }
  }
  done
}

# The event loop of the current patient's strategy, as run_engine() ran it.
# The lists changed at every event are taken out of the run while it loops,
# so that changing them copies nothing, and put back when it stops.
engine_pt_events <- function(run, max_n = Inf) {
  input_list <- run$input_list
  .warden_ctx <- run$.warden_ctx
  event_queue <- run$event_queue
  input_list_arm <- run$input_list_arm
  arm <- run$arm
  i <- run$i
  debug <- run$debug
  input_out_v <- run$input_out_v
  .pop_buf <- run$.pop_buf
  n_evt <- run$n_evt
  temp_log_pt <- run$temp_log_pt
  this_patient <- run$this_patient
  run$this_patient <- NULL
  evt_states <- run$evt_states
  run$evt_states <- NULL
  n <- 0
  end <- TRUE
  on.exit({
    run$evt_states <- evt_states
    run$this_patient <- this_patient
    run$n_evt <- n_evt
    run$input_list_arm <- input_list_arm
    run$temp_log_pt <- temp_log_pt
    if (n > 0) run$last <- list(patient = i, event = current_event, time = current_time)
  }, add = TRUE)
      while (!queue_empty(event_queue)) {
        # A run stopped part way (PExEasy): before the next reaction.
        if (n >= max_n) {
          end <- FALSE
          break
        }
        # Get next event into pre-allocated buffer to avoid per-event list allocation
        pop_into(.pop_buf, event_queue)
        if (is.infinite(.pop_buf[[3L]])) break
        current_event <- .pop_buf[[2L]]
        current_time  <- .pop_buf[[3L]]

        .set_last_ctx("Error in engine:event reaction", sens=input_list$sens,
                      simulation=input_list$simulation, patient_id=i,
                      arm=arm, event=current_event, time=current_time, .warden_ctx = .warden_ctx)

        # Calculate prevtime correctly (current curtime becomes prevtime)
        current_prevtime <- input_list_arm$curtime
        if(is.infinite(current_prevtime)){
          if(!queue_empty(event_queue)){next}else{break}
        }
        n_evt <- n_evt + 1
        if (n_evt > .max_events) stop_max_events()

        # A reaction to an event with a stream of its own draws from it, and the
        # first events' stream goes on for the others (PExEasy, D397).
        k_evt <- if (is.null(evt_states)) NA_integer_ else match(current_event, names(evt_states))
        if (!is.na(k_evt)) {
          start_seed <- get(".Random.seed", envir = globalenv())
          assign(".Random.seed", evt_states[[k_evt]], envir = globalenv())
        }
        input_list_arm <- react_evt(current_event, current_time, arm, input_list_arm)
        if (!is.na(k_evt)) {
          evt_states[[k_evt]] <- get(".Random.seed", envir = globalenv())
          assign(".Random.seed", start_seed, envir = globalenv())
        }

        #Get extra objects to be exported
        if(is.null(input_out_v)){
          extra_data <- list()
        } else{
          extra_data <-  mget(input_out_v, input_list_arm)
        }
        extra_data <- extra_data[lengths(extra_data) > 0L]

              this_patient[[arm]]$evtlist[[n_evt]] <- c(evtname = current_event,
                                                        evttime = current_time,
                                                        pat_id = i,
                                                        arm = arm,
                                                        extra_data
              )

              if(debug) {
                if (!is.null(input_list_arm$log_list)) temp_log_pt <- c(temp_log_pt,input_list_arm$log_list)
                if (!is.null(input_list_arm$log_list)) log_add(input_list_arm$log_list, input_list$log_sink)
              }
        n <- n + 1
      }
  list(n = n, end = end)
}

# The outputs of a run whose patients are all done.
engine_pt_output <- function(run) {
  input_list <- run$input_list
  input_list$log_list <- lapply(run$temp_log_pt,transform_debug)


# Compute outputs ---------------------------------------------------------


  #Compute the outputs and format the data
  final_output <- compute_outputs(run$patdata, input_list)

  if(input_list$debug){
    final_output$log_list <- input_list$log_list
  }
    return(final_output)
}

# The most events a patient may have in a strategy (PExEasy): a reaction that
# schedules events again and again, or a model where no event ends the
# simulation, would otherwise run for ever and fill the memory.
.max_events <- 100000L

#' Stop a simulation whose patient has had more than `.max_events` events in a
#' strategy
#'
#' @noRd
stop_max_events <- function() {
  stop("The patient has had more than ", format(.max_events, big.mark = ","),
       " events in this strategy: a reaction may schedule events again and again, or no ",
       "event may end the simulation, as death does.", call. = FALSE)
}
