#' Item Information and Standard Errors
#'
#' @description An information and standard error analysis function for [D3mirt::D3mirt()] and [D3mirt::D2mirt()].
#' @param x An object of class `D3mirt` or `D2mirt`.
#' @param digits The number of decimal places shown per estimate. The default is `digits = 4`.
#' @param ... Additional arguments.
#'
#' @importFrom stats median qnorm sd
#'
#' @details The `information()` function extracts item information and standard errors from S3 objects returned by `D3mirt()` or `D2mirt()`.
#' The number of decimal places in the output is controlled by the `digits` argument.
#'
#' Standard item information for a dichotomous data, denoted \eqn{I_i} for item \eqn{i}, is defined as
#'
#' \deqn{I_i(\theta) := P_i(\theta) Q_i(\theta)a_i^2,}
#'
#' where \eqn{P_i(\theta)} is the probability of a correct response and \eqn{Q_i(\theta)} the complement on ability \eqn{\theta}.
#' Taking measurement direction into account gives
#'
#' \deqn{I_i(\theta, \omega) := P_i(\theta) Q_i(\theta) \bigg ( \sum_{k=1}^{n} a_{ik} \cos \omega_k \bigg)^2,}
#'
#' in which the summation is the DDISC index on \eqn{n} dimensions and measurement angle \eqn{\omega_k}.
#' In the extracted objects, both expressions are evaluated at the inflection of the probability function, i.e., \eqn{P_i(\theta) = Q_i(\theta) = 0.5} resulting in \eqn{0.25 a_i^2}.
#'
#' The standard error represents the inverse square root and is defined as
#'
#' \deqn{SE_i(\theta) := \frac{1}{\sqrt{I_i(\theta)}}.}.
#'
#' Evaluated at the inflection of the probability function, this reflects the lowest conditional standard error on the latent ability scale.
#' The calculation of the standard error is capped to avoid extreme value problems (see documentation in [D3mirt::D3mirt()] and [D3mirt::D2mirt()]).
#'
#' Note that MDISC estimates represent the maximum discrimination of an item at its optimal angle in the multidimensional space.
#' Because this orientation differs for every item, MDISC values are not directly comparable.
#' Consequently, summarizing MDISC estimates using measures of central tendency (such as the mean or median) can yield misleading interpretations if assumed to represent a sum of information along a fixed single direction
#' In contrast, DDISC estimates are projected onto a specific, fixed construct vector.
#' Because they are constrained to a single shared orientation, DDISC estimates—and their associated information values—can be meaningfully compared and aggregated.
#' Note that `Mean SE` in the descriptive tables is the arithmetic mean of individual item standard errors rather than a combined directional test standard error (\eqn{1/\sqrt{\sum_i I_i}}).
#'
#'
#' @return Prints a brief model description, descriptive tables for MDISC/DISC and DDISC constructs (sum of information, mean, SD, median, and descriptive summaries of item standard errors), and item-level tables containing discrimination, information, and standard errors to the console.
#'
#' @author Erik Forsberg
#' @examples
#' \dontrun{
#' # mod is an S3 object from D3mirt or D2mirt
#' information(mod)
#' }
#' @export
information <- function(x, digits = 4, ...) {
  UseMethod("information")
}
#' @export
information.D2mirt <- function(x, digits = 4, ...) {
  if (ncol(x$mdiff) > 1) {
    cat(paste("\nD2mirt:", nrow(x$disc), "items and", ncol(x$mdiff), "levels of difficulty\n\n"))
  } else {
    cat(paste("\nD2mirt:", nrow(x$disc), "items and", ncol(x$mdiff), "level of difficulty\n\n"))
  }
  if (length(x$modid) == 1 || is.null(x$modid)) {
    if (!is.null(x$modid)) {
      cat("Compensatory model\n")
      cat(paste0("Model identification item: ", x$modid[1], "\n\n"))
    }
    tab1 <- as.data.frame(x$disc)
    tab2 <- as.data.frame(x$info)
    tab3 <- as.data.frame(x$infose)
    tab4 <- as.data.frame(cbind(tab1, tab2, tab3))
  } else if (length(x$modid) > 1) {
    cat("Orthogonal model\n")
    for (i in seq_along(x$modid)) {
      n <- unlist(x$modid[i])
      m <- rownames(x$disc)[n]
      if (is.null(m)) {
        m <- paste0("Item ", n)
      }
      cat(paste0("Item vector ", i, ": ", paste(m, collapse = ", "), "\n"))
    }
    taba1 <- as.data.frame(x$loadings[, "a1", drop = FALSE])
    taba2 <- as.data.frame(x$loadings[, "a2", drop = FALSE])
    tab2 <- as.data.frame(x$info)
    tab3 <- as.data.frame(x$infose)
    tab4 <- as.data.frame(cbind(taba1, taba2, tab2, tab3))
    cat("\n")
  }
  if (!is.null(x$c.dir.cos) && (!is.null(x$con.items) || !is.null(x$con.pol))) {
    cat("Constructs\n")
    if (!is.null(x$con.items)) {
      for (i in seq_along(x$con.items)) {
        n <- unlist(x$con.items[i])
        m <- rownames(x$disc)[n]
        if (is.null(m)) {
          m <- paste0("Item ", n)
        }
        cat(paste0("Item vector ", i, ": ", paste(m, collapse = ", "), "\n"))
      }
    }
    if (!is.null(x$con.pol)) {
      for (i in seq_along(x$con.pol)) {
        n <- unlist(x$con.pol[i])
        cat(paste0("Polar coordinate vector ", i, ": ", paste(round(n, 4), collapse = ", "), "\n"))
      }
    }
  }
  cat("\n")
  if (length(x$modid) == 1 || is.null(x$modid)) {
    info <- as.numeric(unlist(x$info))
    se <- as.numeric(unlist(x$infose))
    tab6 <- data.frame(
      sum(info, na.rm = TRUE),
      mean(info, na.rm = TRUE),
      sd(info, na.rm = TRUE),
      median(info, na.rm = TRUE),
      mean(se, na.rm = TRUE),
      sd(se, na.rm = TRUE),
      median(se, na.rm = TRUE)
    )
    colnames(tab6) <- c("Sum Info", "Mean", "SD", "Median", "Mean SE", "SD SE", "Median SE")
    rownames(tab6) <- "Model"
    cat("MDISC Descriptives\n")
    print(round(tab6, digits))
  } else {
    n <- length(x$modid)
    sum_info <- numeric(n)
    mean_info <- numeric(n)
    sd_info <- numeric(n)
    median_info <- numeric(n)
    mean_se <- numeric(n)
    sd_se <- numeric(n)
    median_se <- numeric(n)
    for (i in seq_len(n)) {
      finfo <- as.numeric(unlist(x$info[x$loadings[, i] != 0, 1]))
      fse <- as.numeric(unlist(x$infose[x$loadings[, i] != 0, 1]))
      sum_info[i] <- sum(finfo, na.rm = TRUE)
      mean_info[i] <- mean(finfo, na.rm = TRUE)
      sd_info[i] <- sd(finfo, na.rm = TRUE)
      median_info[i] <- median(finfo, na.rm = TRUE)
      mean_se[i] <- mean(fse, na.rm = TRUE)
      sd_se[i] <- sd(fse, na.rm = TRUE)
      median_se[i] <- median(fse, na.rm = TRUE)
    }
    tab6 <- data.frame(sum_info, mean_info, sd_info, median_info, mean_se, sd_se, median_se)
    colnames(tab6) <- c("Sum Info", "Mean", "SD", "Median", "Mean SE", "SD SE", "Median SE")
    rownames(tab6) <- paste("Dimension", seq_len(n))
    cat("DISC Descriptives\n")
    print(round(tab6, digits))
  }
  cat("\n")
  if (!is.null(x$ddisc)) {
    n <- ncol(x$ddisc)
    sum_info <- numeric(n)
    mean_info <- numeric(n)
    sd_info <- numeric(n)
    median_info <- numeric(n)
    mean_se <- numeric(n)
    sd_se <- numeric(n)
    median_se <- numeric(n)
    for (i in seq_len(n)) {
      finfo <- as.numeric(unlist(x$ddinfo[, i]))
      fse <- as.numeric(unlist(x$ddinfose[, i]))
      sum_info[i] <- sum(finfo, na.rm = TRUE)
      mean_info[i] <- mean(finfo, na.rm = TRUE)
      sd_info[i] <- sd(finfo, na.rm = TRUE)
      median_info[i] <- median(finfo, na.rm = TRUE)
      mean_se[i] <- mean(fse, na.rm = TRUE)
      sd_se[i] <- sd(fse, na.rm = TRUE)
      median_se[i] <- median(fse, na.rm = TRUE)
    }
    tab7 <- data.frame(sum_info, mean_info, sd_info, median_info, mean_se, sd_se, median_se)
    colnames(tab7) <- c("Sum Info", "Mean", "SD", "Median", "Mean SE", "SD SE", "Median SE")
    rownames(tab7) <- paste("Construct", seq_len(n))
    cat("DDISC Descriptives\n")
    print(round(tab7, digits))
  }
  cat("\n")
  print(round(tab4, digits))
  if (!is.null(x$ddisc)) {
    n_con <- ncol(x$ddisc)
    tab5 <- do.call(cbind, lapply(seq_len(n_con), function(i) {
      cbind(x$ddisc[, i], x$ddinfo[, i], x$ddinfose[, i])
    }))
    colnames(tab5) <- as.vector(outer(
      c("DDISC ", "Info ", "SE "),
      seq_len(n_con),
      paste0
    ))
    rownames(tab5) <- rownames(x$disc)
    cat("\n")
    print(round(tab5, digits))
  }
}
#' @export
information.D3mirt <- function(x, digits = 4, ...) {
  if (ncol(x$mdiff) > 1) {
    cat(paste("\nD3mirt:", nrow(x$disc), "items and", ncol(x$mdiff), "levels of difficulty\n\n"))
  } else {
    cat(paste("\nD3mirt:", nrow(x$disc), "items and", ncol(x$mdiff), "level of difficulty\n\n"))
  }
  if (length(x$modid) == 2 || is.null(x$modid)) {
    if (!is.null(x$modid)) {
      cat("Compensatory model\n")
      cat(paste0("Model identification items: ", x$modid[1], ", ", x$modid[2], "\n\n"))
    }
    tab1 <- as.data.frame(x$disc)
    tab2 <- as.data.frame(x$info)
    tab3 <- as.data.frame(x$infose)
    tab4 <- as.data.frame(cbind(tab1, tab2, tab3))
  } else if (length(x$modid) > 2) {
    cat("Orthogonal model\n")
    for (i in seq_along(x$modid)) {
      n <- unlist(x$modid[i])
      m <- rownames(x$disc)[n]
      if (is.null(m)) {
        m <- paste0("Item ", n)
      }
      cat(paste0("Item vector ", i, ": ", paste(m, collapse = ", "), "\n"))
    }
    taba1 <- as.data.frame(x$loadings[, "a1", drop = FALSE])
    taba2 <- as.data.frame(x$loadings[, "a2", drop = FALSE])
    taba3 <- as.data.frame(x$loadings[, "a3", drop = FALSE])
    tab2 <- as.data.frame(x$info)
    tab3 <- as.data.frame(x$infose)
    tab4 <- as.data.frame(cbind(taba1, taba2, taba3, tab2, tab3))
    cat("\n")
  }
  if (!is.null(x$c.dir.cos) && (!is.null(x$con.items) || !is.null(x$con.sphe))) {
    cat("Constructs\n")
    if (!is.null(x$con.items)) {
      for (i in seq_along(x$con.items)) {
        n <- unlist(x$con.items[i])
        m <- rownames(x$disc)[n]
        if (is.null(m)) {
          m <- paste0("Item ", n)
        }
        cat(paste0("Item vector ", i, ": ", paste(m, collapse = ", "), "\n"))
      }
    }
    if (!is.null(x$con.sphe)) {
      for (i in seq_along(x$con.sphe)) {
        n <- unlist(x$con.sphe[i])
        cat(paste0("Spherical coordinate vector ", i, ": ", n[1], ", ", n[2], "\n"))
      }
    }
  }
  cat("\n")
  if (length(x$modid) == 2 || is.null(x$modid)) {
    info <- as.numeric(unlist(x$info))
    se <- as.numeric(unlist(x$infose))
    tab6 <- data.frame(
      sum(info, na.rm = TRUE),
      mean(info, na.rm = TRUE),
      sd(info, na.rm = TRUE),
      median(info, na.rm = TRUE),
      mean(se, na.rm = TRUE),
      sd(se, na.rm = TRUE),
      median(se, na.rm = TRUE)
    )
    colnames(tab6) <- c("Sum Info", "Mean", "SD", "Median", "Mean SE", "SD SE", "Median SE")
    rownames(tab6) <- "Model"
    cat("MDISC Descriptives\n")
    print(round(tab6, digits))
  } else {
    n <- length(x$modid)
    sum_info <- numeric(n)
    mean_info <- numeric(n)
    sd_info <- numeric(n)
    median_info <- numeric(n)
    mean_se <- numeric(n)
    sd_se <- numeric(n)
    median_se <- numeric(n)
    for (i in seq_len(n)) {
      finfo <- as.numeric(unlist(x$info[x$loadings[, i] != 0, 1]))
      fse <- as.numeric(unlist(x$infose[x$loadings[, i] != 0, 1]))
      sum_info[i] <- sum(finfo, na.rm = TRUE)
      mean_info[i] <- mean(finfo, na.rm = TRUE)
      sd_info[i] <- sd(finfo, na.rm = TRUE)
      median_info[i] <- median(finfo, na.rm = TRUE)
      mean_se[i] <- mean(fse, na.rm = TRUE)
      sd_se[i] <- sd(fse, na.rm = TRUE)
      median_se[i] <- median(fse, na.rm = TRUE)
    }
    tab6 <- data.frame(sum_info, mean_info, sd_info, median_info, mean_se, sd_se, median_se)
    colnames(tab6) <- c("Sum Info", "Mean", "SD", "Median", "Mean SE", "SD SE", "Median SE")
    rownames(tab6) <- paste("Dimension", seq_len(n))
    cat("DISC Descriptives\n")
    print(round(tab6, digits))
  }
  cat("\n")
  if (!is.null(x$ddisc)) {
    n <- ncol(x$ddisc)
    sum_info <- numeric(n)
    mean_info <- numeric(n)
    sd_info <- numeric(n)
    median_info <- numeric(n)
    mean_se <- numeric(n)
    sd_se <- numeric(n)
    median_se <- numeric(n)
    for (i in seq_len(n)) {
      finfo <- as.numeric(unlist(x$ddinfo[, i]))
      fse <- as.numeric(unlist(x$ddinfose[, i]))
      sum_info[i] <- sum(finfo, na.rm = TRUE)
      mean_info[i] <- mean(finfo, na.rm = TRUE)
      sd_info[i] <- sd(finfo, na.rm = TRUE)
      median_info[i] <- median(finfo, na.rm = TRUE)
      mean_se[i] <- mean(fse, na.rm = TRUE)
      sd_se[i] <- sd(fse, na.rm = TRUE)
      median_se[i] <- median(fse, na.rm = TRUE)
    }
    tab7 <- data.frame(sum_info, mean_info, sd_info, median_info, mean_se, sd_se, median_se)
    colnames(tab7) <- c("Sum Info", "Mean", "SD", "Median", "Mean SE", "SD SE", "Median SE")
    rownames(tab7) <- paste("Construct", seq_len(n))
    cat("DDISC Descriptives\n")
    print(round(tab7, digits))
  }
  cat("\n")
  print(round(tab4, digits))
  if (!is.null(x$ddisc)) {
    n_con <- ncol(x$ddisc)
    tab5 <- do.call(cbind, lapply(seq_len(n_con), function(i) {
      cbind(x$ddisc[, i], x$ddinfo[, i], x$ddinfose[, i])
    }))
    colnames(tab5) <- as.vector(outer(
      c("DDISC ", "Info ", "SE "),
      seq_len(n_con),
      paste0
    ))
    rownames(tab5) <- rownames(x$disc)
    cat("\n")
    print(round(tab5, digits))
  }
}
