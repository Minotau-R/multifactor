#' Read Relational Data Values
#' @name read_adjacency_list
#' @description
#' Read relational data from a file in adjacency list format and parse it into a
#' `linkmap` (or a `linkmap`-shaped `data.frame`). Relies on `base::scan` and
#' `utils::count.fields` under the hood.
#' @details
#' Note that the other common representation of relational data, a two-column
#' table, known as an edge list, can be read in using regular approaches
#' (e.g., `?base::read.table`).
#'
#' @inheritParams base::scan
#' @param sep the field separator character. Values on each line of the file
#'     are separated by this character. (Default: `"\t"`)
#' @param col.names `Character vector` of length 2, specifying the colnames of
#'     the output. (Default: `c("id.x", "id.y")`)
#' @param as.df `Boolean` Whether to return an unmodified `data.frame` or a
#'     `linkmap` (Default).
#' @param ... Additional arguments, passed to `scan`.
#' @seealso [utils::count.fields()] [base::scan()]
#' @returns A `linkmap`, or `if( as.df )`, a two-column data.frame formatted
#'     like an edge list, appropriate input for `linkmap()`.
#' @importFrom utils count.fields download.file
#' @export
#' @examples
#' # read_adjacency_list(
#' #     "https://ftp.microbio.me/pub/wol2/function/kegg/ko-to-ec.map"
#' # )
#'
read_adjacency_list <- function(file, sep = "\t", quote = "'\"", col.names = c("id.x", "id.y"),
                                as.df = FALSE, ...) {
  if (is.character(file)) {
    if (.check_is_url(file) && .is_compressed(file)) {
      x <- file
      file <- tempfile()
      download.file(x, file)
      on.exit(unlink(file), add = TRUE)
    } else {
      file <- file(file)
      on.exit(close(file), add = TRUE)
    }
  }
  # Count fields per line to find indices of the first element of each line.
  n_fields <- count.fields(file, sep, quote)
  key_indices <- cumsum(c(1L, n_fields[-length(n_fields)]))

  x.content <- scan(
    file,
    what = character(), sep = sep, quote = quote, quiet = TRUE, ...
  )

  out <- data.frame(
    id.x = rep(x.content[key_indices], n_fields - 1L),
    id.y = x.content[-key_indices],
    stringsAsFactors = TRUE
  )
  colnames(out) <- col.names

  if (!as.df) out <- linkmap(out)

  return(out)
}

.check_is_url <- function(x) if (is.character(x)) {
  grepl("^(?:file|ftp|ftps|http|https)://", x)
} else FALSE

.is_compressed <- function(x) grepl("\\.(gz|bz2|xz|zst|zip)$", x)
