# Life tables of countries (D191): the United Nations' World Population
# Prospects 2024 for 2023, built by tools/build_life_tables.R into
# inst/pexeasy/life_tables.rds.

.pex_data_cache <- new.env(parent = emptyenv())

# The data file `name` of inst/pexeasy (such as "life_tables.rds"), read
# once; the web version reads its copy from the folder that the option
# pexeasy.data names (tools/build_pexeasy_web.R). `what` names the data in
# the error when the file is missing.
.pex_data <- function(name, what) {
  if (is.null(.pex_data_cache[[name]])) {
    dir <- getOption("pexeasy.data")
    pkg <- utils::packageName()
    file <- if (!is.null(dir)) {
      file.path(dir, name)
    } else if (!is.null(pkg)) {
      system.file("pexeasy", name, package = pkg)
    } else {
      ""
    }
    if (!nzchar(file) || !file.exists(file)) {
      stop("The ", what, " are missing from this installation of PExEasy.", call. = FALSE)
    }
    .pex_data_cache[[name]] <- readRDS(file)
  }
  .pex_data_cache[[name]]
}

.pex_life_tables <- function() .pex_data("life_tables.rds", "life tables")

# The app's choices of countries, by name; none if the tables are missing.
.pex_life_table_choices <- function() {
  countries <- tryCatch(.pex_life_tables()$countries, error = function(e) NULL)
  if (is.null(countries)) return(c("No life tables in this installation" = ""))
  c("Choose a country" = "", stats::setNames(countries$iso3, countries$country))
}

# The column of `country`, a code or a name in any letter case, in the tables.
.pex_life_table_column <- function(lt, country, fn) {
  if (!is.character(country) || length(country) != 1L || is.na(country)) {
    stop(fn, "(): 'country' must be one country's name or three-letter code.",
         call. = FALSE)
  }
  key <- tolower(trimws(country))
  k <- match(key, tolower(lt$countries$iso3))
  if (is.na(k)) k <- match(key, tolower(lt$countries$country))
  if (is.na(k)) {
    stop(fn, "(): there is no life table of ", .pex_q(country), ". ",
         "pex_life_table_countries() lists the countries and their codes.", call. = FALSE)
  }
  k
}

#' Life tables of countries
#'
#' `pex_life_table()` gives a country's yearly probabilities of death by age,
#' for death from any cause in 2023, from the United Nations' World Population
#' Prospects 2024. `pex_add_life_table()` adds them to a model as a lookup
#' table, and `pex_life_table_countries()` lists the 237 countries and areas.
#'
#' Each age's probability is that of dying before the next birthday; that of
#' age 100 holds for every later age (a year at the constant death rate of
#' ages 100 and over). For men and women together, the probability at each age
#' is that of the survivors of a group with `male_share` men at `start_age`:
#' as men die younger, the share of women grows with age.
#'
#' In a formula, `lookup(life_table, age)` gives the probability at the age
#' `age` (the largest age in the table at or below it), and
#' `rescale_prob(lookup(life_table, age), 1, cycle_length)` that of a cycle.
#' With transitions given as yearly rates, the rate is
#' `prob_to_rate(lookup(life_table, age))`. A lookup below `start_age` stops
#' the run. The tables count deaths from every cause: to leave out deaths from
#' the modelled disease, change them before adding them.
#'
#' Source: United Nations, Department of Economic and Social Affairs,
#' Population Division (2024). World Population Prospects 2024, complete life
#' tables, medium variant, estimates for 2023
#' (<https://population.un.org/wpp/>), CC BY 3.0 IGO. Built by
#' `tools/build_life_tables.R` in the source repository.
#'
#' @param country A country's name or its three-letter code (ISO 3166-1
#'   alpha-3), in any letter case, as `pex_life_table_countries()` lists
#'   them: `"United Kingdom"` or `"GBR"`.
#' @param sex `"both"` (men and women in the share `male_share`), `"male"` or
#'   `"female"`.
#' @param male_share With `sex = "both"`, the share of men at `start_age`,
#'   from 0 to 1.
#' @param start_age The first age of the table, a whole number from 0 to 100:
#'   for `sex = "both"`, the age at which the share of men is `male_share`.
#' @param cause_share The share of all deaths due to the condition modelled,
#'   which the table then leaves out (a cause-deleted life table, D286): one
#'   number, or a data frame with columns `age` and `share`, each row's share
#'   holding from its age to the next row's. Every age's hazard of death is
#'   multiplied by 1 - share, so that a model whose own states hold the
#'   condition's deaths does not count them twice. `NULL` for none.
#' @param model A `pex_model`.
#' @param name The lookup table's name in the model. A table of that name is
#'   replaced.
#'
#' @return `pex_life_table()`: a data frame with columns `age` (from
#'   `start_age` to 100) and `q` (the yearly probability of death).
#'   `pex_add_life_table()`: the model with the table. `pex_life_table_countries()`:
#'   a data frame with columns `iso3` and `country`.
#' @seealso [pex_model()] (its `tables`), [rescale_prob()]
#' @export
#'
#' @examples
#' head(pex_life_table("Japan", "female"))
#' pex_life_table("GBR", "both", male_share = 0.6, start_age = 60)[1:3, ]
#' m <- pex_add_life_table(pex_example("thr"), "GBR", "female", start_age = 30,
#'                         name = "uk_female")
#' head(m$tables[m$tables$name == "uk_female", ])
pex_life_table <- function(country, sex = c("both", "male", "female"), male_share = 0.5,
                           start_age = 0, cause_share = NULL) {
  lt <- .pex_life_tables()
  k <- .pex_life_table_column(lt, country, "pex_life_table")
  sex <- match.arg(sex)
  if (!is.numeric(start_age) || length(start_age) != 1L || !is.finite(start_age) ||
      start_age != round(start_age) || start_age < 0 || start_age > 100) {
    stop("pex_life_table(): 'start_age' must be a whole number from 0 to 100.", call. = FALSE)
  }
  rows <- seq.int(start_age + 1L, length(lt$age))
  q_male <- lt$male[rows, k] / 1e8
  q_female <- lt$female[rows, k] / 1e8
  q <- switch(sex, male = q_male, female = q_female, both = {
    if (!is.numeric(male_share) || length(male_share) != 1L || !is.finite(male_share) ||
        male_share < 0 || male_share > 1) {
      stop("pex_life_table(): 'male_share' must be a number from 0 to 1.", call. = FALSE)
    }
    # Survivors at each age of a group of male_share men and 1 - male_share
    # women at start_age; the deaths of both over the survivors of both.
    alive_male <- male_share * cumprod(c(1, 1 - q_male[-length(q_male)]))
    alive_female <- (1 - male_share) * cumprod(c(1, 1 - q_female[-length(q_female)]))
    (alive_male * q_male + alive_female * q_female) / (alive_male + alive_female)
  })
  data.frame(age = lt$age[rows], q = .pex_delete_cause(lt$age[rows], q, cause_share))
}

# A cause-deleted life table (D286): each age's hazard -log(1 - q) times one
# less the share of deaths due to the cause; a closing q of 1 stays 1.
.pex_delete_cause <- function(age, q, share) {
  if (is.null(share)) return(q)
  fail <- function() {
    stop("pex_life_table(): 'cause_share' must be a share from 0 to below 1, or a data ",
         "frame with columns age and share whose first age is at or below the table's.",
         call. = FALSE)
  }
  s <- if (is.numeric(share) && length(share) == 1L) {
    rep(share, length(age))
  } else if (is.data.frame(share) && all(c("age", "share") %in% names(share)) &&
             is.numeric(share$age) && is.numeric(share$share) && nrow(share) > 0L &&
             !is.unsorted(share$age, strictly = TRUE) && share$age[1L] <= age[1L]) {
    share$share[findInterval(age, share$age)]
  } else {
    fail()
  }
  if (anyNA(s) || any(s < 0 | s >= 1)) fail()
  ifelse(q >= 1, 1, 1 - (1 - q)^(1 - s))
}

#' @rdname pex_life_table
#' @export
pex_life_table_countries <- function() .pex_life_tables()$countries

#' @rdname pex_life_table
#' @export
pex_add_life_table <- function(model, country, sex = c("both", "male", "female"),
                               male_share = 0.5, start_age = 0, name = "life_table",
                               cause_share = NULL) {
  model <- .pex_read_model(model, "pex_add_life_table")
  if (!is.character(name) || length(name) != 1L || is.na(name) ||
      !grepl("^[A-Za-z][A-Za-z0-9_.]*$", name)) {
    stop("pex_add_life_table(): 'name' must start with a letter and use only letters, ",
         "numbers, '_' and '.'.", call. = FALSE)
  }
  lt <- pex_life_table(country, sex, male_share, start_age, cause_share)
  x <- unclass(model)
  tables <- x$tables[x$tables$name != name, , drop = FALSE]
  # Through the section's columns, the second key included (D393).
  x$tables <- rbind(tables, .pex_df(data.frame(name = name, x = as.numeric(lt$age), y = lt$q),
                                    "tables"))
  rownames(x$tables) <- NULL
  .pex_as_model(x)
}

# A Gompertz curve fitted to a life table (D192), `lt` as pex_life_table()
# gives it: the hazard h0 * exp(shape * t) at t years after the table's first
# age. The shape is fitted to the log hazards -log(1 - q) by least squares
# weighted by the share of people alive at each age; h0 then keeps the
# table's years lived from the first age to the last (100), which the fit
# alone would lower, as death rates rise more slowly at the oldest ages than
# the curve's. NULL if the hazard does not grow with age. Also the shares
# alive at each age of the table by the table and by the curve.
.pex_gompertz_from_life_table <- function(lt) {
  n <- nrow(lt)
  if (n < 2L) return(NULL)
  t <- lt$age - lt$age[1L]
  alive <- cumprod(c(1, 1 - lt$q[-n]))
  log_h <- log(-log1p(-lt$q))
  w <- alive / sum(alive)
  t_mean <- sum(w * t)
  h_mean <- sum(w * log_h)
  shape <- sum(w * (t - t_mean) * (log_h - h_mean)) / sum(w * (t - t_mean)^2)
  if (!is.finite(shape) || shape <= 0) return(NULL)
  grid <- seq(0, t[n], length.out = ceiling(100 * t[n]) + 1L)
  years <- function(log_h0) {
    s <- exp(-exp(log_h0) / shape * expm1(shape * grid))
    sum(diff(grid) * (s[-1L] + s[-length(s)]) / 2)
  }
  years_table <- sum(alive[-n] + alive[-1L]) / 2
  log_h0 <- stats::uniroot(\(x) years(x) - years_table, h_mean - shape * t_mean + c(-1, 1),
                           extendInt = "downX", tol = 1e-10)$root
  h0 <- exp(log_h0)
  list(h0 = h0, shape = shape, doubling = log(2) / shape, years = years_table, age = lt$age,
       alive_table = alive, alive_curve = exp(-h0 / shape * expm1(shape * t)))
}

#' @rdname pex_severity
#' @export
pex_general_qalys <- function(country, age, utility, male_share = 0.5, discount = 0.035,
                              timing = c("start", "middle", "end")) {
  timing <- match.arg(timing)
  fail <- function(...) stop("pex_general_qalys(): ", ..., call. = FALSE)
  lt <- .pex_life_tables()
  k <- .pex_life_table_column(lt, country, "pex_general_qalys")
  if (!is.numeric(age) || length(age) != 1L || !is.finite(age) || age != round(age) ||
      age < 0 || age > 100) {
    fail("'age' must be a whole number from 0 to 100.")
  }
  if (!is.numeric(male_share) || length(male_share) != 1L || !is.finite(male_share) ||
      male_share < 0 || male_share > 1) {
    fail("'male_share' must be a number from 0 to 1.")
  }
  if (!is.numeric(discount) || length(discount) != 1L || !is.finite(discount) ||
      discount < 0 || discount >= 1) {
    fail("'discount' must be a rate of at least 0 and below 1, such as 0.035.")
  }
  u <- .pex_general_utility(utility, age)
  # Each year of age from `age` to 149; the table's last probability (age 100)
  # holds after it.
  ages <- seq.int(age, 149L)
  rows <- seq.int(age + 1L, length(lt$age))
  d <- (1 + discount)^-(ages - age + switch(timing, start = 0, middle = 0.5, end = 1))
  qalys <- function(q, v) {
    q <- c(q, rep(q[length(q)], length(ages) - length(q)))
    alive <- cumprod(c(1, 1 - q))
    sum((alive[-1L] + alive[-length(alive)]) / 2 * v$value[findInterval(ages, v$age)] * d)
  }
  male_share * qalys(lt$male[rows, k] / 1e8, u$male) +
    (1 - male_share) * qalys(lt$female[rows, k] / 1e8, u$female)
}

# The general population's utilities for pex_general_qalys(): for men and for
# women, the ages from which each value holds, in order.
.pex_general_utility <- function(utility, age) {
  fail <- function(...) stop("pex_general_qalys(): ", ..., call. = FALSE)
  valid <- function(v) is.numeric(v) && all(is.finite(v) & v >= 0 & v <= 1)
  # A source of utility norms (D226), by sex from age 0.
  if (is.character(utility)) {
    if (length(utility) != 1L || !utility %in% .pex_norms_choices) {
      fail("'utility' must be a source of pex_utility_norms() such as \"uk_5l\", a ",
           "number from 0 to 1, or a data frame.")
    }
    norm <- function(sex) {
      # Another country's norms are for men and women together (D281).
      u <- pex_utility_norms(utility, if (utility %in% names(.pex_norms_groups)) "both" else sex)
      list(age = u$age, value = u$utility)
    }
    return(list(male = norm("male"), female = norm("female")))
  }
  if (!is.data.frame(utility)) {
    if (!is.numeric(utility) || length(utility) != 1L || !valid(utility)) {
      fail("'utility' must be a number from 0 to 1, or a data frame with a column age ",
           "and either a column utility or columns male and female.")
    }
    one <- list(age = age, value = as.numeric(utility))
    return(list(male = one, female = one))
  }
  by_sex <- all(c("male", "female") %in% names(utility))
  if (nrow(utility) == 0L || !"age" %in% names(utility) ||
      by_sex == ("utility" %in% names(utility))) {
    fail("'utility' must have a column age and either a column utility or columns male ",
         "and female.")
  }
  a <- utility$age
  if (!is.numeric(a) || !all(is.finite(a)) || anyDuplicated(a)) {
    fail("the ages of 'utility' must be numbers, each given once.")
  }
  o <- order(a)
  if (a[o[1L]] > age) {
    fail("the utilities start at age ", format(a[o[1L]]), ", above the age at the start (",
         age, ").")
  }
  column <- function(name) {
    v <- utility[[name]]
    if (!valid(v)) fail("the utilities (column ", name, ") must be numbers from 0 to 1.")
    list(age = a[o], value = as.numeric(v[o]))
  }
  if (by_sex) return(list(male = column("male"), female = column("female")))
  one <- column("utility")
  list(male = one, female = one)
}
