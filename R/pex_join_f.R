# PExEasy two simulations joined into one (item 223) -----------------------------------

#' Two simulations joined into one
#'
#' Joins two patient-level simulations with the same strategies into one
#' (item 223), such as models of two diseases that a patient has at once: the
#' names of each one's parameters, calculations, tables, items, events,
#' resources, outcomes and patient data take its prefix, its formulas are
#' rewritten to match, and the two run side by side for each patient. An
#' event that ends one model's simulation, such as death from either disease,
#' ends the patient's. Costs add up; a patient's quality of life over time is,
#' with `utility = "product"`, the product of the two models' utilities (the
#' multiplicative method for health states that co-occur), else their sum,
#' and QALYs lost at events add up. Names in `shared`, such as the patients'
#' age, take no prefix and keep the first model's definition.
#'
#' The joined model keeps the first model's settings, its arrival of patients
#' and the choice of a health state item; the patients share resources when
#' either model's do. Scenarios, subgroups, budget tables and calibration
#' targets are left out, as their names would be the old ones; add them
#' again.
#'
#' @param a,b The two simulations (`type = "des"`).
#' @param prefixes The prefixes of the two models' names.
#' @param shared Names that the two models share (parameters, calculations,
#'   tables or items), left without a prefix: the first model's rows of them
#'   are kept and the second's dropped.
#' @param utility `"product"`: each model has one outcome of QALYs accrued over
#'   time, and the joined model accrues their product, in the outcome
#'   `qaly_joint`; `"sum"`: every QALY outcome is kept as it is.
#' @param name The joined model's name; by default both names.
#'
#' @return The joined model.
#' @seealso [pex_model()]
#' @export
#'
#' @examples
#' a <- pex_example("cancer_sim")
#' j <- pex_join_simulations(a, a, prefixes = c("first_", "second_"))
#' head(j$events$name)
pex_join_simulations <- function(a, b, prefixes = c("a_", "b_"), shared = character(),
                                 utility = c("product", "sum"), name = NULL) {
  fn <- "pex_join_simulations"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  a <- .pex_read_model(a, fn)
  b <- .pex_read_model(b, fn)
  utility <- match.arg(utility)
  if (!identical(a$type, "des") || !identical(b$type, "des")) {
    refuse("'a' and 'b' must be simulations (type \"des\").")
  }
  if (!setequal(a$strategies$name, b$strategies$name)) {
    refuse("the two simulations must have the same strategies.")
  }
  if (!is.character(prefixes) || length(prefixes) != 2L ||
      !all(grepl("^[A-Za-z][A-Za-z0-9_.]*$", prefixes)) || prefixes[1L] == prefixes[2L]) {
    refuse("'prefixes' must be two different prefixes that start with a letter, such as ",
           "c(\"a_\", \"b_\").")
  }
  if (!is.character(shared)) refuse("'shared' must be names.")
  if (nrow(a$patient_data) > 0L && nrow(b$patient_data) > 0L &&
      length(unique(a$patient_data$patient)) != length(unique(b$patient_data$patient))) {
    refuse("the two models' patient data must be of the same patients.")
  }
  names_of <- function(x) {
    unique(c(x$parameters$name, x$calculations$name, unique(x$tables$name), x$items$name,
             x$events$name, x$resources$name, x$outcomes$variable,
             x$reactions$target[x$reactions$action == "set"], unique(x$patient_data$variable)))
  }
  in_a <- names_of(a)
  prefixed <- function(x, p, drop) {
    own <- setdiff(names_of(x), c(shared, ""))
    map <- stats::setNames(paste0(p, own), own)
    ren <- function(text) .pex_rename_symbols(text, map, event_calls = TRUE)
    plain <- function(v) ifelse(v %in% names(map), map[v], v)
    keep <- function(df, col) df[!df[[col]] %in% drop, , drop = FALSE]
    x$parameters <- keep(x$parameters, "name")
    x$parameters$name <- plain(x$parameters$name)
    x$calculations <- keep(x$calculations, "name")
    x$calculations$name <- plain(x$calculations$name)
    x$calculations$expression <- ren(x$calculations$expression)
    x$tables <- keep(x$tables, "name")
    x$tables$name <- plain(x$tables$name)
    x$items <- keep(x$items, "name")
    x$items$name <- plain(x$items$name)
    x$items$expression <- ren(x$items$expression)
    x$events$name <- plain(x$events$name)
    x$reactions$event <- plain(x$reactions$event)
    x$reactions$target <- plain(x$reactions$target)
    x$reactions$expression <- ren(x$reactions$expression)
    x$reactions$condition <- ren(x$reactions$condition)
    x$resources$name <- plain(x$resources$name)
    x$resources$expression <- ren(x$resources$expression)
    x$outcomes$variable <- plain(x$outcomes$variable)
    x$patient_data$variable <- plain(x$patient_data$variable)
    if (nrow(x$correlations) > 0L) {
      x$correlations$parameter_1 <- plain(x$correlations$parameter_1)
      x$correlations$parameter_2 <- plain(x$correlations$parameter_2)
    }
    x$settings$arrival <- if (is.character(x$settings$arrival)) ren(x$settings$arrival) else
      x$settings$arrival
    if (is.character(x$settings$state_item)) x$settings$state_item <- plain(x$settings$state_item)
    x
  }
  pa <- prefixed(a, prefixes[1L], character())
  pb <- prefixed(b, prefixes[2L], intersect(shared, in_a))
  x <- unclass(pa)
  bind <- function(sec) rbind(pa[[sec]], pb[[sec]][names(pa[[sec]])])
  for (sec in c("parameters", "calculations", "tables", "items", "events", "reactions",
                "outcomes", "resources", "patient_data", "correlations")) {
    x[[sec]] <- bind(sec)
  }
  extra <- pb$cost_categories[!pb$cost_categories$name %in% pa$cost_categories$name, ,
                              drop = FALSE]
  x$cost_categories <- rbind(pa$cost_categories, extra[names(pa$cost_categories)])
  x$settings$constrained <- isTRUE(a$settings$constrained) || isTRUE(b$settings$constrained)
  if (is.na(x$settings$state_item %||% NA) && !is.na(pb$settings$state_item %||% NA)) {
    x$settings$state_item <- pb$settings$state_item
  }
  for (sec in c("scenarios", "subgroups", "subgroup_values", "budget", "calibration_targets",
                "calibration_parameters")) {
    if (!is.null(x[[sec]])) x[[sec]] <- x[[sec]][0L, , drop = FALSE]
  }
  # The product of the two utilities accrued over time (item 223).
  if (utility == "product") {
    ongoing <- function(oc) oc$variable[oc$kind == "qaly" & oc$accrual == "ongoing"]
    qa <- ongoing(pa$outcomes)
    qb <- ongoing(pb$outcomes)
    if (length(qa) != 1L || length(qb) != 1L) {
      refuse("the product of the utilities needs one outcome of QALYs accrued over time in ",
             "each simulation (they have ", length(qa), " and ", length(qb), "); use ",
             "utility = \"sum\".")
    }
    joint <- "qaly_joint"
    if (joint %in% c(names_of(pa), names_of(pb))) refuse("the name 'qaly_joint' is taken.")
    product <- paste0(qa, " * ", qb)
    x$outcomes$kind[x$outcomes$variable %in% c(qa, qb)] <- "other"
    x$outcomes <- rbind(x$outcomes, .pex_df(list(
      variable = joint, kind = "qaly", accrual = "ongoing",
      description = paste("Quality of life of both models: the product of", qa, "and", qb)),
      "outcomes")[names(x$outcomes)])
    x$items <- rbind(x$items, .pex_df(list(
      name = joint, level = "patient_strategy",
      expression = if (all(c(qa, qb) %in% x$items$name)) product else "0",
      description = "The product of the two models' utilities"), "items")[names(x$items)])
    rows <- lapply(x$events$name, function(e) {
      .pex_df(list(event = e, action = "set", target = joint, expression = product),
              "reactions")[names(x$reactions)]
    })
    x$reactions <- rbind(x$reactions, do.call(rbind, rows))
    # Each event's rows together, the product last after the event's own.
    ev_order <- match(x$reactions$event, c("", x$events$name))
    x$reactions <- x$reactions[order(ev_order, seq_len(nrow(x$reactions))), , drop = FALSE]
    rownames(x$reactions) <- NULL
  }
  x$name <- name %||% paste(a$name, "and", b$name)
  .pex_as_model(x)
}
