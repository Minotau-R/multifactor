x_path <- testthat::test_path("testdata", "ariadne_test_multifactor.RDS")
.data_path <- testthat::test_path("testdata", "ko_table.tsv")
truth_path <- testthat::test_path("testdata", "omixer_gmm.tsv")

x <- readRDS(x_path)
.data <- read.table(.data_path)
truth <- read.table(truth_path, sep = "\t", header = TRUE)

test_that("Module conversion matches `rpm()`. ", {
    ours <- weave_coverage(
        x, ko : complex ~ element(component) ~ gmm > 0, .data = .data
    )

    ours <- unique.data.frame(as.data.frame(ours)[, c("gmm", "coverage")])
    colnames(ours) <- c("gmm", "cov")
    rownames(ours) <- NULL
    ours[["gmm"]] <- as.character(ours[["gmm"]])

    expect_equal(ours, truth)
})
