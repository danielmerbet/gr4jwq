# A case study: the Douro

This walkthrough sets up the model for the upper Douro (Spain) on 24
units of a 0.5° grid, runs it with parameters taken from a global
parameter field, calibrates it on two GRDC gauges, and adds water
quality. All inputs come with the package
(`inst/extdata/README_douro.md` lists sources and licences). The
equations are described in
[`vignette("model-description")`](https://danielmerbet.github.io/gr4jwq/articles/model-description.md)
and
[`vignette("gr4jwq-science")`](https://danielmerbet.github.io/gr4jwq/articles/gr4jwq-science.md).

``` r

library(gr4jwq)
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
str(x$network)
#> 'data.frame':    24 obs. of  6 variables:
#>  $ id               : chr  "35470" "35469" "35115" "35468" ...
#>  $ down             : chr  "35116" "35115" "34768" "35113" ...
#>  $ area_km2         : num  2270 2270 2288 2270 2270 ...
#>  $ upstream_area_km2: num  2270 2270 4558 2270 2270 ...
#>  $ lat              : num  42.8 42.8 42.2 42.8 42.8 ...
#>  $ lon              : num  -4.25 -4.75 -4.75 -5.25 -5.75 -3.75 -4.25 -5.25 -6.75 -6.25 ...
```

## 1. Network

Each unit needs an id, the id of the unit downstream, its area and its
centre. The routing length defaults to the distance between centres.
Here the upstream areas of the DDM30 table are kept as given.

``` r

net <- gr_network(x$network$id, x$network$down, x$network$area_km2, x$network$lat, x$network$lon,
                  upstream_area_km2 = x$network$upstream_area_km2)
head(net)
#>      id  down area_km2 upstream_area_km2   lat   lon length_km
#> 1 35470 35116  2269.85           2269.85 42.75 -4.25  55.59753
#> 2 35469 35115  2269.85           2269.85 42.75 -4.75  55.59753
#> 3 35115 34768  2288.05           4557.89 42.25 -4.75  55.59753
#> 4 35468 35113  2269.85           2269.85 42.75 -5.25  69.07451
#> 5 35467 35113  2269.85           2269.85 42.75 -5.75  55.59753
#> 6 35117 35116  2288.05           2288.05 42.25 -3.75  41.15424
```

## 2. Human influence

Land cover and irrigated areas are yearly tables (years × units).
Irrigation demand needs the reference PET, so we compute it first;
domestic and industrial use are given in m3/yr and spread evenly over
the days.

``` r

d <- x$dates; yrs <- as.integer(format(d, "%Y")); doy <- as.numeric(format(d, "%j"))
E0 <- sapply(seq_len(nrow(net)), function(j)
  pet_hargreaves(doy, net$lat[j], x$tmean[, j], x$tmin[, j], x$tmax[, j]))
colnames(E0) <- net$id
irr <- irrigation_need(x$precip, E0, d, x$irr_frac, x$crop_calendar)
ndays <- ifelse((yrs %% 4 == 0 & yrs %% 100 != 0) | yrs %% 400 == 0, 366, 365)
use <- yearly_to_daily(x$water_use, yrs) / ndays                      # m3/day
human <- list(landcover = gr_landcover(forest = x$forest, urban = x$urban),
              wateruse = gr_wateruse(irrigation = irr, other = use),
              reservoirs = gr_reservoirs(x$dams))
```

## 3. Run with parameters from a global field

`all_gauged = TRUE` gives every unit its own parameter set;
[`gr_param_table()`](https://danielmerbet.github.io/gr4jwq/reference/gr_param_table.md)
takes them from a table.

``` r

m <- gr_setup(net, d, x$precip, x$tmean, x$tmin, x$tmax, hypso = x$hypso, elevation = x$elevation,
              all_gauged = TRUE, landcover = human$landcover, wateruse = human$wateruse,
              reservoirs = human$reservoirs)
#> Warning in CreateInputsModel.GRiwrm(griwrm, DatesR = dates, Precip = P, : 'Qmin' would include the following columns 35470, 35469, 35468, 35467, 35117, 35114, 35111, 34773, 34409, 34408, 34040, 34039, 34772, 35115, 35116, 35112, 34407, 34406, 34771, 35113, 34770, 34769, 34768, 34405.
#>  Zero values are applied by default.
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
#> Warning in airGR::CreateInputsModel(FUN_MOD = x, ...): 'Qupstream' contains NA
#> values: model outputs will contain NAs
m
#> gr_model: 24 units (24 parameter nodes), 1979-01-01 to 2016-12-31
#>   land cover: forest crop coefficient 1.20, 4 urban direct-runoff nodes
#>   water use: 24 diversion nodes, river demand 1.490 km3/yr
#>   reservoirs: 13 (8 irrigation), 4.07 km3
run <- gr_run(m, gr_param_table(m, x$params_global), warmup_years = 3, outputs = "all")
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in (function (FUN_MOD, InputsModel, IndPeriod_WarmUp = NULL,
#> IndPeriod_Run, : model states initialisation not defined: default configuration
#> used
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r34039' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34039']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34039' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r34040' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34040']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34040' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r34408' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34408']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34408' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r34409' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34409']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34409' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r35111' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35111']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35111' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r35467' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35467']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35467' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r35468' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35468']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35468' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r35469' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35469']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35469' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r35470' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35470']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35470' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r34772' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34772']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34772' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r35112' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35112']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35112' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r34770' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34770']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34770' = c(Vmax, celerity)))`
#> Warning in CreateCalibOptions.RunModel_Reservoir(IM, FixedParam = FP, ...): The node 'r35113' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35113']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35113' = c(Vmax, celerity)))`
```

Observed first: the GRDC-Caravan discharge is in mm/day over the GRDC
catchment area; convert it to m3/s.

``` r

g <- x$gauges
obs_m3s <- sweep(x$discharge, 2, g$area_obs_km2 * 1000 / 86400, "*")
sim_m3s <- gr_discharge(run, g$unit)
dr <- d[run$run]
k <- dr >= as.Date("2000-01-01") & dr < as.Date("2005-01-01")
plot(dr[k], obs_m3s[run$run, 2][k], type = "l", col = "black", xlab = "", ylab = "m3/s",
     main = paste("Douro,", g$name[2]))
lines(dr[k], sim_m3s[k, 2], col = "#2a6fb0")
legend("topright", c("observed (GRDC-Caravan)", "simulated, global field parameters"), col = c("black", "#2a6fb0"), lty = 1, bty = "n")
```

![](douro_files/figure-html/plot-run-1.png)

## 4. Calibrate on the gauges

The gauge units are calibrated from upstream to downstream; every other
unit takes the parameters of the first gauge downstream. Observations go
in mm/day over the model’s upstream area of the gauge unit.

``` r

gauges <- data.frame(gauge_id = g$gauge_id, unit = g$unit)
up <- net$upstream_area_km2[match(g$unit, net$id)]
obs_mm <- sweep(x$discharge, 2, g$area_obs_km2 / up, "*")
cal <- sapply(seq_len(nrow(g)), function(i) yrs >= g$cal_start[i] & yrs <= g$cal_end[i])
colnames(cal) <- g$gauge_id
mc <- gr_setup(net, d, x$precip, x$tmean, x$tmin, x$tmax, hypso = x$hypso, elevation = x$elevation,
               gauges = gauges, landcover = human$landcover, wateruse = human$wateruse,
               reservoirs = human$reservoirs)
cb <- gr_calibrate(mc, obs_mm, cal, warmup_years = 3)
rc <- gr_run(mc, cb$param, warmup_years = 3)
for (i in seq_len(nrow(g))) {
  v <- yrs[rc$run] >= g$val_start[i] & yrs[rc$run] <= g$val_end[i]
  print(round(kge(gr_discharge(rc, g$unit[i], "mm")[v, 1], obs_mm[rc$run, i][v]), 3))
}
```

## 5. Water quality

GR4J-WQ runs on the daily fluxes of a run with `outputs = "all"`. The
example has the N land budgets; for P only point sources and the
background (see `README_douro.md`).

``` r

p_agri <- x$p_point * 0                                     # add your agricultural P here
wq <- gr4jwq(run, wq_inputs(x$n_agri, x$n_nat, x$n_point, p_agri, x$p_point, land_km2 = x$land_km2,
                            lakes = x$lakes, dam_area = x$dams[, c("unit", "year", "area_km2", "cap_m3")]))
round(wq$N$budget / wq$N$budget[["sources"]], 3)
#>    sources     outlet    streams    channel       lake  reservoir abstracted 
#>      1.000      0.607      0.101      0.064      0.000      0.091      0.138
u <- g$unit[2]                                              # the larger gauge
plot(dr, wq$N$conc[, u], type = "l", col = "#2a6fb0", xlab = "", ylab = "TN (mg/L)", main = paste("TN at", g$name[2]))
```

![](douro_files/figure-html/wq-1.png)
