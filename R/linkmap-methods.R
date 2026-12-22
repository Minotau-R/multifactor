#' Methods for linkmap S7 container class
#' @name linkmap-methods
#' @rdname linkmap-methods
#' @examples
#' # Setup
#' a2b <- data.frame(
#'   a = sample(letters[seq(3)], 10, replace = TRUE),
#'   b = sample(LETTERS[seq(3)], 10, replace = TRUE)
#' )
#'
#' # Create linkmap
#' x <- linkmap(a2b)
#'
#' # Basic properties
#' dim(x)
#' dimnames(x)
#'
#' print(x)
#'
#' subset(x, a != "a")
#'
#' # Factor-like properties
#' levels(x)
#' nlevels(x)
#'
#' # Matrix operator can be used as shorthand for a weave between two linkmaps
#' fox <- quickbrownfox()
#' letter2word      <- fox$letter2word
#' word2constituent <- fox$word2constituent
#'
#' letter2word %*% word2constituent
#' word2constituent %*% letter2word
#'
#' @param x,object `linkmap` on which the method should be applied.
#' @returns A `linkmap`
NULL

S7::method(print, linkmap) <- function(x, n = 10L, show_metadata = FALSE, ...) {
  nr <- NROW(x)
  nrn <- nr - n
  cat("A ", paste(class(x), collapse = " "), ": ", nr, " rows.\n", sep = "")
  # Factor columns
  if (n < nr) {
    print(`class<-`(S7::S7_data(x[seq_len(n)]), "data.frame"))
    cat(" +", nrn, "more rows. Use `print(n = ...)` to see more rows.\n")
  } else {
    print(`class<-`(S7::S7_data(x), "data.frame"))
  }

  # Levels
  cat("\n@ levels:  ", length(levels(x)), "variables: \n")
  .print_levels(x)

  # Metadata
  if (prod(dim(m <- x@metadata))) {
    if(show_metadata) {
      cat("\n@ metadata:", NCOL(m), "variables: \n")
      # Dodge data.frame str header by forcing str.default:
      str(`class<-`(m, "default"), give.attr = FALSE, give.length = FALSE)
    } else {
      cat("\n and ", NCOL(m), " metadata variables.")
    }
  }
}

S7::method(rev, linkmap) <- function (x) `rev.multifactor::linkmap`(x)

#' @export
#'
`rev.multifactor::linkmap` <- function(x) {
  S7::S7_data(x) <- rev(S7::S7_data(x))
  x
}

#' @param use.names `Boolean scalar` Should names be provided.
#'     (Default: `TRUE`)
#' @noRd
#'
S7::method(nlevels, linkmap) <- function(x, use.names = TRUE) lengths(
  levels(x), use.names
)

S7::method(levels, linkmap) <- function(x) x@levels

#' @export
#'
`levels<-.multifactor::linkmap` <- function(x, value) {
  x@levels <- value
  return(x)
}

#' @export
#' @importFrom utils .DollarNames findMatches
#'
`.DollarNames.multifactor::linkmap` <-
  function(x, pattern = "") utils::findMatches(pattern, c(names(x), ".data"))

#' @export
#'
`$.multifactor::linkmap` <-
  function(x, name) if(name == ".data") x@.data else `[[`(x, name)

#' @export
#'
`$<-.multifactor::linkmap` <- function(x, name, value) {
  if(name != ".data") stop("Linkmap dollar assignment only allows `$.data <-`.")
  x@.data <- value
  x
}

#' @export
#'
`unique.multifactor::linkmap` <- function(x, incomparables = FALSE, ...) {
  if (!isFALSE(incomparables))
    .NotYetUsed("incomparables != FALSE")
  x[!duplicated(x)]
}

#' @importFrom rlang check_dots_empty0 is_missing
#' @export
#'
`[.multifactor::linkmap` <- function(x, i, ...) {
  rlang::check_dots_empty0(...)
  if (!rlang::is_missing(i)) {
    metadata <- x@metadata
    metadata <- `[.data.frame`(metadata, i, , drop = FALSE)

    x <- `class<-`(S7::S7_data(x), "data.frame")
    x <- `[.data.frame`(x, i, , drop = FALSE)

    x <- linkmap(x, metadata)
  }
  return(x)
}

#' @export
#'
`subset.multifactor::linkmap` <- function(x, subset, ...) {
  chkDots(...)
  if(missing(subset)) {
    return(x)
  }
  r <- eval(substitute(subset), .linkmap2env_with_data(x), parent.frame())
  stopifnot("'subset' must be logical" = is.logical(r))
  r <- r & !is.na(r)
  x[r]
}


#' @title Convert a linkmap to a sparse matrix.
#' Convert a linkmap to a sparse matrix object from the `Matrix` package.
#' @name as.matrix.linkmap
#' @param x a `linkmap` object.
#' @param terms id of cols in their desired order. `c(rows, cols)`.
#' @param dims length-2 integer vector of matrix dimensions.
#'     Default: `colnames(x)`
#' @param dimnames list of dimnames. (Default: `levels(x)`).
#' @param value_name Name or index of column in metadata to use as matrix
#' values. (Default: "value")
#' @param force_pattern `Boolean`. Whether to ignore value and return a sparse
#'     pattern matrix. (Default: FALSE)
#' @param ... additional arguments. Not used.
#' @importFrom Matrix sparseMatrix
#' @returns a sparse biadjacency `Matrix` with
#' @export
#' @seealso [Matrix::sparseMatrix()]
#' @examples
#' x <- random_linkmap()
#' as.matrix(x)
#'
`as.matrix.multifactor::linkmap` <- function(
    x, terms = colnames(x), dims = nlevels(x)[terms],
    dimnames = levels(x)[terms],
    value_name = "value", force_pattern = FALSE, ...
) if (all(value_name %in% colnames(x@metadata), !force_pattern)) {
  value <- x@metadata[[value_name]]
  Matrix::sparseMatrix(
    i = x[[terms[1L]]], j = x[[terms[2L]]], x = value,
    dims = dims, dimnames = dimnames, ...
  )
} else {
  Matrix::sparseMatrix(
    i = x[[terms[1L]]], j = x[[terms[2L]]],
    dims = dims, dimnames = dimnames, ...
  )
}


#' @title Convert a linkmap to a data.frame
#' Convert a linkmap back to a regular data.frame. Metadata is included.
#' @name as.data.frame.linkmap
#' @param x a `linkmap` object.
#' @param row.names,optional,... For compatibility, not currently used.
#' @importFrom S7 S7_data
#' @returns a `data.frame`
#' @examples
#' x <- random_linkmap()
#' as.data.frame(x)
#' @export
#'
`as.data.frame.multifactor::linkmap` <- function(
    x, row.names, optional, ...
) cbind(S7::S7_data(x), x@metadata)


##### linkmap utils

.colnames2name <- function(x) paste(x, collapse = "2")

.linkmap2name <- function(x) paste(names(x), collapse = "2")

.rev2name <- function(x) paste(
  rev(strsplit(x, "2", fixed = TRUE)[[1L]]), collapse = "2"
  )


.linkmap2env_with_data <- function(x) {
  .data <- x@.data
  if(!length(.data)) {
    res <- as.data.frame(x)
  } else {
    x <- as.data.frame(x)
    res <- vector("list", length = NCOL(x) + 1L)
    res[seq_len(NCOL(x))] <- c(x)
    res[[NCOL(x) + 1L]] <- .data
    names(res) <- c(colnames(x), ".data")
  }
  res
}
