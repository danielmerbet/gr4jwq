# Default crop table (FAO-56 crop coefficients and stage lengths)

Groups follow the GGCMI crop groups. kc_ini where Table 12 gives only
group values: cereals 0.3, legumes 0.4, roots and tubers 0.5, oil crops
0.35; perennials (c3per, c4per) irrigated all year with a constant Kc.
p_days: days of the trailing precipitation mean in Peff (3 for rice).

## Usage

``` r
KC_TABLE
```

## Format

data.frame: group, kc_ini, kc_mid, kc_end (crop coefficients), l_ini,
l_dev, l_mid, l_late (stage lengths, days), p_days (days of the
precipitation mean).
