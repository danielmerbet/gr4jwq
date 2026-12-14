# Model set-up: network + forcing + optional human modules -> airGRiwrm GRiwrm network and InputsModel.

#' Set up the model
#'
#' Every unit is one airGRiwrm node running CemaNeige-GR4J. Routing between units is airGRiwrm lag routing
#' (parameter: celerity in m/s) over `length_km`. Units with a gauge in `gauges` are calibrated; the others are
#' "Ungauged" and take the parameters of the first gauge downstream (X4 scaled with area^0.3, Lobligeois 2014,
#' airGRiwrm). Without gauges (or with `all_gauged = TRUE`) every unit gets its own parameters (see [gr_run()]).
#'
#' @param net a [gr_network()].
#' @param dates daily dates of the forcing (Date or POSIXct), warm-up included.
#' @param precip,tmean daily precipitation (mm/day) and mean air temperature (deg C), matrices days x units with
#'   the unit ids as column names.
#' @param tmin,tmax daily minimum and maximum air temperature (deg C), needed for Hargreaves PET.
#' @param pet "hargreaves", "oudin", or a matrix days x units of reference PET (mm/day).
#' @param hypso elevation distribution for CemaNeige: matrix of 101 rows (minimum, percentiles 1-99, maximum, m)
#'   x units; or NULL to use `elevation` for every quantile.
#' @param elevation mean elevation of each unit (m), named by unit id.
#' @param gauges data.frame gauge_id, unit: the units whose parameters are calibrated.
#' @param all_gauged every unit is a parameter-carrying node (for runs with a parameter for every unit).
#' @param landcover [gr_landcover()] or NULL.
#' @param wateruse [gr_wateruse()] or NULL.
#' @param reservoirs [gr_reservoirs()] or NULL.
#' @param human_years year of each day whose human forcing (land cover, dams) applies; default the calendar year.
#'   Give a constant to hold the human influence at one year (e.g. for scenarios).
#' @param nlayers CemaNeige elevation layers.
#' @return an object of class `gr_model`.
#' @examples
#' x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
#' n <- x$network
#' net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
#'                   upstream_area_km2 = n$upstream_area_km2)
#' m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
#'               hypso = x$hypso, elevation = x$elevation,
#'               all_gauged = TRUE, reservoirs = gr_reservoirs(x$dams))
#' m
#' @export
gr_setup <- function(net, dates, precip, tmean, tmin = NULL, tmax = NULL, pet = "hargreaves", hypso = NULL,
                     elevation = NULL, gauges = NULL, all_gauged = is.null(gauges) || !nrow(gauges),
                     landcover = NULL, wateruse = NULL, reservoirs = NULL,
                     human_years = as.integer(format(dates, "%Y")), nlayers = 5L) {
  stopifnot(inherits(net, "gr_network"))
  dates <- as.POSIXct(format(as.Date(dates)), tz = "UTC")
  ids <- net$id; nd <- length(dates)
  col <- function(m, what) {
    if (is.null(colnames(m)) || !all(ids %in% colnames(m))) stop(what, ": columns must be the unit ids")
    m <- as.matrix(m[, ids, drop = FALSE]); stopifnot(nrow(m) == nd, !anyNA(m)); m
  }
  P <- col(precip, "precip"); Ta <- col(tmean, "tmean")
  E <- if (is.matrix(pet) || is.data.frame(pet)) col(pet, "pet") else {
    if (pet == "hargreaves" && (is.null(tmin) || is.null(tmax))) stop("Hargreaves PET needs tmin and tmax")
    pet_matrix(pet, dates, net, Ta, if (pet == "hargreaves") col(tmin, "tmin"), if (pet == "hargreaves") col(tmax, "tmax"))
  }
  gauges <- if (is.null(gauges)) data.frame(gauge_id = character(0), unit = character(0)) else gauges
  gauges$unit <- as.character(gauges$unit); stopifnot(all(gauges$unit %in% ids), !anyDuplicated(gauges$unit))

  dn <- match(net$down, ids)
  db <- data.frame(id = ids, down = ifelse(is.na(dn), NA_character_, net$down),
                   length = ifelse(is.na(dn), NA_real_, net$length_km), area = net$upstream_area_km2,
                   model = ifelse(all_gauged | ids %in% gauges$unit, "RunModel_CemaNeigeGR4J", "Ungauged"),
                   stringsAsFactors = FALSE)
  E_ref <- E; P_ref <- P; Qinf <- NULL; log <- character(0)

  if (!is.null(landcover)) {
    if (!is.null(landcover$forest))
      E <- E * (1 + (landcover$kc_forest - 1) * yearly_to_daily(landcover$forest[, ids, drop = FALSE], human_years))
    nu <- 0
    if (!is.null(landcover$urban)) {
      U <- yearly_to_daily(landcover$urban[, ids, drop = FALSE], human_years)
      uc <- which(apply(U, 2, max) >= landcover$urban_min); nu <- length(uc)
      if (nu) {
        Pd <- landcover$urban_direct * U[, uc, drop = FALSE] * P[, uc, drop = FALSE]
        P[, uc] <- P[, uc] - Pd
        Qinf <- sweep(Pd, 2, net$area_km2[uc] * 1000, "*"); colnames(Qinf) <- paste0("u", ids[uc])
        db <- rbind(db, data.frame(id = colnames(Qinf), down = ids[uc], length = 0, area = NA, model = NA))
      }
    }
    log <- c(log, sprintf("land cover: forest crop coefficient %.2f, %d urban direct-runoff nodes", landcover$kc_forest, nu))
  }

  demand <- NULL; wu_units <- character(0)
  if (!is.null(wateruse)) {
    C <- matrix(0, nd, length(ids), dimnames = list(NULL, ids))
    if (!is.null(wateruse$irrigation)) {
      I <- wateruse$irrigation; m <- match(colnames(I), ids); stopifnot(!anyNA(m), nrow(I) == nd)
      fgw <- rep(0, ncol(I)); if (!is.null(wateruse$gw_share)) { g <- wateruse$gw_share[colnames(I)]; fgw[!is.na(g)] <- g[!is.na(g)] }
      C[, m] <- C[, m] + sweep(sweep(I, 2, net$area_km2[m] * 1000, "*"), 2, 1 - fgw, "*")
    }
    if (!is.null(wateruse$other)) {
      O <- wateruse$other; m <- match(colnames(O), ids); stopifnot(!anyNA(m), nrow(O) == nd)
      C[, m] <- C[, m] + O
    }
    demand <- C
    wc <- which(colSums(C) > 0)
    if (length(wc)) {
      Qd <- -C[, wc, drop = FALSE]; wu_units <- ids[wc]; colnames(Qd) <- wu_units
      Qinf <- if (is.null(Qinf)) Qd else cbind(Qinf, Qd)
      db <- rbind(db, data.frame(id = wu_units, down = NA_character_, length = NA, area = NA, model = "Diversion"))
    }
    log <- c(log, sprintf("water use: %d diversion nodes, river demand %.3f km3/yr", length(wc), sum(C) / 1e9 / (nd / 365.25)))
  }

  res <- NULL; regul <- NULL; Qrel <- NULL; store <- new.env()
  if (!is.null(reservoirs)) {
    res <- reservoir_table(ids, human_years, reservoirs$dams)
    if (!is.null(res)) {
      k <- match(res$tab$unit, db$id)
      db <- rbind(db, data.frame(id = res$tab$id, down = db$down[k], length = db$length[k], area = NA,
                                 model = "RunModel_Reservoir"))
      db$down[k] <- res$tab$id; db$length[k] <- 0
      Qrel <- matrix(NA_real_, nd, nrow(res$tab), dimnames = list(NULL, res$tab$id))
      regul <- h06_regul(res, h06_demand(res, demand, stats::setNames(net$down, ids), reservoirs$n_down), store)
      log <- c(log, sprintf("reservoirs: %d (%d irrigation), %.2f km3", nrow(res$tab), sum(res$tab$irrigation),
                            sum(res$tab$cmax) / 1e9))
    }
  }
  db$length <- as.numeric(db$length); db$area <- as.numeric(db$area); db$down <- as.character(db$down)
  griwrm <- airGRiwrm::CreateGRiwrm(db)

  Z <- if (!is.null(elevation)) elevation[ids] else if (!is.null(hypso)) hypso[51, ids] else stop("give elevation or hypso")
  H <- if (!is.null(hypso)) as.matrix(hypso[, ids, drop = FALSE]) else
    matrix(rep(Z, each = 101), 101, dimnames = list(NULL, ids))
  Z <- stats::setNames(as.numeric(Z), ids)
  colnames(P) <- colnames(Ta) <- colnames(E) <- ids
  IM <- suppressMessages(airGRiwrm::CreateInputsModel(griwrm, DatesR = dates, Precip = P, PotEvap = E, TempMean = Ta,
                                                      ZInputs = Z, HypsoData = H, NLayers = nlayers, Qinf = Qinf,
                                                      Qrelease = Qrel, FUN_REGUL = regul))
  structure(list(net = net, dates = dates, db = db, griwrm = griwrm, IM = IM, gauges = gauges, all_gauged = all_gauged,
                 E_ref = E_ref, Ta = Ta, demand = demand, wu_units = wu_units, Qinf = Qinf, res = res, store = store,
                 log = log), class = "gr_model")
}

#' @export
print.gr_model <- function(x, ...) {
  hydro <- !is.na(x$db$model) & !x$db$model %in% c("Diversion", "RunModel_Reservoir")
  cat(sprintf("gr_model: %d units (%d parameter nodes), %s to %s\n", sum(hydro), sum(hydro & x$db$model != "Ungauged"),
              format(x$dates[1], "%Y-%m-%d"), format(x$dates[length(x$dates)], "%Y-%m-%d")))
  if (length(x$log)) cat(paste0("  ", x$log, "\n"), sep = "")
  invisible(x)
}
