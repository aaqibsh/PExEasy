# Shared builders for PEx Easy tests

pex_test_two_state <- function(p = "0.1", cost = "100", utility = "0.8",
                               entry = NULL, ...) {
  pex_model(
    name = "Two-state",
    settings = pex_settings(...),
    states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
                        dead = c(FALSE, TRUE)),
    strategies = "Base",
    transitions = data.frame(strategy = NA, from = c("Alive", "Alive", "Dead"),
                             to = c("Alive", "Dead", "Dead"),
                             expression = c("C", p, "1")),
    state_values = data.frame(strategy = NA, state = "Alive",
                              value = c("utility", "cost"),
                              expression = c(utility, cost)),
    entry_values = entry
  )
}

pex_test_three_state <- function() {
  pex_model(
    name = "Three-state",
    settings = pex_settings(n_cycles = 15, discount_costs = 0.03,
                            discount_effects = 0.015, comparator = "Old"),
    states = data.frame(name = c("Healthy", "Sick", "Dead"),
                        initial = c(0.9, 0.1, 0), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("Old", "New"),
    parameters = data.frame(
      name = c("base_rate", "hr_new", "p_SD", "c_new", "u_H", "u_S"),
      value = c(0.2, 0.6, 0.1, 500, 0.9, 0.6),
      dist = c("gamma", "lognormal", "beta", "fixed", "beta", "beta"),
      se = c(0.04, 0.1, 0.02, NA, 0.03, 0.05),
      dsa_low = c(0.15, 0.4, 0.05, NA, 0.85, 0.5),
      dsa_high = c(0.25, 0.8, 0.15, NA, 0.95, 0.7)
    ),
    calculations = data.frame(
      name = c("p_HS_new", "p_HS", "p_HD"),
      expression = c("rate_to_prob(base_rate * hr_new)",
                     "rate_to_prob(base_rate)", "0.01 + 0.001 * cycle")
    ),
    transitions = data.frame(
      strategy = c(NA, "Old", "New", NA, NA, NA, NA, NA),
      from = c("Healthy", "Healthy", "Healthy", "Healthy", "Sick", "Sick",
               "Dead", "Sick"),
      to = c("Healthy", "Sick", "Sick", "Dead", "Sick", "Dead", "Dead",
             "Healthy"),
      expression = c("C", "p_HS", "p_HS_new", "p_HD", "C", "p_SD", "1", "0")
    ),
    state_values = data.frame(
      strategy = c(NA, NA, NA, NA, "New", "New"),
      state = c("Healthy", "Sick", "Healthy", "Sick", "Healthy", "Sick"),
      value = c("utility", "utility", "cost", "cost", "cost", "cost"),
      expression = c("u_H", "u_S", "100", "1000", "100 + c_new",
                     "1000 + c_new")
    )
  )
}

pex_add_scenarios <- function(model, scenarios) {
  x <- unclass(model)
  x$scenarios <- scenarios
  .pex_as_model(x)
}

pex_add_correlations <- function(model, correlations) {
  x <- unclass(model)
  x$correlations <- correlations
  .pex_as_model(x)
}

# The covariance matrix of the hip replacement model's revision regression
# (lngamma, cons, ageC, maleC, lnrrNP1), as in hesim's vignette "Time
# inhomogeneous Markov cohort models" (Briggs et al. 2006).
pex_thr_vcov <- function() {
  matrix(c(0.0474501^2, -0.005691, 0.000000028, 0.0000051, 0.000259,
           -0.005691, 0.207892^2, -0.000783, -0.007247, -0.000642,
           0.000000028, -0.000783, 0.0052112^2, 0.000033, -0.000111,
           0.0000051, -0.007247, 0.000033, 0.109066^2, 0.000184,
           0.000259, -0.000642, -0.000111, 0.000184, 0.3825815^2),
         5, 5, byrow = TRUE,
         dimnames = rep(list(c("lngamma", "cons", "ageC", "maleC", "lnrrNP1")), 2))
}

pex_manual_trace <- function(init, P_list) {
  m <- matrix(0, length(P_list) + 1, length(init))
  m[1, ] <- init
  for (t in seq_along(P_list)) m[t + 1, ] <- m[t, ] %*% P_list[[t]]
  m
}
