# Builds inst/pexeasy/life_tables.rds, the life tables of pex_life_table(),
# from the United Nations' World Population Prospects 2024 (D191):
#
#   United Nations, Department of Economic and Social Affairs, Population
#   Division (2024). World Population Prospects 2024. Complete life tables,
#   medium variant, estimates 1950-2023. Copyright (C) 2024 United Nations,
#   made available under a Creative Commons license CC BY 3.0 IGO,
#   <http://creativecommons.org/licenses/by/3.0/igo/>.
#
# Kept: the year 2023, the 237 countries and areas (no regions), men and
# women, ages 0 to 100. Changed: each age's yearly probability of death is
# stored as an integer, the probability times 1e8 (the files give 8
# decimals), and that of the open age group 100 and over, which the files
# give as 1, is 1 - exp(-m) from its death rate m, a year's probability at
# the group's constant rate.
#
# Run from the root of the package (downloads about 400 MB):
#   Rscript tools/build_life_tables.R

if (!file.exists("DESCRIPTION")) {
  stop("Run this script from the root of the package.", call. = FALSE)
}

base <- paste0("https://population.un.org/wpp/assets/Excel%20Files/",
               "1_Indicator%20(Standard)/CSV_FILES/")
year <- 2023L

# The rows of `year` for countries and areas: lines are filtered as text
# before they are parsed, then by their columns.
read_sex <- function(sex) {
  file <- file.path(tempdir(), paste0("wpp2024_", sex, ".csv.gz"))
  url <- paste0(base, "WPP2024_Life_Table_Complete_Medium_", sex, "_1950-2023.csv.gz")
  if (!file.exists(file)) utils::download.file(url, file, mode = "wb")
  con <- gzfile(file, "r")
  on.exit(close(con))
  header <- readLines(con, 1L, encoding = "UTF-8")
  keep <- character()
  repeat {
    lines <- readLines(con, 200000L, encoding = "UTF-8")
    if (length(lines) == 0L) break
    hit <- grepl("Country/Area", lines, fixed = TRUE) &
      grepl(paste0(",", year, ","), lines, fixed = TRUE)
    keep <- c(keep, lines[hit])
  }
  d <- utils::read.csv(text = c(header, keep), encoding = "UTF-8",
                       colClasses = c(ISO3_code = "character", Location = "character"))
  d <- d[d$Time == year & d$LocTypeName == "Country/Area", ]
  d[order(d$LocID, d$AgeGrpStart), ]
}

male <- read_sex("Male")
female <- read_sex("Female")
ages <- 0:100
ids <- unique(male$LocID)
stopifnot(
  identical(ids, unique(female$LocID)),
  all(table(male$LocID) == length(ages)), all(table(female$LocID) == length(ages)),
  identical(male$AgeGrpStart, rep(ages, length(ids))),
  identical(female$AgeGrpStart, rep(ages, length(ids))),
  all(nzchar(male$ISO3_code)), !anyDuplicated(male$ISO3_code[male$AgeGrpStart == 0]))

# Yearly probabilities of death, ages by rows and countries by columns.
probabilities <- function(d) {
  q <- d$qx
  open <- d$AgeGrpStart == 100
  stopifnot(all(q[open] == 1), all(q[!open] >= 0 & q[!open] < 1), all(d$mx[open] > 0))
  q[open] <- 1 - exp(-d$mx[open])
  matrix(as.integer(round(q * 1e8)), nrow = length(ages))
}
first <- male$AgeGrpStart == 0
country <- male$Location[first]
Encoding(country) <- "UTF-8"
stopifnot(all(validUTF8(country)))
# Sorted by name with their accents taken off, so that Cote d'Ivoire comes
# after Costa Rica in any locale.
key <- tolower(chartr("\u00e9\u00f4\u00fc\u00e7\u00c9", "eoucE", country))
o <- order(key, method = "radix")
life_tables <- list(
  source = paste(
    "United Nations, Department of Economic and Social Affairs, Population Division",
    "(2024). World Population Prospects 2024: complete life tables, medium variant,",
    "estimates for 2023. CC BY 3.0 IGO."),
  year = year,
  countries = data.frame(iso3 = male$ISO3_code[first][o], country = country[o]),
  age = ages,
  male = probabilities(male)[, o],
  female = probabilities(female)[, o])
dir.create(file.path("inst", "pexeasy"), showWarnings = FALSE, recursive = TRUE)
saveRDS(life_tables, file.path("inst", "pexeasy", "life_tables.rds"), compress = "xz")
message("Wrote inst/pexeasy/life_tables.rds: ", nrow(life_tables$countries),
        " countries and areas, ", year, ".")
