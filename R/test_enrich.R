#' Perform enrichment tests on relational data
#' @description
#' `test_enrich` allows to test enrichment for the target feature of a
#' multifactor or a linkmap output by `weave_coverage()` based on the origin
#' feature.
#' @importFrom S7 S7_inherits
#' @importFrom stats p.adjust
#' @param x A linkmap with coverage metadata from `weave_coverage()`.
#' @param log_base `Integer`. Base of logarithm for log-fold (default: 2).
#' @returns A data.frame with the enrichment statistics, including the following
#' variables:
#' \itemize{
#'   \item n_hits: number of unique features in 'from' observed
#'   \item expected: Expected proportion coverage
#'   \item observed: Observed proportion coverage
#'   \item fold: Fold effect size
#'   \item log_fold: Log fold effect size based on `log_base` argument
#'   \item p.value: Uncorrected p-values
#'   \item p.adj: FDR-adjusted p-values
#' }
#' @rdname test_enrich-methods
#' @name test_enrich-methods
#'
NULL

S7::method(test_enrich, multifactor) <- function(
        x, .path, .data = NULL, method = "fisher.test", method_args = list(),
        return_tibble = TRUE, minimal = FALSE, log_base = 2L, ...
) {
    method <- match.fun(method)
    x_lm <- weave_coverage(
        x = x, .path = .path, .data = .data, subset = TRUE,
        metric = .coverage_metrics, out.format = "linkmap", ...
    )

    .test_enrich.linkmap(
        x_lm, x_lm@.data, method, method_args, return_tibble, minimal, log_base
    )
}


S7::method(test_enrich, linkmap) <- function(
        x, .data = NULL, method = "fisher.test", method_args = list(),
        return_tibble = TRUE, minimal = FALSE, log_base = 2L
) .test_enrich.linkmap(
    x, .data, method, method_args, return_tibble, minimal, log_base
    )

#' @importFrom rlang inject
#' @importFrom broom tidy
#' @noRd
#'
.test_enrich.linkmap <- function(
        x, .data, method = "fisher.test", method_args = list(),
        return_tibble = TRUE, minimal = FALSE, log_base = 2L
        ) {

    stopifnot(
        "'method_args' must be a list." =
            is.list(method_args),
        "No coverage data found in @metadata property of 'x'. " =
            all(c("set_count", "set_size") %in% colnames(x@metadata))
    )
    if(missing(.data) | is.null(.data)) {
        .data <- x@.data
    }
    if(is.null(.data)) {
        stop("Cannot test enrichment; '.data' and 'x@.data' are both empty.")
    }
    i <- stats::reformulate(colnames(x)[[2L]])
    mm <- as.data.frame(x)

    # q = actual hits, m = possible hits, n = possible misses, k = n_draws
    q <- tapply(mm, i, function(xx) max(0, unique(xx[["set_count"]])))
    m <- tapply(mm, i, function(xx) max(0, unique(xx[["set_size"]])))
    n <- nlevels(.data) - unlist(m)
    k <- length(unique(.data))

    res <- .contingency_matrix_list(q, m, n, k)

    if(length(method_args) == 0L) {
        res <- lapply(res, method)
    } else {
        res <- rlang::inject(lapply(res, method, !!!method_args))
    }
    names(res) <- rownames(q)
    if(return_tibble) {
        res <- dplyr::bind_rows(lapply(res, broom::tidy), .id = "term")
        if(!minimal) res <- .add_to_res_tidy(res, q, m, n, k, log_base)
        res <- res[res[["set_size"]] != 0, ]
        res[["p.adj"]] <- stats::p.adjust(res[["p.value"]], method = "BH")
    }
    res
}

.contingency_matrix_list <- function(q, m, n, k) lapply(
    seq_along(q), function(i) matrix(
        c(q[i], k - q[i], m[i] - q[i], n[i] - k + q[i]),
        nrow = 2L)
)

.add_to_res_tidy <- function(res, q, m, n, k, log_base) {
    prop_exp <- m / (m + n)

    n_exp      <- k * (prop_exp)
    prop_obs   <- q / m
    fold       <- prop_obs / prop_exp
    log_fold   <- log(fold, log_base)

    i_end <- seq.int(which(colnames(res) == "method"), NCOL(res))

    res <- data.frame(
        res[-i_end], n_draws = k, set_size = m, n_hits = q, n_exp,
        fold, log_fold, res[i_end]
    )
    res
}

#'
#'
#' #' @importFrom stats phyper
#' .enrich_test_fisher <- function(q, m, n, k, method) {
#'     alt <- match.arg(method[["alternative"]], c("greater", "less"))
#'     p <- switch(
#'         alt,
#'         greater   = phyper(q -1L, m, n, k, lower.tail = FALSE ),
#'         less      = phyper(q, m, n, k, lower.tail = TRUE )
#'     )
#'     p
#' }

