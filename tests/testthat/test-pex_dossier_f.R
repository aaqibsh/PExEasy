test_that("pex_dossier() writes one page without scripts that says why at its top (item 256)", {
  m <- pex_example("hiv")
  file <- tempfile(fileext = ".html")
  expect_invisible(html <- pex_dossier(m, file))
  expect_identical(paste(readLines(file, encoding = "UTF-8"), collapse = "\n"), html)
  expect_false(grepl("<script", html, fixed = TRUE))
  expect_match(html, "Content-Security-Policy\" content=\"default-src 'none'", fixed = TRUE)
  about <- regexpr("About this page.</strong> This dossier is one web page without scripts",
                   html, fixed = TRUE)
  expect_gt(about, 0)
  expect_lt(about, regexpr("<details", html, fixed = TRUE))
  for (h in c("Key messages", "The technology", "The economic model", "Results",
              "Budget impact")) {
    expect_match(html, paste0("<summary><h2>", h, "</h2></summary>"), fixed = TRUE)
  }
  expect_false(grepl("<h2>Uncertainty</h2>", html, fixed = TRUE))
  expect_match(html, .pex_xml(summary(pex_run(m))$interpretation[1L]), fixed = TRUE)
  expect_match(html, "<a href=\"#part-1\">Key messages</a>", fixed = TRUE)
})

test_that("the dossier's text is escaped and read as its plain markup", {
  text <- paste("A **bold** and *italic* line,", "on two lines; see https://example.org/a?b=1&c=2.",
                "", "- one", "- <b>two</b>", "### More", "| Stage | Share |", "|---|---|",
                "| A | 0.5 |", sep = "\n")
  expect_identical(.pex_dossier_text(text), c(
    paste0("<p>A <strong>bold</strong> and <em>italic</em> line, on two lines; see ",
           "<a href=\"https://example.org/a?b=1&amp;c=2\">https://example.org/a?b=1&amp;c=2</a>.",
           "</p>"),
    "<ul>", "<li>one</li>", "<li>&lt;b&gt;two&lt;/b&gt;</li>", "</ul>", "<h3>More</h3>",
    "<div class=\"table\"><table>", "<thead><tr><th>Stage</th><th>Share</th></tr></thead>",
    "<tbody>", "<tr><td>A</td><td>0.5</td></tr>", "</tbody>", "</table></div>"))
  expect_null(.pex_dossier_text("  "))
  expect_identical(.pex_dossier_inline(c("2*3*4", "javascript:alert(1)",
                                         "(see https://a.org/x_(y))")),
                   c("2*3*4", "javascript:alert(1)",
                     "(see <a href=\"https://a.org/x_(y)\">https://a.org/x_(y)</a>)"))
})

test_that("the inputs' buttons switch each combination's results by CSS alone", {
  m <- pex_example("hiv")
  m$dossier <- data.frame(part = c("results", "input", "input"), name = c("", "rr_comb", "c_zido"),
                          text = c("", "0.4 0.509 0.6", "2000, 2278"))
  html <- pex_dossier(m)
  expect_identical(lengths(regmatches(html, gregexpr("<input type=\"radio\"", html))), 5L)
  expect_identical(lengths(regmatches(html, gregexpr("\\{ display: block; \\}", html))), 6L)
  expect_match(html, "id=\"sw1v2\" checked><label for=\"sw1v2\">0.509 (base case)</label>",
               fixed = TRUE)
  expect_match(html, "#sw1v3:checked ~ #sw2v1:checked ~ .panels > .c3-1 { display: block; }",
               fixed = TRUE)
  pc <- pex_precompute(m, list(rr_comb = c(0.4, 0.509, 0.6), c_zido = c(2000, 2278)))
  i <- which(pc$rr_comb == 0.6 & pc$c_zido == 2000)
  panel <- strsplit(html, "<div class=\"panel ", fixed = TRUE)[[1L]]
  panel <- panel[startsWith(panel, "c3-1\">")]
  expect_match(panel, .pex_money(pc$cost_Combination[i], m$settings$currency), fixed = TRUE)
  expect_match(panel, .pex_money(pc$nmb_Monotherapy[i], m$settings$currency), fixed = TRUE)
})

test_that("dossier rows that cannot be used are warnings and are left out", {
  m <- pex_example("hiv")
  m$parameters$confidential[m$parameters$name == "c_zido"] <- TRUE
  m$dossier <- data.frame(
    part = c("results", "prices", "custom", "input", "input", "input", "input", "input", "input",
             "input", "input"),
    name = c("", "", "", "nope", "c_zido", "rr_comb", "rr_comb", "c_lami", "c_med_A", "c_med_B",
             "c_med_C"),
    text = c("", "", "x", "1 2", "1 2", "1", "0.4 0.5 0.6", "1 2 3 4 5 6 7 8 9 10",
             "1 2 3 4 5 6 7 8 9 10", "1 2", "1 2"))
  w <- pex_validate(m)
  w <- w$message[w$section == "Dossier"]
  expect_match(w[1], "row 2: the part must be one of summary, ", fixed = TRUE)
  expect_match(w[2], "row 3: a part of one's own needs its heading", fixed = TRUE)
  expect_match(w[3], "'nope' is not a parameter", fixed = TRUE)
  expect_match(w[4], "'c_zido' is confidential", fixed = TRUE)
  expect_match(w[5], "give 'rr_comb' 2 to 10 different numbers", fixed = TRUE)
  expect_match(w[6], "row 9: the inputs would make more than 200 combinations", fixed = TRUE)
  expect_match(w[7], "row 11: at most 3 inputs switch the results", fixed = TRUE)
  expect_length(w, 7L)
  expect_warning(html <- pex_dossier(m), "left out of the dossier: row 2 \\(the part must be")
  expect_identical(lengths(regmatches(html, gregexpr("<input type=\"radio\"", html))), 15L)
  m$dossier <- m$dossier[-1L, ]
  expect_match(pex_validate(m)$message, "row 6: the inputs' buttons show in the results part",
               fixed = TRUE, all = FALSE)
  des <- pex_example("clinic_sim")
  des$dossier <- data.frame(part = "input", name = des$parameters$name[1], text = "1 2")
  expect_match(pex_validate(des)$message, "Markov, partitioned survival and decision tree",
               fixed = TRUE, all = FALSE)
})

test_that("the dossier is kept in the model file, changes no result and takes the analyses", {
  m <- pex_example("hiv")
  dsa <- pex_run_dsa(m)
  m$dossier <- data.frame(part = c("uncertainty", "custom"), name = c("", "Price"),
                          text = c("The results hold.", "Our *price*."))
  f <- tempfile(fileext = ".json")
  pex_write_json(m, f)
  expect_identical(pex_read_json(f)$dossier, m$dossier)
  html <- pex_dossier(m, dsa = dsa, link = "https://example.org/app/#present=abc",
                      title = "A dossier")
  expect_match(html, "<h1>A dossier</h1>", fixed = TRUE)
  expect_match(html, "<summary><h2>Uncertainty</h2></summary>\n<p>The results hold.</p>",
               fixed = TRUE)
  expect_match(html, "<h3>One-way", fixed = TRUE)
  expect_match(html, "<a href=\"https://example.org/app/#present=abc\">the model in PExEasy</a>",
               fixed = TRUE)
  expect_error(pex_dossier(m, link = "javascript:alert(1)"), "starts with https:// or http://")
  expect_error(pex_dossier(m, title = ""), "'title' must be one line of text")
  m$dossier$text[1] <- "Changed."
  expect_silent(pex_dossier(m, dsa = dsa))
})
