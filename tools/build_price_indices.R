# Builds inst/pexeasy/price_indices.rds, the price indices and conversion
# factors of pex_inflate() and pex_convert_currency() (D228), from the World
# Bank's World Development Indicators:
#
#   FP.CPI.TOTL     Consumer price index (2010 = 100)
#   NY.GDP.DEFL.ZS  GDP deflator (base year varies by country)
#   PA.NUS.PPP      PPP conversion factor, GDP (LCU per international $)
#   PA.NUS.FCRF     Official exchange rate (LCU per US$, period average)
#
#   The World Bank (2026). World Development Indicators. Licensed under
#   Creative Commons Attribution 4.0 (CC BY 4.0),
#   <https://datacatalog.worldbank.org/public-licenses#cc-by>.
#
# Kept: the economies (no regional or income aggregates), the years from
# 1990, each indicator as a matrix of years (rows) by economies (columns),
# with NA where the World Bank gives no value.
#
# Run from the root of the package (downloads about 5 MB):
#   Rscript tools/build_price_indices.R

if (!file.exists("DESCRIPTION")) {
  stop("Run this script from the root of the package.", call. = FALSE)
}

api <- "https://api.worldbank.org/v2/"
first_year <- 1990L
last_year <- as.integer(format(Sys.Date(), "%Y"))

download_json <- function(path) {
  file <- tempfile(fileext = ".json")
  on.exit(unlink(file))
  utils::download.file(paste0(api, path), file, quiet = TRUE, mode = "wb")
  jsonlite::read_json(file, simplifyVector = TRUE)
}

countries <- download_json("country?format=json&per_page=1000")[[2]]
countries <- countries[countries$region$value != "Aggregates", ]
countries <- data.frame(iso3 = countries$id, country = countries$name)
countries <- countries[order(countries$country), ]

indicators <- c(cpi = "FP.CPI.TOTL", deflator = "NY.GDP.DEFL.ZS", ppp = "PA.NUS.PPP",
                exchange = "PA.NUS.FCRF")
updated <- character()
tables <- lapply(names(indicators), function(key) {
  page <- download_json(paste0("country/all/indicator/", indicators[[key]],
                               "?format=json&per_page=30000&date=", first_year, ":",
                               last_year))
  stopifnot(page[[1]]$pages == 1L)
  updated[[key]] <<- page[[1]]$lastupdated
  rows <- page[[2]]
  rows <- rows[rows$countryiso3code %in% countries$iso3 & !is.na(rows$value), ]
  years <- as.integer(rows$date)
  m <- matrix(NA_real_, last_year - first_year + 1L, nrow(countries),
              dimnames = list(first_year:last_year, countries$iso3))
  m[cbind(years - first_year + 1L, match(rows$countryiso3code, countries$iso3))] <- rows$value
  m
})
names(tables) <- names(indicators)

# The last year with any value, so that the matrices end where the data do.
has <- Reduce(`|`, lapply(tables, \(m) rowSums(!is.na(m)) > 0L))
keep <- seq_len(max(which(has)))
tables <- lapply(tables, \(m) m[keep, , drop = FALSE])
# Economies with no value of any indicator are left out.
any_value <- Reduce(`|`, lapply(tables, \(m) colSums(!is.na(m)) > 0L))
tables <- lapply(tables, \(m) m[, any_value, drop = FALSE])
countries <- countries[any_value, ]

price_indices <- c(list(countries = countries, years = as.integer(rownames(tables$cpi)),
                        updated = max(updated)), tables)
saveRDS(price_indices, file.path("inst", "pexeasy", "price_indices.rds"), compress = "xz")
message("Wrote inst/pexeasy/price_indices.rds: ", nrow(countries), " economies, ",
        min(price_indices$years), " to ", max(price_indices$years), ", updated ",
        price_indices$updated, ".")
