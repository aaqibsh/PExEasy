engine_repo <- function(version = .pex_version()) {
  repo <- tempfile("wasm")
  dir.create(repo)
  write.dcf(data.frame(Version = version, Megabytes = "9.6"), file.path(repo, "engine.dcf"))
  paste0("file:///", sub("^/", "", normalizePath(repo, "/")))
}

test_that("the web version reads the site's simulation engine of its own version", {
  url <- engine_repo()
  expect_identical(.pex_web_engine_info(paste0(url, "/")), list(repo = url, size = "10 MB"))
  expect_null(.pex_web_engine_info(engine_repo("0.0.1")))
  expect_null(.pex_web_engine_info(paste0(url, "/missing")))
  expect_null(.pex_web_engine_info(NULL))
  expect_match(.pex_web_sim_note(list(size = "10 MB")), "engine, about 10 MB.", fixed = TRUE)
  expect_identical(.pex_web_sim_note(NULL), .pex_web_run_note)
})

test_that("the web version runs simulations once its engine is installed", {
  old <- options(pexeasy.web = TRUE, pexeasy.web_engine = NULL)
  on.exit(options(old))
  expect_error(.pex_warden(), .pex_des_web_refusal, fixed = TRUE)
  options(pexeasy.web_engine = TRUE)
  expect_identical(.pex_warden(), asNamespace("PExEasy"))
})

test_that("the web version offers its engine, and the computer when it cannot install it", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if(requireNamespace("webr", quietly = TRUE))
  old <- options(pexeasy.web = TRUE, pexeasy.web_engine = NULL)
  on.exit(options(old))
  m <- pex_example("ssd_sim")
  m$settings$patients <- 40L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    dialog <- note <- NULL
    session$sendModal <- function(type, message) if (type == "show") dialog <<- message$html
    session$sendNotification <- function(type, message) if (type == "show") note <<- message$html
    session$setInputs(pex_engine_repo = engine_repo())
    expect_match(output$status$html, "run the simulation in your browser", fixed = TRUE)
    expect_error(output$res_des_mc, "downloads the simulation engine, about 10 MB", fixed = TRUE)
    session$setInputs(run_sim = 1)
    expect_match(note, "The simulation engine could not be installed", fixed = TRUE)
    expect_match(dialog, "Run this simulation on your computer", fixed = TRUE)
    expect_null(sim_res())
  })
})

test_that("the web version times a short run and offers the computer for a long one", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  old <- options(pexeasy.web = TRUE, pexeasy.web_engine = TRUE)
  on.exit(options(old))
  m <- pex_example("ssd_sim")
  m$settings$patients <- 1e6
  expect_match(as.character(.pex_run_elsewhere_dialog("m", "A reason.")), "A reason.",
               fixed = TRUE)
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    dialog <- NULL
    session$sendModal <- function(type, message) if (type == "show") dialog <<- message$html
    session$setInputs(run_sim = 1)
    expect_match(dialog, "its 1,000,000 patients would take about", fixed = TRUE)
    expect_null(sim_res())
    session$setInputs(run_elsewhere = 1)
    expect_match(dialog, "would take a long time in your browser", fixed = TRUE)
    expect_null(pending_run())
  })
})
