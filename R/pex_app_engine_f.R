# PExEasy app: the simulation engine of the web version (D181) -------------------------
#
# The web version runs a simulation with PExEasy itself, built for webR by the
# website's workflows (.github/actions/web-engine, tools/build_pexeasy_engine.R)
# into the app's folder wasm/: a webR package repository with PExEasy and the
# packages it needs, and engine.dcf, which gives PExEasy's version and the
# megabytes that a visitor downloads. Shinylive downloads every package that
# the app's code names before the app starts, so the code never names PExEasy
# as a package: the app installs it with webR's install(), looked up by name,
# at the first simulation of a visit, and loads its namespace. Where the site
# has no engine (an app built by tools/build_pexeasy_web.R alone), or it cannot
# be installed, a simulation runs in R on the user's computer (D146).

# The engine in the site's wasm folder at the address `repo`: a list of `repo`
# and `size`, the megabytes to download as text, or NULL where the folder has
# no engine.dcf that can be read, or its engine is of another version than the
# app.
.pex_web_engine_info <- function(repo) {
  if (!is.character(repo) || length(repo) != 1L || is.na(repo) || !nzchar(repo)) return(NULL)
  repo <- sub("/+$", "", repo)
  path <- tempfile(fileext = ".dcf")
  on.exit(unlink(path))
  info <- tryCatch({
    utils::download.file(paste0(repo, "/engine.dcf"), path, quiet = TRUE)
    read.dcf(path, fields = c("Version", "Megabytes"))
  }, error = \(e) NULL, warning = \(w) NULL)
  if (is.null(info) || nrow(info) != 1L || !identical(info[[1L, "Version"]], .pex_version())) {
    return(NULL)
  }
  megabytes <- suppressWarnings(as.numeric(info[[1L, "Megabytes"]]))
  if (!is.finite(megabytes) || megabytes <= 0) return(NULL)
  list(repo = repo, size = paste(format(max(1, round(megabytes)), big.mark = ","), "MB"))
}

# Installs the engine of `info` (from .pex_web_engine_info()) with webR's
# install() and loads its namespace, after which .pex_warden() finds it. NULL,
# or a message that says what went wrong. Only the web version has webR's
# package.
.pex_web_engine_install <- function(info) {
  failed <- tryCatch({
    install <- getExportedValue("webr", "install")  # by name: see above
    # Its warnings say that a package is missing, which loading says too, or
    # that a package was unpacked rather than mounted, which works as well.
    suppressWarnings(install("PExEasy", repos = info$repo, quiet = TRUE))
    asNamespace("PExEasy")
    options(pexeasy.web_engine = TRUE)
    NULL
  }, error = \(e) conditionMessage(e))
  if (!is.null(failed)) paste("The simulation engine could not be installed:", failed)
}

# What the web version says in place of a simulation's results until its
# engine is installed, given the site's engine (NULL: the site has none).
.pex_web_sim_note <- function(info) {
  if (is.null(info)) return(.pex_web_run_note)
  paste0("Press Run simulation (in the Status panel) to run the simulation in your browser. ",
         "The first run of a visit downloads the simulation engine, about ", info$size, ".")
}
