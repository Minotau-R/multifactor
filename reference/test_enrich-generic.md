# Statistically estimate enrichment using relational data

`test_enrich()` is an S7 generic that computes statistical enrichment
through a relational object.

## Usage

``` r
test_enrich(x, ...)
```

## Arguments

- x:

  input object

- ...:

  additional arguments

## Value

a linkmap.

## Examples

``` r
# Available methods:
test_enrich
#> <S7_generic> test_enrich(x, ...) with 2 methods:
#> 1: method(test_enrich, multifactor::linkmap)
#> 2: method(test_enrich, multifactor::multifactor)
```
