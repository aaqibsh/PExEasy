# Costs in another year's prices or another country's currency (D228): the
# World Bank's World Development Indicators, built by
# tools/build_price_indices.R into inst/pexeasy/price_indices.rds.

.pex_price_indices <- function() .pex_data("price_indices.rds", "price indices")

.pex_price_labels <- c(deflator = "GDP deflator", cpi = "consumer price index",
                       ppp = "purchasing power parity", exchange = "exchange rate")

#' Costs in another year's prices or another country's currency
#'
#' `pex_inflate()` gives costs of one year in the prices of another by a price
#' index: each cost times the index of the year wanted over the index of its
#' own year. The index is the World Bank's GDP deflator or consumer price
#' index of a country, or your own, such as the NHS cost inflation index.
#'
#' `pex_convert_currency()` gives costs of one country in the currency and
#' prices of another, as the CCEMG-EPPI-Centre cost converter does (Shemilt
#' et al. 2010): first in the prices of the year wanted, by the price index of
#' the costs' own country, then in the other currency by the purchasing power
#' parities of the year wanted (or by its exchange rates).
#'
#' The built-in figures are the World Bank's World Development Indicators,
#' under the CC BY 4.0 licence: the consumer price index (FP.CPI.TOTL), the
#' GDP deflator (NY.GDP.DEFL.ZS), the PPP conversion factor for GDP
#' (PA.NUS.PPP, local currency units per international dollar) and the
#' official exchange rate (PA.NUS.FCRF, local currency units per US dollar,
#' the year's average), for 216 economies from 1990. `pex_price_index()`
#' gives one country's figures and `pex_price_index_countries()` the
#' countries.
#'
#' @param x Costs: numbers.
#' @param from_year,to_year The year of the costs' prices (one, or one for
#'   each cost) and the year whose prices are wanted: whole numbers. For
#'   `pex_convert_currency()`, `to_year` is `from_year` by default.
#' @param country A country whose index to use: its name, as
#'   `pex_price_index_countries()` gives it, or its three-letter code (ISO
#'   3166), in any letter case.
#' @param index Your own price index, in place of `country`: numbers named by
#'   their years, or a data frame with the columns `year` and `index`.
#' @param measure The World Bank's index: `"deflator"`, the GDP deflator, or
#'   `"cpi"`, the consumer price index. For `pex_price_index()`, also `"ppp"`
#'   or `"exchange"`.
#' @param from_country,to_country The costs' country and the country whose
#'   currency is wanted, as `country`.
#' @param method How costs pass from one currency to the other: `"ppp"`, by
#'   purchasing power parities, or `"exchange"`, by exchange rates.
#' @return `pex_inflate()` and `pex_convert_currency()`: the costs, numbers.
#'   `pex_price_index()`: a data frame of `year` and `value`, the years with a
#'   value. `pex_price_index_countries()`: a data frame of `iso3` and
#'   `country`.
#' @references Shemilt I, Thomas J, Morciano M (2010). A web-based tool for
#'   adjusting costs to a specific target currency and price year. Evidence &
#'   Policy 6(1), 51-59. \doi{10.1332/174426410X482999}
#'
#'   The World Bank. World Development Indicators.
#'   <https://datacatalog.worldbank.org/dataset/world-development-indicators>
#' @examples
#' pex_inflate(1000, 2015, 2023, country = "GBR")
#' idx <- c(`2018` = 100, `2020` = 104, `2023` = 121)
#' pex_inflate(c(500, 800), c(2018, 2020), 2023, index = idx)
#' pex_convert_currency(1000, "USA", "GBR", 2019, 2023)
#' head(pex_price_index("GBR", "ppp"))
#' @export
pex_inflate <- function(x, from_year, to_year, country = NULL, index = NULL,
                        measure = c("deflator", "cpi")) {
  fn <- "pex_inflate"
  measure <- match.arg(measure)
  .pex_check_costs(x, fn)
  from_year <- .pex_check_years(from_year, length(x), fn, "from_year")
  to_year <- .pex_check_years(to_year, 1L, fn, "to_year")
  if (is.null(country) == is.null(index)) {
    stop(fn, "(): give either 'country', for the World Bank's index, or 'index', your own.",
         call. = FALSE)
  }
  if (!is.null(index)) {
    idx <- .pex_user_index(index, fn)
    years <- c(from_year, to_year)
    v <- idx[as.character(years)]
    if (anyNA(v)) {
      stop(fn, "(): 'index' has no value for ", paste(unique(years[is.na(v)]), collapse = ", "),
           ".", call. = FALSE)
    }
    return(unname(x * v[[length(v)]] / v[seq_along(from_year)]))
  }
  iso3 <- .pex_price_country(country, fn)
  from_v <- .pex_price_value(measure, iso3, from_year, fn)
  unname(x * .pex_price_value(measure, iso3, to_year, fn) / from_v)
}

#' @rdname pex_inflate
#' @export
pex_convert_currency <- function(x, from_country, to_country, from_year, to_year = from_year,
                                 method = c("ppp", "exchange"),
                                 measure = c("deflator", "cpi")) {
  fn <- "pex_convert_currency"
  method <- match.arg(method)
  measure <- match.arg(measure)
  .pex_check_costs(x, fn)
  from_year <- .pex_check_years(from_year, length(x), fn, "from_year")
  to_year <- .pex_check_years(to_year, 1L, fn, "to_year")
  from <- .pex_price_country(from_country, fn, "from_country")
  to <- .pex_price_country(to_country, fn, "to_country")
  inflation <- .pex_price_value(measure, from, to_year, fn) /
    .pex_price_value(measure, from, from_year, fn)
  rate <- if (from == to) 1 else {
    .pex_price_value(method, to, to_year, fn) / .pex_price_value(method, from, to_year, fn)
  }
  unname(x * inflation * rate)
}

#' @rdname pex_inflate
#' @export
pex_price_index <- function(country, measure = c("deflator", "cpi", "ppp", "exchange")) {
  measure <- match.arg(measure)
  iso3 <- .pex_price_country(country, "pex_price_index")
  pi <- .pex_price_indices()
  v <- pi[[measure]][, iso3]
  data.frame(year = pi$years[!is.na(v)], value = unname(v[!is.na(v)]))
}

#' @rdname pex_inflate
#' @export
pex_price_index_countries <- function() .pex_price_indices()$countries

# Costs must be numbers; NA gives NA.
.pex_check_costs <- function(x, fn) {
  if (!is.numeric(x) || length(x) == 0L) {
    stop(fn, "(): 'x' must be costs, as numbers.", call. = FALSE)
  }
}

# Whole-number years: one, or `n` of them.
.pex_check_years <- function(y, n, fn, arg) {
  if (!is.numeric(y) || !length(y) %in% unique(c(1L, n)) || any(!is.finite(y)) ||
      any(y != round(y))) {
    stop(fn, "(): '", arg, "' must be ", if (n > 1L) "one year or one for each cost" else
      "one year", ", a whole number.", call. = FALSE)
  }
  as.integer(y)
}

# A price index of the user's: its values named by their whole, different
# years, every value above 0.
.pex_user_index <- function(index, fn) {
  if (is.data.frame(index) && all(c("year", "index") %in% names(index))) {
    years <- index$year
    values <- index$index
  } else if (is.numeric(index) && !is.null(names(index))) {
    years <- suppressWarnings(as.numeric(names(index)))
    values <- unname(index)
  } else {
    stop(fn, "(): 'index' must be numbers named by their years, or a data frame with ",
         "the columns 'year' and 'index'.", call. = FALSE)
  }
  if (!is.numeric(years) || !is.numeric(values) || length(years) == 0L ||
      any(!is.finite(years)) || any(years != round(years)) || anyDuplicated(years) ||
      any(!is.finite(values) | values <= 0)) {
    stop(fn, "(): 'index' needs different whole years, each with a value above 0.",
         call. = FALSE)
  }
  stats::setNames(as.numeric(values), as.character(as.integer(years)))
}

# The code of `country`: a three-letter code or a name in any letter case,
# or the start of one name only (such as "Venezuela" for "Venezuela, RB").
.pex_price_country <- function(country, fn, arg = "country") {
  if (!is.character(country) || length(country) != 1L || is.na(country)) {
    stop(fn, "(): '", arg, "' must be one country's name or three-letter code.",
         call. = FALSE)
  }
  countries <- .pex_price_indices()$countries
  key <- tolower(trimws(country))
  names <- tolower(countries$country)
  k <- match(key, tolower(countries$iso3))
  if (is.na(k)) k <- match(key, names)
  if (is.na(k) && nzchar(key)) {
    starts <- which(startsWith(names, key))
    if (length(starts) == 1L) k <- starts
    if (length(starts) > 1L) {
      stop(fn, "(): '", country, "' could be ", paste(countries$country[starts], collapse = " or "),
           "; give its name in full or its three-letter code.", call. = FALSE)
    }
  }
  if (is.na(k)) {
    stop(fn, "(): the World Bank's figures have no country '", country,
         "'; pex_price_index_countries() lists the countries.", call. = FALSE)
  }
  countries$iso3[k]
}

# The values of `measure` for the country `iso3` in `years`, or an error that
# names the years it has.
.pex_price_value <- function(measure, iso3, years, fn) {
  pi <- .pex_price_indices()
  column <- pi[[measure]][, iso3]
  v <- unname(column[match(years, pi$years)])
  if (anyNA(v)) {
    name <- pi$countries$country[match(iso3, pi$countries$iso3)]
    have <- pi$years[!is.na(column)]
    stop(fn, "(): the World Bank's ", .pex_price_labels[[measure]], " of ", name,
         " has no value for ", paste(unique(years[is.na(v)]), collapse = ", "),
         if (length(have) > 0L) paste0("; it has values for ", .pex_year_spans(have)) else
           "; it has none", ".", call. = FALSE)
  }
  v
}

# Years as spans, such as "1990 to 2000 and 2005 to 2024".
.pex_year_spans <- function(years) {
  breaks <- c(0L, which(diff(years) != 1L), length(years))
  spans <- vapply(seq_len(length(breaks) - 1L), function(k) {
    from <- years[breaks[k] + 1L]
    to <- years[breaks[k + 1L]]
    if (from == to) as.character(from) else paste(from, "to", to)
  }, character(1))
  if (length(spans) == 1L) spans else {
    paste(paste(spans[-length(spans)], collapse = ", "), "and", spans[length(spans)])
  }
}

# The app's choices of countries, by name; none if the figures are missing.
.pex_price_choices <- function() {
  countries <- tryCatch(.pex_price_indices()$countries, error = function(e) NULL)
  if (is.null(countries)) return(c("No price indices in this installation" = ""))
  c("Choose a country" = "", stats::setNames(countries$iso3, countries$country))
}

# What converting a cost parameter would do (the app's card): the factor by
# which its value, ranges and standard error are multiplied (a lognormal's
# standard error, on the log scale, stays), and the sentence that says so, or
# `error`.
.pex_price_conversion <- function(param, from_country, to_country, from_year, to_year,
                                  method, measure) {
  if (param$dist %in% c("beta", "dirichlet", "samples")) {
    return(list(error = paste0("'", param$name, "' has a ", param$dist, " distribution, ",
                               "which is not for costs.")))
  }
  if (!is.finite(param$value)) {
    return(list(error = paste0("Enter the cost in the value of '", param$name, "' first.")))
  }
  factor <- tryCatch(
    pex_convert_currency(1, from_country, to_country, from_year, to_year, method, measure),
    error = function(e) sub("^pex_convert_currency\\(\\): ", "", conditionMessage(e)))
  if (is.character(factor)) return(list(error = factor))
  countries <- .pex_price_indices()$countries
  name <- \(iso3) countries$country[match(iso3, countries$iso3)]
  how <- paste0("by the ", .pex_price_labels[[measure]], " of ", name(from_country),
                if (from_country != to_country) {
                  paste0(" and the ", if (method == "ppp") "purchasing power parities" else
                    "exchange rates", " of ", to_year)
                })
  list(factor = factor,
       text = paste0(format(param$value, big.mark = ",", digits = 7), " (",
                     name(from_country), ", ", from_year, " prices) is ",
                     format(param$value * factor, big.mark = ",", digits = 7), " (",
                     name(to_country), ", ", to_year, " prices): times ",
                     format(signif(factor, 6)), ", ", how, "."),
       note = paste0("converted from ", format(param$value, digits = 7), " (",
                     name(from_country), ", ", from_year, " prices) ", how,
                     ", World Bank figures"))
}

# The parameters with row `j` converted by `factor`: its value, limits and
# DSA range, and its standard error unless lognormal; `note` joins its source
# (D234).
.pex_convert_parameter <- function(parameters, j, factor, note) {
  for (col in c("value", "min", "max", "dsa_low", "dsa_high")) {
    parameters[[col]][j] <- parameters[[col]][j] * factor
  }
  if (!identical(parameters$dist[j], "lognormal")) parameters$se[j] <- parameters$se[j] * factor
  if (is.null(parameters$source)) parameters$source <- rep("", nrow(parameters))
  d <- parameters$source[j]
  parameters$source[j] <- if (is.na(d) || !nzchar(d)) {
    paste0(toupper(substr(note, 1L, 1L)), substring(note, 2L))
  } else {
    paste0(d, "; ", note)
  }
  parameters
}

#' Unit costs in one price year and currency
#'
#' Brings a table of unit costs, each with its price year, country and source,
#' to one price year and, by purchasing power parities, to one country's
#' currency, with the World Bank's indices that [pex_inflate()] uses (D317).
#' `pex_add_unit_costs()` adds them to a model as parameters whose source
#' says where each came from and how it was brought to the price year.
#' PExEasy itself ships no unit costs: national lists change every year and
#' have their own licenses, so the table is yours, its source and license in
#' its columns.
#'
#' @param table A data frame, or the path of a CSV file, with the columns
#'   `item`, `cost`, `year` (the price year) and `country` (a name or ISO3
#'   code), and optionally `unit`, `source` and `license` (or `licence`).
#' @param to_year The price year to bring the costs to.
#' @param to_country The country whose currency to give the costs in; `NULL`
#'   keeps each in its own country's currency, only inflated.
#' @param measure The World Bank's index, as in [pex_inflate()].
#' @return `pex_unit_costs()`: the table with `value`, the cost brought to
#'   `to_year` (and `to_country`), and `note`, how it was. 
#'   `pex_add_unit_costs()`: the model with a parameter per item.
#' @seealso [pex_inflate()], [pex_convert_currency()]
#' @export
#' @examples
#' costs <- data.frame(item = "Clinic visit", cost = 100, year = 2015,
#'                     country = "GBR", source = "Your source")
#' pex_unit_costs(costs, to_year = 2022)
pex_unit_costs <- function(table, to_year, to_country = NULL,
                           measure = c("deflator", "cpi")) {
  fn <- "pex_unit_costs"
  measure <- match.arg(measure)
  if (is.character(table) && length(table) == 1L) {
    if (!file.exists(table)) stop(fn, "(): there is no file ", .pex_q(table), ".", call. = FALSE)
    table <- utils::read.csv(table, stringsAsFactors = FALSE, strip.white = TRUE,
                             encoding = "UTF-8")
  }
  if (!is.data.frame(table) || nrow(table) == 0L) {
    stop(fn, "(): 'table' must be a data frame or CSV file of unit costs.", call. = FALSE)
  }
  missing <- setdiff(c("item", "cost", "year", "country"), names(table))
  if (length(missing) > 0L) {
    stop(fn, "(): 'table' has no column ", .pex_q(missing[1L]), ".", call. = FALSE)
  }
  if (anyNA(table$item) || any(!nzchar(trimws(table$item))) || anyDuplicated(table$item)) {
    stop(fn, "(): each unit cost needs an item name of its own.", call. = FALSE)
  }
  to_year <- .pex_check_years(to_year, 1L, fn, "to_year")
  value <- numeric(nrow(table))
  note <- character(nrow(table))
  for (k in seq_len(nrow(table))) {
    where <- function(e) {
      stop(fn, "(): ", .pex_q(table$item[k]), ": ", sub("^[a-z_]+\\(\\): ", "",
                                                       conditionMessage(e)), call. = FALSE)
    }
    from <- table$country[k]
    if (is.null(to_country)) {
      value[k] <- tryCatch(pex_inflate(table$cost[k], table$year[k], to_year, country = from,
                                       measure = measure), error = where)
      note[k] <- sprintf("%s prices of %s, inflated to %s (World Bank %s)", from,
                         table$year[k], to_year, measure)
    } else {
      value[k] <- tryCatch(pex_convert_currency(table$cost[k], from, to_country, table$year[k],
                                                to_year, measure = measure), error = where)
      note[k] <- sprintf("%s prices of %s, in %s prices of %s by PPP (World Bank %s)", from,
                         table$year[k], to_country, to_year, measure)
    }
  }
  table$value <- value
  table$note <- note
  table
}

#' @rdname pex_unit_costs
#' @param model A model.
#' @param items The items to add; all by default.
#' @param names The parameters' names; by default made from the items
#'   (letters, digits and underscores, starting with `c_`).
#' @export
pex_add_unit_costs <- function(model, table, to_year, items = NULL, names = NULL,
                               to_country = NULL, measure = c("deflator", "cpi")) {
  fn <- "pex_add_unit_costs"
  model <- .pex_read_model(model, fn)
  u <- pex_unit_costs(table, to_year, to_country, measure)
  if (!is.null(items)) {
    unknown <- setdiff(items, u$item)
    if (length(unknown) > 0L) {
      stop(fn, "(): the table has no item ", .pex_q(unknown[1L]), ".", call. = FALSE)
    }
    u <- u[match(items, u$item), , drop = FALSE]
  }
  if (is.null(names)) {
    names <- paste0("c_", gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(u$item))))
  }
  if (length(names) != nrow(u) || anyDuplicated(names) ||
      any(!grepl("^[A-Za-z][A-Za-z0-9_.]*$", names))) {
    stop(fn, "(): 'names' must be one valid, different name per item.", call. = FALSE)
  }
  taken <- intersect(names, c(model$parameters$name, model$calculations$name))
  if (length(taken) > 0L) {
    stop(fn, "(): the model already has ", .pex_q(taken[1L]), "; give other 'names'.",
         call. = FALSE)
  }
  src <- if (is.null(u$source)) rep("", nrow(u)) else ifelse(is.na(u$source), "", u$source)
  # The license column, spelled either way.
  lic <- if (!is.null(u$license)) u$license else u$licence
  lic <- if (is.null(lic)) rep("", nrow(u)) else ifelse(is.na(lic), "", lic)
  unit <- if (is.null(u$unit)) rep("", nrow(u)) else ifelse(is.na(u$unit), "", u$unit)
  rows <- data.frame(
    name = names, value = u$value,
    description = paste0(u$item, ifelse(nzchar(unit), paste0(" (", unit, ")"), "")),
    source = paste0(ifelse(nzchar(src), paste0(src, "; "), ""), u$note,
                    ifelse(nzchar(lic), paste0("; license: ", lic), "")),
    stringsAsFactors = FALSE)
  x <- unclass(model)
  x$parameters <- rbind(x$parameters, .pex_df(rows, "parameters"))
  .pex_as_model(x)
}
