# PExEasy input tools: tables with several value columns and distributions
# made of others (items 225, 231) --------------------------------------------

#' Add a table with several value columns
#'
#' Adds a table that has a key column and several value columns, such as
#' costs by age for several resources, as one lookup table per value column,
#' each named `<name>_<column>` (item 225): formulas then read a column with
#' `lookup(<name>_<column>, x)`, or `lookup_linear()` to interpolate. Tables
#' of those names that the model has are replaced.
#'
#' @param model A `pex_model`.
#' @param name The start of the tables' names.
#' @param data A data frame with the key column and the value columns, all
#'   numbers.
#' @param x The name of the key column; the first column by default.
#'
#' @return The model with the tables.
#' @seealso [pex_model()] (its `tables`)
#' @export
#'
#' @examples
#' costs <- data.frame(age = c(40, 60, 80), nurse = c(120, 180, 260),
#'                     drug = c(900, 950, 1000))
#' m <- pex_add_wide_table(pex_example("hiv"), "cost_age", costs)
#' unique(m$tables$name)
pex_add_wide_table <- function(model, name, data, x = names(data)[1L]) {
  fn <- "pex_add_wide_table"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.character(name) || length(name) != 1L || !grepl("^[A-Za-z][A-Za-z0-9_.]*$", name)) {
    refuse("'name' must be one name of letters, digits, dots and underscores.")
  }
  if (!is.data.frame(data) || ncol(data) < 2L || nrow(data) == 0L) {
    refuse("'data' must be a data frame with a key column and at least one value column.")
  }
  if (!is.character(x) || length(x) != 1L || !x %in% names(data)) {
    refuse("'x' must name a column of 'data'.")
  }
  cols <- setdiff(names(data), x)
  ok <- vapply(data[c(x, cols)], \(v) is.numeric(v) && all(is.finite(v)), logical(1))
  if (!all(ok)) refuse("the column ", .pex_q(c(x, cols)[!ok][1L]), " must hold finite numbers.")
  if (anyDuplicated(data[[x]])) refuse("the key column ", .pex_q(x), " has a value twice.")
  names_new <- paste0(name, "_", .pex_safe_id(cols))
  if (anyDuplicated(names_new)) refuse("two columns give the same table name: rename them.")
  clash <- intersect(names_new, c(model$parameters$name, model$calculations$name))
  if (length(clash) > 0L) {
    refuse(.pex_q(clash[1L]), " is already the name of a parameter or calculation.")
  }
  ord <- order(data[[x]])
  rows <- do.call(rbind, lapply(seq_along(cols), function(k) {
    .pex_df(list(name = names_new[k], x = data[[x]][ord], y = data[[cols[k]]][ord]), "tables")
  }))
  out <- unclass(model)
  old <- out$tables
  out$tables <- rbind(old[!old$name %in% names_new, , drop = FALSE], rows)
  .pex_as_model(out)
}

#' Give a parameter a distribution made of others
#'
#' Gives a parameter a distribution made of other distributions (item 231):
#' a mixture (one of the parts, each with its weight), a sum of independent
#' parts, a splice (the first part below a point and the second above it,
#' each cut there, with their weights) or a compound sum (the sum of a
#' Poisson number of draws of the first part, the Poisson's mean drawn from
#' the second part, such as the cost of a year's exacerbations). The
#' distribution is drawn `n` times and kept as the parameter's set of samples
#' (see [pex_set_samples()]), which the PSA draws from; the parameter's value
#' becomes the mean of the draws. A parameter the model does not have is
#' added.
#'
#' @param model A `pex_model`.
#' @param name The parameter.
#' @param parts A list of distributions from [pex_distribution()].
#' @param type `"mixture"`, `"sum"`, `"splice"` or `"compound"`.
#' @param weights The parts' weights, for a mixture or a splice (adding up to
#'   1).
#' @param at The point of a splice.
#' @param n The number of draws kept.
#' @param seed The random seed of the draws.
#' @param description The parameter's description, for one that is added.
#'
#' @return The model with the parameter and its set of samples.
#' @seealso [pex_distribution()], [pex_set_samples()]
#' @export
#'
#' @examples
#' # A cost that is usually moderate but sometimes much larger
#' parts <- list(pex_distribution("gamma", mean = 1000, sd = 200),
#'               pex_distribution("gamma", mean = 8000, sd = 2000))
#' m <- pex_add_combined_distribution(pex_example("hiv"), "c_event", parts,
#'                                    "mixture", weights = c(0.9, 0.1))
#' m$parameters[m$parameters$name == "c_event", c("name", "value", "dist")]
pex_add_combined_distribution <- function(model, name, parts,
                                          type = c("mixture", "sum", "splice", "compound"),
                                          weights = NULL, at = NULL, n = 10000L, seed = 1L,
                                          description = "") {
  fn <- "pex_add_combined_distribution"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  types <- c("mixture", "sum", "splice", "compound")
  if (identical(type, types)) type <- types[1L]
  if (!is.character(type) || length(type) != 1L || !type %in% types) {
    refuse("'type' must be one of ", .pex_and(.pex_q(types)), ".")
  }
  if (!is.character(name) || length(name) != 1L || !grepl("^[A-Za-z][A-Za-z0-9_.]*$", name)) {
    refuse("'name' must be one name of letters, digits, dots and underscores.")
  }
  if (!is.list(parts) || length(parts) < 1L ||
      !all(vapply(parts, inherits, logical(1), "pex_distribution"))) {
    refuse("'parts' must be a list of distributions from pex_distribution().")
  }
  k <- length(parts)
  need <- c(mixture = 2L, sum = 2L, splice = 2L, compound = 2L)[[type]]
  if (k < need || (type %in% c("splice", "compound") && k != 2L)) {
    refuse("a ", type, " needs ", if (type %in% c("splice", "compound")) "two" else
      "two or more", " parts.")
  }
  if (type %in% c("mixture", "splice")) {
    if (!is.numeric(weights) || length(weights) != k || any(!is.finite(weights)) ||
        any(weights < 0) || abs(sum(weights) - 1) > 1e-8) {
      refuse("'weights' must be ", k, " numbers of at least 0 that add up to 1.")
    }
  }
  if (type == "splice" && (!is.numeric(at) || length(at) != 1L || !is.finite(at))) {
    refuse("a splice needs 'at', the point where the second part takes over.")
  }
  n <- .pex_check_n(n, "n", max = 1e6)
  .pex_check_seed(seed, fn)
  restore <- .pex_keep_random()
  on.exit(restore(), add = TRUE)
  set.seed(seed)
  draw <- function(part, u) .pex_quantile(part[c("dist", "value", "se", "min", "max")], u)
  x <- switch(type,
    mixture = {
      which_part <- sample.int(k, n, replace = TRUE, prob = weights)
      u <- stats::runif(n)
      out <- numeric(n)
      for (j in seq_len(k)) {
        sel <- which_part == j
        out[sel] <- draw(parts[[j]], u[sel])
      }
      out
    },
    sum = Reduce(`+`, lapply(parts, \(p) draw(p, stats::runif(n)))),
    splice = {
      # Each part cut at `at`: the first below, the second above, through
      # their distribution functions.
      p1 <- .pex_cdf(parts[[1L]], at)
      p2 <- .pex_cdf(parts[[2L]], at)
      if (!(p1 > 0) || !(p2 < 1)) {
        refuse("the first part must have values below 'at' and the second above it.")
      }
      low <- stats::runif(n) < weights[1L]
      u <- stats::runif(n)
      out <- numeric(n)
      out[low] <- draw(parts[[1L]], u[low] * p1)
      out[!low] <- draw(parts[[2L]], p2 + u[!low] * (1 - p2))
      out
    },
    compound = {
      rate <- draw(parts[[2L]], stats::runif(n))
      if (any(rate < 0)) refuse("the second part, the mean number of draws, must be at least 0.")
      id <- rep(seq_len(n), stats::rpois(n, rate))
      sizes <- draw(parts[[1L]], stats::runif(length(id)))
      out <- numeric(n)
      if (length(id) > 0L) {
        s <- rowsum(sizes, id)
        out[as.integer(rownames(s))] <- s[, 1L]
      }
      out
    })
  if (any(!is.finite(x))) refuse("some draws are not finite numbers: check the parts.")
  p <- model$parameters
  out <- unclass(model)
  if (!name %in% p$name) {
    clash <- intersect(name, c(model$calculations$name, model$tables$name))
    if (length(clash) > 0L) refuse(.pex_q(name), " is already a calculation or table.")
    row <- .pex_df(list(name = name, description = description, value = mean(x),
                        dist = "fixed"), "parameters")
    out$parameters <- rbind(p, row[names(p)])
  }
  pex_set_samples(.pex_as_model(out), stats::setNames(data.frame(x), name), set = name,
                  value = "mean")
}
