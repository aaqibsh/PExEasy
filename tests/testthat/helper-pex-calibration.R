# Calibration targets and parameters to calibrate added to a model (10.10b).
pex_add_calibration <- function(model, targets = NULL, parameters = NULL) {
  x <- unclass(model)
  if (!is.null(targets)) x$calibration_targets <- targets
  if (!is.null(parameters)) x$calibration_parameters <- parameters
  .pex_as_model(x)
}
