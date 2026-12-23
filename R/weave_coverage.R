#' Perform enrichtment analysis from a weave
#' @name weave_coverage-methods
#' @rdname weave_coverage-methods
#' @param x a `multifactor`
#' @param .path Either a `formula` or a `character vector` of length 2 with the
#'     names of the desired combination of feature types.
#' @param .data Optional `Character vector`. Lists observed features from the
#'     found within the first element of `.path`. Alternatively, a `data.frame`
#'     with the same information. (Also see `.data_column` argument).
#' @param metric `Character scalar`.
#'     One or more of `'set_count'`, `'set_size'`, `'coverage'`.
#'     All are returned by default.
#' @param out.format `Character scalar`.
#'     One of `'linkmap'`, `'matrix'`.
#' @param .data_column `Character scalar`. if `.data` is a table, where to find
#'     feature IDs
#' @param subset `Logical scalar`. Whether to drop levels of the 'from' feature
#'     type that don't satisfy conditions in '.path' (Default: `TRUE`).
#'     `test_enrich()` calls `weave_coverage()` with `subset = FALSE`.
#' @returns a `linkmap` or `matrix` with the desired coverage information in
#'     the @metadata slot.
#' @examples
#' # Load the quick brown fox data set
#' x <- quickbrownfox()
#' .data <- c("t", "h", "e", "f", "o", "x")
#'
#' # Use '.path' to control coverage thresholds
#' (res1 <- weave_coverage(x, letter ~ word ~ constituent, .data))
#' (res2 <- weave_coverage(x, letter : word ~ constituent, .data))
#' (res3 <- weave_coverage(x, letter ~ word > 0.5 ~ constituent, .data))
#' (res4 <- weave_coverage(x, letter : word ~ constituent > 0.3, .data))
#'
#' test_enrich(res1)
#' test_enrich(res2)
#' test_enrich(res3)
#' test_enrich(res4)
NULL

.coverage_metrics <- c("set_count", "set_size", "coverage")

S7::method(weave_coverage, multifactor) <- function(
    x, .path, .data = NULL, subset = TRUE,
    metric = c("set_count", "set_size", "coverage"),
    out.format = c("linkmap", "matrix"), .data_column = "row.names"
) {
  metric <- match.arg(
    metric, .coverage_metrics,
    several.ok = TRUE
  )
  out.format <- match.arg(out.format, c("linkmap", "matrix"))

  pf <- .check_parse_path(x, .path, "weave_coverage")
  pf <- .pf_set_coverage_default_tail(pf)
  .data <- .check_parse_data_factor(x, .pf_head(pf), .data, .data_column)

  element_shift <- .need_bw_weave_element(pf)

  if(element_shift) {
    res <- .coverage_element_shift(x, pf, .data)
    e_type <- unique(as.character(pf[["cov_element"]]))[2L]
    .data <- .check_parse_data_factor(x, e_type, res[[2L]], .data_column)
    # .data <- .data_factor(levels(x)[[e_type]], res[[2L]], .data_column)
    res <- res[[1L]]

  } else {
    res <- .component_apply(
      pf, .weave_cov_full_path, x = x, .data = .data, .bind = TRUE
    )
    e_type <- unique(as.character(pf[["cov_element"]]))
  }

  if(NROW(res) > 1L) {
      res <- .background_weave(x, pf, res, e_type)
  }

  if(subset) {
    res <- .eval_sub_res(pf, res)
  }
  if(NROW(res) == 0L | length(dim(res)) != 2L) stop(
    "Path exists, but no features in '.data' passed the defined threshold.",
    call. = FALSE
  )
  res[["element_type"]] <- e_type

  col_order <- c(.pf_from_to(pf), "element_type", metric)

  res <- as_linkmap(res[col_order])

  if (out.format == "matrix") {
    res <- `as.matrix.multifactor::linkmap`(res)
  } else {
    res@.data <- .data
  }
  res
}

#' @importFrom forcats fct
#' @noRd
.check_parse_data_factor <- function(x, i, .data, .data_column) {
  levels <- levels(x)[[i]]
  .data <- .data_coverage_to_vector(.data, .data_column)
  .check_data_in_linkmap(levels, .data)
  .data <- forcats::fct(.data, levels)
  .data
}


#' Take the coverage .data arg and return a character vector.
#' @noRd
#'
.data_coverage_to_vector <- function(.data, .i = "row.names") {
  if (!length(.data)) {
    res <- NULL
  } else if (is.factor(.data)) {
    res <- as.character(.data)
  } else if (is.character(.data)) {
    res <- .data
  } else {
    if (.i == "row.names") {
      res <- row.names(.data)
    } else {
      res <- as.character(.data[[.i]])
    }
  }
  res
}


.check_data_in_linkmap <- function(levels, .data) if(
  any(i <- !.data %in% levels)
) stop(
  "User-provided '.data' must be elements from the first linkmap column.",
  "\n  variables not in linkmap: '", paste(.data[i], collapse = "', '"), "'."
)

.coverage_element_shift <- function(x, pf, .data) {
  pf_tail <- pf[.pf_where_new_element(pf), , drop = FALSE]
  pf_head <- pf[!.pf_where_new_element(pf), , drop = FALSE]

  from    <- .pf_head(pf_head)
  to      <- .pf_tail(pf_tail)
  e_type  <- intersect(.pf_from_to(pf_head), .pf_from_to(pf_tail))

  res_head <- .component_apply(
    pf_head, .weave_cov_full_path, x = x, .data = .data, .bind = TRUE
  )
  res_head <- .eval_sub_res(pf_head, res_head)

  .data_tail <- .data_shift(res_head, e_type)
  res_tail   <- .component_apply(
    pf_tail, .weave_cov_full_path, x = x, .data = .data_tail, .bind = TRUE
  )
  res <- .merge_coverage_elements(x, res_head, res_tail, from, e_type, to)
  list(res = res, .data = .data_tail)
}



.pf_sub_e <- function(pf, e) `[.data.frame`(
  pf, pf[["cov_element"]] == e, , drop = FALSE
)

.pf_set_coverage_default_tail <- function(pf) {
  if(!.check_pf_uses_coverage(pf)) {
    pf[["cov_operator"]][NROW(pf)] <- ">"
    pf[["cov_value"]][NROW(pf)] <- 0
  }
  pf
}

.weave_cov_full_path <- function(x, pf, .data) {
  # Take unmodified terms
  terms_pf <- terms(pf)
  pf <- .pf_set_coverage_default_tail(pf)

  # check path length:
  if (NROW(pf) == 1) {
    x   <- x[[.rows_with_col(x@map, terms_pf)]]
    res <- .linkmap_add_coverage(x, terms_pf, .data)
  } else {
    res <- .coverage_for_loop(x, pf, terms_pf, .data)
  }
  res
}

.merge_coverage_elements <- function(x, res_head, res_tail, from, e_type, to) {
  res <- Matrix::`%&%`(
    `as.matrix.multifactor::linkmap`(as_linkmap(res_head), c(from, e_type)),
    `as.matrix.multifactor::linkmap`(as_linkmap(res_tail), c(e_type, to))
  )
  res <- as_linkmap(res)
  levels(res) <- levels(x)[c(from, to)]

  res <- merge.data.frame(
    res, unique.data.frame(res_tail[c(to, .coverage_metrics)]),
    by = to, all.x = TRUE
  )
res
}



.eval_sub_res <- function(pf, res) {
  cov_expr <- tail(paste(pf[["cov_operator"]], pf[["cov_value"]]), 1L)
  keep <- eval(parse(text = paste("coverage", cov_expr)), res)
  res <- res[keep, , drop = FALSE]
  res
}

.data_shift <-
  function(res, element_type) unique(as.character(res[[element_type]]))


.background_weave <- function(x, pf, res, e_type) {
  terms_pf <- terms(pf)
  pf_e <- .pf_sub_e(pf, e_type)
  from_to <- intersect(.pf_from_to(pf_e), .pf_from_to(pf))

  pf_e[["cov_operator"]] <- ">="
  pf_e[["cov_value"]] <- 0

  x_bw <- unique.data.frame(.component_apply(
    pf_e, .weave_cov_full_path, x = x, .data = NULL, .bind = TRUE
  )[c(from_to, "set_size")])

  res <- .backweave_adjust_res(res, x_bw, terms_pf, e_type)
  res
}

.need_bw_weave_element <- function(pf) any(.pf_where_new_element(pf))

.pf_where_new_element <-
  function(pf) pf[["cov_element"]] != pf[["cov_element"]][1L]

.backweave_adjust_res <- function(res, x_bw, terms_pf, e_type) {
  to_from <- c(tail(terms_pf, 1L), terms_pf[1L])
  x_bw <- as.data.frame(x_bw)

  res <- sort_by.data.frame(
    merge(res[c(to_from, "set_count")], x_bw, all.x = TRUE ),
    stats::reformulate(to_from)
    )

  res[["coverage"]] <- res[["set_count"]] / res[["set_size"]]
  res
}

.coverage_for_loop <- function(x, pf, terms_pf, .data) {
  terms_list <- .coverage_get_terms_list(terms_pf, .check_pf_cov_bool(pf))
  cov_exprs <- .pf_cov_exprs(pf)

  for(i in seq_along(terms_list)) {
    x <- .weave_coverage_by_args(x, terms_list[[i]], cov_exprs[[i]], .data)
  }
  res <- x[[.rows_with_col(x@map, .pf_from_to(pf))]]
  as.data.frame(res)
}


.pf_cov_exprs <- function(pf) {
  cov_i <- .check_pf_cov_bool(pf)
  stopifnot("No coverage in path_frame input" = any(cov_i))

  res <- paste(pf[["cov_operator"]], pf[["cov_value"]])[cov_i]
  if(!tail(cov_i, 1L)) {
    res <- c(res, ">= 0")
  }
  res
}

.weave_coverage_by_args <- function(x, terms_list, cov_exprs, .data) {

  lm <- .weave_full_path(x, terms_list)
  from_to <- terms_list[c(1L, length(terms_list))]
  lm <- .linkmap_add_coverage(
    lm, from_to, .data, .coverage_metrics
  )
  lm <- lm[eval(parse(text = paste("coverage", cov_exprs)), lm), , drop = FALSE]

  # Add to multifactor x
  x <- augment(x, as_linkmap(lm))
  x
}


.coverage_get_terms_list <- function(x, cov_i) {
  which_cov <- which(cov_i)
  if(max(which_cov) + 1L == length(x)) {
    from_i <- c(1L, which_cov[-length(which_cov)] + 1 )
    to_i <- c(which_cov + 1)
  } else {
    from_i <- c(1L, which_cov + 1 )
    to_i <- c(which_cov + 1, length(x))
  }
  if( length(from_i) == 1L ) {
    res <- list( x[seq_len(to_i)] )
  } else {
    res <- vector("list", length = length(from_i))
    res[[1L]] <- x[seq_len(to_i[1L])]
    res[seq.int(from = 2L, to = length(res))] <- lapply(
      seq_along(from_i[-1]) + 1,
      function(i) x[c(1L, seq.int(from_i[i], to_i[i]))]
    )
  }
  res
}


#' given a linkmap x, calculate enrichment of all_terms positions 1 ~ 2,
#' with optional .data character vector
#' @noRd
.linkmap_add_coverage <- function(x, all_terms, .data = NULL, metric) {
  unit_term <- all_terms[[1L]]
  set_term <- all_terms[[2L]]
  if(colnames(x)[2] == unit_term) {
    x <- `rev.multifactor::linkmap`(x)
  }
  x <- as.data.frame(x)
  if (length(.data)) {
    unit_obs <- x[x[[unit_term]] %in% .data, ]
  } else {
    unit_obs <- x
  }
  .calc_coverage_cont_table(x, unit_obs, set_term, metric)
}

#' @importFrom stats reformulate
.calc_coverage_cont_table <- function(bg, obs, set_term, metric) {
  tot_set <- pmax.int(
    c(tapply(bg, INDEX = stats::reformulate(set_term), FUN = NROW)), 1L
  )
  obs_set <- c(tapply(obs, INDEX = stats::reformulate(set_term), FUN = NROW))
  val <- data.frame(
    set_count = obs_set,
    set_size  = tot_set,
    coverage  = obs_set / tot_set
  )[metric]

  metadata <- val[match(bg[[set_term]], row.names(val)), , drop = FALSE]
  observed <- bg[[1L]] %in% obs[[1L]]
  res <- cbind.data.frame(bg, observed, metadata)

  row.names(res) <- NULL
  return(res)
}


#' @title Get and set `cov_element` in a `path_frame`.
#' @name cov_element
#' @description Helper functions to access and modify the 'element' to be used
#'     for coverage calculations.
#' @seealso [weave_coverage-methods()]
#' @param x `path_frame`
#' @param value `Character scalar`, must exist in `terms(x)`.
#' @rdname cov_element
#' @param value `Character scalar` name of the term in the path that should be
#'     set as the element for enrichment analysis.
#' @returns A `character vector` of length 1 or 2, or a `path_frame` when using
#'     `<-` assignment.
#' @export
#' @examples
#' set.seed(2612)
#' x <- random_path_frame(n_steps = 4L)
#' cov_element(x)
#' cov_element(x) <- "c"
#' x
#'
cov_element <- function(x) {
  stopifnot(
    "'x' must be a path_frame" = S7::S7_inherits(x, path_frame),
    "No column named 'cov_element' in 'x'." = "cov_element" %in% colnames(x)
  )
  unique(x[["cov_element"]])
}

#' @export
#' @rdname cov_element
#'
`cov_element<-` <- function(x, value) {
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
