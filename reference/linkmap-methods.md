# Methods for linkmap S7 container class

Methods for linkmap S7 container class

## Arguments

- x, object:

  `linkmap` on which the method should be applied.

## Value

A `linkmap`

## Examples

``` r
# Setup
a2b <- data.frame(
  a = sample(letters[seq(3)], 10, replace = TRUE),
  b = sample(LETTERS[seq(3)], 10, replace = TRUE)
)

# Create linkmap
x <- linkmap(a2b)

# Basic properties
dim(x)
#> [1] 6 2
dimnames(x)
#> [[1]]
#> [1] "1" "2" "3" "4" "5" "6"
#> 
#> [[2]]
#> [1] "a" "b"
#> 

print(x)
#> A multifactor::linkmap data.frame S7_object: 6 rows.
#>   a b
#> 1 c C
#> 2 b B
#> 3 b A
#> 4 a C
#> 5 c B
#> 6 b C
#> 
#> @ levels:   2 variables: 
#>  $ a : 3 Levels: c b a 
#>  $ b : 3 Levels: C B A 

subset(x, a != "a")
#> A multifactor::linkmap data.frame S7_object: 5 rows.
#>   a b
#> 1 c C
#> 2 b B
#> 3 b A
#> 4 c B
#> 5 b C
#> 
#> @ levels:   2 variables: 
#>  $ a : 3 Levels: c b a 
#>  $ b : 3 Levels: C B A 

# Factor-like properties
levels(x)
#> $a
#> [1] "c" "b" "a"
#> 
#> $b
#> [1] "C" "B" "A"
#> 
nlevels(x)
#> a b 
#> 3 3 

# Matrix operator can be used as shorthand for a weave between two linkmaps
fox <- quickbrownfox()
letter2word      <- fox$letter2word
word2constituent <- fox$word2constituent

letter2word %*% word2constituent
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
word2constituent %*% letter2word
#> A multifactor::linkmap data.frame S7_object: 34 rows.
#>    constituent letter
#> 1       object      a
#> 2      subject      b
#> 3      subject      c
#> 4       object      d
#> 5       object      e
#> 6    predicate      e
#> 7      subject      e
#> 8      subject      f
#> 9       object      g
#> 10      object      h
#>  + 24 more rows. Use `print(n = ...)` to see more rows.
#> 
#> @ levels:   2 variables: 
#>  $ constituent :  3 Levels: object predicate subject 
#>  $ letter      : 26 Levels: a ... z 
```
