# gr4jwq

A semi-distributed rainfall–runoff and river water-quality model for any
river network: grid cells or sub-basins, from one catchment to the
globe. Free to use for any purpose under the GPL-3.

Website with the documentation: <https://danielmerbet.github.io/gr4jwq/>

Built on [airGR](https://cran.r-project.org/package=airGR) (GR4J, Perrin
et al. 2003; CemaNeige, Valéry et al. 2014) and
[airGRiwrm](https://cran.r-project.org/package=airGRiwrm) (networks,
routing, water use, reservoirs).

## What it adds to airGR / airGRiwrm

| Module | Function | Method |
|----|----|----|
| River network | [`gr_network()`](https://danielmerbet.github.io/gr4jwq/reference/gr_network.md) | any units with a downstream link; routing lengths from coordinates |
| Potential evapotranspiration | [`pet_hargreaves()`](https://danielmerbet.github.io/gr4jwq/reference/pet_hargreaves.md) | Hargreaves–Samani, FAO-56 form (Oudin also available) |
| Land cover | [`gr_landcover()`](https://danielmerbet.github.io/gr4jwq/reference/gr_landcover.md) | forest crop coefficient on the reference PET (Kc 1.2); urban direct runoff (WaterGAP) |
| Irrigation | [`irrigation_need()`](https://danielmerbet.github.io/gr4jwq/reference/irrigation_need.md) | net requirement, Döll & Siebert (2002), FAO-56 crop coefficients |
| Water use | [`gr_wateruse()`](https://danielmerbet.github.io/gr4jwq/reference/gr_wateruse.md) | net abstraction from the river, never more than the river holds |
| Reservoirs | [`gr_reservoirs()`](https://danielmerbet.github.io/gr4jwq/reference/gr_reservoirs.md) | Hanasaki et al. (2006) rule, recomputed on every run (also during calibration) |
| Calibration | [`gr_calibrate()`](https://danielmerbet.github.io/gr4jwq/reference/gr_calibrate.md) | KGE’ on daily or monthly flows, upstream-to-downstream with simulated inflow |
| Ungauged units | [`gr_transfer()`](https://danielmerbet.github.io/gr4jwq/reference/gr_transfer.md) | parameters of the first gauge downstream, X4 scaled with area^0.3 |
| Water quality | [`gr4jwq()`](https://danielmerbet.github.io/gr4jwq/reference/gr4jwq.md), [`wq_forms()`](https://danielmerbet.github.io/gr4jwq/reference/wq_forms.md) | daily TN and TP and their forms: export-coefficient sources, IMAGE-GNM retention in streams, channels, lakes and reservoirs |
| River temperature | [`river_temperature()`](https://danielmerbet.github.io/gr4jwq/reference/river_temperature.md) | air–water regression by Köppen–Geiger group (GRQA v1.4) |

## Install

``` r

install.packages(c("airGR", "airGRiwrm"))
# from a local copy of this repository:
install.packages("path/to/gr4jwq", repos = NULL, type = "source")
```

## Use

``` r

library(gr4jwq)
net <- gr_network(id, down, area_km2, lat, lon)                       # your units
m   <- gr_setup(net, dates, precip, tmean, tmin, tmax, elevation = z,
                gauges = data.frame(gauge_id = "G1", unit = "u17"),
                wateruse = gr_wateruse(other = use_m3_per_day),
                reservoirs = gr_reservoirs(dams))
cb  <- gr_calibrate(m, obs_mm_per_day, cal_days)
run <- gr_run(m, cb$param, outputs = "all")
q   <- gr_discharge(run)                                                # m3/s, every unit
wq  <- gr4jwq(run, wq_inputs(n_agri, n_nat, n_point, p_agri, p_point))   # TN, TP
```

Inputs are plain matrices (days × units, column names = unit ids) and
tables; yearly data are matrices years × units with the years as row
names. Documentation:

- [`vignette("douro")`](https://danielmerbet.github.io/gr4jwq/articles/douro.md):
  a worked example on the upper Douro;
- [`vignette("model-description")`](https://danielmerbet.github.io/gr4jwq/articles/model-description.md):
  hydrology, water use and reservoirs: equations, choices and
  references;
- [`vignette("gr4jwq-science")`](https://danielmerbet.github.io/gr4jwq/articles/gr4jwq-science.md):
  river N and P: equations, default parameters, evaluation and
  limitations.

## Tests

`tests/test_synthetic.R` runs every module on a synthetic network (run
by `R CMD check`): calibration, the monthly criterion, irrigation,
abstraction, reservoir storage and the nutrient mass balance.

## Licence

GPL-3.
