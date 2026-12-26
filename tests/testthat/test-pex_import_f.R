test_that("pex_read_xlsx and pex_read_csv read back the workbook and its template (D322)", {
  m <- pex_example("hiv")
  same <- function(a) expect_equal(pex_run(a)$summary, pex_run(m)$summary)
  f <- tempfile(fileext = ".xlsx")
  on.exit(unlink(f), add = TRUE)
  pex_write_xlsx(m, f)
  same(pex_read_xlsx(f))
  pex_write_xlsx(m, f, template = TRUE)
  tabs <- .pex_xlsx_read(f, \(n) rep(TRUE, length(n)), "test")
  expect_true(all(c("About", "Settings", "initial_shares", "subgroups") %in% names(tabs)))
  same(pex_read_xlsx(f))
  d <- tempfile()
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE), add = TRUE)
  for (s in names(tabs)) {
    utils::write.csv(tabs[[s]], file.path(d, paste0(s, ".csv")), row.names = FALSE, na = "")
  }
  same(pex_read_csv(d))
  expect_error(pex_read_xlsx(file.path(d, "About.csv")), "not an Excel workbook")
})

test_that("pex_read_heemod translates heemod's tabular files (D322)", {
  d <- tempfile()
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE), add = TRUE)
  put <- function(name, text) writeLines(text, file.path(d, name))
  put("REFERENCE.csv", c("data,file", "state,s.csv", "tm,t.csv", "parameters,p.csv",
                         "options,o.csv"))
  put("s.csv", c(".model,.state,cost,qaly,.discount.qaly", "a,Well,cost_a,0.9,0.03",
                 "b,Well,cost_a * 2,0.9,0.03", "a,Dead,0,0,"))
  put("t.csv", c(".model,from,to,prob", "a,Well,Dead,q", "b,Well,Dead,q * 0.5", "a,Well,Well,C",
                 "a,Dead,Dead,1"))
  put("p.csv", c("parameter,value,low,high,psa", "cost_a,100,80,120,\"gamma(100, 10)\"",
                 "p,0.2,,,", "q,\"rescale_prob(p, 0.5) * (model_time > 0)\",0.05,0.15,",
                 "x1 + x2,,,,\"multinomial(30, 70)\""))
  put("o.csv", c("option,value", "cost,cost", "effect,qaly", "cycles,10", "method,beginning",
                 "init,\"1, 0\"", "base,a"))
  m <- suppressWarnings(pex_read_heemod(d))
  expect_identical(m$strategies$name, c("a", "b"))
  expect_identical(m$states$dead, c(FALSE, TRUE))
  tr <- m$transitions
  expect_identical(tr$expression[tr$strategy == "b" & tr$from == "Well" & tr$to == "Dead"],
                   "q * 0.5")
  expect_identical(sum(tr$from == "Dead" & tr$to == "Dead"), 2L)
  expect_identical(m$calculations$expression, "rescale_prob(p, to = 0.5) * (cycle > 0)")
  expect_identical(m$scenarios$value, c("0.05", "0.15"))
  expect_identical(m$parameters$dist[m$parameters$name == "cost_a"], "gamma")
  expect_equal(m$parameters$value[m$parameters$name == "x2"], 0.7)
  expect_identical(m$settings$correction, "start")
  expect_identical(m$settings$discount_effects, 0.03)
  expect_identical(m$settings$discount_costs, 0)
  sv <- m$state_values
  expect_identical(sv$expression[sv$strategy == "b" & sv$value == "cost"], "cost_a * 2")
})

test_that("pex_read_heemod reproduces heemod's tabular THR model (D322)", {
  dir <- system.file("tabular", "thr", package = "heemod")
  skip_if(!nzchar(dir))
  m <- suppressWarnings(pex_read_heemod(dir))
  s <- pex_run(m)$summary
  expect_equal(c(s$cost, s$qaly), c(304.266728553885, 80.9601804294806, 14.6415082592144,
                                    14.6857738918843), tolerance = 1e-12)
})

test_that(".pex_xml_decode decodes entities and Excel's escapes", {
  expect_identical(.pex_xml_decode("&lt;a&gt; &amp;amp; &#233;&#x41;_x000D_ _x005F_x000D_"),
                   "<a> &amp; \u00e9A\r _x000D_")
})

test_that("pex_read_csv() reads files with decimal commas", {
  m <- pex_example("hiv")
  csv <- tempfile(fileext = ".csv")
  on.exit(unlink(csv))
  p <- m$parameters[, c("name", "value")]
  lines <- c("name;value", paste0(p$name, ";", sub(".", ",", format(p$value, digits = 15,
                                                                     trim = TRUE), fixed = TRUE)))
  writeLines(lines, csv)
  expect_error(pex_read_csv(csv, dec = ";"), "'dec'")
  tables <- .pex_read_csv_file(csv, "pex_read_csv", dec = ",")
  expect_equal(as.numeric(tables$value), p$value)
})
