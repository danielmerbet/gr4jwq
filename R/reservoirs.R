# Reservoirs: Hanasaki et al. (2006, J. Hydrol. 327, 22) operating rule.
#
# Equations as restated in open-access papers (Hanasaki et al. 2023 GMD 16, 5449, eqs. 1, 2, 4; Yassin et al. 2019
# HESS 23, 3735, eqs. 9-10; Coerver et al. 2018 HESS 22, 831, eqs. 21-22):
#   provisional monthly release r'(m,y):
#     non-irrigation reservoirs: r' = i_a
#     irrigation reservoirs:     r' = i_a / 2 * (1 + d(m,y) / d_a)   if d_a >= 0.5 i_a
#                                r' = i_a + d(m,y) - d_a             otherwise
#   release coefficient k = S_first(y) / (alpha C), alpha = 0.85, S_first = storage at the start of the operational
#   year (first month whose mean inflow falls below the mean annual inflow)
#   c = C / annual inflow volume;  r = k r'  if c >= 0.5,  r = (c/0.5)^2 k r' + (1 - (c/0.5)^2) i(m,y)  otherwise
# i_a = mean inflow, i(m,y) = mean inflow of month m of year y, d = consumptive demand of the reservoir unit and the
# next n_down units downstream (5, as WaterGAP: Doell et al. 2009 HESS 13, 2413), d_a its mean. m3/day; daily step:
# release min(storage, r), spill above the capacity of the year.
# The dams of a unit are lumped into one reservoir node "r<unit>" just below the unit; its capacity grows with the
# construction years; before the first dam it passes its inflow. Irrigation reservoir if irrigation is the main
# purpose of at least half of the capacity. Initial storage: half the capacity on the first day (0 if not built).
# Releases are computed on every model run from that run's inflow (airGRiwrm FUN_REGUL), so calibration sees
# releases consistent with the parameters it tries.

ALPHA_H06 <- 0.85

#' Reservoir options
#' @param dams data.frame unit, year (first year of operation), cap_m3 (capacity), irrigation (TRUE/1 if
#'   irrigation is the main purpose).
#' @param n_down number of units downstream whose demand an irrigation reservoir serves.
#' @return a list of reservoir options for [gr_setup()].
#' @examples
#' dams <- data.frame(unit = "u1", year = 1975, cap_m3 = 2e8, irrigation = 1)
#' res <- gr_reservoirs(dams)
#' @export
gr_reservoirs <- function(dams, n_down = 5L) {
  stopifnot(all(c("unit", "year", "cap_m3", "irrigation") %in% names(dams)))
  dams$unit <- as.character(dams$unit)
  list(dams = dams, n_down = n_down)
}

h06_calendar <- function(dates) {
  mon <- as.integer(format(dates, "%m")); my <- as.integer(format(dates, "%Y")) * 12L + mon
  mi <- match(my, unique(my))
  list(n = length(dates), mon = mon, mi = mi, nmi = tabulate(mi), nmon = tabulate(mon, 12))
}
mmean <- function(x, k) (rowsum(x, k$mi, reorder = FALSE)[, 1] / k$nmi)[k$mi]

#' Hanasaki release of one reservoir
#' @param dates daily dates, or a calendar from the internal h06_calendar().
#' @param inflow,demand m3/day.
#' @param Cd capacity on each day (m3).
#' @param irrigation logical.
#' @param S0 initial storage (m3).
#' @return list(release, storage).
#' @examples
#' d <- seq(as.Date("2000-01-01"), as.Date("2002-12-31"), by = "day")
#' inflow <- 1e6 * (1 + sin(2 * pi * as.numeric(format(d, "%j")) / 365))   # m3/day
#' h <- h06_release(d, inflow, Cd = rep(2e8, length(d)), irrigation = FALSE)
#' range(h$storage)
#' @export
h06_release <- function(dates, inflow, Cd, irrigation, demand = NULL, S0 = max(Cd) / 2) {
  k <- if (is.list(dates) && !is.null(dates$mi)) dates else h06_calendar(dates)
  mon <- k$mon
  ia <- mean(inflow)
  clim <- rowsum(inflow, factor(mon, 1:12))[, 1] / pmax(k$nmon, 1)
  m0 <- which(clim <= ia & clim[c(12, 1:11)] > ia)[1]; if (is.na(m0)) m0 <- 1
  imy <- mmean(inflow, k)
  use_irr <- irrigation && !is.null(demand) && mean(demand) > 0
  rp <- if (!use_irr) rep(ia, k$n) else {
    da <- mean(demand); dmy <- mmean(demand, k)
    if (da >= 0.5 * ia) ia / 2 * (1 + dmy / da) else pmax(0, ia + dmy - da)
  }
  start <- c(TRUE, diff(mon) != 0) & mon == m0
  S <- S0; kr <- 1; rel <- numeric(k$n); St <- rel
  for (t in seq_len(k$n)) {
    C <- Cd[t]
    if (C <= 0) { rel[t] <- inflow[t]; St[t] <- S; next }
    if (start[t] || (t > 1 && Cd[t - 1] <= 0)) kr <- S / (ALPHA_H06 * C)
    c <- C / (ia * 365.25)
    r <- if (c >= 0.5) kr * rp[t] else (c / 0.5)^2 * kr * rp[t] + (1 - (c / 0.5)^2) * imy[t]
    S <- S + inflow[t]
    rel[t] <- min(S, max(r, 0)); S <- S - rel[t]
    if (S > C) { rel[t] <- rel[t] + S - C; S <- C }
    St[t] <- S
  }
  list(release = rel, storage = St)
}

# one node per unit with a dam built by the end of the run: tab (unit, id, cmax, irrigation), Cd (days x nodes)
reservoir_table <- function(units, years, dams) {
  d <- dams[dams$unit %in% units, ]
  if (!nrow(d)) return(NULL)
  ru <- sort(unique(d$unit))
  Cd <- sapply(ru, function(u) { x <- d[d$unit == u, ]; sapply(years, function(y) sum(x$cap_m3[x$year <= y])) })
  Cd <- matrix(Cd, length(years)); colnames(Cd) <- paste0("r", ru)
  keep <- apply(Cd, 2, max) > 0
  if (!any(keep)) return(NULL)
  ru <- ru[keep]; Cd <- Cd[, keep, drop = FALSE]
  irr <- sapply(ru, function(u) { x <- d[d$unit == u, ]; sum(x$cap_m3[as.logical(x$irrigation)]) >= 0.5 * sum(x$cap_m3) })
  list(tab = data.frame(unit = ru, id = paste0("r", ru), cmax = apply(Cd, 2, max), irrigation = irr,
                        stringsAsFactors = FALSE), Cd = Cd)
}

h06_demand <- function(res, demand_units, down, n_down) {
  lapply(res$tab$unit, function(u) {
    if (is.null(demand_units)) return(NULL)
    cc <- u; x <- u
    for (k in seq_len(n_down)) { x <- down[as.character(x)]; if (is.na(x)) break; cc <- c(cc, x) }
    cc <- intersect(as.character(cc), colnames(demand_units))
    if (length(cc)) rowSums(demand_units[, cc, drop = FALSE]) else NULL
  })
}

h06_S0 <- function(Cd, it) Cd[it[1]] / 2
h06_inistates <- function(RO, res) {
  for (k in seq_len(nrow(res$tab))) {
    id <- res$tab$id[k]; it <- c(RO[[id]]$IndPeriod_WarmUp[RO[[id]]$IndPeriod_WarmUp > 0], RO[[id]]$IndPeriod_Run)
    RO[[id]]$IniStates <- c(Reservoir.V = h06_S0(res$Cd[, id], it))
  }
  RO
}
# FUN_REGUL closures; the last storage series of each reservoir is kept in `store` (an environment)
h06_regul <- function(res, demand, store) {
  stats::setNames(lapply(seq_len(nrow(res$tab)), function(k) {
    id <- res$tab$id[k]; Cd <- res$Cd[, id]; irr <- res$tab$irrigation[k]; dem <- demand[[k]]
    force(id); force(Cd); force(irr); force(dem)
    cal <- NULL; cal_it <- NULL
    function(x, RunOptions, OutputsModel, e) {
      it <- c(RunOptions$IndPeriod_WarmUp[RunOptions$IndPeriod_WarmUp > 0], RunOptions$IndPeriod_Run)
      if (!identical(it, cal_it)) { cal <<- h06_calendar(x$DatesR[it]); cal_it <<- it }
      inflow <- rowSums(x$Qupstream[it, , drop = FALSE])
      h <- h06_release(cal, inflow, Cd[it], irr, if (is.null(dem)) NULL else dem[it], S0 = h06_S0(Cd, it))
      x$Qrelease[it] <- h$release
      assign(id, h$storage, envir = store)
      x
    }
  }), res$tab$id)
}
