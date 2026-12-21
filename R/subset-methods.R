#' @title subset a multifactor by a path
#' @name subset.multifactor
#' @aliases subset.multifactor::multifactor
#' @param x `multifactor`
#' @param .path Either a `formula` or a `character vector`.
#' @param .drop.unmatched `Boolean`. Whether to drop factor levels that do not
#' @param ... Not currently used.
#' @noRd
#' @export
#'
`subset.multifactor::multifactor` <- function(
        x, .path, .drop.unmatched = FALSE, ...
) {
    if (.drop.unmatched) x <- .trim_multifactor(x)
    pf <- .check_parse_path(x, .path, "subset")
    all_terms <- terms(pf)
    .subset_by_path(x, all_terms)
}

.subset_by_path <- function(x, all_terms) {
    term_list <- lapply(
        seq_len(length(all_terms) - 1L),
        FUN = function(i) all_terms[c(i, i + 1L)]
    )
    steps <- .step_seq(term_list, x@map)
    x[steps]
}


#' @export
#'
`subset.multifactor::linkmap` <- function(x, subset, ...) {
    chkDots(...)
    if(missing(subset)) {
        return(x)
    }
    r <- eval(substitute(subset), as.data.frame(x), parent.frame())
    stopifnot("'subset' must be logical" = is.logical(r))
    r <- r & !is.na(r)
    x[r]
}

method(subset, multifactor) <- function(
        x, .path, .drop.unmatched = FALSE, ...
) `subset.multifactor::multifactor`( x, .path, .drop.unmatched )

