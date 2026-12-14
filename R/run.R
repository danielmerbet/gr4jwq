# Calibration, simulation and scores.

#' Monthly KGE' criterion for airGR / airGRiwrm calibration
#'
#' KGE' (Kling et al. 2012) of the monthly means of the days with observations. For gauges that report monthly
#' values: give the monthly mean on every day of the month in the observations.
#' @param dates dates of the calibration run period (the days of `InputsCrit$Obs`).
#' @return a function of class FUN_CRIT.
#' @examples
#' f <- crit_kge_monthly(seq(as.Date("2000-01-01"), by = "day", length.out = 730))
#' class(f)
#' @export
crit_kge_monthly <- function(dates) {
  mkey <- format(dates, "%Y-%m")
  f <- function(InputsCrit, OutputsModel, warnings = TRUE, verbose = TRUE) {
    q <- OutputsModel$Qsim; o <- InputsCrit$Obs
    if (length(q) != length(mkey)) stop("monthly criterion: run period differs from the calibration period")
    ok <- InputsCrit$BoolCrit & is.finite(o) & is.finite(q)
    fk <- factor(mkey[ok])
    IC2 <- InputsCrit; IC2$Obs <- as.numeric(tapply(o[ok], fk, mean)); IC2$BoolCrit <- rep(TRUE, nlevels(fk))
    OM2 <- OutputsModel; OM2$Qsim <- as.numeric(tapply(q[ok], fk, mean))
    airGR::ErrorCrit_KGE2(IC2, OM2, warnings = warnings, verbose = verbose)
  }
  class(f) <- c("FUN_CRIT", "function")
  f
}

# airGR's notice that the CemaNeige initial snow (MeanAnSolidPrecip) was set from the inputs, and airGRiwrm's
# progress messages, are muffled; other warnings pass
quiet <- function(expr) withCallingHandlers(suppressMessages(expr), warning = function(w)
  if (grepl("MeanAnSolidPrecip", conditionMessage(w), fixed = TRUE)) invokeRestart("muffleWarning"))

# the outputs airGRiwrm itself needs on every node (airGRiwrm 0.8.1, internal MinimalOutputsSim)
MINIMAL_OUTPUTS <- c("DatesR", "WarmUpQsim", "Qsim", "Qsim_m3", "QsimDown", "Param", "StateEnd")

run_options <- function(model, run_idx, warmup_idx, all_outputs = FALSE) quiet({
  RO <- if (all_outputs)
    airGRiwrm::CreateRunOptions(model$IM, IndPeriod_WarmUp = warmup_idx, IndPeriod_Run = run_idx,
      Outputs_Sim = unique(c(MINIMAL_OUTPUTS, "AE", "QR", "QD", "Prod", "Rout", "SnowPack"))) else
    airGRiwrm::CreateRunOptions(model$IM, IndPeriod_WarmUp = warmup_idx, IndPeriod_Run = run_idx)
  if (!is.null(model$res)) RO <- h06_inistates(RO, model$res)
  RO
})

period_idx <- function(model, warmup_years, end = NULL) {
  yr <- as.integer(format(model$dates, "%Y")); y0 <- yr[1]
  if (is.null(end)) end <- Inf
  list(warmup = which(yr < y0 + warmup_years), run = which(yr >= y0 + warmup_years & yr <= end))
}

#' Calibrate the gauged units
#'
#' Gauges are calibrated from upstream to downstream with simulated upstream inflow (airGRiwrm). Calibration runs
#' stop at the last calibration year; the objective is KGE' (airGR::ErrorCrit_KGE2), on monthly means for the
#' gauges in `monthly`.
#' @param model a [gr_setup()] model with gauges.
#' @param obs observed discharge, mm/day over the upstream area of the gauge unit (`upstream_area_km2` of the
#'   network), matrix days x gauges with gauge_id column names; NA where missing.
#' @param cal logical matrix days x gauges (or vector for all gauges): days used in calibration.
#' @param warmup_years years at the start used only for warm-up.
#' @param monthly gauge_ids calibrated on monthly KGE'.
#' @param fixed named list gauge_id -> parameter vector (as returned in `$param`) for gauges not to calibrate.
#' @return list(param = airGRiwrm parameter list by node, crit = final criterion by gauge, minutes).
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' n <- x$network
#' net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
#'                   upstream_area_km2 = n$upstream_area_km2)
#' \donttest{
#' g <- x$gauges[1, ]                          # the smaller gauge (6 units)
#' sub <- gr_subnetwork(net, g$unit)
#' k <- x$dates < as.Date("1986-01-01")         # 1979-1985: 3 warm-up and 4 calibration years
#' m <- gr_setup(sub, x$dates[k], x$precip[k, ], x$tmean[k, ], x$tmin[k, ], x$tmax[k, ],
#'               hypso = x$hypso, elevation = x$elevation,
#'               gauges = data.frame(gauge_id = g$gauge_id, unit = g$unit))
#' up <- sub$upstream_area_km2[sub$id == g$unit]
#' obs <- x$discharge[k, g$gauge_id, drop = FALSE] * g$area_obs_km2 / up  # mm/day, model area
#' cb <- gr_calibrate(m, obs, x$dates[k] >= as.Date("1982-01-01"))
#' cb$crit
#' }
#' @export
gr_calibrate <- function(model, obs, cal, warmup_years = 3, monthly = character(0), fixed = list()) {
  G <- model$gauges; stopifnot(nrow(G) > 0, all(G$gauge_id %in% colnames(obs)), nrow(obs) == length(model$dates))
  cal <- if (is.null(dim(cal))) matrix(cal, nrow(obs), nrow(G), dimnames = list(NULL, G$gauge_id)) else cal[, G$gauge_id, drop = FALSE]
  Q <- as.matrix(obs[, G$gauge_id, drop = FALSE]); Q[!cal] <- NA
  yr <- as.integer(format(model$dates, "%Y"))
  if (!any(cal & !is.na(Q))) stop("no calibration day has observations: check `cal` against the observation period")
  last <- max(yr[rowSums(cal & !is.na(Q)) > 0])
  p <- period_idx(model, warmup_years, last)
  ROc <- run_options(model, p$run, p$warmup)
  Qc <- Q[p$run, , drop = FALSE]; colnames(Qc) <- G$unit
  IC <- airGRiwrm::CreateInputsCrit(model$IM, RunOptions = ROc, FUN_CRIT = airGR::ErrorCrit_KGE2, Obs = Qc)
  if (length(monthly)) {
    fm <- crit_kge_monthly(model$dates[p$run])
    for (u in G$unit[G$gauge_id %in% monthly]) IC[[u]]$FUN_CRIT <- fm
  }
  CO <- airGRiwrm::CreateCalibOptions(model$IM)
  if (!is.null(model$res)) for (r in seq_len(nrow(model$res$tab))) CO[[model$res$tab$id[r]]]$FixedParam <- c(model$res$tab$cmax[r], 1)
  for (g in names(fixed)) CO[[G$unit[G$gauge_id == g]]]$FixedParam <- fixed[[g]]
  t0 <- Sys.time()
  OC <- suppressWarnings(airGRiwrm::Calibration(model$IM, RunOptions = ROc, InputsCrit = IC, CalibOptions = CO,
                                                forceReservoirObs = FALSE))
  list(param = airGRiwrm::extractParam(OC),
       crit = sapply(G$unit, function(u) if (is.null(OC[[u]]$CritFinal)) NA else OC[[u]]$CritFinal),
       minutes = as.numeric(Sys.time() - t0, units = "mins"))
}

#' Parameters for every unit from a table
#'
#' For a model set up with `all_gauged = TRUE`: each unit takes its row of the table. Units with an upstream
#' unit have 7 parameters (celerity first); headwater units 6. Reservoir nodes get their capacity.
#' @param model a [gr_setup()] model.
#' @param params data.frame unit, celerity, X1, X2, X3, X4, CN1, CN2.
#' @return parameter list by node for [gr_run()].
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' n <- x$network
#' net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
#'                   upstream_area_km2 = n$upstream_area_km2)
#' m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
#'               hypso = x$hypso, elevation = x$elevation,
#'               all_gauged = TRUE)
#' p <- gr_param_table(m, x$params_global)
#' p[[1]]
#' @export
gr_param_table <- function(model, params) {
  params$unit <- as.character(params$unit)
  CO <- airGRiwrm::CreateCalibOptions(model$IM)
  out <- list()
  for (id in model$net$id) {
    r <- params[match(id, params$unit), ]
    if (is.na(r$X1)) stop("no parameters for unit ", id)
    v <- as.numeric(r[c("X1", "X2", "X3", "X4", "CN1", "CN2")])
    out[[id]] <- if (length(CO[[id]]$FixedParam) == 7) c(r$celerity, v) else v
  }
  if (!is.null(model$res)) for (r in seq_len(nrow(model$res$tab))) out[[model$res$tab$id[r]]] <- c(model$res$tab$cmax[r], 1)
  out
}

#' Run the model
#' @param model a [gr_setup()] model.
#' @param param parameter list by node ([gr_calibrate()]$param or [gr_param_table()]).
#' @param warmup_years years at the start used only for warm-up.
#' @param outputs "minimal" (discharge) or "all" (also GR4J stores and fluxes for [gr_outputs()]).
#' @return an object of class `gr_run`.
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' n <- x$network
#' net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
#'                   upstream_area_km2 = n$upstream_area_km2)
#' m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
#'               hypso = x$hypso, elevation = x$elevation,
#'               all_gauged = TRUE)
#' run <- gr_run(m, gr_param_table(m, x$params_global))
#' q <- gr_discharge(run, x$gauges$unit)
#' colMeans(q)   # m3/s
#' @export
gr_run <- function(model, param, warmup_years = 3, outputs = c("minimal", "all")) {
  outputs <- match.arg(outputs)
  p <- period_idx(model, warmup_years)
  RO <- run_options(model, p$run, p$warmup, all_outputs = outputs == "all")
  OM <- quiet(airGRiwrm::RunModel(model$IM, RunOptions = RO, Param = param))
  structure(list(model = model, param = param, OM = OM, run = p$run, outputs = outputs), class = "gr_run")
}

#' Simulated discharge
#' @param run a [gr_run()].
#' @param units unit ids (default all).
#' @param unit "m3s" or "mm" (mm/day over the upstream area).
#' @return matrix days x units of the run period, with attribute dates.
#' @export
gr_discharge <- function(run, units = run$model$net$id, unit = c("m3s", "mm")) {
  unit <- match.arg(unit); net <- run$model$net
  q <- sapply(as.character(units), function(id) run$OM[[id]]$Qsim)
  q <- matrix(q, ncol = length(units), dimnames = list(NULL, as.character(units)))
  if (unit == "m3s") q <- sweep(q, 2, net$upstream_area_km2[match(units, net$id)] * 1000 / 86400, "*")
  structure(q, dates = run$model$dates[run$run])
}

#' KGE' and its components
#' @param sim,obs vectors.
#' @param dates optional dates: with `monthly = TRUE` the score is on monthly means.
#' @param monthly logical.
#' @return named vector KGE, r, beta, gamma.
#' @examples
#' obs <- 10 + sin(seq(0, 20, length.out = 800)); sim <- 1.1 * obs
#' kge(sim, obs)
#' @export
kge <- function(sim, obs, dates = NULL, monthly = FALSE) {
  ok <- is.finite(sim) & is.finite(obs)
  if (sum(ok) < 365) return(c(KGE = NA, r = NA, beta = NA, gamma = NA))
  s <- sim[ok]; o <- obs[ok]
  if (monthly) { f <- factor(format(dates[ok], "%Y-%m")); s <- as.numeric(tapply(s, f, mean)); o <- as.numeric(tapply(o, f, mean)) }
  r <- stats::cor(s, o); beta <- mean(s) / mean(o); gamma <- (stats::sd(s) / mean(s)) / (stats::sd(o) / mean(o))
  c(KGE = 1 - sqrt((r - 1)^2 + (beta - 1)^2 + (gamma - 1)^2), r = r, beta = beta, gamma = gamma)
}

#' Water-balance outputs of every unit
#'
#' Needs a run with `outputs = "all"`. All matrices days x units of the run period.
#' @param run a [gr_run()].
#' @return list: dis (m3/s), qtot (the unit's own runoff before routing, mm/day), evap (actual evaporation, mm/day),
#'   potevap (reference PET, mm/day), swe (mean over the CemaNeige layers, mm), prod and rout (GR4J production and
#'   routing stores, mm), abstraction (m3/s), resstor (m3) and resout (m3/s) at units with a reservoir, tas (deg C).
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' n <- x$network
#' net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
#'                   upstream_area_km2 = n$upstream_area_km2)
#' m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
#'               hypso = x$hypso, elevation = x$elevation,
#'               all_gauged = TRUE)
#' run <- gr_run(m, gr_param_table(m, x$params_global), outputs = "all")
#' o <- gr_outputs(run)
#' names(o)
#' @export
gr_outputs <- function(run) {
  stopifnot(run$outputs == "all")
  m <- run$model; OM <- run$OM; ids <- m$net$id; ir <- run$run; n <- length(ir)
  getv <- function(f) sapply(ids, function(id) { x <- f(OM[[id]]); if (is.null(x)) rep(NA_real_, n) else x })
  ab <- matrix(0, n, length(ids), dimnames = list(NULL, ids))
  for (id in m$wu_units) ab[, id] <- OM[[id]]$Qdiv_m3 / 86400
  rv <- rr <- matrix(0, n, length(ids), dimnames = list(NULL, ids))
  if (!is.null(m$res)) for (k in seq_len(nrow(m$res$tab))) {
    u <- m$res$tab$unit[k]; r <- m$res$tab$id[k]
    rv[, u] <- OM[[r]]$Vsim; rr[, u] <- OM[[r]]$Qsim_m3 / 86400
  }
  list(dates = m$dates[ir], dis = gr_discharge(run),
       qtot = getv(function(o) if (is.null(o$QR)) NULL else o$QR + o$QD),
       evap = getv(function(o) o$AE), potevap = m$E_ref[ir, , drop = FALSE],
       swe = getv(function(o) if (is.null(o$CemaNeigeLayers)) NULL else rowMeans(sapply(o$CemaNeigeLayers, function(l) l$SnowPack))),
       prod = getv(function(o) o$Prod), rout = getv(function(o) o$Rout),
       abstraction = ab, resstor = rv, resout = rr, tas = m$Ta[ir, , drop = FALSE])
}
