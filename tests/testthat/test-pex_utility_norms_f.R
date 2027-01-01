test_that("the utility norms are the sources' values by age and sex (D226)", {
  uk3 <- pex_utility_norms("uk_3l", "female")
  expect_equal(uk3$age, 0:100)
  expect_equal(uk3$utility[uk3$age == 30], 0.9041945718514739)
  expect_equal(uk3$utility[uk3$age == 100], 0.593427356484228)
  expect_equal(uk3$utility[uk3$age == 5], uk3$utility[uk3$age == 16])
  uk5 <- pex_utility_norms("uk_5l", "male", start_age = 16)
  expect_equal(uk5$utility[1:2], c(0.9519333275904371, 0.9509056014312784))
  both <- pex_utility_norms("uk_5l", "both", male_share = 0.25, start_age = 60)
  expect_equal(both$utility[1], 0.25 * 0.8781510381922273 + 0.75 * 0.8622359289506234)
  ab <- pex_utility_norms("ara_brazier", "male", start_age = 30)
  expect_equal(ab$utility[1], 0.9508566 + 0.0212126 - 0.0002587 * 30 - 0.0000332 * 900)
  expect_equal(round(pex_utility_norms("ara_brazier", "female")$utility[91], 3), 0.659)
  expect_error(pex_utility_norms("uk_3l", start_age = 2.5), "whole number")
  expect_error(pex_utility_norms("uk_3l", male_share = 2), "male_share")
})

test_that("pex_add_utility_norms() adds or replaces a lookup table", {
  m <- pex_add_utility_norms(pex_test_two_state(), "uk_3l", "male", start_age = 50)
  tb <- m$tables[m$tables$name == "utility_norms", ]
  expect_equal(tb$x, 50:100)
  expect_equal(tb$y, pex_utility_norms("uk_3l", "male", start_age = 50)$utility)
  m <- pex_add_utility_norms(m, "uk_5l", name = "utility_norms")
  expect_equal(sum(m$tables$name == "utility_norms"), 101L)
  expect_error(pex_add_utility_norms(m, name = "1x"), "start with a letter")
})

test_that("utilities fall with age in proportion to the norms (D226)", {
  norms_model <- function(age, un = "un") {
    x <- unclass(pex_test_two_state(p = "0", n_cycles = 3, discount_effects = 0,
                                    correction = "start", utility_norms = un,
                                    start_age = age))
    x$tables <- data.frame(name = "un", x = c(0, 51, 52), y = c(0.9, 0.8, 0.7))
    .pex_as_model(x)
  }
  base <- pex_run(norms_model("50", NA))
  r <- pex_run(norms_model("50"))
  u <- base$summary$qaly_undisc / 3
  expect_equal(r$summary$qaly_undisc, u * (1 + 0.8 / 0.9 + 0.7 / 0.9))
  r <- pex_run(norms_model("50.5"))
  expect_equal(r$summary$qaly_undisc, u * (0.85 + 0.75 + 0.7) / 0.9)
  expect_equal(r$summary$ly_undisc, base$summary$ly_undisc)
  bad <- norms_model("age_start")
  expect_match(pex_validate(bad)$message, "unknown name 'age_start'", all = FALSE)
  x <- unclass(bad)
  x$tables <- x$tables[0, ]
  x$settings$start_age <- NA_character_
  msgs <- pex_validate(.pex_as_model(x))$message
  expect_true(any(grepl("no lookup table 'un'", msgs)))
  expect_true(any(grepl("for the general population's utilities", msgs)))
  expect_match(.pex_norms_sentence(norms_model("50")), "fell with age")
  expect_null(.pex_norms_text(pex_test_two_state()))
})

test_that("pex_general_qalys() takes a source of utility norms (D226)", {
  skip_if_not(nzchar(system.file("pexeasy", "life_tables.rds", package = "PExEasy")) ||
                !is.null(getOption("pexeasy.data")))
  g <- pex_general_qalys("GBR", 62, "uk_3l", male_share = 0.67)
  expect_gt(g, 11.5)
  expect_lt(g, 12.5)
  expect_error(pex_general_qalys("GBR", 62, "uk_4l"), "uk_5l")
})

test_that("other countries' norms take each age group's value (D281)", {
  u <- pex_utility_norms("germany_3l", start_age = 10)
  expect_equal(u$utility[u$age %in% c(10, 18, 24, 25, 74, 75, 100)],
               c(0.972, 0.972, 0.972, 0.973, 0.891, 0.839, 0.839))
  expect_error(pex_utility_norms("us_3l", "male"), "men and women together")
  g <- pex_general_qalys("Spain", 60, "spain_3l", discount = 0)
  expect_true(g > 10 && g < 30)
})

test_that("pex_eq5d values EQ-5D states with a value set (D287)", {
  expect_equal(pex_eq5d(c("11111", "11112", "21232", "33333")), c(1, 0.848, 0.088, -0.594))
  expect_equal(pex_eq5d(c("55555", "23245", "21111"), "england_5l"), c(-0.285, 0.247, 0.942))
  custom <- list(levels = 3L, constant = 0, worst = 0, decrements = matrix(0.1, 5, 2))
  expect_equal(pex_eq5d("12111", custom), 0.9)
  expect_error(pex_eq5d("1234"), "five digits")
})

test_that("pex_eq5d values states with the UK's EQ-5D-5L value set of 2026 (D394)", {
  states <- c("21111", "32432", "55555", "22222", "33333", "44444", "12111", "11211",
              "11121", "11112", "12345")
  expect_equal(pex_eq5d(states, "uk_5l"),
               c(0.968, 0.613, -0.567, 0.784, 0.604, -0.209, 0.962, 0.951, 0.944, 0.959,
                 0.114))
  expect_error(pex_eq5d("11116", "uk_5l"), "levels from 1 to 5")
})

test_that("pex_eq5d_map() maps by the NICE DSU's table, states and mean values (L39)", {
  # A table in the DSU's form: two 3L states, five age bands, two sexes.
  bands <- c("18-34", "35-44", "45-54", "55-64", "65+")
  g <- expand.grid(state = c("11111", "21111"), band = bands, male = 0:1, stringsAsFactors = FALSE)
  dsu <- data.frame(`_Y3_1` = as.integer(substr(g$state, 1, 1)), `_Y3_2` = 1L, `_Y3_3` = 1L,
                    `_Y3_4` = 1L, `_Y3_5` = 1L, `_age5grp` = g$band, `_male` = g$male,
                    `_U3UK` = ifelse(g$state == "11111", 1, 0.883),
                    `_EUUKcopula` = ifelse(g$state == "11111", 0.98, 0.9) -
                      0.01 * match(g$band, bands) - 0.001 * g$male,
                    `_U3NL` = 1, `_EUNLcopula` = 0.5, check.names = FALSE)
  path <- tempfile(fileext = ".csv")
  utils::write.csv(dsu, path, row.names = FALSE)
  # States, by age band and sex, from the file or a data frame read with
  # read.csv()'s names.
  expect_equal(pex_eq5d_map(c("11111", "21111", "21111"), age = c(16, 50, 100),
                            sex = c("female", "M", "male"), table = path),
               c(0.98 - 0.01, 0.9 - 0.03 - 0.001, 0.9 - 0.05 - 0.001))
  expect_equal(pex_eq5d_map(matrix(c(2, 1, 1, 1, 1), 1), 34.9, "f", table = utils::read.csv(path)),
               0.9 - 0.01)
  expect_equal(pex_eq5d_map("11111", 40, "female", table = dsu, country = "NL"), 0.5)
  # A mean value: the Epanechnikov weights of the states within the bandwidth.
  w <- 1 - ((c(1, 0.883) - 0.95) / 0.1)^2
  expect_equal(pex_eq5d_map(0.95, 70, "male", table = dsu, bwidth = "default"),
               sum(w * c(0.98, 0.9) - w * 0.051) / sum(w))
  w4 <- 1 - ((c(1, 0.883) - 0.6) / 0.4)^2
  expect_equal(pex_eq5d_map(0.6, 20, "female", table = dsu, bwidth = "default"),
               sum(w4 * (c(0.98, 0.9) - 0.01)) / sum(w4))
  expect_equal(pex_eq5d_map(0.883, 20, "female", table = dsu, bwidth = 0), 0.9 - 0.01)
  expect_warning(out <- pex_eq5d_map(0.3, 20, "female", table = dsu, bwidth = 0.1),
                 "no state's value comes within the bandwidth")
  expect_true(is.na(out))
  # Refusals in plain words.
  expect_error(pex_eq5d_map("11111", 40, "female", country = "NL"),
               "UK's columns of the DSU's tables only")
  expect_error(pex_eq5d_map("11111", 15, "female", table = dsu), "from 16 to 100")
  expect_error(pex_eq5d_map("11411", 40, "female", table = dsu), "five levels from 1 to 3")
  expect_error(pex_eq5d_map("11111", 40, "woman", table = dsu), "\"male\" or \"female\"")
  expect_error(pex_eq5d_map("11111", 40, "male", table = dsu, country = "JP"),
               "no columns _U3JP and _EUJPcopula")
  expect_error(pex_eq5d_map("11111", 40, "male", table = dsu, from = "5L"),
               "not the DSU's table EQ5Dmap_table5.csv")
})

test_that("pex_eq5d_map() has the UK's columns of the DSU's tables built in (D401)", {
  maps <- .pex_data("eq5d_map_uk.rds", "EQ-5D mapping tables")
  expect_equal(c(nrow(maps$table3), nrow(maps$table5)), c(2430L, 31250L))
  st3 <- do.call(paste0, unname(as.list(maps$table3[paste0("_Y3_", 1:5)])))
  st5 <- do.call(paste0, unname(as.list(maps$table5[paste0("_Y5_", 1:5)])))
  expect_equal(maps$table3[["_U3UK"]], pex_eq5d(st3, "uk_3l"), tolerance = 1e-12)
  expect_equal(maps$table5[["_U5UK"]], pex_eq5d(st5, "uk_5l"), tolerance = 1e-12)
  # The DSU's own results: its table's first row and its test file's cases,
  # as its R function of April 2026 gives them.
  expect_equal(pex_eq5d_map(c("11111", "12213"), c(50, 65), c("male", "female")),
               c(0.9875785367147856, 0.459363676138), tolerance = 1e-11)
  expect_equal(pex_eq5d_map(c(0.95, 0.54), c(70, 35), c("male", "female"), bwidth = "default"),
               c(0.964843638541, 0.700535380827), tolerance = 1e-11)
  expect_equal(pex_eq5d_map(0.54, 35, "female", bwidth = 0.1), 0.746695034395, tolerance = 1e-11)
  expect_equal(pex_eq5d_map(0.692, 40, "male", bwidth = 0), 0.866196384548, tolerance = 1e-11)
  # Each state of the 5L table maps to its expected value on the UK 3L set.
  i <- c(1L, 777L, 31250L)
  ages <- c(20, 40, 50, 60, 70)[as.integer(factor(maps$table5[["_age5grp"]]))[i]]
  expect_equal(pex_eq5d_map(st5[i], ages, ifelse(maps$table5[["_male"]][i] == 1, "m", "f"),
                            from = "5L"), maps$table5[["_EUUKcopula"]][i])
})

test_that("pex_eq5d() has 42 more countries' EQ-5D-5L value sets, India's first (D414)", {
  sets <- pex_eq5d_value_sets()
  expect_identical(nrow(sets), 95L)
  expect_false(anyDuplicated(sets$name) > 0L)
  # Values the papers give: India's 12121 (eq5d's test, from Jyani et al.) and the
  # worst states of India, the United States, Germany, the Netherlands and China.
  expect_equal(round(pex_eq5d(c("12121", "55555"), "india_5l"), 3), c(0.897, -0.923))
  worst <- stats::setNames(round(sets$worst, 3), sets$name)
  expect_equal(unname(worst[c("usa_5l", "germany_5l", "netherlands_5l", "china_5l")]),
               c(-0.573, -0.661, -0.446, -0.391))
  expect_equal(pex_eq5d("11111", "india_5l"), 1)
  expect_equal(pex_eq5d("12345", "germany_5l"), pex_eq5d("12345", .pex_eq5d_sets_5l$germany_5l))
  expect_error(pex_eq5d("12345", "atlantis_5l"), "pex_eq5d_value_sets")
  expect_identical(.pex_eq5d_set_choices()[["India, EQ-5D-5L"]], "india_5l")
})

test_that("pex_eq5d() has the EQ-5D-3L sets and the 5L sets with further terms (D416)", {
  sets <- pex_eq5d_value_sets()
  expect_identical(sum(sets$version == "EQ-5D-3L"), 44L)
  expect_true(all(!is.na(sets$doi) | !is.na(sets$reference)))
  # Values the papers give (eq5d's tests): the D1 model of the United States,
  # counts of levels (Argentina, Portugal, Chile), pairs of levels (Sri Lanka),
  # Australia's model and two states its paper fixed, Germany's multiplied
  # visual analogue scale set, and the 5L sets of Canada (full health 0.949),
  # Singapore and South Korea.
  val <- \(states, set) round(pex_eq5d(states, set), 3)
  expect_equal(val(c("22112", "33113", "33333"), "usa_3l"), c(0.759, 0.102, -0.109))
  expect_equal(val("12233", "argentina_3l"), 0.258)
  expect_equal(val(c("11121", "11312", "22222", "31313"), "portugal_3l"),
               c(0.694, 0.444, 0.288, -0.274))
  expect_equal(val(c("12212", "22332"), "chile_3l"), c(0.564, -0.168))
  expect_equal(val(c("22212", "33333"), "sri_lanka_3l"), c(0.395, -0.711))
  expect_equal(val(c("22232", "12233", "33333"), "australia_3l"), c(0.141, 0.101, -0.217))
  expect_equal(val(c("32111", "32232", "33333"), "germany_3l_vas"), c(0.294, 0.099, 0.021))
  expect_equal(val("21231", "netherlands_2006_3l"), 0.298)
  expect_equal(val("11221", "europe_3l_vas"), 0.753)
  expect_equal(val(c("11111", "23145", "55555"), "canada_5l"), c(0.949, 0.275, -0.148))
  expect_equal(val(c("22222", "55555"), "singapore_5l"), c(0.685, -0.851))
  expect_equal(val(c("12345", "55555"), "south_korea_5l"), c(0.44, -0.066))
  expect_equal(val("12345", "sweden_2020_5l"), 0.497)
  expect_identical(.pex_eq5d_set_choices()[["United States, EQ-5D-3L"]], "usa_3l")
  expect_identical(.pex_eq5d_set_choices()[["Europe (VAS), EQ-5D-3L"]], "europe_3l_vas")
  custom <- list(levels = 3L, decrements = matrix(0.1, 5, 2), constant = 0, worst = 0,
                 terms = c(D1 = 0.05, MO3SC3 = -0.02), states = c("33333" = -0.5))
  expect_equal(pex_eq5d(c("21111", "22111", "33111", "33333"), custom), c(0.9, 0.75, 0.77, -0.5))
  times <- list(levels = 3L, decrements = matrix(0.5, 5, 2), constant = 0.2, worst = 0,
                multiplicative = TRUE, start = 0.9)
  expect_equal(pex_eq5d(c("11111", "21111", "22111"), times), c(0.9, 0.36, 0.18))
  expect_error(pex_eq5d("21111", modifyList(custom, list(terms = c(Q1 = 0.1)))), "D1, I3square")
  expect_error(pex_eq5d("21111", modifyList(custom, list(terms = 0.1))), "D1, I3square")
  expect_error(pex_eq5d("21111", modifyList(custom, list(states = c(worst = 0)))), "five-digit")
  expect_error(pex_eq5d("21111", modifyList(times, list(terms = c(D1 = 0.1)))), "no further terms")
})
