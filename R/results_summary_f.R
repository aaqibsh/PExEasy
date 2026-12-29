
# Changed for PExEasy (December 2026, see inst/COPYRIGHTS): the PSA summaries give
# the ratio of the mean increments as the ICER and ICUR and NA for the reference
# arm, the summaries refuse an arm that is not in the results and skip the
# simulations that did not run, and ceac_des() counts the arm with the largest net
# benefit whatever its sign, with one threshold or more (D116).

# Global variables for CRAN check -----------------------------------------

if(getRversion() >= "2.15.1") {
  utils::globalVariables(
    c(
      c('iteration',
        'best_nmb',
        'n',
        'prob_best',
        'results',
        'iteration',
        'mean_nmb',
        'max_nmb',
        'comparator',
        'evpi')
    )) 
}


# Internal helper to detect results nesting level --------------------------
# Changed for PExEasy (D116): it looks past the simulations that did not run (NULL).
.detect_results_level <- function(out) {
  if (!is.list(out)) return("unknown")
  if (!is.null(out$arm_list)) return("single_sim")
  sim <- .first_ran(out)
  if (is.list(sim) && !is.null(sim$arm_list)) return("sim_list")
  sim <- .first_ran(out, nested = TRUE)
  if (is.list(sim) && !is.null(sim$arm_list)) return("full_results")
  "unknown"
}

# Added for PExEasy (D116): the first simulation that ran (is not NULL) of a list of
# simulations, or of a list of analyses with nested = TRUE.
.first_ran <- function(x, nested = FALSE) {
  if (nested) x <- lapply(x, .first_ran)
  Find(Negate(is.null), x)
}

# Added for PExEasy (D116): the place of the reference arm among the results' arms.
.summary_arm_ref <- function(arm, arms, fun) {
  if (is.null(arm)) return(1L)
  arm_ref <- if (length(arm) == 1L) match(arm, arms) else NA_integer_
  if (is.na(arm_ref)) {
    stop(sprintf("%s(): arm must be one of the arms in the results (%s), not %s.", fun,
                 paste(arms, collapse = ", "), paste(deparse(arm), collapse = "")),
         call. = FALSE)
  }
  arm_ref
}

# Added for PExEasy (D116): the ratio of the mean increments over the simulations that
# ran and know both increments, rounded as WARDEN's ICERs, without the brackets of an
# interval it does not have (calls.md, test question 11), and NA for the reference arm.
.ratio_out <- function(output_sim, num, den, arm_ref) {
  num_m <- do.call(rbind, map(output_sim, num))
  den_m <- do.call(rbind, map(output_sim, den))
  ok <- !is.na(num_m) & !is.na(den_m)
  ratio <- colSums(replace(num_m, !ok, 0)) / colSums(replace(den_m, !ok, 0))
  out <- vapply(ratio, \(x) format(round(x), big.mark = ",", scientific = FALSE), "")
  replace(out, arm_ref, NA)
}

# Added for PExEasy (D116): the net benefit of each simulation that ran, threshold and
# arm, in long format, for ceac_des() and evpi_des().
# Added for PExEasy (calls.md, test question 11): ceac_des() and evpi_des() use dplyr,
# which is suggested, not imported, so they say so where it is missing.
.need_dplyr <- function(fun, has = requireNamespace("dplyr", quietly = TRUE)) {
  if (!has) {
    stop(fun, "() needs the package dplyr: install.packages(\"dplyr\"). PExEasy's own ",
         "pex_ceac() and pex_evpi() do not need it.", call. = FALSE)
  }
}

.psa_nmb <- function(wtp, results, interventions, sensitivity_used, fun) {
  sims <- results[[sensitivity_used]]
  arms <- .first_ran(sims)$arm_list
  if (is.null(arms)) {
    stop(sprintf("%s(): no simulation of analysis %d ran.", fun, sensitivity_used), call. = FALSE)
  }
  if (is.null(interventions)) interventions <- arms
  unknown <- setdiff(interventions, arms)
  if (length(unknown) > 0L) {
    stop(sprintf("%s(): interventions must be arms of the results (%s), not %s.", fun,
                 paste(arms, collapse = ", "), paste(unknown, collapse = ", ")), call. = FALSE)
  }
  qalys <- extract_psa_result(sims, "total_qalys")
  costs <- extract_psa_result(sims, "total_costs")
  n <- nrow(qalys)
  nmb <- lapply(interventions, function(comparator) {
    data.frame(iteration = rep(seq_len(n), times = length(wtp)),
               wtp = rep(as.numeric(wtp), each = n),
               nmb = as.vector(outer(qalys[[comparator]], wtp) - costs[[comparator]]),
               comparator = comparator)
  })
  do.call(rbind, nmb)
}

# Summary for deterministic/last created output for specific treatment ---------------------------

#' Deterministic results for a specific treatment
#'
#' @param out The list object returned by `run_sim()`, or a subset of it
#'   (e.g., `results[[1]][[1]]`). When the full results object or a
#'   simulation list is passed, `sens` and `sim` are used to select the
#'   appropriate element.
#' @param arm The reference treatment for calculation of incremental
#'   outcomes: one of the arms in the results, or `NULL` for the first
#'   (changed for PExEasy: any other value stops with a message that names
#'   the arms, where WARDEN stopped with an unclear error or took the first
#'   of several values)
#' @param wtp Willingness to pay to have INMB
#' @param sens Integer indicating which sensitivity analysis to use when
#'   `out` is the full results object or a simulation list. Defaults to 1.
#' @param sim Integer indicating which simulation to use when `out` is the
#'   full results object or a simulation list. Defaults to 1. A simulation
#'   that did not run (`NULL`, see `continue_on_error` in [run_sim()])
#'   stops with a message that says so (changed for PExEasy).
#'
#' @return A dataframe with absolute costs, LYs, QALYs, and ICER and ICUR
#'   for each intervention
#' @export
#'
#' @examples
#'
#' res <- list(list(list(sensitivity_name = "", arm_list = c("int", "noint"
#' ), total_lys = c(int = 9.04687362556945, noint = 9.04687362556945
#' ), total_qalys = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), total_costs = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), total_lys_undisc = c(int = 10.8986618377039, noint = 10.8986618377039
#' ), total_qalys_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), total_costs_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), c_default = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), c_default_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), q_default = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), q_default_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), merged_df = list(simulation = 1L, sensitivity = 1L))))
#'
#'
#' summary_results_det(res[[1]][[1]], arm="int")
#' summary_results_det(res, arm="int", sens=1, sim=1)
#'

summary_results_det <- function(out = results[[1]][[1]], arm = NULL, wtp = 50000,
                                sens = 1, sim = 1) {
  level <- .detect_results_level(out)
  if (level == "full_results") {
    if (is.null(out[[sens]][[sim]])) {
      stop(sprintf("summary_results_det(): simulation %d of analysis %d did not run.", sim, sens),
           call. = FALSE)
    }
    out <- out[[sens]][[sim]]
  } else if (level == "sim_list") {
    if (is.null(out[[sim]])) {
      stop(sprintf("summary_results_det(): simulation %d did not run.", sim), call. = FALSE)
    }
    out <- out[[sim]]
  } else if (level == "unknown") {
    stop("summary_results_det(): cannot detect results structure. ",
         "Expected a single simulation list with $arm_list.", call. = FALSE)
  }
  arm_ref <- .summary_arm_ref(arm, out$arm_list, "summary_results_det")

  remove_outputs_list <- c("total_lys", "total_qalys", "total_costs", "total_lys_undisc", 
                             "total_qalys_undisc", "total_costs_undisc",
                             "arm_list", "merged_df","sensitivity_name")
  
  outputs_names <- c("dlys","dqalys","dcosts","dlys_undisc","dqalys_undisc","dcosts_undisc")

  other_outputs <- names(out)[!names(out)%in% remove_outputs_list]
  other_outputs <- other_outputs[!other_outputs=="extradata_raw"]
  other_outputs <- other_outputs[unlist(sapply(out[other_outputs],is.numeric))]
  
  for (arm_i in 1:length(out$arm_list)) { #add reference arm costs/lys/qalys to compare with the other arms
    
    for (output in 1:length(outputs_names)) { #standard outputs
      out[[outputs_names[output]]][arm_i] <- out[[remove_outputs_list[output]]][arm_ref] - out[[remove_outputs_list[output]]][arm_i]
    }
    
    for (output_i in other_outputs) { #other outputs
      out[[paste0("d",output_i)]][arm_i] <-  out[[output_i]][arm_ref] - out[[output_i]][arm_i]
    }
    
    if (arm_i!=arm_ref) {
      out[["ICER"]][arm_i]         <-   out[["dcosts"]][arm_i]  / out[["dlys"]][arm_i] 
      out[["ICUR"]][arm_i]         <-   out[["dcosts"]][arm_i]  / out[["dqalys"]][arm_i] 
      out[["ICER_undisc"]][arm_i]  <-   out[["dcosts_undisc"]][arm_i]  / out[["dlys_undisc"]][arm_i] 
      out[["ICUR_undisc"]][arm_i]  <-   out[["dcosts_undisc"]][arm_i]  / out[["dqalys_undisc"]][arm_i] 
      out[["INMB"]][arm_i]         <-   wtp *  out[["dqalys"]][arm_i] - out[["dcosts"]][arm_i] 
      out[["INMB_undisc"]][arm_i]  <-  wtp *  out[["dqalys_undisc"]][arm_i] - out[["dcosts_undisc"]][arm_i] 
    } else{
      out[["ICER"]][arm_i]         <- NA
      out[["ICUR"]][arm_i]         <- NA
      out[["ICER_undisc"]][arm_i]  <- NA
      out[["ICUR_undisc"]][arm_i]  <- NA
      out[["INMB"]][arm_i]         <- NA
      out[["INMB_undisc"]][arm_i]  <- NA
    }
  }

  data <- data.frame(
      arm = out$arm_list,
      costs = out[["total_costs"]],
      dcosts = out[["dcosts"]],
      lys = out[["total_lys"]],
      dlys = out[["dlys"]],
      qalys = out[["total_qalys"]],
      dqalys = out[["dqalys"]],
      ICER = out[["ICER"]],
      ICUR = out[["ICUR"]],
      INMB = out[["INMB"]],
      costs_undisc = out[["total_costs_undisc"]],
      dcosts_undisc = out[["dcosts_undisc"]],
      lys_undisc = out[["total_lys_undisc"]],
      dlys_undisc = out[["dlys_undisc"]],
      qalys_undisc = out[["total_qalys_undisc"]],
      dqalys_undisc = out[["dqalys_undisc"]],
      ICER_undisc = out[["ICER_undisc"]],
      ICUR_undisc = out[["ICUR_undisc"]],
      INMB_undisc = out[["INMB_undisc"]]
    )
    for (output_i in other_outputs) {
      data[[output_i]] <-  out[[output_i]]
      data[[paste0("d",output_i)]] <-  out[[paste0("d",output_i)]]
    }

  names <-  data[,1]

  # Transpose everything other than the first column
  data <- as.data.frame(as.matrix(t(data[,-1])))

  # Assign first column as the column names of the transposed dataframe
  colnames(data) <- names

  data <-round(data,2)

  return(data)

}

# Summary for PSA output for specific treatment --------------------------------------------------

#' Summary of PSA outputs for a treatment
#'
#' @param out The list object returned by `run_sim()`, or a subset of it
#'   (e.g., `results[[1]]`). When the full results object is passed, `sens`
#'   is used to select the appropriate sensitivity analysis.
#' @param arm The reference treatment for calculation of incremental
#'   outcomes: one of the arms in the results, or `NULL` for the first
#'   (changed for PExEasy: any other value stops with a message that names
#'   the arms)
#' @param wtp Willingness to pay to have INMB
#' @param sens Integer indicating which sensitivity analysis to use when
#'   `out` is the full results object. Defaults to 1.
#'
#' @return A data frame with the mean and 95% interval, over the simulations
#'   that ran (`NULL` ones are left out), of each intervention's costs, LYs
#'   and QALYs, their increments and the INMB. The ICER and ICUR are the
#'   ratio of the mean increments, with no interval ("7,167"), and
#'   the reference's ICER, ICUR and INMB are `NA` (changed for PExEasy:
#'   WARDEN gives the mean and percentiles of the simulations' ratios, and
#'   "NaN (NA; NA)" for the reference).
#' @export
#'
#' @examples
#' res <- list(list(list(sensitivity_name = "", arm_list = c("int", "noint"
#' ), total_lys = c(int = 9.04687362556945, noint = 9.04687362556945
#' ), total_qalys = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), total_costs = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), total_lys_undisc = c(int = 10.8986618377039, noint = 10.8986618377039
#' ), total_qalys_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), total_costs_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), c_default = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), c_default_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), q_default = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), q_default_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), merged_df = list(simulation = 1L, sensitivity = 1L))))
#'
#'
#' summary_results_sim(res[[1]], arm="int")
#' summary_results_sim(res, arm="int", sens=1)

summary_results_sim <- function(out = results[[1]], arm = NULL, wtp = 50000,
                                sens = 1) {
  level <- .detect_results_level(out)
  if (level == "single_sim") {
    stop("summary_results_sim(): received a single simulation result. ",
         "Use summary_results_det() instead, or pass the full simulation list results[[1]].",
         call. = FALSE)
  } else if (level == "full_results") {
    out <- out[[sens]]
  } else if (level == "unknown") {
    stop("summary_results_sim(): cannot detect results structure. ",
         "Expected a list of simulations where out[[1]] has $arm_list.", call. = FALSE)
  }

  first <- .first_ran(out)
  if (is.null(first)) {
    stop("summary_results_sim(): no simulation of analysis ", sens, " ran.", call. = FALSE)
  }
  arm_ref <- .summary_arm_ref(arm, first$arm_list, "summary_results_sim")

  remove_outputs_list <- c("total_lys", "total_qalys", "total_costs", "total_lys_undisc", 
                           "total_qalys_undisc", "total_costs_undisc",
                           "arm_list", "merged_df","sensitivity_name")
  
  outputs_names <- c("dlys","dqalys","dcosts","dlys_undisc","dqalys_undisc","dcosts_undisc")
  
  other_outputs <- names(first)[!names(first)%in% remove_outputs_list]
  other_outputs <- other_outputs[!other_outputs=="extradata_raw"]
  other_outputs <- other_outputs[unlist(sapply(first[other_outputs],is.numeric))]
  
  for (sim in seq_along(out)) {
    if(is.null(out[[sim]])){next}

    for (arm_i in seq_along(first$arm_list)) { #add reference arm costs/lys/qalys to compare with the other arms
      
      for (output in 1:length(outputs_names)) { #standard outputs
        out[[sim]][[outputs_names[output]]][arm_i] <- out[[sim]][[remove_outputs_list[output]]][arm_ref] - out[[sim]][[remove_outputs_list[output]]][arm_i]
      }
      
      for (output_i in other_outputs) { #other outputs
        out[[sim]][[paste0("d",output_i)]][arm_i] <-  out[[sim]][[output_i]][arm_ref] - out[[sim]][[output_i]][arm_i]
      }
      
      # Changed for PExEasy (D116): the ICER and ICUR are the ratio of the mean increments
      if (arm_i!=arm_ref) {
        out[[sim]][["INMB"]][arm_i]         <-   wtp * out[[sim]][["dqalys"]][arm_i] - out[[sim]][["dcosts"]][arm_i] 
        out[[sim]][["INMB_undisc"]][arm_i]  <-   wtp * out[[sim]][["dqalys_undisc"]][arm_i] - out[[sim]][["dcosts_undisc"]][arm_i] 
      } else{
        out[[sim]][["INMB"]][arm_i]         <- NA
        out[[sim]][["INMB_undisc"]][arm_i]  <- NA
      }
    }

  }

  data <- data.frame(
    arm           = first$arm_list,
    costs         = interval_out(out,"total_costs",0),
    dcosts        = interval_out(out,"dcosts",0),
    lys           = interval_out(out,"total_lys",2),
    dlys          = interval_out(out,"dlys",3),
    qalys         = interval_out(out,"total_qalys",2),
    dqalys        = interval_out(out,"dqalys",3),
    ICER          = .ratio_out(out,"dcosts","dlys",arm_ref),
    ICUR          = .ratio_out(out,"dcosts","dqalys",arm_ref),
    INMB          = replace(interval_out(out,"INMB",0), arm_ref, NA),
    costs_undisc  = interval_out(out,"total_costs_undisc",0),
    dcosts_undisc = interval_out(out,"dcosts_undisc",0),
    lys_undisc    = interval_out(out,"total_lys_undisc",2),
    dlys_undisc   = interval_out(out,"dlys_undisc",3),
    qalys_undisc  = interval_out(out,"total_qalys_undisc",2),
    dqalys_undisc = interval_out(out,"dqalys_undisc",3),
    ICER_undisc   = .ratio_out(out,"dcosts_undisc","dlys_undisc",arm_ref),
    ICUR_undisc   = .ratio_out(out,"dcosts_undisc","dqalys_undisc",arm_ref),
    INMB_undisc   = replace(interval_out(out,"INMB_undisc",0), arm_ref, NA)
  )
  for (output_i in other_outputs) {
    data[[output_i]] <- interval_out(out,output_i,2)
    data[[paste0("d",output_i)]] <-  interval_out(out,paste0("d",output_i),3)
  }

  names <-  data[,1]

  # Transpose everything other than the first column
  data <- as.data.frame(as.matrix(t(data[,-1])))

  # Assign first column as the column names of the transposed dataframe
  colnames(data) <- names

  return(data)

}


# Summary for sensitivity output for specific treatment --------------------------------------------------

#' Summary of sensitivity outputs for a treatment
#'
#' @param out The list object returned by `run_sim()`
#' @param arm The reference treatment for calculation of incremental
#'   outcomes: one of the arms in the results, or `NULL` for the first
#'   (changed for PExEasy: any other value stops with a message that names
#'   the arms)
#' @param wtp Willingness to pay to have INMB
#'
#' @return A data frame with each sensitivity output per arm, in long
#'   format: each analysis summarised as by [summary_results_sim()], over
#'   its own simulations that ran (changed for PExEasy: WARDEN summarises
#'   every analysis over the first analysis's number of simulations); an
#'   analysis with none that ran is left out.
#' @export
#'
#' @examples
#' res <- list(list(list(sensitivity_name = "", arm_list = c("int", "noint"
#' ), total_lys = c(int = 9.04687362556945, noint = 9.04687362556945
#' ), total_qalys = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), total_costs = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), total_lys_undisc = c(int = 10.8986618377039, noint = 10.8986618377039
#' ), total_qalys_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), total_costs_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), c_default = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), c_default_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), q_default = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), q_default_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), merged_df = list(simulation = 1L, sensitivity = 1L))))
#' 
#' 
#' summary_results_sens(res,arm="int")

summary_results_sens <- function(out = results, arm=NULL, wtp = 50000){
  level <- .detect_results_level(out)
  if (level == "single_sim") {
    stop("summary_results_sens(): received a single simulation result. ",
         "Use summary_results_det() for a single simulation, or pass the full results object.",
         call. = FALSE)
  } else if (level == "sim_list") {
    stop("summary_results_sens(): received a simulation list (results[[1]]). ",
         "Use summary_results_sim() for PSA results, or pass the full results object.",
         call. = FALSE)
  } else if (level == "unknown") {
    stop("summary_results_sens(): cannot detect results structure. ",
         "Expected the full results object where out[[1]][[1]] has $arm_list.", call. = FALSE)
  }

  first <- .first_ran(out, nested = TRUE)
  arm_ref <- .summary_arm_ref(arm, first$arm_list, "summary_results_sens")
  
  remove_outputs_list <- c("total_lys", "total_qalys", "total_costs", "total_lys_undisc", 
                           "total_qalys_undisc", "total_costs_undisc",
                           "arm_list", "merged_df","sensitivity_name")
  
  outputs_names <- c("dlys","dqalys","dcosts","dlys_undisc","dqalys_undisc","dcosts_undisc")
  
  other_outputs <- names(first)[!names(first)%in% remove_outputs_list]
  other_outputs <- other_outputs[!other_outputs=="extradata_raw"]
  other_outputs <- other_outputs[unlist(sapply(first[other_outputs],is.numeric))]
  
  
  data_final <- data.frame()
  
  # Changed for PExEasy (D116): each analysis over its own simulations that ran
  for (sens in seq_along(out)) {
    first_sens <- .first_ran(out[[sens]])
    if(is.null(first_sens)){next}
    data <- data.frame()
    for (sim in seq_along(out[[sens]])) {
      if(is.null(out[[sens]][[sim]])){next}
      
      
      for (arm_i in seq_along(first$arm_list)) { #add reference arm costs/lys/qalys to compare with the other arms
        
        for (output in 1:length(outputs_names)) { #standard outputs
          out[[sens]][[sim]][[outputs_names[output]]][arm_i] <- out[[sens]][[sim]][[remove_outputs_list[output]]][arm_ref] - out[[sens]][[sim]][[remove_outputs_list[output]]][arm_i]
        }
        
        for (output_i in other_outputs) { #other outputs
          out[[sens]][[sim]][[paste0("d",output_i)]][arm_i] <-  out[[sens]][[sim]][[output_i]][arm_ref] - out[[sens]][[sim]][[output_i]][arm_i]
        }
        
        # Changed for PExEasy (D116): the ICER and ICUR are the ratio of the mean increments
        if (arm_i!=arm_ref) {
          out[[sens]][[sim]][["INMB"]][arm_i]         <-  out[[sens]][[sim]][["dqalys"]][arm_i] * wtp        - out[[sens]][[sim]][["dcosts"]][arm_i]  
          out[[sens]][[sim]][["INMB_undisc"]][arm_i]  <-  out[[sens]][[sim]][["dqalys_undisc"]][arm_i] * wtp - out[[sens]][[sim]][["dcosts_undisc"]][arm_i]  
          
        } else{
          out[[sens]][[sim]][["INMB"]][arm_i]  <- NA
          out[[sens]][[sim]][["INMB_undisc"]][arm_i]  <- NA
        }
      }
    }
 
  
    data <- data.frame(
      arm           = first$arm_list,
      analysis      = sens,
      analysis_name = first_sens[["sensitivity_name"]],
      costs         = interval_out(out[[sens]],"total_costs",0),
      dcosts        = interval_out(out[[sens]],"dcosts",0),
      lys           = interval_out(out[[sens]],"total_lys",2),
      dlys          = interval_out(out[[sens]],"dlys",3),
      qalys         = interval_out(out[[sens]],"total_qalys",2),
      dqalys        = interval_out(out[[sens]],"dqalys",3),
      ICER          = .ratio_out(out[[sens]],"dcosts","dlys",arm_ref),
      ICUR          = .ratio_out(out[[sens]],"dcosts","dqalys",arm_ref),
      INMB          = replace(interval_out(out[[sens]],"INMB",0), arm_ref, NA),
      costs_undisc  = interval_out(out[[sens]],"total_costs_undisc",0),
      dcosts_undisc = interval_out(out[[sens]],"dcosts_undisc",0),
      lys_undisc    = interval_out(out[[sens]],"total_lys_undisc",2),
      dlys_undisc   = interval_out(out[[sens]],"dlys_undisc",3),
      qalys_undisc  = interval_out(out[[sens]],"total_qalys_undisc",2),
      dqalys_undisc = interval_out(out[[sens]],"dqalys_undisc",3),
      ICER_undisc   = .ratio_out(out[[sens]],"dcosts_undisc","dlys_undisc",arm_ref),
      ICUR_undisc   = .ratio_out(out[[sens]],"dcosts_undisc","dqalys_undisc",arm_ref),
      INMB_undisc   = replace(interval_out(out[[sens]],"INMB_undisc",0), arm_ref, NA)
    )
    for (output_i in other_outputs) {
      data[[output_i]] <- interval_out(out[[sens]],output_i,2)
      data[[paste0("d",output_i)]] <-  interval_out(out[[sens]],paste0("d",output_i),3)
    }
    
    names <-  data[,1]
    
    # # Transpose everything other than the first column
    # data <- as.data.frame(as.matrix(t(data[,-1])))
    # 
    # # Assign first column as the column names of the transposed dataframe
    # colnames(data) <- names
    
    data_final <- rbind(data_final,data)
  
  }
  
  data_final <- melt(as.data.table(data_final), id.vars = c("arm", "analysis","analysis_name"))
  
  return(data_final)
  
}


# Extract all specific PSA result -------------------------------------------------------------------------------------------------------------------------

#' Extract PSA results from a treatment
#'
#' @param x The output_sim data frame from the list object returned by `run_sim()`
#' @param element Variable for which PSA results are being extracted (single string)
#'
#' @return A dataframe with PSA results from the specified intervention: a
#'   row for each simulation that ran (`NULL` ones are left out), a column
#'   for each arm, `simulation`, the simulation's place in `x` (changed for
#'   PExEasy: WARDEN numbers the rows 1, 2, ... whatever simulations did not
#'   run), and `element`
#' @export
#'
#' @examples
#' res <- list(list(list(sensitivity_name = "", arm_list = c("int", "noint"
#' ), total_lys = c(int = 9.04687362556945, noint = 9.04687362556945
#' ), total_qalys = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), total_costs = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), total_lys_undisc = c(int = 10.8986618377039, noint = 10.8986618377039
#' ), total_qalys_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), total_costs_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), c_default = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), c_default_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), q_default = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), q_default_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), merged_df = list(simulation = 1L, sensitivity = 1L))))
#' 
#' 
#' extract_psa_result(res[[1]],"total_costs")

extract_psa_result <- function(x, element) {
  # Changed for PExEasy (D116): a row for each simulation that ran, numbered by its place
  values <- map(x, element)
  ran <- !vapply(values, is.null, logical(1), USE.NAMES = FALSE)
  out <- as.data.frame(do.call(rbind, values[ran]))
  out$simulation <- which(ran)
  out$element <- element
  return(out)
}





# CEAC -------------------------------------------------------------------------------------------------------------------------

#' Calculate the cost-effectiveness acceptability curve (CEAC) for a DES model with a PSA result
#'
#' @param wtp Vector of length >=1 with the willingness to pay
#' @param results The list object returned by `run_sim()`
#' @param interventions A character vector with the names of the
#'   interventions to be used for the analysis: arms of the results, or
#'   `NULL` for all of them
#' @param sensitivity_used Integer signalling which sensitivity analysis to use
#'
#' @return A data frame with the CEAC results: for each threshold (as given)
#'   and intervention, the share of the simulations that ran in which the
#'   intervention has the largest net benefit, whatever its sign (ties go to
#'   the first of `interventions`), and `NA` at a threshold where a net
#'   benefit is missing (changed for PExEasy: WARDEN counts a simulation only
#'   where its largest net benefit is above 0, gives 0 where a net benefit
#'   is missing, and stops with one threshold).
#'
#' @export
#'
#' @examples
#' res <- list(list(list(sensitivity_name = "", arm_list = c("int", "noint"
#' ), total_lys = c(int = 9.04687362556945, noint = 9.04687362556945
#' ), total_qalys = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), total_costs = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), total_lys_undisc = c(int = 10.8986618377039, noint = 10.8986618377039
#' ), total_qalys_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), total_costs_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), c_default = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), c_default_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), q_default = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), q_default_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), merged_df = list(simulation = 1L, sensitivity = 1L))))
#' 
#' ceac_des(seq(from=10000,to=500000,by=10000),res)
#' 

ceac_des <- function(wtp, results, interventions = NULL, sensitivity_used = 1) {
  .need_dplyr("ceac_des")

  # Changed for PExEasy (D116): the arm with the largest net benefit, whatever its sign,
  # ties to the first of interventions, and NA where a net benefit is missing
  nmb <- .psa_nmb(wtp, results, interventions, sensitivity_used, "ceac_des") |>
    dplyr::group_by(wtp,iteration) |>
    dplyr::mutate(best_nmb = if (anyNA(nmb)) NA_character_ else comparator[which.max(nmb)])

  ceac <- nmb |>
    dplyr::group_by(wtp,comparator) |>
    dplyr::summarise(prob_best= sum(best_nmb==comparator)/dplyr::n())


  return(ceac)
}


# EVPI -------------------------------------------------------------------------------------------------------------------------

#' Calculate the Expected Value of Perfect Information (EVPI) for a DES model with a PSA result
#'
#' @param wtp Vector of length >=1 with the willingness to pay
#' @param results The list object returned by `run_sim()`
#' @param interventions A character vector with the names of the
#'   interventions to be used for the analysis: arms of the results, or
#'   `NULL` for all of them
#' @param sensitivity_used Integer signalling which sensitivity analysis to use
#'
#' @return A data frame with the EVPI results: one row for each threshold,
#'   `wtp` and `evpi`, over the simulations that ran (changed for PExEasy:
#'   WARDEN gives a row for each threshold, simulation and intervention, and
#'   stops with one threshold).
#'
#' @export
#'
#' @examples
#' res <- list(list(list(sensitivity_name = "", arm_list = c("int", "noint"
#' ), total_lys = c(int = 9.04687362556945, noint = 9.04687362556945
#' ), total_qalys = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), total_costs = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), total_lys_undisc = c(int = 10.8986618377039, noint = 10.8986618377039
#' ), total_qalys_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), total_costs_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), c_default = c(int = 49921.6357486899, noint = 41225.2544659378
#' ), c_default_undisc = c(int = 59831.3573929783, noint = 49293.1025437205
#' ), q_default = c(int = 6.20743830697466, noint = 6.18115138126336
#' ), q_default_undisc = c(int = 7.50117621700097, noint = 7.47414569286751
#' ), merged_df = list(simulation = 1L, sensitivity = 1L))))
#' 
#' evpi_des(seq(from=10000,to=500000,by=10000),res)
#' 

evpi_des <- function(wtp, results, interventions = NULL, sensitivity_used = 1) {
  .need_dplyr("evpi_des")

  # Changed for PExEasy (D116): one row for each threshold
  nmb <- .psa_nmb(wtp, results, interventions, sensitivity_used, "evpi_des") |>
    dplyr::group_by(wtp,comparator) |>
    dplyr::mutate(mean_nmb=mean(nmb)) |>
    dplyr::group_by(wtp,iteration) |>
    dplyr::mutate(max_nmb=max(nmb)) |>
    dplyr::group_by(wtp) |>
    dplyr::summarise(evpi = mean(max_nmb) - max(mean_nmb))


  return(nmb)
}

# Print method for warden_results ------------------------------------------

#' Print method for warden_results
#'
#' Displays a summary of the structure of a WARDEN simulation results object.
#'
#' @param x A `warden_results` object returned by [run_sim()] or
#'   [run_sim_parallel()].
#' @param ... Additional arguments (ignored).
#'
#' @return Invisibly returns `x`.
#' @export
print.warden_results <- function(x, ...) {
  n_sens <- length(x)
  n_sim  <- length(x[[1]])
  arms   <- .first_ran(x, nested = TRUE)$arm_list # changed for PExEasy (D116)
  cat("WARDEN Simulation Results\n")
  cat("-------------------------\n")

  cat("  Analyses (sensitivities):", n_sens, "\n")
  cat("  Simulations per analysis:", n_sim, "\n")
  cat("  Arms:", paste(arms, collapse = ", "), "\n")
  cat("\nAccess patterns:\n")
  cat("  Single sim:  results[[sens]][[sim]]   (e.g., results[[1]][[1]])\n")
  cat("  Sim list:    results[[sens]]           (e.g., results[[1]])\n")
  cat("  Full object: results\n")
  cat("\nSummary functions:\n")
  cat("  summary_results_det(results, sens=1, sim=1)   # deterministic\n")
  cat("  summary_results_sim(results, sens=1)          # PSA\n")
  cat("  summary_results_sens(results)                 # sensitivity\n")
  invisible(x)
}
