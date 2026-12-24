# Life tables of countries (D191): the United Nations' World Population
# Prospects 2024 for 2023, built by tools/build_life_tables.R into
# inst/pexeasy/life_tables.rds; the web version reads its copy from the
# folder that the option pexeasy.data names (tools/build_pexeasy_web.R).

.pex_life_tables_cache <- new.env(parent = emptyenv())

.pex_life_tables <- function() {
  if (is.null(.pex_life_tables_cache$data)) {
    dir <- getOption("pexeasy.data")
    pkg <- utils::packageName()
    file <- if (!is.null(dir)) {
      file.path(dir, "life_tables.rds")
    } else if (!is.null(pkg)) {
      system.file("pexeasy", "life_tables.rds", package = pkg)
    } else {
      ""
    }
    if (!nzchar(file) || !file.exists(file)) {
      stop("The life tables are missing from this installation of PExEasy.", call. = FALSE)
    }
    .pex_life_tables_cache$data <- readRDS(file)
  }
  .pex_life_tables_cache$data
}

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
                           start_age = 0) {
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
  data.frame(age = lt$age[rows], q = q)
}

#' @rdname pex_life_table
#' @export
pex_life_table_countries <- function() .pex_life_tables()$countries

#' @rdname pex_life_table
#' @export
pex_add_life_table <- function(model, country, sex = c("both", "male", "female"),
                               male_share = 0.5, start_age = 0, name = "life_table") {
  model <- .pex_read_model(model, "pex_add_life_table")
  if (!is.character(name) || length(name) != 1L || is.na(name) ||
      !grepl("^[A-Za-z][A-Za-z0-9_.]*$", name)) {
    stop("pex_add_life_table(): 'name' must start with a letter and use only letters, ",
         "numbers, '_' and '.'.", call. = FALSE)
  }
  lt <- pex_life_table(country, sex, male_share, start_age)
  x <- unclass(model)
  tables <- x$tables[x$tables$name != name, , drop = FALSE]
  x$tables <- rbind(tables, data.frame(name = name, x = as.numeric(lt$age), y = lt$q))
  rownames(x$tables) <- NULL
  .pex_as_model(x)
}
