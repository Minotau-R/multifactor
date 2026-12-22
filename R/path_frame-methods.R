#' Methods for path_frame S7 container class
#' @name path_frame-methods
#' @rdname path_frame-methods
#'
#' @examples
#' # Only necessary in example
#' require(generics)
#'
#' set.seed(2612)
#' x <- random_multifactor()
#'
#' # Generate a path_frame
#' p <- select_path(x, a ~ d)
#'
#' # Get formula notation for the full path:
#' formula(p)
#'
#' # Split path into components
#' components(p)
#'
#' # Adjust the coverage element
#' cov_element(p, "b")
#'
#' # Equivalently, using 'S4-style':
#' cov_element(p) <- "b"
#' p
#'
#' @param x `path_frame` on which the method should be applied.
#' @returns A `path_frame` or method-appropriate value.
NULL

S7::method(formula, path_frame) <-
  function(x) `formula.multifactor::path_frame`(x)

#' @export
#' @importFrom stats formula as.formula
#'
`formula.multifactor::path_frame` <- function(x, ...) {
  res <- .build_call_string_pf(x)

  stats::as.formula(res, globalenv())
}

#' @export
#' @rdname path_frame-methods
#' @param value `Character scalar` name of the term in the path that should be set as
#'     the element for enrichment analysis.
cov_element <- function(x, value) {
  stopifnot(
    "'x' must be a path_frame" = S7::S7_inherits(x, path_frame),
    "'value' must be part of the terms in 'x'." = value %in% terms(x),
    "No column named 'cov_element' in 'x'." = "cov_element" %in% colnames(x),
    "'value' must be character." = is.character((value <- as.character(value)))
  )
  e <- match(value, x[["from"]])
  stopifnot(
    "`cov_element()` does not support elements that reappear in a path." =
      length(e) == 1L
  )
  x[["cov_element"]] <- .pf_head(x)
  x[["cov_element"]][seq.int(e, NROW(x))] <- value
  x
}

#' @export
#' @rdname path_frame-methods
`cov_element<-` <- cov_element

S7::method(components, path_frame) <-
  function(object) `components.multifactor::path_frame`(object)

#' @export
#' @importFrom generics components
`components.multifactor::path_frame` <- function(
    object, ...
) if( !.check_pf_is_fitted(object) ) {
  list(object)
} else {
  split.data.frame(object, ~component)
}

.component_apply <- function(X, FUN, ..., .bind = FALSE) {
  if( !.check_pf_is_fitted(X) ) {
    res <- tapply(X, 1L, FUN, ..., simplify = FALSE)
  } else {
    res <- tapply(X, ~component, FUN, ..., simplify = FALSE)
  }
  if(.bind) {
    res <- do.call(rbind.data.frame, res)
  }
  res
}

.build_call_string_pf <- function(x) {
  out_len <- 1 + 2 * NROW(x)
  res <- rep(" ~ ", out_len)
  res[seq_len(out_len) %% 2 == 1L] <- `terms.multifactor::path_frame`(x)

  if (.check_pf_uses_coverage(x)) {
    colon_i <- .is_colon_shorthand(x)
    res[seq_len(out_len) %% 2 == 0L][colon_i] <- ":"

    which_vals <- which(.check_pf_cov_bool(x) & !colon_i)
    res[seq_len(out_len) %% 2 == 1L][which_vals + 1L] <- paste(
      res[seq_len(out_len) %% 2 == 1L][which_vals + 1L],
      x[["cov_operator"]][which_vals],
      x[["cov_value"]][which_vals]
    )
    # ensure valid formula in case of all colons
    if(all(colon_i)) {
      res <- c("~", res)
    }
  }

  res <- paste0(res, collapse = "")
  res
}


S7::method(terms, path_frame) <- function(x) `terms.multifactor::path_frame`(x)

#' @export
#' @importFrom stats terms
`terms.multifactor::path_frame` <- function(x, ...) as.character(
  c(x[[1L]], x[[2L]][NROW(x)])
)

S7::method(print, path_frame) <- function(x, ...) {
  from_to <- .pf_from_to(x)

  p <- .component_apply(x, `formula.multifactor::path_frame`, .bind = FALSE)

  cat(
    "A ", paste(setdiff(class(x), "data.frame"), collapse = " "),
    ".\n  A path from `", from_to[[1L]], "` to `", from_to[[2L]], "`",
    sep = ""
  )
  if (length(p) == 1L) {
    cat(":\n")
  } else {
    cat(" with ", length(p), " sub-paths:\n", sep = "")
  }
  for (i in seq_along(p)) {
    cat(paste0("[[", i, "]]\n"))
    print(p[[i]])
    cat("\n")
  }
  print.data.frame(x)
}
