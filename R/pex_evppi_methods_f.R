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
