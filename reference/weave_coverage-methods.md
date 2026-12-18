# Perform enrichtment analysis from a weave

Perform enrichtment analysis from a weave

## Arguments

- x:

  a `multifactor`

- .path:

  Either a `formula` or a `character vector` of length 2 with the names
  of the desired combination of feature types.

- .data:

  Optional `Character vector`. Lists observed features from the found
  within the first element of `.path`. Alternatively, a `data.frame`
  with the same information. (Also see `.data_column` argument).

- metric:

  `Character scalar`. One or more of `'set_count'`, `'set_size'`,
  `'coverage'`. All are returned by default.

- out.format:

  `Character scalar`. One of `'linkmap'`, `'matrix'`.

- .data_column:

  `Character scalar`. if `.data` is a table, where to find feature IDs

- subset:

  `Logical scalar`. Whether to drop levels of the 'from' feature type
  that don't satisfy conditions in '.path' (Default: `TRUE`).
  [`test_enrich()`](https://minotau-r.github.io/multifactor/reference/test_enrich-generic.md)
  calls
  [`weave_coverage()`](https://minotau-r.github.io/multifactor/reference/weave_coverage-generic.md)
  with `subset = FALSE`.

## Value

a `linkmap` or `matrix` with the desired coverage information in the
@metadata slot.

## Examples

``` r
# Load the quick brown fox data set
x <- quickbrownfox()
.data <- c("t", "h", "e", "f", "o", "x")

# Use '.path' to control coverage thresholds
(res1 <- weave_coverage(x, letter ~ word ~ constituent, .data))
#> A multifactor::linkmap data.frame S7_object: 34 rows.
#>    letter constituent
#> 1       a      object
#> 2       d      object
#> 3       e      object
#> 4       g      object
#> 5       h      object
#> 6       l      object
#> 7       o      object
#> 8       t      object
#> 9       y      object
#> 10      z      object
#>  + 24 more rows. Use `print(n = ...)` to see more rows.
#> 
#> @ levels:   2 variables: 
#>  $ letter      : 26 Levels: a ... z 
#>  $ constituent :  3 Levels: object predicate subject 
#> 
#>  and  4  metadata variables.
(res2 <- weave_coverage(x, letter : word ~ constituent, .data))
#> A multifactor::linkmap data.frame S7_object: 9 rows.
#>   letter constituent
#> 1      e      object
#> 2      h      object
#> 3      t      object
#> 4      e     subject
#> 5      f     subject
#> 6      h     subject
#> 7      o     subject
#> 8      t     subject
#> 9      x     subject
#> 
#> @ levels:   2 variables: 
#>  $ letter      : 26 Levels: a ... z 
#>  $ constituent :  3 Levels: object predicate subject 
#> 
#>  and  4  metadata variables.
(res3 <- weave_coverage(x, letter ~ word > 0.5 ~ constituent, .data))
#> A multifactor::linkmap data.frame S7_object: 9 rows.
#>   letter constituent
#> 1      e      object
#> 2      h      object
#> 3      t      object
#> 4      e     subject
#> 5      f     subject
#> 6      h     subject
#> 7      o     subject
#> 8      t     subject
#> 9      x     subject
#> 
#> @ levels:   2 variables: 
#>  $ letter      : 26 Levels: a ... z 
#>  $ constituent :  3 Levels: object predicate subject 
#> 
#>  and  4  metadata variables.
(res4 <- weave_coverage(x, letter : word ~ constituent > 0.3, .data))
#> A multifactor::linkmap data.frame S7_object: 9 rows.
#>   letter constituent
#> 1      e      object
#> 2      h      object
#> 3      t      object
#> 4      e     subject
#> 5      f     subject
#> 6      h     subject
#> 7      o     subject
#> 8      t     subject
#> 9      x     subject
#> 
#> @ levels:   2 variables: 
#>  $ letter      : 26 Levels: a ... z 
#>  $ constituent :  3 Levels: object predicate subject 
#> 
#>  and  4  metadata variables.

test_enrich(res1)
#>                term estimate    p.value   conf.low conf.high n_draws set_size
#> object       object 4.368307 0.16266342 0.47670956 60.975901       6       10
#> predicate predicate 0.931205 1.00000000 0.06799304  8.618695       6        9
#> subject     subject      Inf 0.02374582 1.05735908       Inf       6       15
#>           n_hits    n_exp      fold    log_fold
#> object         4 2.307692 1.0400000  0.05658353
#> predicate      2 2.076923 0.6419753 -0.63941028
#> subject        6 3.461538 0.6933333 -0.52837897
#>                                       method alternative      p.adj
#> object    Fisher's Exact Test for Count Data   two.sided 0.24399514
#> predicate Fisher's Exact Test for Count Data   two.sided 1.00000000
#> subject   Fisher's Exact Test for Count Data   two.sided 0.07123746
test_enrich(res2)
#>            term estimate    p.value  conf.low conf.high n_draws set_size n_hits
#> object   object 1.811641 0.64426877 0.1898632   17.5207       6       10      3
#> subject subject      Inf 0.02374582 1.0573591       Inf       6       15      6
#>            n_exp      fold  log_fold                             method
#> object  2.307692 0.7800000 -0.358454 Fisher's Exact Test for Count Data
#> subject 3.461538 0.6933333 -0.528379 Fisher's Exact Test for Count Data
#>         alternative      p.adj
#> object    two.sided 0.64426877
#> subject   two.sided 0.04749164
test_enrich(res3)
#>            term estimate    p.value  conf.low conf.high n_draws set_size n_hits
#> object   object 1.811641 0.64426877 0.1898632   17.5207       6       10      3
#> subject subject      Inf 0.02374582 1.0573591       Inf       6       15      6
#>            n_exp      fold  log_fold                             method
#> object  2.307692 0.7800000 -0.358454 Fisher's Exact Test for Count Data
#> subject 3.461538 0.6933333 -0.528379 Fisher's Exact Test for Count Data
#>         alternative      p.adj
#> object    two.sided 0.64426877
#> subject   two.sided 0.04749164
test_enrich(res4)
#>            term estimate   p.value   conf.low conf.high n_draws set_size n_hits
#> object   object 1.825742 1.0000000 0.01703597  195.6644       2        3      1
#> subject subject      Inf 0.4285714 0.19792516       Inf       2        4      2
#>         n_exp      fold  log_fold                             method
#> object   0.75 0.8888889 -0.169925 Fisher's Exact Test for Count Data
#> subject  1.00 1.0000000  0.000000 Fisher's Exact Test for Count Data
#>         alternative     p.adj
#> object    two.sided 1.0000000
#> subject   two.sided 0.8571429
```
