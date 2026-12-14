# Package index

## River network

- [`gr_network()`](https://danielmerbet.github.io/gr4jwq/reference/gr_network.md)
  : Build a river network
- [`gr_upstream()`](https://danielmerbet.github.io/gr4jwq/reference/gr_upstream.md)
  : Units upstream of a unit (itself included)
- [`gr_subnetwork()`](https://danielmerbet.github.io/gr4jwq/reference/gr_subnetwork.md)
  : Keep the units upstream of the given outlets

## Model set-up, calibration and runs

- [`gr_setup()`](https://danielmerbet.github.io/gr4jwq/reference/gr_setup.md)
  : Set up the model
- [`gr_calibrate()`](https://danielmerbet.github.io/gr4jwq/reference/gr_calibrate.md)
  : Calibrate the gauged units
- [`crit_kge_monthly()`](https://danielmerbet.github.io/gr4jwq/reference/crit_kge_monthly.md)
  : Monthly KGE' criterion for airGR / airGRiwrm calibration
- [`gr_param_table()`](https://danielmerbet.github.io/gr4jwq/reference/gr_param_table.md)
  : Parameters for every unit from a table
- [`gr_run()`](https://danielmerbet.github.io/gr4jwq/reference/gr_run.md)
  : Run the model
- [`gr_discharge()`](https://danielmerbet.github.io/gr4jwq/reference/gr_discharge.md)
  : Simulated discharge
- [`gr_outputs()`](https://danielmerbet.github.io/gr4jwq/reference/gr_outputs.md)
  : Water-balance outputs of every unit
- [`kge()`](https://danielmerbet.github.io/gr4jwq/reference/kge.md) :
  KGE' and its components

## Evapotranspiration

- [`pet_hargreaves()`](https://danielmerbet.github.io/gr4jwq/reference/pet_hargreaves.md)
  : Hargreaves-Samani potential evapotranspiration (FAO-56 form)
- [`pet_oudin()`](https://danielmerbet.github.io/gr4jwq/reference/pet_oudin.md)
  : Oudin potential evapotranspiration (airGR::PE_Oudin)

## Human influence

- [`gr_landcover()`](https://danielmerbet.github.io/gr4jwq/reference/gr_landcover.md)
  : Land-cover options
- [`yearly_to_daily()`](https://danielmerbet.github.io/gr4jwq/reference/yearly_to_daily.md)
  : Expand yearly values to days
- [`irrigation_need()`](https://danielmerbet.github.io/gr4jwq/reference/irrigation_need.md)
  : Net irrigation requirement
- [`KC_TABLE`](https://danielmerbet.github.io/gr4jwq/reference/KC_TABLE.md)
  : Default crop table (FAO-56 crop coefficients and stage lengths)
- [`gr_wateruse()`](https://danielmerbet.github.io/gr4jwq/reference/gr_wateruse.md)
  : Water-use options
- [`gr_reservoirs()`](https://danielmerbet.github.io/gr4jwq/reference/gr_reservoirs.md)
  : Reservoir options
- [`h06_release()`](https://danielmerbet.github.io/gr4jwq/reference/h06_release.md)
  : Hanasaki release of one reservoir

## Ungauged units

- [`gr_transfer()`](https://danielmerbet.github.io/gr4jwq/reference/gr_transfer.md)
  : Parameters for every unit from calibrated gauges ("hybrid" field)
- [`gr_subbasin_area()`](https://danielmerbet.github.io/gr4jwq/reference/gr_subbasin_area.md)
  : Sub-basin area of each gauge

## Water quality and temperature

- [`gr4jwq()`](https://danielmerbet.github.io/gr4jwq/reference/gr4jwq.md)
  : Run GR4J-WQ
- [`wq_inputs()`](https://danielmerbet.github.io/gr4jwq/reference/wq_inputs.md)
  : Nutrient inputs for GR4J-WQ
- [`WQ_PARAMS`](https://danielmerbet.github.io/gr4jwq/reference/WQ_PARAMS.md)
  : Default parameters of GR4J-WQ
- [`wq_forms()`](https://danielmerbet.github.io/gr4jwq/reference/wq_forms.md)
  : Nitrogen and phosphorus forms
- [`WQ_FORM_PARAMS`](https://danielmerbet.github.io/gr4jwq/reference/WQ_FORM_PARAMS.md)
  : Default nutrient-form parameters
- [`river_temperature()`](https://danielmerbet.github.io/gr4jwq/reference/river_temperature.md)
  : River water temperature from air temperature
- [`TRIVER_COEF`](https://danielmerbet.github.io/gr4jwq/reference/TRIVER_COEF.md)
  : Default river temperature regression (GRQA v1.4, 1981-2025, by
  Koppen-Geiger main group)
