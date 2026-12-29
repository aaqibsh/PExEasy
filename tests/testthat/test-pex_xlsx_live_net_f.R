test_that("a network's live sheets hold its query and its influence diagram's policy (D384)", {
  cells <- function(sh) {
    get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
    data.frame(row = get("row"), col = get("col"), num = get("num"), txt = get("txt"))
  }
  net <- pex_network_example("diagnosis")
  ev <- list(Test = "positive")
  q <- pex_network_query(net, ev)
  x <- .pex_xl_net_live(net, c("About", "Settings", "probabilities"), q, NULL, ev)
  expect_named(x$sheets, c("Live probabilities", "Live joint", "Live query"))
  d <- cells(x$sheets[["Live query"]])
  expect_equal(d$num[d$col == 5L & d$row > 6L], q$posterior)
  id <- pex_network_example("test_treat")
  sol <- pex_network_solve(id)
  y <- .pex_xl_net_live(id, c("About", "Settings", "probabilities", "values"), NULL, sol, NULL)
  expect_true(all(c("Live values", "Live tree", "Live results") %in% names(y$sheets)))
  r <- cells(y$sheets[["Live results"]])
  name <- r$txt[r$col == 1L & r$row %in% 7:8]
  expect_equal(r$num[r$col == 2L & r$row %in% 7:8],
               sol$strategies$cost[match(name, sol$strategies$strategy)])
  expect_error(pex_write_xlsx(net, tempfile(fileext = ".xlsx"), template = TRUE),
               "takes only 'model', 'file' and 'live'")
})
