# GR4J-WQ: daily total nitrogen (TN) and total phosphorus (TP) in rivers, driven by a gr4jwq run.
#
# One-way coupling: nutrients do not change the water, so the module runs after the hydrology on its daily fluxes.
# Retention equations from IMAGE-GNM (Beusen et al. 2015, GMD 8, 4045) unless marked "our choice".
# Sources (export coefficients): per unit and year
#   agricultural diffuse = e_agri R^a X_agri,  natural diffuse = e_nat R^a X_nat (N) or background e_bg R^a land
#   area (P, km2),  point = X_point,
#   R = the unit's own GR4J runoff of the year (m/yr), X = land budgets (kg/yr) given by the user. Diffuse sources
#   are spread over the days in proportion to the day's runoff, point sources evenly.
# Retention R = 1 - exp(-vf / HL), HL hydraulic load (m/yr):
#   vf,N = 35 f(t) f(C_N) m/yr, vf,P = 44.5 f(t) m/yr (x m_vf); f(t) = alpha^(t - 20), alpha 1.0717 (N), 1.06 (P);
#   t = 30-day trailing mean air temperature floored at 0 C for N (our choice), annual mean air temperature for P;
#   f(C_N) = 7.2 at 1e-4 mg/L, 1 at 1 mg/L, 0.37 at 100 mg/L, log-log linear between (our choice), constant outside.
#   Small streams (orders 1-5 inside the unit, units without lake or reservoir): IMAGE-GNM eqs. 29-37
#   (L1 1.6 km, RL 2.3, A1 2.6 km2, Ra 4.7, Rb 4.5, W = 8.3 Q^0.52), discharge from the unit's own runoff.
#   Main channel: HL = Q / (W L), Q = routed discharge before abstraction, L = routing length (outlets sqrt(area)).
#   Lakes (on the main stem): completely mixed, constant volume, outflow = the day's flow, loss k = vf A / V.
#   Reservoirs: mass balance on the Hanasaki storage V and release; "plug" (default): k chosen so that the steady
#   state gives R = 1 - exp(-vf A / Q_year) (our choice); "mixed": k = vf A / V.
#   N in lakes and reservoirs with lentic_n = "harrison": vf 4.6 (lakes), 9.1 (reservoirs) m/yr, no f(t), f(C)
#   (Harrison et al. 2009, Biogeochemistry 93, 143).
#   Abstraction removes nutrients at the river concentration. Routing: the same lag as the hydrology.

SY <- 365.25 * 86400
WQ_VF <- c(N = 35.0, P = 44.5); WQ_ALPHA <- c(N = 1.0717, P = 1.06)
VF_LENTIC_N <- c(lake = 4.6, reservoir = 9.1)
LCP <- log10(c(1e-4, 1.0, 100.0)); LFP <- log10(c(7.2, 1.0, 0.37))
.n <- 1:6
LN <- 1.6 * 2.3^(.n - 1); AN <- 2.6 * 4.7^(.n - 1); RN <- 4.5^(6 - .n)
.RL <- RN * LN; FD <- .RL / sum(.RL)
TM <- matrix(0, 6, 6); for (i in 1:5) for (j in (i + 1):6) TM[i, j] <- .RL[j] / sum(.RL[(i + 1):6])

#' Default parameters of GR4J-WQ
#'
#' Fitted to the long-term mean river TN and TP concentrations of GRQA v1.4 (Virro et al. 2021) at 648 N and
#' 907 P sites worldwide: e_agri, e_nat (N) / e_bg (P, kg P/km2/yr), a (runoff exponent), m_vf (retention
#' multiplier), lentic_n. Refit them for a regional application when observations are available.
#' @format list with elements N and P.
#' @export
WQ_PARAMS <- list(
  N = list(e_agri = 0.061710861813309606, e_nat = 0.21769381770688012, a = 0.34882235352726515,
           m_vf = 1.32852226993892, lentic_n = "harrison"),
  P = list(e_agri = 0.062246975062950925, e_bg = 20.88308169262461, a = 0.31484647330381804, m_vf = 1.0,
           lentic_n = "gnm"))

lagged <- function(x, L, v) {               # airGR lag routing of x over L km at v m/s
  pt <- L * 1000 / v / 86400; k <- floor(pt); f <- pt - k; n <- length(x)
  s0 <- c(rep(x[1], k), x)[1:n]; s1 <- c(rep(x[1], k + 1), x)[1:n]
  (1 - f) * s0 + f * s1
}
f_conc <- function(c) 10^stats::approx(LCP, LFP, log10(pmax(c, 1e-12)), rule = 2)$y
retained <- function(v, hl) ifelse(hl > 0, 1 - exp(-v / ifelse(hl > 0, hl, 1)), 1)
width <- function(q) 8.3 * pmax(q, 0)^0.52

cstr <- function(Min, V, Qout, kfac, m0) {   # completely mixed store: M_t = (M_{t-1} + Min_t) / (1 + Q dt / V + k)
  n <- length(Min); M <- Out <- Loss <- numeric(n); m <- m0
  for (t in seq_len(n)) {
    if (V[t] <= 1) { Out[t] <- Min[t] + m; Loss[t] <- 0; m <- 0 } else {
      a <- Qout[t] * 86400 / V[t]; kk <- kfac[t] / V[t]
      m <- (m + Min[t]) / (1 + a + kk); Out[t] <- a * m; Loss[t] <- kk * m
    }
    M[t] <- m
  }
  list(M = M, Out = Out, Loss = Loss)
}
m_steady <- function(Min, V, Qout, kfac, nd0 = 3650) {   # initial mass: steady state of the first 10 years
  if (V[1] <= 1) return(0)
  j <- seq_len(min(nd0, length(V))); ok <- V[j] > 1
  a <- mean(Qout[j][ok] * 86400 / V[j][ok]); kk <- mean(kfac[j][ok] / V[j][ok])
  if (a + kk > 0) mean(Min[j][ok]) / (a + kk) else 0
}

#' Nutrient inputs for GR4J-WQ
#'
#' All yearly tables are matrices years x units (row names = years, column names = unit ids, kg/yr).
#' @param n_agri,n_nat,n_point N on agricultural land, N on natural land, N point sources (sewage etc.).
#' @param p_agri,p_point P on agricultural land, P point sources.
#' @param land_km2 land area of each unit (km2) for the P background source: named vector or yearly matrix;
#'   default the unit area.
#' @param lakes data.frame unit, area_km2, volume_m3: lakes on the river of the unit (e.g. HydroLAKES >= 50 km2).
#' @param regulated_lakes the same for natural lakes regulated by a dam in the unit (treated as a mixed lake with
#'   the dam's release as outflow).
#' @param dam_area data.frame unit, year, area_km2 (surface area of each dam, for reservoir retention); missing
#'   areas are capacity / `dam_depth` when `cap_m3` is given.
#' @param dam_depth mean depth (m) for dams without an area (17.5 m: median capacity/area of the GRanD dams).
#' @return a list of inputs for [gr4jwq()].
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' inp <- wq_inputs(x$n_agri, x$n_nat, x$n_point, p_agri = x$p_point * 0, p_point = x$p_point,
#'                  land_km2 = x$land_km2, lakes = x$lakes)
#' @export
wq_inputs <- function(n_agri, n_nat, n_point, p_agri, p_point, land_km2 = NULL, lakes = NULL,
                      regulated_lakes = NULL, dam_area = NULL, dam_depth = 17.5)
  list(n_agri = n_agri, n_nat = n_nat, n_point = n_point, p_agri = p_agri, p_point = p_point, land_km2 = land_km2,
       lakes = lakes, regulated_lakes = regulated_lakes, dam_area = dam_area, dam_depth = dam_depth)

#' Run GR4J-WQ
#'
#' @param run a [gr_run()] with `outputs = "all"`.
#' @param inputs [wq_inputs()].
#' @param params list(N = ..., P = ...), default [WQ_PARAMS].
#' @param reservoir "plug" or "mixed".
#' @param local_cap cap (mg/L) of the local concentration output (TN, TP).
#' @return list per element (N, P): load (kg/day leaving the unit), conc (mg/L in the river leaving the unit),
#'   local (mg/L of the unit's own diffuse runoff after its small streams: input for small lakes inside the unit),
#'   budget (sources and losses per process, kg over the run); plus dates.
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' n <- x$network
#' net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
#'                   upstream_area_km2 = n$upstream_area_km2)
#' \donttest{
#' m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
#'               hypso = x$hypso, elevation = x$elevation,
#'               all_gauged = TRUE, reservoirs = gr_reservoirs(x$dams))
#' run <- gr_run(m, gr_param_table(m, x$params_global), outputs = "all")
#' inp <- wq_inputs(x$n_agri, x$n_nat, x$n_point, p_agri = x$p_point * 0, p_point = x$p_point,
#'                  land_km2 = x$land_km2, lakes = x$lakes, dam_area = x$dams)
#' wq <- gr4jwq(run, inp)
#' round(wq$N$budget / wq$N$budget[["sources"]], 3)
#' }
#' @export
gr4jwq <- function(run, inputs, params = WQ_PARAMS, reservoir = c("plug", "mixed"), local_cap = c(N = 4.65, P = 0.231)) {
  reservoir <- match.arg(reservoir)
  o <- gr_outputs(run); m <- run$model; net <- m$net; ids <- net$id; nc <- length(ids)
  dates <- o$dates; nd <- length(dates)
  yr <- as.integer(format(dates, "%Y")); years <- sort(unique(yr)); yi <- match(yr, years); ndays_y <- tabulate(yi)
  dis <- o$dis; abst <- o$abstraction; tas <- o$tas; resstor <- o$resstor; resout <- o$resout
  qloc_mm <- o$qtot; qloc <- qloc_mm / 86400 * matrix(net$area_km2 * 1e3, nd, nc, byrow = TRUE)   # m3/s
  col <- stats::setNames(seq_len(nc), ids)
  down <- ifelse(net$down %in% ids, net$down, NA)
  ups <- split(ids, factor(down, levels = ids))
  ord <- ids[topo_order(ids, down)]
  has_res <- if (is.null(m$res)) rep(FALSE, nc) else ids %in% m$res$tab$unit
  lag <- sapply(ids, function(id) { p <- run$param[[id]]; if (length(p) == 7) p[1] else NA })
  yearsum <- function(x) rowsum(x, yi, reorder = FALSE)                  # years x units
  w <- {                                                                 # share of the year's runoff on each day
    tot <- yearsum(qloc)[yi, , drop = FALSE]
    ifelse(tot > 0, qloc / ifelse(tot > 0, tot, 1), 1 / ndays_y[yi])
  }
  ym <- function(x, what) {                                              # yearly table -> years of the run x units
    if (is.null(x)) return(matrix(0, length(years), nc, dimnames = list(NULL, ids)))
    z <- x[match(years, as.integer(rownames(x))), , drop = FALSE]
    if (anyNA(rownames(z)) || !all(ids %in% colnames(z))) stop(what, ": needs every year of the run and every unit")
    z[, ids, drop = FALSE]
  }
  Ry <- yearsum(pmax(qloc_mm, 0)) / 1000                                 # m/yr
  land <- if (is.null(inputs$land_km2)) matrix(net$area_km2, length(years), nc, byrow = TRUE) else
    if (is.matrix(inputs$land_km2)) ym(inputs$land_km2, "land_km2") else matrix(inputs$land_km2[ids], length(years), nc, byrow = TRUE)
  lake_tab <- function(t) {
    A <- V <- numeric(nc); if (!is.null(t)) { k <- match(as.character(t$unit), ids); ok <- !is.na(k)
      A[k[ok]] <- t$area_km2[ok] * 1e6; V[k[ok]] <- t$volume_m3[ok] }
    list(A = A, V = V)
  }
  lk <- lake_tab(inputs$lakes); rl <- lake_tab(inputs$regulated_lakes)
  has_lake <- lk$A > 0 & !has_res
  res_A <- matrix(0, length(years), nc)
  if (!is.null(inputs$dam_area)) {
    d <- inputs$dam_area; d$unit <- as.character(d$unit)
    A <- if (!is.null(d$area_km2)) d$area_km2 * 1e6 else rep(NA, nrow(d))
    if (!is.null(d$cap_m3)) A[!(A > 0) | is.na(A)] <- d$cap_m3[!(A > 0) | is.na(A)] / inputs$dam_depth
    for (u in intersect(unique(d$unit), ids)) res_A[, col[u]] <- sapply(years, function(y) sum(A[d$unit == u & d$year <= y]))
  }
  T30 <- {                                                               # 30-day trailing mean air temperature, >= 0
    cs <- rbind(0, apply(tas, 2, cumsum)); i1 <- seq_len(nd); i0 <- pmax(i1 - 30, 0)
    pmax((cs[i1 + 1, , drop = FALSE] - cs[i0 + 1, , drop = FALSE]) / (i1 - i0), 0)
  }
  Tann <- (yearsum(tas) / ndays_y)[yi, , drop = FALSE]
  q_mmyr <- pmax(qloc_mm, 0) * 365.25
  HLsub <- lapply(1:5, function(i) {                                     # small-stream hydraulic loads, orders 1-5
    Qn <- q_mmyr * AN[i] * 1000 / SY; Qp <- if (i == 1) 0 else q_mmyr * AN[i - 1] * 1000 / SY
    Qmid <- Qn + 0.5 * Qp
    ifelse(Qmid > 0, Qmid * SY / (LN[i] * 1000 * width(Qmid)), 0)
  })
  Qb_res <- (yearsum(resout) / ndays_y)[yi, , drop = FALSE]; Vb_res <- (yearsum(resstor) / ndays_y)[yi, , drop = FALSE]

  out <- list(dates = dates)
  for (el in c("N", "P")) {
    par <- params[[el]]; lentic_n <- if (is.null(par$lentic_n)) "gnm" else par$lentic_n
    fr <- Ry^par$a
    if (el == "N") {
      agri <- par$e_agri * ym(inputs$n_agri, "n_agri") * fr; nat <- par$e_nat * ym(inputs$n_nat, "n_nat") * fr
      pt <- ym(inputs$n_point, "n_point")
    } else {
      agri <- par$e_agri * ym(inputs$p_agri, "p_agri") * fr; nat <- par$e_bg * land * fr
      pt <- ym(inputs$p_point, "p_point")
    }
    Sdiff <- (agri + nat)[yi, , drop = FALSE] * w
    S <- Sdiff + (pt / ndays_y)[yi, , drop = FALSE]
    FT <- WQ_ALPHA[[el]]^((if (el == "N") T30 else Tann) - 20)
    vf0 <- WQ_VF[[el]] * par$m_vf
    fc2 <- el == "N" && lentic_n == "gnm"
    vf <- function(k, c, lentic = NULL) {
      if (el == "N" && !is.null(lentic) && lentic_n == "harrison") return(rep(VF_LENTIC_N[[lentic]], nd))
      v <- vf0 * FT[, k]; if (el == "N") v * f_conc(c) else v
    }
    Mout <- matrix(0, nd, nc); Cout <- Cloc <- matrix(NA_real_, nd, nc)
    acc <- c(streams = 0, channel = 0, lake = 0, reservoir = 0, abstracted = 0)
    for (c in ord) {
      k <- col[[c]]
      Mup <- numeric(nd)
      for (u in ups[[c]]) Mup <- Mup + lagged(Mout[, col[[u]]], net$length_km[col[[u]]], lag[[c]])
      Qch <- dis[, k] + abst[, k]; L <- S[, k]
      mixed_lake <- has_lake[k] && lk$V[k] > 0
      c_loc <- ifelse(qloc[, k] > 0, L / (qloc[, k] * 86400) * 1000, 1e3)
      if (has_res[k] || has_lake[k]) to6 <- 1 else {
        v <- vf(k, c_loc); outs <- matrix(0, nd, 5); to6 <- rep(FD[6], nd)
        for (i in 1:5) {
          inn <- FD[i] + if (i > 1) as.vector(outs[, 1:(i - 1), drop = FALSE] %*% TM[1:(i - 1), i]) else 0
          outs[, i] <- inn * (1 - retained(v, HLsub[[i]][, k]))
          to6 <- to6 + outs[, i] * TM[i, 6]
        }
        acc["streams"] <- acc["streams"] + sum(L * (1 - to6))
      }
      Min <- Mup + L * to6
      Cloc[, k] <- ifelse(qloc[, k] > 1e-6, Sdiff[, k] * to6 / (qloc[, k] * 86400) * 1000, NA)
      c_in <- ifelse(Qch > 0, Min / (Qch * 86400) * 1000, 1e3)
      kind <- NULL; Rr <- 0
      if (!mixed_lake) {
        if (has_lake[k]) { Rr <- retained(vf(k, c_in, "lake"), Qch * SY / lk$A[k]); kind <- "lake" }
        else if (!has_res[k]) {
          Lc <- if (is.finite(net$length_km[k])) net$length_km[k] else sqrt(net$area_km2[k])
          hl <- ifelse(Qch > 0, Qch * SY / (Lc * 1000 * width(Qch)), 0)
          Rr <- retained(vf(k, c_in), hl); kind <- "channel"
        }
      }
      if (!is.null(kind)) acc[kind] <- acc[kind] + sum(Min * Rr)
      fa <- ifelse(Qch > 0, abst[, k] / Qch, 0)
      keepf <- (1 - Rr) * (1 - fa)
      Mcell <- Min * keepf
      if (!mixed_lake) acc["abstracted"] <- acc["abstracted"] + sum(Min * (1 - Rr) * fa)
      if (mixed_lake) {
        Vl <- rep(lk$V[k], nd); A <- lk$A[k]
        kf <- vf(k, c_in, "lake") / 365.25 * A
        s <- cstr(Min, Vl, Qch, kf, m_steady(Min, Vl, Qch, kf))
        if (fc2) { kf <- vf(k, s$M / Vl * 1e3, "lake") / 365.25 * A; s <- cstr(Min, Vl, Qch, kf, m_steady(Min, Vl, Qch, kf)) }
        acc["lake"] <- acc["lake"] + sum(s$Loss); acc["abstracted"] <- acc["abstracted"] + sum(s$Out * fa)
        Mcell <- s$Out * (1 - fa)
      }
      if (has_res[k]) {
        V <- resstor[, k]; A <- res_A[yi, k]; R <- resout[, k]
        reg <- rl$V[k] > 0
        if (reg) { V <- rep(rl$V[k], nd); A <- rl$A[k] }
        kfac_of <- function(c_res) {
          v <- vf(k, c_res, if (reg) "lake" else "reservoir")
          if (reservoir == "mixed" || reg) return(v / 365.25 * A)
          Qb <- Qb_res[, k]; Vb <- Vb_res[, k]
          x <- pmin(v * A / pmax(Qb * SY, 1e-9), 50)
          ifelse(Vb > 1 & Qb > 0, expm1(x) * Qb * 86400 / pmax(Vb, 1), 0) * V
        }
        c_res <- ifelse(V > 1, Mcell / pmax(Qch * 86400, 1) * 1000, 1)
        kf <- kfac_of(c_res); s <- cstr(Mcell, V, R, kf, m_steady(Mcell, V, R, kf))
        if (fc2) { c_res <- ifelse(V > 1, s$M / pmax(V, 1) * 1e3, 1); kf <- kfac_of(c_res); s <- cstr(Mcell, V, R, kf, m_steady(Mcell, V, R, kf)) }
        acc["reservoir"] <- acc["reservoir"] + sum(s$Loss)
        Mout[, k] <- s$Out; Q <- R
      } else { Mout[, k] <- Mcell; Q <- dis[, k] }
      Cout[, k] <- ifelse(Q > 1e-3, Mout[, k] * 1000 / (pmax(Q, 1e-3) * 86400), NA)
    }
    dimnames(Mout) <- dimnames(Cout) <- dimnames(Cloc) <- list(NULL, ids)
    outl <- ids[is.na(down)]
    out[[el]] <- list(load = Mout, conc = Cout, local = pmin(Cloc, local_cap[[el]]),
                      budget = c(sources = sum(S), outlet = sum(Mout[, outl]), acc))
  }
  out
}

#' Default nutrient-form parameters
#'
#' Fitted to same-day GRQA v1.4 samples (form / total) at the TN and TP sites of the default parameter fit.
#' N: dissolved share of TN, and the DIN share as a logistic function of the simulated TN; P: fixed fractions.
#' @format list with elements N (dissolved, alpha, beta, lnC0, lnC_clip) and P (DIP, DOP, PP).
#' @export
WQ_FORM_PARAMS <- list(
  N = list(dissolved = 0.7791444136383803, alpha = 0.48955494716199843, beta = 0.8612460521391454,
           lnC0 = 0.1111414129590876, lnC_clip = c(-2.2073023319244385, 1.8083105087280273)),
  P = list(DIP = 0.40725045528243237, DOP = 0.09742800389057044, PP = 0.4953215408269972))

#' Nitrogen and phosphorus forms
#'
#' Splits the routed daily total into forms. N: TDN = d TN, DIN = d logistic(alpha + beta (ln TN - lnC0)) TN
#' with ln TN clipped to `lnC_clip` (the range of the observed TN), DON = TDN - DIN, PN = (1 - d) TN. P: fixed
#' fractions of TP (DIP, DOP, PP; TDP = DIP + DOP).
#' @param el "N" or "P".
#' @param conc concentration of the total (mg/L), any shape.
#' @param load load of the total (kg/day), the same shape.
#' @param forms parameters, default [WQ_FORM_PARAMS].
#' @return named list of forms (tdn, din, don, pn or tdp, dip, dop, pp), each list(conc, load).
#' @examples
#' f <- wq_forms("N", conc = c(0.5, 2, 6), load = c(10, 40, 120))
#' sapply(f, function(x) x$conc)
#' @export
wq_forms <- function(el, conc, load, forms = WQ_FORM_PARAMS) {
  if (el == "N") {
    f <- forms$N; g <- f$dissolved
    lc <- suppressWarnings(log(conc)); lc[!is.finite(lc)] <- f$lnC_clip[1]
    lc <- pmin(pmax(lc, f$lnC_clip[1]), f$lnC_clip[2])
    din <- g / (1 + exp(-(f$alpha + f$beta * (lc - f$lnC0))))
    fr <- list(tdn = g + 0 * din, din = din, don = g - din, pn = 1 - g + 0 * din)
  } else {
    f <- forms$P; one <- 1 + 0 * conc
    fr <- list(tdp = one * (f$DIP + f$DOP), dip = one * f$DIP, dop = one * f$DOP, pp = one * f$PP)
  }
  lapply(fr, function(v) list(conc = v * conc, load = v * load))
}
