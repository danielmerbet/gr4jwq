# Model description: hydrology and water use

This document describes the equations and choices of the hydrological
part of gr4jwq, and the reason for each. The water-quality module is
described in
[`vignette("gr4jwq-science")`](https://danielmerbet.github.io/gr4jwq/articles/gr4jwq-science.md);
a worked example is in
[`vignette("douro")`](https://danielmerbet.github.io/gr4jwq/articles/douro.md).

## 1. Structure

The model domain is a **river network of units**: grid cells, sub-basins
or any other areas, each with one downstream neighbour
([`gr_network()`](https://danielmerbet.github.io/gr4jwq/reference/gr_network.md)).
Every unit runs the same lumped model on its own forcing:

    precipitation, air temperature
          │
    CemaNeige snow routine (5 elevation layers)
          │  rain + melt
    GR4J production and routing stores ──► unit runoff (QR + QD)
          │
    lag routing to the next unit (celerity, m/s)

The network is handled by **airGRiwrm** (Dorchies et al.): every unit is
one node; routing between units is airGR’s lag routing over the distance
between unit centres (or a length you give). Human influence enters as
extra nodes on the same network: urban direct runoff, water-use
diversions and reservoirs (sections 4–6).

## 2. Rainfall–runoff and snow

- **GR4J** (Perrin et al. 2003): four parameters, X1 production store
  capacity (mm), X2 groundwater exchange coefficient (mm/day), X3
  routing store capacity (mm), X4 unit hydrograph time base (days).
- **CemaNeige** (Valéry et al. 2014): degree-day snow routine on 5
  elevation layers of equal area, with two parameters (CN1 weighting
  coefficient of the snow-pack thermal state, CN2 degree-day melt
  factor). The layers come from the elevation distribution of the unit
  (`hypso`: minimum, percentiles 1–99, maximum); precipitation and
  temperature are extrapolated to the layers with airGR’s altitudinal
  gradients.
- **Celerity** (m/s): the routing parameter of every unit that has a
  unit upstream.

All of these are the airGR implementations, used unchanged.

## 3. Potential evapotranspiration

Reference evapotranspiration (mm/day) from daily temperature, Hargreaves
& Samani (1985) in the FAO-56 form (Allen et al. 1998, Eq. 52):

    ET0 = 0.0023 Ra (Tmean + 17.8) sqrt(Tmax − Tmin)

with Ra the extraterrestrial radiation (FAO-56 Eqs. 21–25) in mm/day.
Oudin et al. (2005) is available as `pet = "oudin"`, and any PET series
can be given as a matrix.

*Why Hargreaves:* it needs only temperature, which climate-model forcing
always provides. In a test on 528 gauged catchments worldwide, GR4J
calibrated with Hargreaves–Samani or with Oudin PET had the same
validation skill (median KGE’ 0.71 with both; no climate class with a
meaningful difference), as Oudin et al. (2005) found: the calibration
absorbs the PET formula.

## 4. Land cover

GR4J keeps its four parameters; land cover acts on the inputs
([`gr_landcover()`](https://danielmerbet.github.io/gr4jwq/reference/gr_landcover.md)).

- **Forest:** a crop coefficient on the reference PET (FAO-56: ETc = Kc
  ET0). GR4J receives `ET0 × (1 + (Kc_forest − 1) × forest fraction)`,
  short vegetation Kc = 1 (Hargreaves is a grass reference). Kc_forest =
  1.2 by default. It was chosen on observed discharge: at 47 gauges
  whose catchments lost more than 5 % forest between their calibration
  and validation periods, the validation volume bias fell most with
  1.1–1.2 (median \|β − 1\| 0.13 → 0.10), and 1.2 lies within the range
  implied by Zhang et al. (2001).
- **Urban areas:** half of the rain on the urban fraction runs off
  directly to the river of the unit (WaterGAP 2.2d rule, Müller Schmied
  et al. 2021); GR4J receives the rest.

The reference PET itself does not depend on land cover.

## 5. Irrigation and water use

**Net irrigation requirement**
([`irrigation_need()`](https://danielmerbet.github.io/gr4jwq/reference/irrigation_need.md)),
Döll & Siebert (2002), per crop group and day:

    Inet = max(0, Kc ET0 − Peff)
    Peff = P10 (4.17 − 0.2 P10) / 4.17   if P10 < 8.3 mm/day,   4.17 + 0.1 P10 otherwise

P10 is the 10-day mean precipitation (3-day for rice). Kc follows the
FAO-56 crop curves (Tables 11–12: initial, development, mid-season and
late stages, scaled to the planting and maturity days of the crop
calendar); perennial crops use a constant Kc. The requirement is
multiplied by the irrigated fraction of each crop in the unit.

**Water use**
([`gr_wateruse()`](https://danielmerbet.github.io/gr4jwq/reference/gr_wateruse.md))
is net abstraction: only the consumptive part (net irrigation, domestic
and industrial consumption) leaves the river; the return flow stays in
the river of the same unit, as in WaterGAP (Döll et al. 2012). A
groundwater share can be given per unit; only the surface-water share is
taken from the river. Abstraction is an airGRiwrm diversion node at the
unit outlet: it never takes more than the river holds, and the actual
abstraction is reported.

## 6. Reservoirs

The dams of a unit are lumped into one reservoir node just below the
unit
([`gr_reservoirs()`](https://danielmerbet.github.io/gr4jwq/reference/gr_reservoirs.md));
its capacity grows with the construction years of the dams. Releases
follow Hanasaki et al. (2006), as restated in Abeshu et al. (2023):

- provisional monthly release r′: the mean inflow i_a for non-irrigation
  reservoirs; for irrigation reservoirs `i_a/2 (1 + d/d_a)` if d_a ≥ 0.5
  i_a, else `i_a + d − d_a`, with d the consumptive demand of the
  reservoir unit and the 5 units downstream (WaterGAP);
- release coefficient k = S_start / (0.85 C), set at the start of each
  operational year;
- release r = k r′ if C / annual inflow ≥ 0.5; otherwise a weighted mean
  of k r′ and the month’s inflow;
- daily: release = min(storage, r); spill above the capacity.

Releases are recomputed on every model run from that run’s inflow (an
airGRiwrm regulation function), so during calibration the reservoirs
respond to the parameters being tried. Fixing releases from a
preliminary run made the calibration ignore everything upstream of dams.
The storage starts at half the capacity (empty for a dam not yet built),
so a dam fills from its own inflow.

## 7. Calibration

[`gr_calibrate()`](https://danielmerbet.github.io/gr4jwq/reference/gr_calibrate.md)
calibrates the units with a gauge, from upstream to downstream, each
with the simulated inflow from upstream (airGRiwrm). Units between
gauges take the parameters of the first gauge downstream, with X4 scaled
by (unit area / gauge sub-basin area)^0.3 (Lobligeois 2014).

- **Objective:** KGE′ (Kling et al. 2012), which balances correlation,
  bias and variability.
- **Monthly gauges:** where only monthly discharge exists, KGE′ on
  monthly means of the days with observations (`monthly =`). Daily
  dynamics are then less constrained: expect more extreme parameter
  sets.
- **Optimiser:** airGR’s Michel algorithm (grid screening, then steepest
  descent), 3,000–9,000 model runs per gauge.
- **Split-sample:** calibrate on one period and evaluate on another
  (Klemeš 1986). In dry catchments whose climate changes between the two
  periods, calibrating on the whole record is more robust (Coron et
  al. 2012; Shen et al. 2022).

## 8. Ungauged units

[`gr_transfer()`](https://danielmerbet.github.io/gr4jwq/reference/gr_transfer.md)
gives every unit the parameters of its first calibrated gauge downstream
(X4 scaled as above); units without one take a `fallback` table, for
example a regression on climate and landscape descriptors. In tests on
large basins, downstream donors gave much better discharge in nested
basins than descriptor regressions alone (Amazon: median KGE′ 0.52 →
0.84 at calibration gauges with donor parameters).

## 9. Known limitations

- **Dry regions.** GR4J has no explicit transmission losses, floodplain
  or wetland evaporation, or focused groundwater recharge. In arid and
  semi-arid basins (Murray–Darling, Orange, Colorado, the Sudd on the
  Nile) the model can carry far too much water; calibration then pushes
  X2 to extreme losses. Treat results there with care.
- **No groundwater store** separate from GR4J’s routing store, and no
  explicit open-water evaporation from reservoirs.
- **Snow:** CemaNeige has no maximum snow pack; in glaciated cells snow
  can accumulate without limit over long runs.
- **Parameters are poorly identified** in many catchments
  (equifinality): compare methods by discharge skill, not by parameter
  values.

## References

- Abeshu, G. W., et al. (2023). Enhancing the representation of water
  management in global hydrological models. Geosci. Model Dev. 16, 5449.
  <doi:10.5194/gmd-16-5449-2023>
- Allen, R. G., Pereira, L. S., Raes, D., Smith, M. (1998). Crop
  evapotranspiration. FAO Irrigation and Drainage Paper 56.
- Coron, L., et al. (2012). Crash testing hydrological models in
  contrasted climate conditions. Water Resour. Res. 48, W05552.
  <doi:10.1029/2011WR011721>
- Döll, P., Siebert, S. (2002). Global modeling of irrigation water
  requirements. Water Resour. Res. 38(4). <doi:10.1029/2001WR000355>
- Döll, P., et al. (2012). Impact of water withdrawals from groundwater
  and surface water on continental water storage variations. J. Geodyn.
  59–60, 143–156. <doi:10.1016/j.jog.2011.05.001>
- Hanasaki, N., Kanae, S., Oki, T. (2006). A reservoir operation scheme
  for global river routing models. J. Hydrol. 327, 22–41.
  <doi:10.1016/j.jhydrol.2005.11.011>
- Hargreaves, G. H., Samani, Z. A. (1985). Reference crop
  evapotranspiration from temperature. Appl. Eng. Agric. 1(2), 96–99.
- Klemeš, V. (1986). Operational testing of hydrological simulation
  models. Hydrol. Sci. J. 31, 13–24.
- Kling, H., Fuchs, M., Paulin, M. (2012). Runoff conditions in the
  upper Danube basin under an ensemble of climate change scenarios. J.
  Hydrol. 424–425, 264–277. <doi:10.1016/j.jhydrol.2012.01.011>
- Lobligeois, F. (2014). Mieux connaître la distribution spatiale des
  pluies améliore-t-il la modélisation des crues? PhD thesis,
  AgroParisTech.
- Müller Schmied, H., et al. (2021). The global water resources and use
  model WaterGAP v2.2d. Geosci. Model Dev. 14, 1037–1079.
- Oudin, L., et al. (2005). Which potential evapotranspiration input for
  a lumped rainfall–runoff model? J. Hydrol. 303, 290–306.
- Perrin, C., Michel, C., Andréassian, V. (2003). Improvement of a
  parsimonious model for streamflow simulation. J. Hydrol. 279, 275–289.
  <doi:10.1016/S0022-1694(03)00225-7>
- Shen, H., Tolson, B. A., Mai, J. (2022). Time to update the
  split-sample approach in hydrological model calibration. Water Resour.
  Res. 58, e2021WR031523.
- Valéry, A., Andréassian, V., Perrin, C. (2014). ‘As simple as possible
  but not simpler’: what is useful in a temperature-based
  snow-accounting routine? Part 2. J. Hydrol. 517, 1176–1187.
  <doi:10.1016/j.jhydrol.2014.04.058>
- Zhang, L., Dawes, W. R., Walker, G. R. (2001). Response of mean annual
  evapotranspiration to vegetation changes at catchment scale. Water
  Resour. Res. 37, 701–708.
