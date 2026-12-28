# More regressions for the EVPPI (item 148): multivariate adaptive regression
# splines (MARS), Bayesian additive regression trees (BART) and a Gaussian
# random field fitted as an SPDE on a grid after projecting the parameters
# onto two dimensions (the INLA-SPDE approach of Heath, Manolopoulou and Baio,
# 2016). Each returns, as .pex_linear_fit() does, the fitted values of each
# column of `y` (the incremental net benefits) given the parameters `xs`.

# MARS (Friedman 1991) ---------------------------------------------------------------

# Each column of `y` fitted by its own MARS model: hinge functions max(0, x - t)
# and max(0, t - x) added in pairs (interactions of two parameters at most)
# while they reduce the residual sum of squares by more than `thresh` of it,
# then terms removed one at a time, keeping the model of the lowest
# generalized cross-validation, with earth's penalty (3 per knot with
# interactions, 2 without).
.pex_mars_fit <- function(xs, y, degree = 2L, knots = 20L, thresh = 0.001) {
  x <- as.matrix(xs)
  y <- as.matrix(y)
  keep <- apply(x, 2L, stats::sd) > 0
  x <- x[, keep, drop = FALSE]
  if (ncol(x) == 0L) return(matrix(colMeans(y), nrow(y), ncol(y), byrow = TRUE))
  degree <- min(degree, ncol(x))
  out <- y
  for (j in seq_len(ncol(y))) out[, j] <- .pex_mars_one(x, y[, j], degree, knots, thresh)
  out
}

.pex_mars_one <- function(x, y, degree, knots, thresh) {
  n <- nrow(x)
  d <- ncol(x)
  max_terms <- min(200L, max(20L, 2L * d)) + 1L
  penalty <- if (degree > 1L) 3 else 2
  B <- matrix(1, n, 1L)
  vars_of <- list(integer(0))
  tss <- sum((y - mean(y))^2)
  if (tss == 0) return(rep(mean(y), n))
  # The candidate knots of each parameter: its quantiles between the 5th and
  # 95th percentiles.
  cand <- lapply(seq_len(d), function(v) {
    unique(stats::quantile(x[, v], seq(0.05, 0.95, length.out = knots), names = FALSE,
                           type = 1))
  })
  rss <- tss
  while (ncol(B) + 2L <= max_terms) {
    qb <- qr(B)
    Q <- qr.Q(qb)[, seq_len(qb$rank), drop = FALSE]
    r <- y - Q %*% crossprod(Q, y)
    best <- list(gain = 0)
    for (m in seq_len(ncol(B))) {
      if (length(vars_of[[m]]) >= degree) next
      bm <- B[, m]
      on <- bm != 0
      for (v in setdiff(seq_len(d), vars_of[[m]])) {
        t <- cand[[v]]
        t <- t[t > min(x[on, v]) & t < max(x[on, v])]
        if (length(t) == 0L) next
        H1 <- bm * pmax(outer(x[, v], t, `-`), 0)
        H2 <- bm * pmax(outer(-x[, v], -t, `-`), 0)
        H1 <- H1 - Q %*% crossprod(Q, H1)
        H2 <- H2 - Q %*% crossprod(Q, H2)
        a <- colSums(H1 * H1)
        b <- colSums(H1 * H2)
        cc <- colSums(H2 * H2)
        u1 <- colSums(H1 * as.vector(r))
        u2 <- colSums(H2 * as.vector(r))
        det <- a * cc - b^2
        gain <- ifelse(det > 1e-10 * pmax(a * cc, 1e-300), (cc * u1^2 - 2 * b * u1 * u2 +
                                                                a * u2^2) / det,
                       pmax(ifelse(a > 0, u1^2 / a, 0), ifelse(cc > 0, u2^2 / cc, 0)))
        k <- which.max(gain)
        if (length(k) && is.finite(gain[k]) && gain[k] > best$gain) {
          best <- list(gain = gain[k], m = m, v = v, t = t[k])
        }
      }
    }
    if (best$gain <= thresh * rss) break
    bm <- B[, best$m]
    h1 <- bm * pmax(x[, best$v] - best$t, 0)
    h2 <- bm * pmax(best$t - x[, best$v], 0)
    vv <- c(vars_of[[best$m]], best$v)
    for (h in list(h1, h2)) {
      if (any(h != 0)) {
        B <- cbind(B, h)
        vars_of[[length(vars_of) + 1L]] <- vv
      }
    }
    rss <- rss - best$gain
  }
  # Backward: the term whose removal raises the RSS least, each step; the
  # model of the lowest GCV.
  active <- seq_len(ncol(B))
  gcv <- function(rss_now, m) {
    eff <- m + penalty * (m - 1) / 2
    if (eff >= n) Inf else rss_now / (n * (1 - eff / n)^2)
  }
  fit_lm <- function(cols) {
    X <- B[, cols, drop = FALSE]
    q <- qr(X)
    list(q = q, rss = sum(qr.resid(q, y)^2), rank = q$rank)
  }
  current <- fit_lm(active)
  best_set <- active
  best_gcv <- gcv(current$rss, length(active))
  while (length(active) > 1L) {
    X <- B[, active, drop = FALSE]
    xtx <- crossprod(X)
    inv <- tryCatch(chol2inv(chol(xtx)), error = function(e) NULL)
    if (is.null(inv)) {
      drop_j <- length(active)
    } else {
      coef <- inv %*% crossprod(X, y)
      inc <- as.vector(coef)^2 / diag(inv)
      inc[1L] <- Inf
      drop_j <- which.min(inc)
    }
    active <- active[-drop_j]
    current <- fit_lm(active)
    g <- gcv(current$rss, length(active))
    if (g < best_gcv) {
      best_gcv <- g
      best_set <- active
    }
  }
  q <- qr(B[, best_set, drop = FALSE])
  as.vector(qr.fitted(q, y))
}

# BART (Chipman, George and McCulloch 2010) ------------------------------------------

# Each column of `y` fitted by the posterior mean of a sum of `trees` trees,
# with BART's priors: a node at depth d splits with probability 0.95 (1 +
# d)^-2, leaf values normal with standard deviation 0.5 / (2 sqrt(trees)) on
# the scale of y squeezed to -0.5 to 0.5, and the residual variance a scaled
# inverse chi-squared of 3 degrees of freedom putting 90% below a linear
# regression's. Trees grow and are pruned by Metropolis-Hastings steps;
# `burn` draws are left out and `draws` kept.
.pex_bart_fit <- function(xs, y, trees = 50L, burn = 250L, draws = 500L, max_n = 3000L) {
  # The first `max_n` samples, as for a Gaussian process (the EVPPI then
  # comes from them).
  rows <- seq_len(min(nrow(as.matrix(y)), max_n))
  x <- as.matrix(xs)[rows, , drop = FALSE]
  y <- as.matrix(y)[rows, , drop = FALSE]
  keep <- apply(x, 2L, stats::sd) > 0
  x <- x[, keep, drop = FALSE]
  if (ncol(x) == 0L) return(matrix(colMeans(y), nrow(y), ncol(y), byrow = TRUE))
  # Cutpoints: up to 100 quantiles of each parameter.
  cuts <- lapply(seq_len(ncol(x)), function(v) {
    u <- unique(stats::quantile(x[, v], seq(0, 1, length.out = 101L), names = FALSE,
                                type = 1))
    u[-length(u)]
  })
  out <- y
  for (j in seq_len(ncol(y))) out[, j] <- .pex_bart_one(x, y[, j], cuts, trees, burn, draws)
  out
}

.pex_bart_one <- function(x, y, cuts, m, burn, draws) {
  n <- nrow(x)
  lo <- min(y)
  hi <- max(y)
  if (hi - lo <= 0) return(rep(mean(y), n))
  ys <- (y - lo) / (hi - lo) - 0.5
  alpha <- 0.95
  beta <- 2
  sig_mu <- 0.5 / (2 * sqrt(m))
  nu <- 3
  sig_hat <- sqrt(sum(stats::lm.fit(cbind(1, x), ys)$residuals^2) / max(n - ncol(x) - 1, 1))
  sig_hat <- max(sig_hat, 1e-6)
  lambda <- sig_hat^2 * stats::qchisq(0.1, nu) / nu
  sigma2 <- sig_hat^2
  p_split <- function(depth) alpha * (1 + depth)^(-beta)
  # A tree: per node its parent, variable, cut, children, depth and leaf value;
  # `leaf` gives each sample's terminal node.
  new_tree <- function() {
    list(parent = 0L, var = 0L, cut = 0, left = 0L, right = 0L, depth = 0L, mu = 0,
         terminal = TRUE, leaf = rep(1L, n))
  }
  forest <- replicate(m, new_tree(), simplify = FALSE)
  fits <- matrix(0, n, m)
  total <- rowSums(fits)
  log_lik_node <- function(s, k) {
    # Marginal log likelihood of a leaf's residuals, its mean integrated out
    # (terms that cancel in the ratios left out).
    v <- sigma2 + k * sig_mu^2
    -0.5 * log(v / sigma2) + sig_mu^2 * s^2 / (2 * sigma2 * v)
  }
  kept <- numeric(n)
  for (it in seq_len(burn + draws)) {
    for (t in seq_len(m)) {
      tr <- forest[[t]]
      r <- ys - (total - fits[, t])
      leaves <- which(tr$terminal & tr$parent >= 0L)
      internal <- which(!tr$terminal & tr$parent >= 0L & tr$left > 0L)
      can_prune <- internal[tr$terminal[tr$left[internal]] & tr$terminal[tr$right[internal]]]
      grow <- length(can_prune) == 0L || stats::runif(1L) < 0.5
      if (grow) {
        nd <- if (length(leaves) == 1L) leaves else sample(leaves, 1L)
        idx <- which(tr$leaf == nd)
        vars_ok <- which(vapply(seq_len(ncol(x)), function(v) {
          length(idx) >= 2L && any(cuts[[v]] >= min(x[idx, v]) & cuts[[v]] < max(x[idx, v]))
        }, logical(1)))
        if (length(vars_ok) > 0L) {
          v <- if (length(vars_ok) == 1L) vars_ok else sample(vars_ok, 1L)
          cs <- cuts[[v]][cuts[[v]] >= min(x[idx, v]) & cuts[[v]] < max(x[idx, v])]
          cp <- if (length(cs) == 1L) cs else sample(cs, 1L)
          goes_left <- x[idx, v] <= cp
          nl <- sum(goes_left)
          nr <- length(idx) - nl
          if (nl > 0L && nr > 0L) {
            sl <- sum(r[idx[goes_left]])
            sr <- sum(r[idx[!goes_left]])
            d <- tr$depth[nd]
            lr <- log_lik_node(sl, nl) + log_lik_node(sr, nr) - log_lik_node(sl + sr,
                                                                              length(idx))
            prior <- log(p_split(d)) + 2 * log(1 - p_split(d + 1)) - log(1 - p_split(d))
            # Proposal: grow one of b leaves (with its rule's chances, which
            # cancel with the prior's), reverse by pruning one of w nodes.
            b <- length(leaves)
            w_after <- length(can_prune) + 1L - (tr$parent[nd] > 0L &&
                                                   tr$parent[nd] %in% can_prune)
            p_g <- if (length(can_prune) == 0L) 1 else 0.5
            ratio <- lr + prior + log(0.5 / p_g) + log(b / max(w_after, 1L))
            if (log(stats::runif(1L)) < ratio) {
              k <- length(tr$parent)
              tr$parent <- c(tr$parent, nd, nd)
              tr$var <- c(tr$var, 0L, 0L)
              tr$cut <- c(tr$cut, 0, 0)
              tr$left <- c(tr$left, 0L, 0L)
              tr$right <- c(tr$right, 0L, 0L)
              tr$depth <- c(tr$depth, d + 1L, d + 1L)
              tr$mu <- c(tr$mu, 0, 0)
              tr$terminal <- c(tr$terminal, TRUE, TRUE)
              tr$var[nd] <- v
              tr$cut[nd] <- cp
              tr$left[nd] <- k + 1L
              tr$right[nd] <- k + 2L
              tr$terminal[nd] <- FALSE
              tr$leaf[idx[goes_left]] <- k + 1L
              tr$leaf[idx[!goes_left]] <- k + 2L
            }
          }
        }
      } else {
        nd <- if (length(can_prune) == 1L) can_prune else sample(can_prune, 1L)
        l <- tr$left[nd]
        rgt <- tr$right[nd]
        il <- which(tr$leaf == l)
        ir <- which(tr$leaf == rgt)
        sl <- sum(r[il])
        sr <- sum(r[ir])
        d <- tr$depth[nd]
        lr <- log_lik_node(sl + sr, length(il) + length(ir)) - log_lik_node(sl, length(il)) -
          log_lik_node(sr, length(ir))
        prior <- log(1 - p_split(d)) - log(p_split(d)) - 2 * log(1 - p_split(d + 1))
        b_after <- length(leaves) - 1L
        p_g_after <- if (length(can_prune) == 1L && tr$parent[nd] == 0L) 1 else 0.5
        ratio <- lr + prior + log(p_g_after / 0.5) + log(length(can_prune) / max(b_after, 1L))
        if (log(stats::runif(1L)) < ratio) {
          tr$terminal[nd] <- TRUE
          tr$leaf[c(il, ir)] <- nd
          tr$terminal[c(l, rgt)] <- FALSE
          tr$parent[c(l, rgt)] <- -1L
        }
      }
      # The leaves' values given the residuals.
      leaves <- which(tr$terminal & tr$parent >= 0L)
      s <- rowsum(r, factor(tr$leaf, leaves), reorder = TRUE)
      k <- tabulate(match(tr$leaf, leaves), length(leaves))
      prec <- 1 / sig_mu^2 + k / sigma2
      tr$mu[leaves] <- stats::rnorm(length(leaves), (as.vector(s) / sigma2) / prec,
                                    sqrt(1 / prec))
      new_fit <- tr$mu[tr$leaf]
      total <- total - fits[, t] + new_fit
      fits[, t] <- new_fit
      forest[[t]] <- tr
    }
    res <- ys - total
    sigma2 <- (nu * lambda + sum(res^2)) / stats::rchisq(1L, nu + n)
    if (it > burn) kept <- kept + total
  }
  (kept / draws + 0.5) * (hi - lo) + lo
}

# INLA-SPDE approach (Heath, Manolopoulou and Baio 2016) -------------------------------

# Each column of `y` fitted by a Gaussian random field of Matern smoothness
# (alpha = 2) over the parameters, projected first onto the two directions
# that best predict it (principal fitted components) when there are more than
# two. The field is the SPDE's on a regular grid of `grid` x `grid` points
# around the projected samples, its values at a sample interpolated from the
# four grid points around it; its range, variance and the residual variance
# are those of the highest marginal likelihood, and the fitted values are the
# posterior means given them. INLA integrates over these hyperparameters;
# here they are fixed at their best values, which for a normal likelihood
# changes the posterior means little.
.pex_spde_fit <- function(xs, y, grid = 20L) {
  x <- as.matrix(xs)
  y <- as.matrix(y)
  keep <- apply(x, 2L, stats::sd) > 0
  x <- x[, keep, drop = FALSE]
  if (ncol(x) == 0L) return(matrix(colMeans(y), nrow(y), ncol(y), byrow = TRUE))
  out <- y
  for (j in seq_len(ncol(y))) {
    s <- if (ncol(x) <= 2L) x else .pex_pfc_project(x, y[, j])
    out[, j] <- .pex_spde_one(s, y[, j], grid)
  }
  out
}

# The samples projected onto the two directions of principal fitted components
# (Cook 2007): the parameters, standardized, regressed on a cubic in the
# response; the directions are the leading eigenvectors of the fitted
# covariance, whitened.
.pex_pfc_project <- function(x, y) {
  z <- scale(x)
  yc <- as.vector(scale(y))
  f <- scale(cbind(yc, yc^2, yc^3), scale = FALSE)
  fit <- f %*% qr.solve(crossprod(f) + diag(1e-10, 3L), crossprod(f, z))
  sig <- crossprod(z) / nrow(z)
  e <- eigen(sig, symmetric = TRUE)
  w <- e$vectors %*% diag(1 / sqrt(pmax(e$values, 1e-10)), length(e$values)) %*% t(e$vectors)
  sfit <- w %*% (crossprod(fit) / nrow(z)) %*% w
  dirs <- w %*% eigen(sfit, symmetric = TRUE)$vectors[, 1:2, drop = FALSE]
  z %*% dirs
}

.pex_spde_one <- function(s, y, grid) {
  s <- scale(as.matrix(s))
  s[!is.finite(s)] <- 0
  n <- nrow(s)
  dims <- ncol(s)
  # A grid of `grid` x `grid` points in two dimensions, 100 in one.
  g <- if (dims == 1L) 100L else grid
  axes <- lapply(seq_len(dims), function(k) {
    r <- range(s[, k])
    pad <- 0.1 * max(diff(r), 1e-6)
    seq(r[1L] - pad, r[2L] + pad, length.out = g)
  })
  h <- vapply(axes, \(a) a[2L] - a[1L], numeric(1))
  # The Laplacian of each axis (Neumann boundaries), and of the grid, its
  # points numbered with the first axis changing fastest.
  lap1 <- function(hh) {
    L <- matrix(0, g, g)
    i <- seq_len(g - 1L)
    L[cbind(i, i + 1L)] <- L[cbind(i + 1L, i)] <- -1 / hh^2
    diag(L) <- -rowSums(L)
    L
  }
  L <- if (dims == 1L) lap1(h[1L]) else kronecker(diag(g), lap1(h[1L])) +
    kronecker(lap1(h[2L]), diag(g))
  N <- nrow(L)
  # Linear (one dimension) or bilinear (two) interpolation of each sample.
  pos <- lapply(seq_len(dims), function(k) {
    i <- pmin(pmax(findInterval(s[, k], axes[[k]], all.inside = TRUE), 1L), g - 1L)
    list(i = i, f = (s[, k] - axes[[k]][i]) / h[k])
  })
  A <- matrix(0, n, N)
  rows <- seq_len(n)
  if (dims == 1L) {
    A[cbind(rows, pos[[1L]]$i)] <- 1 - pos[[1L]]$f
    A[cbind(rows, pos[[1L]]$i + 1L)] <- pos[[1L]]$f
  } else {
    ix <- pos[[1L]]$i
    iy <- pos[[2L]]$i
    fx <- pos[[1L]]$f
    fy <- pos[[2L]]$f
    node <- function(i, j) (j - 1L) * g + i
    A[cbind(rows, node(ix, iy))] <- (1 - fx) * (1 - fy)
    A[cbind(rows, node(ix + 1L, iy))] <- fx * (1 - fy)
    A[cbind(rows, node(ix, iy + 1L))] <- (1 - fx) * fy
    A[cbind(rows, node(ix + 1L, iy + 1L))] <- fx * fy
  }
  area <- prod(h)
  LL <- crossprod(L) * area
  ybar <- mean(y)
  yc <- y - ybar
  AtA <- crossprod(A)
  Aty <- crossprod(A, yc)
  yty <- sum(yc^2)
  vy <- max(stats::var(y), 1e-12)
  # Matern precision with alpha = 2: tau^2 (kappa^4 C + 2 kappa^2 G + G C^-1 G),
  # with C the lumped mass (area per point) and G the stiffness (L x area).
  prec <- function(kappa, tau) {
    tau^2 * (kappa^4 * area * diag(N) + 2 * kappa^2 * L * area + LL)
  }
  nll <- function(th) {
    s2 <- exp(2 * th[3L])
    Q <- prec(exp(th[1L]), exp(th[2L]))
    cq <- tryCatch(chol(Q), error = function(e) NULL)
    cp <- tryCatch(chol(Q + AtA / s2), error = function(e) NULL)
    if (is.null(cq) || is.null(cp)) return(1e100)
    b <- Aty / s2
    mu <- backsolve(cp, forwardsolve(t(cp), b))
    0.5 * (2 * sum(log(diag(cp))) - 2 * sum(log(diag(cq))) + n * log(s2) +
             yty / s2 - sum(b * mu))
  }
  # Starts: a range of half the grid's width, the field's variance that of
  # the response (1 / (4 pi kappa^2 tau^2) in two dimensions, 1 / (4 kappa^3
  # tau^2) in one) and a residual standard deviation of half the response's.
  range0 <- 0.5 * max(vapply(axes, \(a) diff(range(a)), numeric(1)))
  kappa0 <- sqrt(8) / range0
  tau0 <- if (dims == 1L) 1 / sqrt(4 * kappa0^3 * vy) else 1 / sqrt(4 * pi * kappa0^2 * vy)
  opt <- stats::optim(c(log(kappa0), log(tau0), log(sqrt(vy) / 2)), nll, method = "Nelder-Mead",
                      control = list(maxit = 150L, reltol = 1e-6))
  th <- opt$par
  s2 <- exp(2 * th[3L])
  cp <- chol(prec(exp(th[1L]), exp(th[2L])) + AtA / s2)
  mu <- backsolve(cp, forwardsolve(t(cp), Aty / s2))
  as.vector(A %*% mu) + ybar
}

# The regressions behind the EVPPI and EVSI: GAM, tensor and Gaussian process fits ---

# The "cr" basis of mgcv (Wood 2017, section 5.3.1) for x, with K knots at
# evenly spaced distinct values of x (x has at least K): the n x K basis X
# and the K x K penalty S, the integral of the squared second derivative.
# Knots more than a million times closer together than others (a parameter
# spread over many orders of magnitude) leave too few accurate digits: the
# basis is then built on the ranks of x, whose knots are evenly spread.
.pex_cr_basis <- function(x, K) {
  ux <- sort(unique(x))
  knot_at <- unique(round(seq(1, length(ux), length.out = K)))
  v <- x
  knots <- ux[knot_at]
  if (max(diff(knots)) > 1e6 * min(diff(knots))) {
    v <- rank(x)
    knots <- sort(unique(v))[knot_at]
  }
  # The spline is built on v scaled to [0, 1]; each knot is a value of v, so
  # its row of the basis is a row of the identity and the basis has full rank.
  vs <- (v - knots[1L]) / (knots[K] - knots[1L])
  ks <- (knots - knots[1L]) / (knots[K] - knots[1L])
  h <- diff(ks)
  # A natural cubic spline is set by its values beta at the knots: its second
  # derivatives there are F2 beta, and the integral of its squared second
  # derivative is beta' S beta. Between knots j and j + 1, with weights a and
  # b = 1 - a, it is a beta_j + b beta_j+1 plus the second-derivative terms.
  D <- matrix(0, K - 2L, K)
  B <- matrix(0, K - 2L, K - 2L)
  for (i in seq_len(K - 2L)) {
    D[i, i:(i + 2L)] <- c(1 / h[i], -1 / h[i] - 1 / h[i + 1L], 1 / h[i + 1L])
    B[i, i] <- (h[i] + h[i + 1L]) / 3
    if (i > 1L) B[i, i - 1L] <- B[i - 1L, i] <- h[i] / 6
  }
  BD <- solve(B, D)
  F2 <- rbind(0, BD, 0)
  j <- findInterval(vs, ks, rightmost.closed = TRUE, all.inside = TRUE)
  a <- (ks[j + 1L] - vs) / h[j]
  b <- 1 - a
  id <- diag(K)
  X <- a * id[j, ] + b * id[j + 1L, ] + (a^3 - a) * h[j]^2 / 6 * F2[j, ] +
    (b^3 - b) * h[j]^2 / 6 * F2[j + 1L, ]
  list(X = X, S = crossprod(D, BD))
}

# Expected value of each column of the matrix y given x: a penalized cubic
# regression spline, the "cr" smooth of mgcv (Wood 2017, section 5.3.1), with
# 10 knots at evenly spaced distinct values of x and one basis for all
# columns, or the straight line, whichever has the lower generalized
# cross-validation (GCV) score. The score has a factor of 1.4 on the degrees
# of freedom so the fit does not follow noise, and it also chooses each
# column's penalty, from none to large. With fewer than four distinct values
# of x, the mean of y at each value.
#
# With `posterior = TRUE`, the fit has the attribute "posterior": for each
# column of y, a list of blocks list(rows, X, L), rows NULL for all rows, such
# that X L z, z standard normal, is a draw from the posterior of the fitted
# values less the fit (.pex_voi_se()): L L' is the covariance of the
# coefficients, mgcv's vcov() for the fit's penalty, with the residual
# variance RSS / (n - effective degrees of freedom), or `sigma2` (one per
# column) if given. The attribute "residual" then has each column's RSS and
# residual degrees of freedom (rows "rss" and "df"), for a variance pooled
# over several fits.
.pex_smooth_fit <- function(x, y, posterior = FALSE, sigma2 = NULL) {
  gamma <- 1.4
  n <- nrow(y)
  ux <- sort(unique(x))
  if (length(ux) < 4L) {
    fit <- y
    for (d in seq_len(ncol(y))) fit[, d] <- stats::ave(y[, d], x)
    if (posterior) {
      # The means are independent, each with the residual variance over its
      # number of samples; with as many values as samples, the variance is
      # unknown (NaN).
      group <- match(x, ux)
      indicators <- outer(group, seq_along(ux), "==") * 1
      size <- tabulate(group, length(ux))
      residual <- rbind(rss = colSums((y - fit)^2), df = n - length(ux))
      s2 <- unname(sigma2 %||% (residual["rss", ] / residual["df", ]))
      attr(fit, "posterior") <- lapply(s2, function(v) {
        list(list(rows = NULL, X = indicators, L = diag(sqrt(v / size), length(ux))))
      })
      attr(fit, "residual") <- residual
    }
    return(fit)
  }
  K <- min(10L, length(ux))
  basis <- .pex_cr_basis(x, K)
  X <- basis$X
  S <- basis$S
  # With X'X = R'R (X'X is at least the identity, so R is accurate) and
  # R'^-1 S R^-1 = U diag(ev) U', the coefficients for penalty lambda are
  # R^-1 U diag(1 / (1 + lambda ev)) z, with z = U'R'^-1 X'y. The two smallest
  # eigenvalues are 0 (the straight lines, which the penalty leaves alone);
  # rounding can make others 0 too, which then stay unpenalized.
  Ri <- backsolve(chol(crossprod(X)), diag(K))
  eg <- eigen(crossprod(Ri, S %*% Ri), symmetric = TRUE)
  ev <- c(pmax(eg$values[seq_len(K - 2L)], 0), 0, 0)
  RiU <- Ri %*% eg$vectors
  z <- crossprod(RiU, crossprod(X, y))
  rss_unpenalized <- colSums((y - X %*% (RiU %*% z))^2)
  lambda <- c(0, 10^seq(log10(1e-3 / max(ev)), log10(1e3 / min(ev[ev > 0])), by = 0.001))
  shrink <- 1 / (1 + outer(lambda, ev))
  edf <- rowSums(shrink)
  rss <- (1 - shrink)^2 %*% z^2 + rep(rss_unpenalized, each = length(lambda))
  gcv <- n * rss / (n - gamma * edf)^2
  gcv[n - gamma * edf <= 0, ] <- Inf
  best <- apply(gcv, 2L, which.min)
  fit <- X %*% (RiU %*% (t(shrink[best, , drop = FALSE]) * z))
  # The straight line is the spline's limit for a large penalty; fitting it
  # directly makes it exact, also when the spline is built on the ranks.
  xc <- x - mean(x)
  line <- rep(colMeans(y), each = n) + outer(xc, drop(crossprod(xc, y)) / sum(xc^2))
  rss_line <- colSums((y - line)^2)
  use_line <- n * rss_line / (n - gamma * 2)^2 <= gcv[cbind(best, seq_along(best))]
  fit[, use_line] <- line[, use_line]
  if (posterior) {
    # The line's intercept (the mean) and slope are independent. The spline's
    # coefficients for penalty lambda have covariance sigma^2 (X'X + lambda
    # S)^-1 = sigma^2 R^-1 U diag(1 / (1 + lambda ev)) U' R'^-1.
    line_x <- cbind(1, xc)
    residual <- rbind(rss = ifelse(use_line, rss_line, rss[cbind(best, seq_along(best))]),
                      df = ifelse(use_line, n - 2, n - edf[best]))
    s2 <- unname(sigma2 %||% (residual["rss", ] / residual["df", ]))
    attr(fit, "posterior") <- lapply(seq_len(ncol(y)), function(d) {
      if (use_line[d]) {
        list(list(rows = NULL, X = line_x, L = diag(sqrt(s2[d] / c(n, sum(xc^2))))))
      } else {
        list(list(rows = NULL, X = X, L = RiU * rep(sqrt(s2[d] * shrink[best[d], ]), each = K)))
      }
    })
    attr(fit, "residual") <- residual
  }
  fit
}

# Knots per parameter of the regression of a group, as in the voi package:
# mgcv's five for two or three parameters, four for four.
.pex_group_knots <- function(d) ifelse(d >= 4, 4L, 5L)

# PSA samples a group of d parameters needs: twice the number of
# coefficients of its regression (50, 250 and 512), and 512 for a Gaussian
# process of five or more, as a larger group never needs fewer.
.pex_group_samples <- function(d) {
  d <- pmin(d, 4)
  2 * .pex_group_knots(d)^d
}

# Expected value of each column of the matrix y given the two to four
# columns of xs (a group of parameters): the tensor product of the
# parameters' cubic regression splines, mgcv's te(..., bs = "cr"), with one
# penalty per parameter. The product is constrained to have mean 0, so it is
# orthogonal to the intercept, which is the mean of y. The penalties are
# chosen for each column of y by GCV with the factor 1.4 of .pex_smooth_fit(),
# between 1e-5 and 1e7 times the mean diagonal of X'X. At the upper end the
# fit is the penalties' limit, the products of straight lines in each
# parameter, to a negligible difference; past it, rounding in the penalties
# (about 1e-16 of their size) would start to penalize those products too.
# Smaller penalties would make M too close to singular to factorize where the
# samples barely determine some coefficients, as in the corners of the
# parameters' range. With `posterior = TRUE`, the attribute "posterior" is as
# in .pex_smooth_fit(), with two blocks per column: the intercept and the
# product, whose coefficients are independent as the product is centered.
.pex_tensor_fit <- function(xs, y, posterior = FALSE) {
  gamma <- 1.4
  n <- nrow(y)
  d <- ncol(xs)
  k <- .pex_group_knots(d)
  X <- matrix(1, n, 1L)
  S <- list()
  for (j in seq_len(d)) {
    m <- .pex_cr_basis(xs[, j], k)
    # Each parameter's penalty is scaled to a largest eigenvalue of 1, as in
    # mgcv. Row by row, X becomes the Kronecker product of X and the new basis,
    # so the index of an earlier parameter changes slowest, as does the first
    # factor's in kronecker().
    Sj <- m$S / max(eigen(m$S, symmetric = TRUE, only.values = TRUE)$values)
    p <- ncol(X)
    X <- X[, rep(seq_len(p), each = k), drop = FALSE] * m$X[, rep(seq_len(k), p), drop = FALSE]
    S <- c(lapply(S, \(s) s %x% diag(k)), list(diag(p) %x% Sj))
  }
  # The columns of X Z sum to 0: Z spans the directions orthogonal to the
  # column sums of X.
  Z <- qr.Q(qr(colSums(X)), complete = TRUE)[, -1L, drop = FALSE]
  X <- X %*% Z
  S <- lapply(S, \(s) crossprod(Z, s %*% Z))
  mu <- colMeans(y)
  yc <- y - rep(mu, each = n)
  G <- crossprod(X)
  Xy <- crossprod(X, yc)
  scale <- mean(diag(G))
  lower <- log(1e-5 * scale)
  upper <- log(1e7 * scale)
  penalized <- function(rho) {
    M <- G
    for (j in seq_len(d)) M <- M + exp(rho[j]) * S[[j]]
    M
  }
  # Larger penalties only add to M, so if M is positive definite at the lower
  # bound, it is at every penalty searched.
  if (inherits(try(chol(penalized(rep(lower, d))), silent = TRUE), "try-error")) {
    stop("its parameters are too closely related in the PSA samples", call. = FALSE)
  }
  coefficients <- function(R, col) {
    backsolve(R, forwardsolve(R, Xy[, col], upper.tri = TRUE, transpose = TRUE))
  }
  score <- function(rho, col) {
    R <- chol(penalized(rho))
    edf <- 1 + sum(chol2inv(R) * G)
    rss <- sum((yc[, col] - X %*% coefficients(R, col))^2)
    n * rss / (n - gamma * edf)^2
  }
  # The search, on the logs of the penalties: the best common penalty on a
  # grid, then L-BFGS-B. The GCV score often has several local minima, so each
  # penalty alone is then tried over the grid, and L-BFGS-B starts again from
  # any better point, until no penalty alone improves the score.
  grid <- seq(lower, upper, length.out = 13L)
  fit <- matrix(mu, n, ncol(y), byrow = TRUE)
  blocks <- vector("list", ncol(y))
  ones <- matrix(1, n, 1L)
  for (col in seq_len(ncol(y))) {
    f <- function(rho) score(rho, col)
    common <- vapply(grid, \(r) f(rep(r, d)), numeric(1))
    rho <- rep(grid[which.min(common)], d)
    repeat {
      opt <- stats::optim(rho, f, method = "L-BFGS-B", lower = lower, upper = upper)
      rho <- opt$par
      best <- opt$value
      moved <- FALSE
      for (j in seq_len(d)) {
        trial <- vapply(grid, \(r) f(replace(rho, j, r)), numeric(1))
        if (min(trial) < best * (1 - 1e-9)) {
          rho[j] <- grid[which.min(trial)]
          best <- min(trial)
          moved <- TRUE
        }
      }
      if (!moved) break
    }
    R <- chol(penalized(rho))
    product <- X %*% coefficients(R, col)
    fit[, col] <- fit[, col] + product
    if (posterior) {
      # The residual variance over n less the effective degrees of freedom,
      # those of the intercept and of the product; the product's coefficients
      # have covariance sigma^2 M^-1 = sigma^2 R^-1 R'^-1.
      s2 <- sum((yc[, col] - product)^2) / (n - 1 - sum(chol2inv(R) * G))
      blocks[[col]] <- list(list(rows = NULL, X = ones, L = matrix(sqrt(s2 / n))),
                            list(rows = NULL, X = X,
                                 L = sqrt(s2) * backsolve(R, diag(ncol(X)))))
    }
  }
  if (posterior) attr(fit, "posterior") <- blocks
  fit
}

# Standard error of a value of information (EVPPI or EVSI) estimated from
# `fit`, the fitted incremental net benefits of each strategy but the
# comparator, as voi's se = TRUE: the standard deviation of the values of
# `draws` draws of the fitted values from their posterior, the blocks of
# .pex_smooth_fit() and .pex_tensor_fit() for each column. Each value is the
# mean of the largest fitted value (the comparator's being 0) minus the
# largest mean, which only rounding could take below 0; as in voi, it is not
# floored at 0. NA when a residual variance is unknown.
.pex_voi_se <- function(fit, posterior, draws = 1000L) {
  blocks <- unlist(posterior, recursive = FALSE)
  if (!all(vapply(blocks, \(b) all(is.finite(b$L)), logical(1)))) return(NA_real_)
  n <- nrow(fit)
  k <- ncol(fit)
  # The normals of every column and block first, in order, so that they do
  # not depend on the chunks: L z for each, ncol(L) x draws.
  lz <- lapply(posterior, function(column) {
    lapply(column, \(b) b$L %*% matrix(stats::rnorm(ncol(b$L) * draws), ncol(b$L)))
  })
  # A million fitted values at a time, of which a few matrices are kept at
  # once: about 40 MB.
  chunk <- max(1L, min(draws, floor(1e6 / n)))
  values <- numeric(draws)
  for (first in seq(1L, draws, by = chunk)) {
    idx <- first:min(draws, first + chunk - 1L)
    best <- matrix(0, n, length(idx))
    means <- matrix(0, k + 1L, length(idx))
    for (j in seq_len(k)) {
      g <- matrix(fit[, j], n, length(idx))
      for (b in seq_along(posterior[[j]])) {
        rows <- posterior[[j]][[b]]$rows
        add <- posterior[[j]][[b]]$X %*% lz[[j]][[b]][, idx, drop = FALSE]
        if (is.null(rows)) g <- g + add else g[rows, ] <- g[rows, ] + add
      }
      best <- pmax(best, g)
      means[j + 1L, ] <- colMeans(g)
    }
    values[idx] <- colMeans(best) - apply(means, 2L, max)
  }
  stats::sd(values)
}

# Expected value of each column of the matrix y given the five or more
# columns of xs (a group of parameters), by Gaussian process regression
# (Strong, Oakley and Brennan 2014) as in voi's gp(): on the first max_n
# samples, each parameter rescaled to 0 to 1 over them, with the
# hyperparameters of each column of y from its first min(30 x parameters,
# 250) samples.
.pex_gp_fit <- function(xs, y, max_n = 5000L) {
  n <- min(nrow(xs), max_n)
  x <- xs[seq_len(n), , drop = FALSE]
  # A parameter constant over these samples changes nothing (as a fixed one)
  # and has no range to rescale by.
  x <- x[, apply(x, 2L, \(v) any(v != v[1L])), drop = FALSE]
  if (ncol(x) == 0L) {
    stop("its parameters take a single value over the first ", n, " samples",
         call. = FALSE)
  }
  # From 111 parameters voi's prior, a product of densities, is 0 even at
  # the starting point.
  if (ncol(x) > 100L) {
    stop("a Gaussian process is fitted for up to 100 parameters; this group has ",
         ncol(x), call. = FALSE)
  }
  lo <- apply(x, 2L, min)
  x <- sweep(sweep(x, 2L, lo), 2L, apply(x, 2L, max) - lo, "/")
  y <- y[seq_len(n), , drop = FALSE]
  d <- ncol(x)
  first <- seq_len(min(30L * d, 250L, n))
  for (j in seq_len(ncol(y))) {
    hyper <- .pex_gp_hyper(x[first, , drop = FALSE], y[first, j])
    y[, j] <- .pex_gp_fitted(x, y[, j], hyper[seq_len(d)], hyper[d + 1L])
  }
  y
}

# Correlation lengths and nugget of a Gaussian process of the vector y on
# the rows of x, at their posterior mode, as voi's estimate.hyperparameters():
# Nelder-Mead from log values of 0, started again from its last solution
# until they move less than 0.05 in total, which voi repeats without a limit.
.pex_gp_hyper <- function(x, y) {
  d <- ncol(x)
  sq <- lapply(seq_len(d), \(k) outer(x[, k], x[, k], "-")^2)
  H <- cbind(1, x)
  theta <- numeric(d + 1L)
  for (run in 1:50) {
    new <- stats::optim(theta, .pex_gp_log_post, sq = sq, y = y, H = H,
                        method = "Nelder-Mead",
                        control = list(fnscale = -1, maxit = 10000L))$par
    settled <- sum(abs(new - theta)) < 0.05
    theta <- new
    if (settled) return(exp(theta))
  }
  stop("the hyperparameters of its Gaussian process did not settle in 50 runs of ",
       "the optimizer", call. = FALSE)
}

# Log posterior density of theta, the logs of the correlation lengths delta
# and of the nugget nu, given the vector y at the rows of H = (1, x), whose
# squared differences are the list sq, one matrix per parameter: voi's
# post.density(). The correlation of two rows is exp(-sum_k ((x_k - x'_k) /
# delta_k)^2); beta (flat prior) and sigma^2 (inverse gamma(0.001, 0.001))
# are integrated out, with a ridge of 1e-7 on H' S^-1 H; log delta_k ~
# N(0, 10^5) and nu ~ inverse gamma(0.001, 1). The prior is the product of
# the densities, as in voi, so it underflows to 0 for a small nugget (below
# 1/712 for five parameters, 1/410 for 50): the mode never has such a
# nugget, which keeps S well conditioned. A correlation matrix that cannot
# be factored gives -Inf too.
.pex_gp_log_post <- function(theta, sq, y, H) {
  d <- length(sq)
  delta <- exp(theta[seq_len(d)])
  nu <- exp(theta[d + 1L])
  D <- sq[[1L]] / delta[1L]^2
  for (k in seq_len(d)[-1L]) D <- D + sq[[k]] / delta[k]^2
  S <- exp(-D)
  diag(S) <- diag(S) + nu
  R <- tryCatch(chol(S), error = \(e) NULL)
  if (is.null(R)) return(-Inf)
  z <- backsolve(R, y, transpose = TRUE)
  h <- backsolve(R, H, transpose = TRUE)
  M <- crossprod(h) + 1e-7 * diag(ncol(H))
  hz <- crossprod(h, z)
  rss <- sum(z^2) - sum(hz * solve(M, hz))
  prior <- prod(stats::dnorm(theta[seq_len(d)], 0, sqrt(1e5))) *
    (1 / gamma(0.001) * nu^-1.001 * exp(-1 / nu))
  -sum(log(diag(R))) - sum(log(diag(chol(M)))) -
    (nrow(H) - ncol(H) + 0.002) / 2 * log(rss / 2 + 0.001) + log(prior)
}

# Fitted values of the vector y given the rows of x, for correlation lengths
# delta and nugget nu: the posterior mean H beta + A S^-1 (y - H beta), with
# A the correlations, S = A + nu I, H = (1, x) and beta = (H' S^-1 H +
# 1e-7 I)^-1 H' S^-1 y, written y - nu S^-1 (y - H beta) as A = S - nu I. S
# is built a column at a time and solved with its Cholesky factor, so at
# most two n x n matrices are held at once (400 MB for 5,000 samples).
.pex_gp_fitted <- function(x, y, delta, nu) {
  n <- nrow(x)
  xt <- t(x)
  S <- matrix(0, n, n)
  for (j in seq_len(n)) {
    s <- exp(-colSums(((xt - xt[, j]) / delta)^2))
    s[j] <- s[j] + nu
    S[, j] <- s
  }
  R <- chol(S)
  rm(S)
  H <- cbind(1, x)
  z <- backsolve(R, y, transpose = TRUE)
  h <- backsolve(R, H, transpose = TRUE)
  beta <- solve(crossprod(h) + 1e-7 * diag(ncol(H)), crossprod(h, z))
  r <- y - H %*% beta
  c(y - nu * backsolve(R, backsolve(R, r, transpose = TRUE)))
}
