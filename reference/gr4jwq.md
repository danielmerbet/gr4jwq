# Run GR4J-WQ

Run GR4J-WQ

## Usage

``` r
gr4jwq(
  run,
  inputs,
  params = WQ_PARAMS,
  reservoir = c("plug", "mixed"),
  local_cap = c(N = 4.65, P = 0.231)
)
```

## Arguments

- run:

  a \[gr_run()\] with \`outputs = "all"\`.

- inputs:

  \[wq_inputs()\].

- params:

  list(N = ..., P = ...), default \[WQ_PARAMS\].

- reservoir:

  "plug" or "mixed".

- local_cap:

  cap (mg/L) of the local concentration output (TN, TP).

## Value

list per element (N, P): load (kg/day leaving the unit), conc (mg/L in
the river leaving the unit), local (mg/L of the unit's own diffuse
runoff after its small streams: input for small lakes inside the unit),
budget (sources and losses per process, kg over the run); plus dates.

## Examples

``` r
x <- readRDS(system.file("extdata", "douro.rds", package = "gr4jwq"))
n <- x$network
net <- gr_network(n$id, n$down, n$area_km2, n$lat, n$lon,
                  upstream_area_km2 = n$upstream_area_km2)
# \donttest{
m <- gr_setup(net, x$dates, x$precip, x$tmean, x$tmin, x$tmax,
              hypso = x$hypso, elevation = x$elevation,
              all_gauged = TRUE, reservoirs = gr_reservoirs(x$dams))
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
#> Warning: 'Qupstream' contains NA values: model outputs will contain NAs
run <- gr_run(m, gr_param_table(m, x$params_global), outputs = "all")
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: model states initialisation not defined: default configuration used
#> Warning: The node 'r34039' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34039']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34039' = c(Vmax, celerity)))`
#> Warning: The node 'r34040' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34040']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34040' = c(Vmax, celerity)))`
#> Warning: The node 'r34408' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34408']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34408' = c(Vmax, celerity)))`
#> Warning: The node 'r34409' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34409']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34409' = c(Vmax, celerity)))`
#> Warning: The node 'r35111' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35111']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35111' = c(Vmax, celerity)))`
#> Warning: The node 'r35467' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35467']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35467' = c(Vmax, celerity)))`
#> Warning: The node 'r35468' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35468']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35468' = c(Vmax, celerity)))`
#> Warning: The node 'r35469' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35469']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35469' = c(Vmax, celerity)))`
#> Warning: The node 'r35470' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35470']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35470' = c(Vmax, celerity)))`
#> Warning: The node 'r34772' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34772']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34772' = c(Vmax, celerity)))`
#> Warning: The node 'r35112' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35112']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35112' = c(Vmax, celerity)))`
#> Warning: The node 'r34770' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r34770']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r34770' = c(Vmax, celerity)))`
#> Warning: The node 'r35113' which uses `RunModel_Reservoir` must have its parameters fixed: 
#> You can either fix these parameters afterward by using the command:
#> `CalibOptions[['r35113']]$FixedParam <- c(Vmax, celerity)`
#> Or by calling `CreateCalibOptions(InputsModel, FixedParam = list('r35113' = c(Vmax, celerity)))`
inp <- wq_inputs(x$n_agri, x$n_nat, x$n_point, p_agri = x$p_point * 0, p_point = x$p_point,
                 land_km2 = x$land_km2, lakes = x$lakes, dam_area = x$dams)
wq <- gr4jwq(run, inp)
round(wq$N$budget / wq$N$budget[["sources"]], 3)
#>    sources     outlet    streams    channel       lake  reservoir abstracted 
#>      1.000      0.743      0.100      0.068      0.000      0.091      0.000 
# }
```
