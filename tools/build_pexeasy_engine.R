# Put the simulation engine into the web app (D181): PExEasy built for webR,
# with the webR builds of the packages it needs, as a webR package repository
# in the app's folder wasm/, from which the app installs it at the first
# simulation of a visit (R/pex_app_engine_f.R).
#
# Usage, from the root of the package, after tools/build_pexeasy_web.R:
#   Rscript tools/build_pexeasy_engine.R <app> <built>
# <app> is the built web app (such as docs/app); <built> is the webR package
# repository into which r-wasm's build action put PExEasy, built for the webR
# of the app's Shinylive files (.github/actions/web-engine does both). The
# packages PExEasy needs come from the webR package repository of the same
# version of R (repo.r-wasm.org), so that visitors download everything from
# this website. engine.dcf gives the app PExEasy's version and the megabytes
# a visitor downloads: the packages that the app has not already loaded.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) {
  stop("Usage: Rscript tools/build_pexeasy_engine.R <app> <built>", call. = FALSE)
}
app <- args[[1L]]
built <- args[[2L]]
if (!file.exists("DESCRIPTION") || !dir.exists("R")) {
  stop("Run this script from the root of the package.", call. = FALSE)
}
if (!dir.exists(file.path(app, "shinylive"))) {
  stop(app, " is not a built web app: run tools/build_pexeasy_web.R first.", call. = FALSE)
}

desc <- read.dcf("DESCRIPTION")
version <- desc[[1L, "Version"]]
contrib <- list.dirs(file.path(built, "bin", "emscripten", "contrib"), recursive = FALSE)
if (length(contrib) != 1L) {
  stop("Expected the build of one version of R in ", built, ".", call. = FALSE)
}
r_version <- basename(contrib)
engine <- file.path(contrib, paste0("PExEasy_", version, ".tgz"))
if (!file.exists(engine)) stop("No build of PExEasy ", version, " in ", contrib, ".", call. = FALSE)

# The packages PExEasy imports, with their versions where DESCRIPTION asks for
# one, and the packages those import in turn, except R's base packages, which
# webR includes.
fields <- intersect(c("Depends", "Imports"), colnames(desc))
entries <- trimws(strsplit(paste(desc[1L, fields], collapse = ","), ",", fixed = TRUE)[[1L]])
entries <- entries[nzchar(entries)]
parts <- regmatches(entries, regexec("^([[:alnum:].]+)\\s*(\\(\\s*([<>=]+)\\s*([^) ]+)\\s*\\))?$",
                                     entries))
if (any(lengths(parts) == 0L)) {
  stop("Could not read DESCRIPTION's imports: ", paste(entries[lengths(parts) == 0L],
                                                     collapse = ", "), call. = FALSE)
}
imports <- vapply(parts, `[`, "", 2L)
base_pkgs <- rownames(utils::installed.packages(priority = "base"))
webr_contrib <- paste0("https://repo.r-wasm.org/bin/emscripten/contrib/", r_version)
options(timeout = max(600, getOption("timeout")))
db <- utils::available.packages(contriburl = webr_contrib, filters = "duplicates")
direct <- setdiff(imports, c("R", base_pkgs))
needed <- unique(c(direct, unlist(tools::package_dependencies(
  direct, db = db, which = c("Depends", "Imports"), recursive = TRUE), use.names = FALSE)))
needed <- sort(setdiff(needed, base_pkgs))
missing <- setdiff(needed, rownames(db))
if (length(missing) > 0L) {
  stop("The webR package repository for R ", r_version, " has no build of ",
       paste(missing, collapse = ", "), ".", call. = FALSE)
}
for (i in which(nzchar(vapply(parts, `[`, "", 4L)))) {
  pkg <- parts[[i]][2L]
  if (pkg == "R" || pkg %in% base_pkgs) next
  op <- match.fun(parts[[i]][4L])
  if (!isTRUE(op(package_version(db[pkg, "Version"]), package_version(parts[[i]][5L])))) {
    stop("PExEasy needs ", entries[i], ", but the webR package repository has ", pkg, " ",
         db[pkg, "Version"], ".", call. = FALSE)
  }
}

# The repository: PExEasy and each package it needs, checked against the
# repository's checksums, and the index that webR's install() reads.
wasm <- file.path(app, "wasm")
dest <- file.path(wasm, "bin", "emscripten", "contrib", r_version)
unlink(wasm, recursive = TRUE)
dir.create(dest, recursive = TRUE)
stopifnot(file.copy(engine, dest))
files <- stats::setNames(paste0(needed, "_", db[needed, "Version"], ".tgz"), needed)
for (pkg in needed) {
  path <- file.path(dest, files[[pkg]])
  utils::download.file(paste0(db[pkg, "Repository"], "/", files[[pkg]]), path, mode = "wb",
                       quiet = TRUE)
  md5 <- unname(db[pkg, "MD5sum"])
  if (!is.na(md5) && !identical(unname(tools::md5sum(path)), md5)) {
    stop("The download of ", files[[pkg]], " does not match its checksum.", call. = FALSE)
  }
}
tools::write_PACKAGES(dest, type = "mac.binary")
# Cloudflare Pages serves no file over 25 MiB.
big <- list.files(dest, full.names = TRUE)
big <- big[file.size(big) > 25 * 1024^2]
if (length(big) > 0L) {
  stop("Files too large for the website (over 25 MiB): ", paste(basename(big), collapse = ", "),
       call. = FALSE)
}

# What a visitor downloads: PExEasy and the packages it needs that the app has
# not loaded already (Shinylive keeps those in shinylive/webr/packages).
loaded <- list.dirs(file.path(app, "shinylive", "webr", "packages"), recursive = FALSE,
                    full.names = FALSE)
download <- c(basename(engine), files[setdiff(needed, loaded)])
megabytes <- sum(file.size(file.path(dest, download))) / 1e6
write.dcf(data.frame(Version = version, Megabytes = format(round(megabytes, 1), nsmall = 1),
                     Packages = length(download), R = r_version),
          file.path(wasm, "engine.dcf"))
message("Simulation engine written to ", normalizePath(wasm), ": PExEasy ", version, " and ",
        length(needed), " packages for webR's R ", r_version, "; a visitor downloads ",
        length(download), " of them, ", format(round(megabytes, 1), nsmall = 1), " MB.")
