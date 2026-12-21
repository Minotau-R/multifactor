#' path_frame utilities
#' @noRd
#' @examples
#' x <- random_multifactor()
#' .path <- a ~ b:c ~ d > 0.2 ~ e:f ~ g
#' pf <- as_path_frame(.path)
#'
NULL

.deparse_fm <- function(x) paste0(deparse(x, 500L), collapse = "")

.check_pf_is_minimal <- function(.pf) NROW(.pf) == 1L

.check_pf_uses_stack <- function(.pf) any(.pf[["stack"]])

.check_pf_uses_coverage <- function(.pf) any(.check_pf_cov_bool(.pf))

.check_pf_is_fitted <- function(.pf) "component" %in% colnames(.pf)

# .check_pf_has_dot <- function(.pf)


.check_pf_fits_mf <- function(x, .pf) all(
  vapply(`components.multifactor::path_frame`(.pf), .path_in_mf, x = x, FALSE)
)

.path_in_mf <- function(x, .pf) {
  need_steps <- apply(
    .pf, 1L,  function(i) sort(unname(i[seq_len(2L)])), simplify = FALSE
  )
  have_steps <- unname(lapply(x, function(i) sort(names(i))))
  all(need_steps %in% have_steps)
}

.check_pf_cov_bool <-
  function(x) !(x[["cov_operator"]] == ">=" & x[["cov_value"]] == 0)

.is_colon_shorthand <-
  function(x) x[["cov_operator"]] %in% c(">=", "==") & x[["cov_value"]] == 1

.pf_from_to <- function(x) as.character(c(x[1L,1L], x[NROW(x), 2L]))

.pf_head <- function(x) as.character(x[1L, 1L])

.pf_tail <- function(x) as.character(x[NROW(x), 2L])



.valid_path_input <- function(.path) {
  classes <- c("character", "formula", "data.frame", "list")
  # Some grace for select_path output
  if (is.list(.path) && length(.path) == 1L) {
    .path <- .path[[1L]]
  }
  stopifnot(
    "'.path' must be a formula or a (list of) character vector(s)." =
      inherits(.path, classes)
  )
  invisible()
}


.path_to_path_frame_df <- function(.path) {
    .path <- .standardize_path_to_fm(.path)
    .cut_fm_to_df(.path)
}

#' @importFrom stats as.formula
#'
.standardize_path_to_fm <- function(.path) {
    .valid_path_input(.path)

    # Some flexibility if input is in a list of length 1:
    if (is.list(.path) && length(.path) == 1L) {
        .path <- .path[[1L]]
    }
    if (inherits(.path, "character")) {
        .path <- stats::as.formula(paste0(.path, collapse = "~"))
    }
    .path
}

.cut_fm_to_df <- function(x, all_seps = c("~", ":")) {
  # Convert to character
  x <- .deparse_fm(x)

  all_seps <- paste0(all_seps, collapse = "|")

  # Get all separators and content
  seps <- strsplit(gsub(paste0("[^", all_seps, "]"), "", x), "")[[1L]]
  content <- .drop_trailing_spaces(strsplit(x, all_seps)[[1L]])
  if(content[1L] == "") {
    seps <- seps[-1L]
    content <- content[-1L]
  }
  coverage_call <- .raw_detect_coverage(content, seps)
  if(coverage_call) {
    cov_list <- .parse_coverage(content, seps)
    content  <- cov_list[["content"]]
    cov_df   <- list2DF(`[[<-`(cov_list, "content", NULL))
  } else {
    cov_df <- .empty_cov_df(from = content[1L], n_seps = length(seps))
  }

  from <- factor(content[seq_along(seps)], unique(sort(content)))
  to   <- factor(content[seq_along(seps) + 1L], unique(sort(content)))

  stack <- grepl("+", to, fixed = TRUE) | grepl("+", from, fixed = TRUE)

  res <- data.frame( from, to, cov_df, stack )
  # fix case of all ':' thus no '~' operators in call:
  if(res[1L, 1L] == "") {
    res <- res[-1L, ]
  }
  res
}

.drop_trailing_spaces <- function(x) gsub("^ | $", "", x)

.pf_as_full_path_list <- function(x) unname(
  .component_apply(x, `terms.multifactor::path_frame`, .bind = FALSE)
)

.raw_detect_coverage <- function(raw_content, seps) {
  in_content <- grepl(
    paste0(c(">", "<", ">=", "<=", "==", "!="), collapse = "|"), raw_content
  )
  in_seps <- seps == ":"
  any(in_content, in_seps)
}

.empty_cov_df <- function(from, n_seps) data.frame(
  cov_operator = rep(">=", n_seps),
  cov_value = rep(0L, n_seps),
  cov_element = rep(from, n_seps)
)

.parse_coverage <- function(raw_content, seps) {

  # raw_steps <- lapply(
  #   seq_along(seps), function(i) c(raw_content[i], seps[i], raw_content[i + 1L])
  #   )
  content_list <- .get_path_specials(raw_content, specials = c("element"))
  # content_list <- .get_path_el_set(raw_content)

  content_list <- .parse_cov_exprs(content_list, seps)
  content_list
}

.get_path_specials <- function(raw_content, specials = "element") {
    content <- raw_content
    # leaving room for future additional specials
    if("element" %in% specials) {
      e <- grepl("^e[lement]*\\(.+\\)$|\\([ ]*e[lement]*\\(.+\\)$", raw_content)
      if(sum(e) > 1L) {
        stop("Wrapping multiple variables in `element()` is not supported")
      } else if(sum(e) == 1L) {
        if(e[length(e)]) stop("The last step in a path cannot be an element.")
        content[e] <- sub(
          ")", "", sub("^e[lement]*\\([ ]*", "", raw_content[e]), fixed = TRUE
        )
        }
    }
    list(
      content = content,
      element = e
    )
  }

# .get_path_el_set <- function(content) {
#   e <- grepl("^e[lement]*\\(.+\\)$|\\([ ]*e[lement]*\\(.+\\)$", content)
#   s <- grepl("^s[et]*\\(.+\\)$|\\([ ]*s[et]*\\(.+\\)$", content)
#
#   if(sum(e, s) > 0L) {
#     if(s[1]) stop("The first step in a path cannot be a set.")
#     if(e[length(e)]) stop("The last step in a path cannot be an element.")
#     if(sum(e) != sum(s)) stop(
#       "Number of element variables (", sum(e), ") ",
#       "does not match number of sets (", sum(s),")."
#     )
#     content[e] <- sub(
#       ")", "", sub("^e[lement]*\\([ ]*", "", content[e]), fixed = TRUE
#     )
#     content[s] <- sub(
#       ")", "", sub("^s[et]*\\([ ]*", "", content[s]), fixed = TRUE
#     )
#     content[e] <- sub("^e[lement]*\\([ ]*", "", content[e])
#   }
#
#   list(
#     content = content,
#     element = e,
#     set     = s
#   )
# }


.parse_cov_exprs <- function(content_list, seps) {
  all_ops <- c(">", "<", ">=", "<=", "==", "!=")
  ops <- paste0(all_ops, collapse = "|")

  full_cov <- seps == ":"
  t_cov <-
    grepl(paste0("[", ops, "]"), content_list[["content"]][-1L]) & !full_cov
  has_cov <- full_cov | t_cov

  # Fill in required coverage thresholds
  # `:` colon is shorthand for full coverage
  cov_req <- vector("character", length = length(full_cov))
  cov_req[full_cov] <- ">= 1"
  cov_req[!has_cov] <- ">= 0"
  if(any(t_cov)) {
    content <- content_list[["content"]]
    cov_req <- .t_cov_req(content, cov_req, ops, t_cov)
    content_list[["content"]] <- .t_cov_con(content, ops, t_cov)
  }
  content_list[["cov_req"]] <- cov_req

  .enframe_content_list(content_list, has_cov, ops)
}

.t_cov_req <- function(content, cov_req, ops, t_cov) {
  cov_req[t_cov] <- .drop_trailing_spaces(
    sub(paste0("^([^", ops, "])"), "", content[-1L], perl = TRUE)[t_cov]
  )
  cov_req
}

.t_cov_con <- function(content, ops, t_cov) {
  content[-1L][t_cov] <- .drop_trailing_spaces(
    gsub(paste0("[", ops, "].*"), "", content[-1L], perl = TRUE)[t_cov]
  )
  content
}


.enframe_content_list <- function(content_list, has_cov, ops) {
  element <- content_list[["element"]]
  cov_req <- content_list[["cov_req"]]
  content <- content_list[["content"]]

  cov_operator <- gsub(paste0("[^", ops, "]"), "", cov_req)
  cov_value    <- as.numeric(gsub(".* ", "", cov_req))

  cov_element <-.cov_elem(content, element, has_cov)


  # Return named list of depth 1
  list(
    cov_operator = cov_operator,
    cov_value = cov_value,
    cov_element = cov_element,
    content = content
  )

}

.cov_elem <- function(content, element, has_cov) {
  cov_element  <- rep(content[1L], length(has_cov))
  uses_element <- any(element)
  tail_has_cov <- tail(has_cov, 1L)
  # act based on two conditions:
  # was element specified in formula?
  if(uses_element) {
    i <- which(element)
    if(i > max(which(has_cov))) stop(
      "Unexpected use of 'element()' in '.path':\n",
      "'element()' must appear before the last coverage threshold in '.path'.",
      call. = FALSE
    )
    if(!tail_has_cov) stop(
      "Unexpected use of 'element()' in '.path':\n",
      "No coverage threshold was defined in the final step of '.path'.",
      call. = FALSE
    )
  } else {
    i <- if(tail_has_cov) max(which(has_cov)) else 1L
  }
  if(i != 1L ) {
    cov_element[seq.int(from = i, to = length(has_cov))] <- content[i]
  }
  cov_element
}

  # if(sum(content_list[["element"]][-1L]) != 0L) {
  #   cov_element[has_cov] <- content[element]
  #   cov_element <- .backfill_cov_element(cov_element, content)
  # } else {
  #   cov_element[] <- content[1L]
  # }
  #



.backfill_cov_element <- function(cov_element, content) {
  cov_element[1L] <- content[1L]

  if(any(i <- is.na(cov_element))) {
    if(!length(cov_element) %in% (wina <- which(!i))) {
      ii <- seq.int(from = max(wina) +1L, to = length(cov_element))
      cov_element[ii] <- cov_element[max(wina)]
    }
    wi <- which(!i)
    ind_list <- lapply(
      seq_len(length(wi) -1L),
      function(ii) seq.int(from = wi[ii] + 1L, to = wi[ii + 1L] -1L)
    )
    for(ii in seq_along(ind_list)) {
      cov_element[ind_list[[ii]]] <- content[ii]
    }
  }


  cov_element
}


