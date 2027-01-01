test_that("shortest times on a road network equal Floyd-Warshall's", {
  set.seed(42)
  n <- 30
  ed <- data.frame(from = as.character(sample(n, 120, TRUE)),
                   to = as.character(sample(n, 120, TRUE)),
                   minutes = round(stats::runif(120, 1, 20), 1), two_way = "FALSE")
  ed <- ed[ed$from != ed$to, ]
  nd <- data.frame(id = as.character(1:n), x = stats::runif(n, 0, 50), y = stats::runif(n, 0, 50))
  net <- pex_road_network(ed, nd)
  d <- matrix(Inf, n, n)
  diag(d) <- 0
  for (k in seq_len(nrow(ed))) {
    a <- as.integer(ed$from[k])
    b <- as.integer(ed$to[k])
    d[a, b] <- min(d[a, b], ed$minutes[k])
  }
  for (k in 1:n) d <- pmin(d, outer(d[, k], d[k, ], "+"))
  fr <- nd[c(3, 7, 9), ]
  to <- nd[c(1, 2, 5, 8, 11, 12), ]
  expect_equal(unname(pex_travel_times(fr, to, network = net)), d[c(3, 7, 9), c(1, 2, 5, 8, 11, 12)])
  expect_equal(unname(pex_travel_times(to, fr, network = net)), d[c(1, 2, 5, 8, 11, 12), c(3, 7, 9)])
})

test_that("travel times off the network use speed, detour and great circles", {
  p <- data.frame(id = c("a", "b"), x = c(0, 30), y = c(0, 40))
  s <- data.frame(id = "h", x = 0, y = 10)
  expect_equal(unname(pex_travel_times(p, s, speed = 60, detour = 1)[, 1]),
               c(10, sqrt(30^2 + 30^2)))
  lon <- data.frame(id = "london", lon = -0.1276, lat = 51.5072)
  par <- data.frame(id = "paris", lon = 2.3522, lat = 48.8566)
  expect_equal(pex_travel_times(lon, par, speed = 60, detour = 1)[1, 1], 343.5, tolerance = 1e-3)
  expect_error(pex_travel_times(p, par), "cannot be joined")
})

test_that("travel times between places in longitude and latitude keep their matrix (D384, 10a)", {
  a <- data.frame(id = c("p1", "p2"), lon = c(-1.2, -1), lat = c(52.9, 53.1))
  b <- data.frame(id = c("H1", "H2"), lon = c(-1.15, -0.9), lat = c(52.95, 53.05))
  tm <- pex_travel_times(a, b, speed = 60, detour = 1)
  expect_equal(dimnames(tm), list(c("p1", "p2"), c("H1", "H2")))
  expect_true(all(tm > 0))
})

test_that("assignments within capacities are those of least total time", {
  set.seed(7)
  for (rep in 1:30) {
    tm <- matrix(round(stats::runif(6, 1, 30)), 3, 2)
    dem <- sample(1:3, 3, TRUE)
    cap <- c(sample(0:sum(dem), 1), sum(dem))
    flow <- .pex_sp_transport(tm, dem, cap)
    best <- Inf
    for (a in 0:dem[1]) for (b in 0:dem[2]) for (c in 0:dem[3]) {
      f1 <- c(a, b, c)
      if (sum(f1) <= cap[1]) best <- min(best, sum(f1 * tm[, 1] + (dem - f1) * tm[, 2]))
    }
    expect_equal(sum(flow * tm), best)
    expect_equal(sum(flow), sum(dem))
  }
  times <- matrix(c(10, 30, 25, 5), 2, dimnames = list(c("a1", "a2"), c("f1", "f2")))
  a <- pex_assign_facilities(times, demand = c(100, 50), capacity = c(80, 30))
  expect_equal(sum(a$people[is.na(a$facility)]), 40)
})

test_that("site choice by swaps finds the best set on a large problem", {
  # 28 sites give 20,475 sets of 4, past the 20,000 that are tried one by one.
  set.seed(11)
  tm <- matrix(stats::runif(200 * 28, 5, 120), 200, 28, dimnames = list(NULL, paste0("s", 1:28)))
  w <- stats::runif(200, 10, 1000)
  got <- pex_locate_facilities(tm, w, p = 4)
  sets <- utils::combn(28, 4)
  sc <- apply(sets, 2, \(k) sum(w * do.call(pmin, lapply(k, \(j) tm[, j]))) / sum(w))
  expect_false(got$exact)
  expect_equal(got$mean_minutes, min(sc))
  cov <- pex_locate_facilities(tm[, 1:10], w, p = 2, objective = "coverage", threshold = 30)
  expect_true(cov$exact)
  expect_error(pex_locate_facilities(tm, w, p = 0), "whole number")
})

test_that("regions count boundaries, holes' too, as inside", {
  sq <- data.frame(region = "A", part = rep(1:2, each = 4),
                   x = c(0, 10, 10, 0, 4, 6, 6, 4), y = c(0, 0, 10, 10, 4, 4, 6, 6))
  expect_equal(pex_regions(data.frame(x = c(1, 5, 15, 10, 4), y = c(1, 5, 5, 5, 5)), sq),
               c("A", NA, NA, "A", "A"))
})

test_that("access to care adds up and gives patient data", {
  ex <- pex_access_example()
  a <- pex_access(ex$people, ex$facilities[1:2, ], network = ex$network, threshold = 30)
  expect_equal(a$overall$people, sum(ex$people$people))
  expect_equal(sum(a$by_region$people), sum(ex$people$people))
  expect_true(all(a$by_region$within >= 0 & a$by_region$within <= 1))
  expect_equal(sum(a$patient_data$value[a$patient_data$variable == "weight"]),
               sum(ex$people$people))
  b <- pex_access(ex$people, ex$facilities[1:2, ], network = ex$network, threshold = 30,
                  capacity = TRUE)
  expect_equal(b$overall$unserved, sum(ex$people$people) - 1e5)
  expect_error(pex_road_network(data.frame(from = "a", to = "b", minutes = 1, two_way = "maybe"),
                                data.frame(id = c("a", "b"), x = 0:1, y = 0)), "TRUE or FALSE")
})

test_that("pex_travel_table() makes a table with two keys of the travel times (survey C38)", {
  ex <- pex_access_example()
  sites <- ex$facilities[1:3, c("id", "x", "y")]
  tm <- pex_travel_times(sites, sites, ex$network)
  tab <- pex_travel_table(tm, "roads")
  expect_identical(names(tab), c("name", "x", "y", "by"))
  expect_identical(nrow(tab), 9L)
  expect_identical(attr(tab, "places"), data.frame(number = 1:3, id = sites$id))
  expect_equal(tab$y[tab$x == 1 & tab$by == 3], tm[1, 3])
  expect_equal(tab$y[tab$x == 3 & tab$by == 2], tm[3, 2])
  expect_identical(tab$y[tab$x == tab$by], c(0, 0, 0))
  expect_error(pex_travel_table(tm[1:2, ]), "must be a square matrix")
  far <- tm
  far[1, 2] <- Inf
  expect_error(pex_travel_table(far), "no road joins 'Hospital West' to 'Hospital East'")
  swapped <- tm
  colnames(swapped) <- rev(colnames(tm))
  expect_error(pex_travel_table(swapped), "must be the same, in the same order")
  expect_error(pex_travel_table(tm, "1x"), "must be a table's name")
})
