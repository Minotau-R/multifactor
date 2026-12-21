#' Expand and modify multifactors
#' @name augment-multifactor
#' @rdname augment-multifactor
#' @aliases augment.multifactor::multifactor
#' @description
#' Generates a new `multifactor` object by cross-referencing the elements of a
#'     given `multifactor`.
#' @param x a `multifactor` or `linkmap`.
#' @param ... Name-value pairs. The name gives the name of the linkmap in the
#'     output.
#' @returns a `multifactor`.
#' @examples
#' # Only necessary in example code
#' require(generics)
#' # Generate a random multifactor
#' x <- random_multifactor()
#'
#' # Use augment to chain together operations like weave and stack, in order.
#' augment(
#'   x,
#'   weave(x, a ~ c),
#'   stack(x, a + b ~ c + d),
#'   weave(x, d ~ f)
#' )
#'
#' # Setting a linkmap to NULL by name deletes it from the multifactor
#' augment(x, a2b = NULL)
#'
NULL

#' @importFrom generics augment
#'
S7::method(augment, multifactor) <-
  function(x, ...) `augment.multifactor::multifactor`(x, ...)

#' @export
#' @rdname augment-multifactor
#' @name augment.multifactor
#' @importFrom rlang dots_list
#'
`augment.multifactor::multifactor` <- function(x, ...) {
  old_names <- rownames(x)
  dots <- rlang::dots_list(...)
  dot_names <- names(dots)
  for (i in seq_along(dot_names)) {
    res <- eval(dots[[i]], envir = x, enclos = parent.frame())
    res_name <- dot_names[i]
    if (res_name == "") {
      res_name <- .linkmap2name(res)
    }
    rev_name <- .rev2name(res_name)

    if (res_name %in% old_names) {
      x[[res_name]] <- res
    } else if (rev_name %in% old_names) {
      x[[rev_name]] <- `rev.multifactor::linkmap`(res)
    } else {
      x <- c(x, res)
    }
  }
  return(x)
}

#' Safely get all names from a multifactor as a data.frame.
#' @noRd
#'
.all_names_in_list_mf <- function(x) {
  as.data.frame.matrix(
    t(vapply(
      X = x,
      FUN = function(i) return(names(i)),
      FUN.VALUE = c(NA_character_, NA_character_)
    ))
  )
}
