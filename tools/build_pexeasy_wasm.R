# PExEasy built for webR (D181), as r-wasm's build action builds a package:
# rwasm::add_pkg() of the source package into a CRAN-like repository of webR
# binaries. The web engine action runs it in webR's container of the app's
# webR version, from the top of the checkout:
#
#   Rscript tools/build_pexeasy_wasm.R <source package> <repository folder>
#
# With one correction first. rwasm resolves the package's dependencies in a
# download proposal of pkgdepends, which has no library; pkgdepends (0.9.1)
# then still takes the recommended packages of R's own library as installed
# (MASS, which PExEasy imports, and lattice, which zoo imports) but has no
# record of what is installed to resolve them from, and stops ("`nrow(out)`
# must equal `1`"). An empty library gives it the record of R's own
# recommended packages, as it has when a library is given.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2L) {
  stop("Usage: Rscript tools/build_pexeasy_wasm.R <source package> <repository folder>",
       call. = FALSE)
}
pak::pak("r-wasm/rwasm")
ns <- asNamespace("pkgdepends")
if (exists("make_installed_cache", envir = ns, inherits = FALSE)) {
  make_cache <- get("make_installed_cache", envir = ns)
  no_library <- file.path(tempdir(), "no-library")
  dir.create(no_library, showWarnings = FALSE)
  utils::assignInNamespace("make_installed_cache", function(library, packages = NULL,
                                                            priority = NULL) {
    if (length(library) == 0L) library <- no_library
    make_cache(library, packages, priority)
  }, ns = "pkgdepends")
}
rwasm::add_pkg(paste0("local::", args[1]), repo_dir = args[2], compress = TRUE)
