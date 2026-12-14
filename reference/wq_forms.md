# Nitrogen and phosphorus forms

Splits the routed daily total into forms. N: TDN = d TN, DIN = d
logistic(alpha + beta (ln TN - lnC0)) TN with ln TN clipped to
\`lnC_clip\` (the range of the observed TN), DON = TDN - DIN, PN = (1 -
d) TN. P: fixed fractions of TP (DIP, DOP, PP; TDP = DIP + DOP).

## Usage

``` r
wq_forms(el, conc, load, forms = WQ_FORM_PARAMS)
```

## Arguments

- el:

  "N" or "P".

- conc:

  concentration of the total (mg/L), any shape.

- load:

  load of the total (kg/day), the same shape.

- forms:

  parameters, default \[WQ_FORM_PARAMS\].

## Value

named list of forms (tdn, din, don, pn or tdp, dip, dop, pp), each
list(conc, load).

## Examples

``` r
f <- wq_forms("N", conc = c(0.5, 2, 6), load = c(10, 40, 120))
sapply(f, function(x) x$conc)
#>            tdn       din       don        pn
#> [1,] 0.3895722 0.1750699 0.2145023 0.1104278
#> [2,] 1.5582888 1.1363773 0.4219115 0.4417112
#> [3,] 4.6748665 4.0859271 0.5889394 1.3251335
```
