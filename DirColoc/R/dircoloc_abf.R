
#' Direction-aware Bayesian colocalization
#'
#' Performs two-trait, single-causal-variant Bayesian colocalization and
#' decomposes the shared-causal-variant posterior into direction-concordant
#' (H4C) and direction-discordant (H4D) components.
#'
#' @param beta1 Numeric vector of GWAS effect estimates for trait 1.
#' @param se1 Numeric vector of standard errors for trait 1.
#' @param beta2 Numeric vector of GWAS effect estimates for trait 2.
#' @param se2 Numeric vector of standard errors for trait 2.
#' @param snp Optional unique variant identifiers.
#' @param prior_sd1 Positive prior effect standard deviation for trait 1.
#' @param prior_sd2 Positive prior effect standard deviation for trait 2.
#' @param p1 Per-variant prior parameter for association with trait 1 only.
#' @param p2 Per-variant prior parameter for association with trait 2 only.
#' @param p12 Per-variant prior parameter for a shared causal variant.
#' @param direction_threshold Threshold for a concordant/discordant label.
#' @param sharing_threshold Minimum PP.H4 for a directionally uncertain label.
#'
#' @details
#' Effect alleles must be harmonized before analysis.
#' The two trait-specific marginal effect posteriors are treated as
#' independent when calculating joint direction probabilities.
#' The regional model assumes at most one causal variant per trait.
#' Multiple-signal regions should first be conditionally analyzed
#' or fine-mapped.
#'
#' @return A list of class `dircoloc` with `summary`, `direction`,
#' `snp_results`, `parameters`, and `assumptions`.
#'
#' @examples
#' x <- dircoloc_abf(
#'   beta1 = c(.110, .104, .040),
#'   se1 = c(.020, .020, .020),
#'   beta2 = c(-.156, -.150, -.051),
#'   se2 = c(.030, .030, .030),
#'   snp = c("SNP1", "SNP2", "SNP3")
#' )
#' x$summary
#' x$direction
#'
#' @export
dircoloc_abf <- function(
    beta1, se1, beta2, se2,
    snp = seq_along(beta1),
    prior_sd1 = 0.2,
    prior_sd2 = 0.2,
    p1 = 1e-4,
    p2 = 1e-4,
    p12 = 1e-5,
    direction_threshold = 0.90,
    sharing_threshold = 0.80
) {

    # ============================================================
    # Step 0. Input validation
    # ============================================================

    validate_dircoloc_input(
        beta1, se1, beta2, se2, snp,
        prior_sd1, prior_sd2,
        p1, p2, p12,
        direction_threshold,
        sharing_threshold
    )

    m <- length(beta1)

    # ============================================================
    # Step 1. Z-score and prior variance
    # ============================================================

    V1 <- se1^2
    V2 <- se2^2

    W1 <- prior_sd1^2
    W2 <- prior_sd2^2

    z1 <- beta1 / se1
    z2 <- beta2 / se2

    r1 <- W1 / (W1 + V1)
    r2 <- W2 / (W2 + V2)

    # ============================================================
    # Step 2. Wakefield log approximate Bayes factors
    # ============================================================

    lbf1 <- 0.5 * (
        log1p(-r1) + r1 * z1^2
    )

    lbf2 <- 0.5 * (
        log1p(-r2) + r2 * z2^2
    )

    lbf_shared <- lbf1 + lbf2

    if (any(!is.finite(c(lbf1, lbf2, lbf_shared)))) {
        stop(
            "Non-finite log-ABF values. ",
            "Check effect sizes, standard errors and priors.",
            call. = FALSE
        )
    }

    # ============================================================
    # Step 3. SNP-specific posterior effect direction probabilities
    # 修复版本：逐 SNP 计算，不跨 SNP 求和
    # ============================================================

    t1 <- sqrt(r1) * z1
    t2 <- sqrt(r2) * z2

    # Positive and negative posterior probabilities
    pos1 <- stats::pnorm(t1)
    neg1 <- stats::pnorm(-t1)

    pos2 <- stats::pnorm(t2)
    neg2 <- stats::pnorm(-t2)

    # SNP-specific direction-concordant probability
    qC <- pos1 * pos2 + neg1 * neg2

    # SNP-specific direction-discordant probability
    qD <- pos1 * neg2 + neg1 * pos2

    # Check each SNP independently
    if (any(!is.finite(qC)) || any(!is.finite(qD))) {
        stop("Non-finite SNP direction probabilities.",
             call. = FALSE)
    }

    if (any(abs(qC + qD - 1) > 1e-10)) {
        stop("SNP-specific direction probabilities do not sum to 1.",
             call. = FALSE)
    }

    # ============================================================
    # Step 4. Evidence for H0-H3
    # ============================================================

    # H0: Neither trait is associated
    logL0 <- 0

    # H1: Trait 1 only
    logL1 <- log(p1) + log_sum_exp(lbf1)

    # H2: Trait 2 only
    logL2 <- log(p2) + log_sum_exp(lbf2)

    # H3: Both traits associated, different causal variants
    # Exclude the same variant using prefix/suffix log-sum-exp.

    prefix <- rep(-Inf, m + 1L)
    suffix <- rep(-Inf, m + 1L)

    for (i in seq_len(m)) {
        prefix[i + 1L] <- log_sum_exp(
            c(prefix[i], lbf2[i])
        )
    }

    for (i in rev(seq_len(m))) {
        suffix[i] <- log_sum_exp(
            c(suffix[i + 1L], lbf2[i])
        )
    }

    exclude_self <- vapply(
        seq_len(m),
        function(i) {
            log_sum_exp(
                c(prefix[i], suffix[i + 1L])
            )
        },
        numeric(1)
    )

    logL3 <- log(p1) + log(p2) +
        log_sum_exp(lbf1 + exclude_self)

    # ============================================================
    # Step 5. Split H4 into H4C and H4D
    # ============================================================

    # H4C: Shared causal variant, concordant direction
    logL4C <- log(p12) +
        log_sum_exp(lbf_shared + log(qC))

    # H4D: Shared causal variant, discordant direction
    logL4D <- log(p12) +
        log_sum_exp(lbf_shared + log(qD))

    # ============================================================
    # Step 6. Posterior probability normalization
    # ============================================================

    logL <- c(
        H0 = logL0,
        H1 = logL1,
        H2 = logL2,
        H3 = logL3,
        H4C = logL4C,
        H4D = logL4D
    )

    log_total <- log_sum_exp(logL)

    pp <- exp(logL - log_total)

    # Total shared-causal-variant posterior probability
    PP4 <- unname(
        pp["H4C"] + pp["H4D"]
    )

    # ============================================================
    # Step 7. SNP-level posterior weights and regional direction
    # ============================================================

    # Conditional posterior probability of each shared candidate SNP
    weight <- exp(
        lbf_shared - log_sum_exp(lbf_shared)
    )

    # Regional direction probabilities conditional on H4
    QC <- sum(weight * qC)
    QD <- sum(weight * qD)

    # SNP-level contributions to regional H4C and H4D
    SNP_PP_H4C <- PP4 * weight * qC
    SNP_PP_H4D <- PP4 * weight * qD

    # ============================================================
    # Step 8. Direction classification
    # ============================================================

    direction <- if (pp["H4D"] >= direction_threshold) {

        "Discordant"

    } else if (pp["H4C"] >= direction_threshold) {

        "Concordant"

    } else if (PP4 >= sharing_threshold) {

        "Direction uncertain"

    } else {

        "Insufficient sharing evidence"
    }

    # ============================================================
    # Step 9. SNP-level results
    # ============================================================

    snp_results <- data.frame(

        SNP = snp,

        beta1 = beta1,
        se1 = se1,

        beta2 = beta2,
        se2 = se2,

        Z1 = z1,
        Z2 = z2,

        logABF1 = lbf1,
        logABF2 = lbf2,

        SNP.PP.H4 = weight,

        Q.Concordant = qC,
        Q.Discordant = qD,

        PP.H4C.SNP = SNP_PP_H4C,
        PP.H4D.SNP = SNP_PP_H4D,

        stringsAsFactors = FALSE,
        check.names = FALSE
    )

    # ============================================================
    # Step 10. Mathematical consistency checks
    # ============================================================

    tolerance <- 1e-8

    # Regional posterior probabilities sum to 1
    if (abs(sum(pp) - 1) > tolerance) {
        stop("Regional posterior probabilities do not sum to 1.")
    }

    # SNP conditional weights sum to 1
    if (abs(sum(weight) - 1) > tolerance) {
        stop("SNP conditional posterior weights do not sum to 1.")
    }

    # Regional direction probabilities sum to 1
    if (abs(QC + QD - 1) > tolerance) {
        stop("Regional direction probabilities do not sum to 1.")
    }

    # H4 decomposition
    if (abs(PP4 - (pp["H4C"] + pp["H4D"])) > tolerance) {
        stop("H4C and H4D do not sum to PP.H4.")
    }

    # SNP contributions reproduce regional H4C/H4D
    if (abs(sum(SNP_PP_H4C) - pp["H4C"]) > tolerance) {
        stop("SNP H4C contributions do not reproduce regional H4C.")
    }

    if (abs(sum(SNP_PP_H4D) - pp["H4D"]) > tolerance) {
        stop("SNP H4D contributions do not reproduce regional H4D.")
    }

    # ============================================================
    # Step 11. Output
    # ============================================================

    out <- list(

        summary = c(
            pp,

            PP.H4 = PP4,

            Q.Concordant = QC,
            Q.Discordant = QD
        ),

        direction = direction,

        snp_results = snp_results,

        parameters = list(

            prior_sd1 = prior_sd1,
            prior_sd2 = prior_sd2,

            W1 = W1,
            W2 = W2,

            p1 = p1,
            p2 = p2,
            p12 = p12,

            direction_threshold = direction_threshold,
            sharing_threshold = sharing_threshold
        ),

        assumptions = c(

            "Effect alleles are harmonized before analysis.",

            "Trait-specific marginal effect posteriors are treated as independent.",

            "At most one causal variant per trait is assumed in the region.",

            "Equal variant-level shared-causal prior weights are used."
        ),

        qc = list(

            posterior_sum = sum(pp),

            direction_probability_sum = QC + QD,

            snp_direction_max_deviation =
                max(abs(qC + qD - 1)),

            snp_weight_sum = sum(weight),

            PP_H4C_contribution_sum = sum(SNP_PP_H4C),

            PP_H4D_contribution_sum = sum(SNP_PP_H4D),

            all_pass = TRUE
        )
    )

    class(out) <- "dircoloc"

    return(out)
}


# ============================================================
# Input validation
# ============================================================

validate_dircoloc_input <- function(
    beta1, se1, beta2, se2, snp,
    prior_sd1, prior_sd2,
    p1, p2, p12,
    direction_threshold,
    sharing_threshold
) {

    xs <- list(
        beta1 = beta1,
        se1 = se1,
        beta2 = beta2,
        se2 = se2
    )

    for (nm in names(xs)) {

        x <- xs[[nm]]

        if (
            !is.numeric(x) ||
            is.matrix(x) ||
            is.data.frame(x) ||
            length(x) == 0L ||
            anyNA(x) ||
            any(!is.finite(x))
        ) {
            stop(
                sprintf(
                    "`%s` must be a non-empty finite numeric vector.",
                    nm
                ),
                call. = FALSE
            )
        }
    }

    m <- length(beta1)

    if (
        length(se1) != m ||
        length(beta2) != m ||
        length(se2) != m
    ) {
        stop(
            "beta1, se1, beta2 and se2 must have equal lengths.",
            call. = FALSE
        )
    }

    if (any(se1 <= 0) || any(se2 <= 0)) {
        stop(
            "All standard errors must be strictly positive.",
            call. = FALSE
        )
    }

    if (
        length(snp) != m ||
        anyNA(snp) ||
        anyDuplicated(snp)
    ) {
        stop(
            "`snp` must have length m, no missing values and unique IDs.",
            call. = FALSE
        )
    }

    positive <- list(
        prior_sd1 = prior_sd1,
        prior_sd2 = prior_sd2,
        p1 = p1,
        p2 = p2,
        p12 = p12
    )

    for (nm in names(positive)) {

        x <- positive[[nm]]

        if (
            !is.numeric(x) ||
            length(x) != 1L ||
            is.na(x) ||
            !is.finite(x) ||
            x <= 0
        ) {
            stop(
                sprintf(
                    "`%s` must be one finite positive number.",
                    nm
                ),
                call. = FALSE
            )
        }
    }

    thresholds <- list(
        direction_threshold = direction_threshold,
        sharing_threshold = sharing_threshold
    )

    for (nm in names(thresholds)) {

        x <- thresholds[[nm]]

        if (
            !is.numeric(x) ||
            length(x) != 1L ||
            is.na(x) ||
            !is.finite(x) ||
            x <= 0 ||
            x > 1
        ) {
            stop(
                sprintf(
                    "`%s` must be in (0, 1].",
                    nm
                ),
                call. = FALSE
            )
        }
    }

    invisible(TRUE)
}


# ============================================================
# Log-sum-exp function
# ============================================================

log_sum_exp <- function(x) {

    if (length(x) == 0L) {
        return(-Inf)
    }

    a <- max(x)

    if (is.infinite(a)) {
        return(a)
    }

    a + log(sum(exp(x - a)))
}


# ============================================================
# Print method
# ============================================================

#' @export
print.dircoloc <- function(x, ...) {

    cat("DirColoc result\n")

    cat("------------------------------\n")

    cat("Direction:", x$direction, "\n\n")

    print(round(x$summary, 6))

    cat("\nVariants:", nrow(x$snp_results), "\n")

    cat("\nMathematical QC:\n")

    print(x$qc)

    invisible(x)
}
