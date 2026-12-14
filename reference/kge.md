# KGE' and its components

KGE' and its components

## Usage

``` r
kge(sim, obs, dates = NULL, monthly = FALSE)
```

## Arguments

- sim, obs:

  vectors.

- dates:

  optional dates: with \`monthly = TRUE\` the score is on monthly means.

- monthly:

  logical.

## Value

named vector KGE, r, beta, gamma.

## Examples

``` r
obs <- 10 + sin(seq(0, 20, length.out = 800)); sim <- 1.1 * obs
kge(sim, obs)
#>   KGE     r  beta gamma 
#>   0.9   1.0   1.1   1.0 
```
