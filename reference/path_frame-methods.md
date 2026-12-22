# Methods for path_frame S7 container class

Methods for path_frame S7 container class

## Usage

``` r
cov_element(x, value)

cov_element(x) <- value
```

## Arguments

- x:

  `path_frame` on which the method should be applied.

- value:

  `Character scalar` name of the term in the path that should be set as
  the element for enrichment analysis.

## Value

A `path_frame` or method-appropriate value.

## Examples

``` r
# Only necessary in example
require(generics)

set.seed(2612)
x <- random_multifactor()

# Generate a path_frame
p <- select_path(x, a ~ d)

# Get formula notation for the full path:
formula(p)
#> a ~ b ~ c ~ d

# Split path into components
components(p)
#> $`1`
#> A multifactor::path_frame S7_object.
#>   A path from `a` to `d`:
#> [[1]]
#> a ~ b ~ c ~ d
#> 
#>   from to cov_operator cov_value cov_element stack component
#> 1    a  b           >=         0           a FALSE         1
#> 2    b  c           >=         0           a FALSE         1
#> 3    c  d           >=         0           a FALSE         1
#> 

# Adjust the coverage element
cov_element(p, "b")
#> A multifactor::path_frame S7_object.
#>   A path from `a` to `d`:
#> [[1]]
#> a ~ b ~ c ~ d
#> 
#>   from to cov_operator cov_value cov_element stack component
#> 1    a  b           >=         0           a FALSE         1
#> 2    b  c           >=         0           b FALSE         1
#> 3    c  d           >=         0           b FALSE         1

# Equivalently, using 'S4-style':
cov_element(p) <- "b"
p
#> A multifactor::path_frame S7_object.
#>   A path from `a` to `d`:
#> [[1]]
#> a ~ b ~ c ~ d
#> 
#>   from to cov_operator cov_value cov_element stack component
#> 1    a  b           >=         0           a FALSE         1
#> 2    b  c           >=         0           b FALSE         1
#> 3    c  d           >=         0           b FALSE         1
```
