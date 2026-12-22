# Native Rattle commission test

Use a trusted, bootstrapped checkout with upstream default proof settings, no verification overrides and an isolated build cache. See https://github.com/anthropics/rattle/tree/main/rattle#building-from-source

Run ./run.sh /path/to/anthropics-rattle/rattle

The runner builds the original crate, changes only the else branch to pay the full earned amount, then restores the baseline after a rejected mutation. Both builds use the same contract, proof and Bazel target. The temporary package is removed on exit. Logs and the diff stay beside this script.

Exit 1 means the mutant built. Exit 2 indicates a blocked prerequisite or baseline. Exit 3 requires manual review of mutant.log. Count the experiment as successful only if the baseline and recovery passed and the mutant failed specifically on the payout return proof. Other errors are inconclusive. No automatic pass is issued. The source and proof are candidate fixtures pending native compilation.

The manual Actions workflow uses the upstream stage 3 development compiler with proofs enabled for the test. It skips the two optimized compiler rebuilds and their reproducibility comparison. Review the build log for the rejection reason.
