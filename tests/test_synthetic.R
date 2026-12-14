# Self-contained checks on a synthetic 3-unit network (no external data): set-up with every module, parameter
# recovery by calibration, water balance of the abstraction, GR4J-WQ mass balance.
library(gr4jceab)
set.seed(1)
check <- function(ok, what) { cat(sprintf("%-60s %s\n", what, if (ok) "ok" else "FAILED")); if (!ok) stop(what) }

# network: two headwater units (a, b) joining in c
net <- gr_network(id = c("a", "b", "c"), down = c("c", "c", NA), area_km2 = c(800, 600, 500),
                  lat = c(41.0, 41.4, 41.2), lon = c(-4.0, -3.6, -3.2))
check(isTRUE(all.equal(net$upstream_area_km2, c(800, 600, 1900))), "upstream area")
eqr <- function(la1, lo1, la2, lo2) 6371.0072 * pi / 180 * sqrt((la2 - la1)^2 + ((lo2 - lo1) * cos((la1 + la2) / 2 * pi / 180))^2)
check(all(abs(net$length_km[1:2] / eqr(net$lat[1:2], net$lon[1:2], 41.2, -3.2) - 1) < 0.005), "routing length from coordinates")

# synthetic weather, 1991-1998: seasonal temperature, gamma-distributed rain
dates <- seq(as.Date("1991-01-01"), as.Date("1998-12-31"), by = "day"); nd <- length(dates)
doy <- as.numeric(format(dates, "%j"))
tm <- sapply(1:3, function(j) 12 + 9 * sin(2 * pi * (doy - 110) / 365) + rnorm(nd, 0, 2) - j)
rain <- sapply(1:3, function(j) ifelse(runif(nd) < 0.35, rgamma(nd, 0.8, 0.12), 0))
colnames(tm) <- colnames(rain) <- net$id
tmin <- tm - 5; tmax <- tm + 6
elev <- c(a = 900, b = 1100, c = 700)

# truth: one parameter set; observations = model output at a and c
truth <- data.frame(unit = net$id, celerity = 1.2, X1 = 350, X2 = -0.5, X3 = 60, X4 = 1.8, CN1 = 0.4, CN2 = 3)
m0 <- gr_setup(net, dates, rain, tm, tmin, tmax, elevation = elev, all_gauged = TRUE)
r0 <- gr_run(m0, gr_param_table(m0, truth), warmup_years = 2)
q0 <- gr_discharge(r0, c("a", "c"), "mm")
check(all(is.finite(q0)) && all(q0 >= 0), "simulated discharge finite and >= 0")

obs <- matrix(NA_real_, nd, 2, dimnames = list(NULL, c("G_a", "G_c")))
run_days <- which(format(dates, "%Y") >= "1993")
obs[run_days, ] <- q0
cal <- format(dates, "%Y") <= "1996"
gauges <- data.frame(gauge_id = c("G_a", "G_c"), unit = c("a", "c"))
mg <- gr_setup(net, dates, rain, tm, tmin, tmax, elevation = elev, gauges = gauges)
cb <- gr_calibrate(mg, obs, cal, warmup_years = 2)
rg <- gr_run(mg, cb$param, warmup_years = 2)
val <- format(dates[rg$run], "%Y") >= "1997"
k <- sapply(1:2, function(g) kge(gr_discharge(rg, gauges$unit[g], "mm")[val, 1], obs[rg$run, g][val])[["KGE"]])
cat("calibration criterion:", round(cb$crit, 4), "; parameters at a:", round(cb$param[["a"]], 3), "\n")
check(all(cb$crit > 0.97) && all(k > 0.9), sprintf("calibration fits the synthetic truth (KGE' cal %.3f, %.3f; val %.3f, %.3f)",
                                                   cb$crit[1], cb$crit[2], k[1], k[2]))

# monthly criterion runs
cm <- gr_calibrate(mg, obs, cal, warmup_years = 2, monthly = "G_c", fixed = list(G_a = cb$param[["a"]]))
check(is.finite(cm$crit[["c"]]) && cm$crit[["c"]] > 0.9, "monthly KGE' calibration")

# human modules: land cover, irrigation + water use, one reservoir
yrs <- 1991:1998
yt <- function(v) matrix(v, length(yrs), 3, byrow = TRUE, dimnames = list(yrs, net$id))
E0 <- sapply(1:3, function(j) pet_hargreaves(doy, net$lat[j], tm[, j], tmin[, j], tmax[, j])); colnames(E0) <- net$id
irr <- irrigation_need(rain, E0, dates, irr_frac = list(mai = yt(c(0.02, 0, 0.05))),
                       calendar = data.frame(unit = c("a", "c"), group = "mai", plant = 100, mature = 250))
check(sum(irr) > 0 && all(irr[, "b"] == 0), "irrigation need where maize is irrigated")
dams <- data.frame(unit = "a", year = 1990, cap_m3 = 2e8, irrigation = 1)
mh <- gr_setup(net, dates, rain, tm, tmin, tmax, elevation = elev, all_gauged = TRUE,
               landcover = gr_landcover(forest = yt(c(0.5, 0.2, 0.1)), urban = yt(c(0, 0, 0.05))),
               wateruse = gr_wateruse(irrigation = irr, other = matrix(2e4, nd, 1, dimnames = list(NULL, "c"))),
               reservoirs = gr_reservoirs(dams))
rh <- gr_run(mh, gr_param_table(mh, truth), warmup_years = 2, outputs = "all")
o <- gr_outputs(rh)
check(all(o$abstraction >= 0) && sum(o$abstraction) > 0, "abstraction >= 0 and taken")
check(all(o$resstor[, "a"] >= 0 & o$resstor[, "a"] <= 2e8 + 1), "reservoir storage within capacity")

# GR4J-WQ: mass balance (sources = outlet + losses + storage/lag residual)
B <- function(v) yt(v)
wq <- gr4jwq(rh, wq_inputs(n_agri = B(c(4e5, 1e5, 2e5)), n_nat = B(c(5e4, 6e4, 2e4)), n_point = B(c(0, 0, 3e4)),
                           p_agri = B(c(4e4, 1e4, 2e4)), p_point = B(c(0, 0, 4e3)),
                           dam_area = data.frame(unit = "a", year = 1990, area_km2 = 12)))
for (el in c("N", "P")) {
  b <- wq[[el]]$budget
  res <- (b[["sources"]] - b[["outlet"]] - sum(b[c("streams", "channel", "lake", "reservoir", "abstracted")])) / b[["sources"]]
  check(abs(res) < 0.01 && all(wq[[el]]$load >= 0), sprintf("GR4J-WQ %s mass balance (residual %.1e)", el, res))
}
tr <- river_temperature(o$tas, c("C", "C", "B"))
check(all(tr >= 0) && max(tr) < 40, "river temperature")
cat("all synthetic checks passed\n")
