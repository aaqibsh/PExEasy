# PExEasy copulas other than the Gaussian (item 227) ----------------------------
#
# Pairs of correlated parameters of the Archimedean kinds ("clayton",
# "gumbel", "frank") take Kendall's tau as their value. The parameters they
# link form groups, each drawn by Marshall and Olkin's (1988) algorithm: a
# frailty V per sample and an exponential E_i per parameter (from the PSA's
# uniform for that parameter) give U_i = psi(E_i / V), psi the copula's
# generator, so that every pair of the group has the copula's tau. A Frank
# copula with negative tau links only two parameters, drawn by the
# conditional inverse of the bivariate copula. The frailties are drawn after
# the PSA's uniforms, so that the other parameters' draws stay as they were.

.pex_archimedean <- c("clayton", "gumbel", "frank")

# Kendall's tau of a Frank copula with parameter theta: 1 - 4 / theta (1 -
# D1(theta)), D1 the first Debye function; odd in theta.
.pex_frank_tau <- function(theta) {
  if (abs(theta) < 1e-8) return(0)
  a <- abs(theta)
  d1 <- stats::integrate(\(t) ifelse(t == 0, 1, t / expm1(t)), 0, a)$value / a
  sign(theta) * (1 - 4 / a * (1 - d1))
}

# The copula's parameter from Kendall's tau: Clayton 2 tau / (1 - tau),
# Gumbel 1 / (1 - tau), Frank the root of .pex_frank_tau().
.pex_copula_theta <- function(kind, tau) {
  switch(kind,
         clayton = 2 * tau / (1 - tau),
         gumbel = 1 / (1 - tau),
         frank = {
           s <- sign(tau)
           stats::uniroot(\(th) .pex_frank_tau(th) - abs(tau), c(1e-6, 1e3), tol = 1e-12)$root * s
         })
}

# The groups of parameters linked by pairs of an Archimedean kind: list of
# (parameters, kind, tau), each group's pairs linking its parameters
# directly or through others.
.pex_archimedean_groups <- function(model) {
  cr <- model$correlations
  if (is.null(cr$kind) || !any(cr$kind %in% .pex_archimedean)) return(list())
  cr <- cr[cr$kind %in% .pex_archimedean, , drop = FALSE]
  nodes <- unique(c(cr$parameter_1, cr$parameter_2))
  group <- seq_along(nodes)
  # Union of linked parameters until nothing changes.
  repeat {
    before <- group
    for (k in seq_len(nrow(cr))) {
      a <- match(cr$parameter_1[k], nodes)
      b <- match(cr$parameter_2[k], nodes)
      g <- min(group[a], group[b])
      group[group %in% c(group[a], group[b])] <- g
    }
    if (identical(before, group)) break
  }
  # In the order of the model's parameters.
  order_p <- model$parameters$name
  lapply(unique(group), function(g) {
    members <- nodes[group == g]
    rows <- cr$parameter_1 %in% members
    list(parameters = order_p[order_p %in% members], kind = cr$kind[rows][1L],
         tau = cr$correlation[rows][1L], kinds = unique(cr$kind[rows]),
         taus = unique(cr$correlation[rows]))
  })
}

# What makes the Archimedean groups impossible to draw: list of (where,
# text).
.pex_archimedean_problems <- function(model) {
  cr <- model$correlations
  out <- list()
  groups <- .pex_archimedean_groups(model)
  plain <- cr[!cr$kind %in% .pex_archimedean, , drop = FALSE]
  for (g in groups) {
    where <- paste(g$parameters, collapse = ", ")
    both <- intersect(g$parameters, c(plain$parameter_1, plain$parameter_2))
    text <- if (length(g$kinds) > 1L) {
      paste0("The parameters ", .pex_and(.pex_q(g$parameters)), " are linked by copulas of ",
             "different kinds (", .pex_and(g$kinds), "): a group of parameters linked ",
             "directly or through others takes one Archimedean copula.")
    } else if (length(g$taus) > 1L) {
      paste0("The parameters ", .pex_and(.pex_q(g$parameters)), " share one ", g$kind,
             " copula, which links every pair with the same Kendall's tau: give each of ",
             "their pairs the same value.")
    } else if (length(both) > 0L) {
      paste0(.pex_q(both[1L]), " has a ", g$kind, " copula and also a correlation of kind ",
             "\"normal\" or \"rank\": a parameter takes one kind of dependence.")
    } else if (g$tau < 0 && length(g$parameters) > 2L) {
      paste0("A Frank copula with a negative Kendall's tau links only two parameters; ",
             .pex_and(.pex_q(g$parameters)), " are more.")
    }
    if (!is.null(text)) out[[length(out) + 1L]] <- list(where = where, text = text)
  }
  out
}

# A group's uniforms (samples x parameters, the PSA's own) made those of its
# Archimedean copula with Kendall's tau `tau`.
.pex_archimedean_uniforms <- function(u, kind, tau) {
  n <- nrow(u)
  theta <- .pex_copula_theta(kind, tau)
  if (kind == "frank" && theta < 0) {
    # The bivariate Frank copula's conditional inverse, the second uniform
    # given the first: w a uniform drawn after the PSA's.
    # v = -log(1 + w (e^-theta - 1) / (w + (1 - w) e^(-theta u))) / theta.
    w <- stats::runif(n)
    v <- -log1p(w * expm1(-theta) / (w + (1 - w) * exp(-theta * u[, 1L]))) / theta
    return(cbind(u[, 1L], v))
  }
  e <- -log1p(-u)
  v <- switch(kind,
    # Gamma(1 / theta) frailty.
    clayton = stats::rgamma(n, shape = 1 / theta),
    # Positive stable frailty of index 1 / theta, by Kanter's representation
    # (Chambers, Mallows and Stuck): its Laplace transform is
    # exp(-t^(1 / theta)).
    gumbel = {
      a <- 1 / theta
      if (a >= 1 - 1e-12) rep(1, n) else {
        h <- stats::runif(n, 0, pi)
        w <- stats::rexp(n)
        (sin(a * h) / sin(h)^(1 / a)) * (sin((1 - a) * h) / w)^((1 - a) / a)
      }
    },
    # Logarithmic series frailty with p = 1 - e^-theta, by its distribution
    # function (Kemp 1981).
    frank = {
      p <- -expm1(-theta)
      q <- stats::runif(n)
      out <- integer(n)
      for (i in seq_len(n)) {
        k <- 1L
        prob <- -p / log1p(-p)
        cum <- prob
        while (q[i] > cum && k < 1e6) {
          k <- k + 1L
          prob <- prob * p * (k - 1) / k
          cum <- cum + prob
        }
        out[i] <- k
      }
      out
    })
  x <- e / v
  switch(kind,
         clayton = (1 + x)^(-1 / theta),
         gumbel = exp(-x^(1 / theta)),
         frank = -log1p(exp(-x) * expm1(-theta)) / theta)
}

#' Fit copulas to two variables
#'
#' Fits the Gaussian, t, Clayton, Gumbel and Frank copulas to the dependence
#' of two variables, such as two costs measured on the same patients or two
#' parameters' bootstrap or posterior samples (item 227). Each copula's
#' parameter comes from Kendall's tau of the data (the Gaussian's and t's
#' correlation sin(pi tau / 2), the t's degrees of freedom by the most
#' pseudo-likelihood among 1 to 30), and its pseudo-log-likelihood from the
#' data's ranks; the lowest AIC fits best. The chosen copula goes into a
#' model as a row of its `correlations`: `kind` the copula and `correlation`
#' Kendall's tau for an Archimedean copula, or the correlation with the
#' model's setting `psa_copula = "t"` for the t copula.
#'
#' @param x,y Two numeric vectors of the same length, at least 10 pairs.
#'
#' @return A data frame sorted by AIC: `copula`, `tau` (Kendall's tau of the
#'   data), `parameter` (the correlation, or theta), `df` (the t copula's),
#'   `log_likelihood` and `aic`. A copula that cannot have the data's tau
#'   (Clayton and Gumbel with a negative one) has no row.
#' @references
#' Genest C, Favre AC. Everything you always wanted to know about copula
#' modeling but were afraid to ask. *Journal of Hydrologic Engineering*.
#' 2007;12(4):347-368.
#' @seealso [pex_model()] (its `correlations`), [pex_settings()]
#' @export
#'
#' @examples
#' set.seed(2)
#' z <- matrix(rnorm(400), ncol = 2) %*% chol(matrix(c(1, 0.6, 0.6, 1), 2))
#' pex_fit_copula(exp(z[, 1]), exp(z[, 2]))
pex_fit_copula <- function(x, y) {
  fn <- "pex_fit_copula"
  if (!is.numeric(x) || !is.numeric(y) || length(x) != length(y) || length(x) < 10L ||
      any(!is.finite(x)) || any(!is.finite(y))) {
    stop(fn, "(): 'x' and 'y' must be finite numbers, as many of each, at least 10.",
         call. = FALSE)
  }
  n <- length(x)
  tau <- stats::cor(x, y, method = "kendall")
  if (!is.finite(tau) || abs(tau) >= 1) {
    stop(fn, "(): the data's Kendall's tau is ", format(tau), "; it must be between -1 and 1.",
         call. = FALSE)
  }
  u <- rank(x) / (n + 1)
  v <- rank(y) / (n + 1)
  a <- stats::qnorm(u)
  b <- stats::qnorm(v)
  rho <- sin(pi * tau / 2)
  rows <- list()
  add <- function(copula, parameter, df, ll, k) {
    rows[[length(rows) + 1L]] <<- data.frame(copula = copula, tau = tau, parameter = parameter,
                                             df = df, log_likelihood = ll, aic = -2 * ll + 2 * k)
  }
  gauss <- sum(-0.5 * log(1 - rho^2) - (rho^2 * (a^2 + b^2) - 2 * rho * a * b) /
                 (2 * (1 - rho^2)))
  add("gaussian", rho, NA_real_, gauss, 1)
  t_ll <- function(df) {
    s <- stats::qt(u, df)
    r <- stats::qt(v, df)
    q <- (s^2 + r^2 - 2 * rho * s * r) / (1 - rho^2)
    sum(lgamma((df + 2) / 2) + lgamma(df / 2) - 2 * lgamma((df + 1) / 2) - 0.5 * log(1 - rho^2) -
          (df + 2) / 2 * log1p(q / df) + (df + 1) / 2 * (log1p(s^2 / df) + log1p(r^2 / df)))
  }
  dfs <- 1:30
  lls <- vapply(dfs, t_ll, 0)
  add("t", rho, dfs[which.max(lls)], max(lls), 2)
  if (tau > 0) {
    th <- .pex_copula_theta("clayton", tau)
    add("clayton", th, NA_real_,
        sum(log1p(th) - (th + 1) * (log(u) + log(v)) -
              (2 + 1 / th) * log(u^-th + v^-th - 1)), 1)
    th <- .pex_copula_theta("gumbel", tau)
    lu <- -log(u)
    lv <- -log(v)
    A <- lu^th + lv^th
    add("gumbel", th, NA_real_,
        sum(-A^(1 / th) - log(u) - log(v) + (th - 1) * (log(lu) + log(lv)) +
              (1 / th - 2) * log(A) + log(A^(1 / th) + th - 1)), 1)
  }
  if (tau != 0) {
    th <- .pex_copula_theta("frank", tau)
    em <- expm1(-th)
    add("frank", th, NA_real_,
        sum(log(abs(th * -em)) - th * (u + v) -
              2 * log(abs(-em - expm1(-th * u) * expm1(-th * v)))), 1)
  }
  out <- do.call(rbind, rows)
  out <- out[order(out$aic), , drop = FALSE]
  row.names(out) <- NULL
  out
}
