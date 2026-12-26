# Times of PExEasy's examples in R (item 103), written to
# vignettes/articles/pexeasy-timings.csv for the article "Run times".
#
# Run from the package's folder with PExEasy installed (not loaded with
# devtools::load_all(), whose compiled code is built without optimization):
#   Rscript tools/pex_timings.R [library]
# Each analysis is timed on one core; a fast one is repeated and its median
# kept.

args <- commandArgs(trailingOnly = TRUE)
lib <- if (length(args) > 0L) args[1L] else NULL
suppressMessages(library(PExEasy, lib.loc = lib))

time_it <- function(f) {
  first <- system.time(f())[["elapsed"]]
  if (first > 2) return(first)
  stats::median(c(first, replicate(4L, system.time(f())[["elapsed"]])))
}

names <- eval(formals(pex_example)$name)
path <- file.path("vignettes", "articles", "pexeasy-timings.csv")
cpu <- trimws(sub(".*: ", "", grep("model name", readLines("/proc/cpuinfo"), value = TRUE)[1L]))
writeLines(c(paste0("# ", R.version.string, "; PExEasy ", utils::packageVersion("PExEasy"),
                    "; ", cpu, "; ", format(Sys.Date())),
             "example,type,analysis,runs,seconds"), path)
# Each row is written as it is timed, so a long run keeps what it has done.
add <- function(example, type, analysis, runs, seconds) {
  cat(paste(example, type, analysis, runs, round(seconds, 3), sep = ","), "\n", sep = "",
      file = path, append = TRUE)
}
for (nm in names) {
  m <- pex_example(nm)
  cat(nm, "\n")
  base <- tryCatch(time_it(function() pex_run(m)), error = function(e) NA_real_)
  add(nm, m$type, "Base case", 1L, base)
  if (m$type == "des") {
    # A simulation's PSA of 10 samples, each a run with all its patients,
    # left out when the base case alone takes more than 20 seconds.
    if (is.finite(base) && base <= 20) {
      psa <- tryCatch(time_it(function() pex_run_psa(m, n_sim = 10, seed = 1)),
                      error = function(e) NA_real_)
      add(nm, m$type, "PSA 10 samples", 10L, psa)
    }
    next
  }
  ranged <- sum(is.finite(m$parameters$dsa_low) & is.finite(m$parameters$dsa_high))
  if (ranged > 0L) {
    dsa <- tryCatch(time_it(function() pex_run_dsa(m)), error = function(e) NA_real_)
    add(nm, m$type, "One-way analysis", 2L * ranged, dsa)
  }
  if (any(nzchar(m$parameters$dist))) {
    psa <- tryCatch(time_it(function() pex_run_psa(m, n_sim = 1000, seed = 1)),
                    error = function(e) NA_real_)
    add(nm, m$type, "PSA 1000 samples", 1000L, psa)
  }
}
cat("Wrote", path, "\n")
