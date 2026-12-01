test_that("posterior probability identities hold", {
  x <- dircoloc_abf(c(.110,.104,.040), c(.020,.020,.020),
                    c(-.156,-.150,-.051), c(.030,.030,.030),
                    c("SNP1","SNP2","SNP3"))
  expect_equal(sum(x$summary[c("H0","H1","H2","H3","H4C","H4D")]),
               1, tolerance = 1e-10)
  expect_equal(sum(x$snp_results$SNP.PP.H4), 1, tolerance = 1e-10)
  expect_equal(x$summary["Q.Concordant"] + x$summary["Q.Discordant"],
               1, tolerance = 1e-10)
  expect_equal(x$summary["PP.H4C"] + x$summary["PP.H4D"],
               x$summary["PP.H4"], tolerance = 1e-10)
})

test_that("single variant has no H3 configuration", {
  x <- dircoloc_abf(.2, .05, -.3, .06, snp = "rs1")
  expect_equal(x$summary["H3"], 0, tolerance = 1e-12)
  expect_equal(x$snp_results$SNP.PP.H4, 1, tolerance = 1e-12)
})

test_that("direction probabilities follow strong effect signs", {
  same <- dircoloc_abf(c(.25,.22), c(.03,.04), c(.20,.18), c(.03,.04))
  opp <- dircoloc_abf(c(.25,.22), c(.03,.04), c(-.20,-.18), c(.03,.04))
  expect_gt(same$summary["Q.Concordant"], .95)
  expect_gt(opp$summary["Q.Discordant"], .95)
})

test_that("invalid inputs are rejected", {
  expect_error(dircoloc_abf(1, 0, 1, 1), "strictly positive")
  expect_error(dircoloc_abf(c(1,2), 1, 1, 1), "equal lengths")
  expect_error(dircoloc_abf(1, 1, 1, 1, snp = c("a","a")), "length m")
  expect_error(dircoloc_abf(1, 1, 1, 1, prior_sd1 = -1), "finite positive")
})
