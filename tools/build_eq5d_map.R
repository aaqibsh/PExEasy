# Builds inst/pexeasy/eq5d_map_uk.rds, the tables of pex_eq5d_map(), from the
# NICE Decision Support Unit's R commands for mapping between the EQ-5D-3L
# and the EQ-5D-5L (D401):
#
#   NICE Decision Support Unit, Mapping between EQ-5D-5L and EQ-5D-3L (Rowen
#   et al 2026 value set), R commands of April 2026,
#   <https://www.sheffield.ac.uk/nice-dsu/methods-development/mapping-eq-5d-5l-3l>.
#   Hernández Alava M, Pudney S, Wailoo A (2023). Estimating the relationship
#   between EQ-5D-5L and EQ-5D-3L: results from a UK population study.
#   PharmacoEconomics 41, 199-207.
#
# Kept: the United Kingdom's columns of its two tables, EQ5Dmap_table3.csv
# (EQ-5D-3L states, their values on the UK 3L set and their expected values
# on the UK 5L set of Rowen et al. 2026) and EQ5Dmap_table5.csv (EQ-5D-5L
# states, their values on the UK 5L set and their expected values on the UK
# 3L set), for every state, age band and sex, as the owner chose (L49 (a),
# 31 December 2026). The values are unchanged; the columns keep the DSU's
# names.
#
# Run from the root of the package, with the DSU's zip of R commands
# downloaded, or without it to download it (8 MB):
#   Rscript tools/build_eq5d_map.R [path of the zip]

if (!file.exists("DESCRIPTION")) {
  stop("Run this script from the root of the package.", call. = FALSE)
}
url <- "https://www.sheffield.ac.uk/media/118701/download?attachment"
zip <- commandArgs(trailingOnly = TRUE)[1L]
if (is.na(zip)) {
  zip <- tempfile(fileext = ".zip")
  utils::download.file(url, zip, mode = "wb", quiet = TRUE)
}
dir <- tempfile("dsu")
utils::unzip(zip, files = c("EQ5Dmap_table3.csv", "EQ5Dmap_table5.csv"), exdir = dir)

read_uk <- function(levels) {
  file <- file.path(dir, paste0("EQ5Dmap_table", levels, ".csv"))
  tab <- utils::read.csv(file, check.names = FALSE, stringsAsFactors = FALSE)
  cols <- c(paste0("_Y", levels, "_", 1:5), "_age5grp", "_male",
            paste0("_U", levels, "UK"), "_EUUKcopula")
  stopifnot(all(cols %in% names(tab)), nrow(tab) == 10L * levels^5,
            !anyNA(tab[cols]))
  tab <- tab[cols]
  rownames(tab) <- NULL
  tab
}
maps <- list(table3 = read_uk(3L), table5 = read_uk(5L),
             source = paste("NICE Decision Support Unit, R commands of April 2026",
                            "(Rowen et al 2026 value set)"))

# Each state's value on its own version's set is the UK value set's.
suppressMessages(devtools::load_all(".", quiet = TRUE))
for (levels in c(3L, 5L)) {
  tab <- maps[[paste0("table", levels)]]
  states <- do.call(paste0, unname(as.list(tab[paste0("_Y", levels, "_", 1:5)])))
  own <- pex_eq5d(states, if (levels == 3L) "uk_3l" else "uk_5l")
  stopifnot(max(abs(own - tab[[paste0("_U", levels, "UK")]])) < 1e-12)
}
saveRDS(maps, file.path("inst", "pexeasy", "eq5d_map_uk.rds"), compress = "xz")
cat("Wrote inst/pexeasy/eq5d_map_uk.rds:", nrow(maps$table3), "and", nrow(maps$table5),
    "rows.\n")
