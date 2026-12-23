# Rattle Verification Lab

**Rattle caught a one-variable payout bug in 2.681 seconds after the initial build.** With 1 unit earned and a cap of 0, the faulty function paid 1 instead of 0. Rattle found those inputs without being given a failing test case.

[Experiment commit](https://github.com/iceman-vici/rattle-verification-lab/commit/13a3e6a) · [Actions run](https://github.com/iceman-vici/rattle-verification-lab/actions/runs/51060256156) · [Compiler logs](https://github.com/iceman-vici/rattle-verification-lab/actions/runs/51060256156/job/157654461467)

> **22 December 2026 — Experiment passed manual review. GitHub Actions shows failure.**
> The [runner](run.sh) exits with code 3 after the mutation is rejected and the original build succeeds again. This requires a reviewer to confirm why the build failed. In this run, the diagnostic specifically identified the payout return proof and supplied a counterexample.

## What we tested

The contract requires the payout to equal the smaller of earned commission `x` and cap `y`. Both inputs are unsigned 8-bit integers, giving 65,536 possible pairs. The [Rattle function](capped/src/lib.rt) declares `ensures { result ≡ specs.capped x y }`. We kept the [AnTT specification](capped/specs/Lib.antt), [proof](capped/proofs/Lib.antt) and [Bazel target](capped/BUILD.bazel) fixed and changed only the return value in the second branch.

```diff
- if x < y { x } else { y }
+ if x < y { x } else { x }
```

| Build | Observed result | Elapsed |
| --- | --- | ---: |
| Original | Rattle accepted the proof | 5 min 22 s |
| Faulty branch | Rattle rejected the return proof | 2.681 s |
| Restored original | Bazel build succeeded again, potentially using cached results | ~2 s |

The theorem checker reported this diagnostic at [proof line 7](capped/proofs/Lib.antt#L7).

```text
error: change the statement, or bring in a hypothesis that rules out the values shown — `grind_qf`: the goal does not follow.
```

The diagnostic gave `known.args.x = 1`, `known.args.y = 0` and a required result of 0. The comparison is false, so the mutated branch returns 1. The failure demonstrates a violation of the specified rule. The experiment does not establish that every business requirement has been captured in the specification.

## Build and cost

The [manual workflow](.github/workflows/native.yml) ran on a standard free GitHub-hosted Ubuntu 24.04 x86-64 runner in this public repository. The AVX2 check passed. After reclaiming disk space and adding swap, the runner reported 15 GiB of physical memory and 18 GiB of swap. GitHub-hosted runner charges were $0.

| Step | Duration |
| --- | ---: |
| Environment preparation and checkout | 1 min 29 s |
| Stage 0 — Build AnTT | 13 min 16 s |
| Stage 1 — Bootstrap the initial compiler | 3 h 56 min 20 s |
| Stage 2 — Build the compiler with the prover | 37 min 40 s |
| Stage 3 — Build the development compiler | 7 min 55 s |
| **Compiler build including setup** | **4 h 55 min 22 s** |
| **Total job including verification** | **5 h 2 min 18 s** |

Stage durations are approximate. The 2.681-second figure measures the incremental Bazel build of this small mutation after dependencies were built. It excludes compiler bootstrap.

- Upstream source pinned to [anthropics/rattle at 3237c149](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56).
- Stage 3 compiler SHA-256 was `3766975e477db29a75ae4b765d91fe4ec3094f4bcc62986fa131cce1e2accda5`.
- The payout proof was enabled. We skipped the [stage 4 and 5 optimized builds and reproducibility comparison](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/bootstrap/README.md).
- The compiler was ephemeral. A fresh workflow run rebuilds it.

## Independent checks

Two separate local experiments agreed with the native result. Their scripts are outside this repository and are not required by the Actions workflow.

| Method | Original | Mutation | Timing |
| --- | --- | --- | --- |
| Exhaustive Python evaluation of the branch expressions | 0 mismatches | 32,640 mismatches out of 65,536 pairs | 41.36 ms for both fixtures |
| Z3 on the translated expressions | No violating input | Counterexample (1, 0) | 3.10 ms for both checks with Z3 loaded |
| Native Rattle | Proof accepted | Counterexample (1, 0) | 2.681 s for the mutation build |

Python evaluated 131,072 input pairs across the two versions. Its first mismatch was also (1, 0). These measurements cover different workloads and cannot rank solver performance.

## Reproduce the experiment

**GitHub Actions** — Open [Native Rattle](https://github.com/iceman-vici/rattle-verification-lab/actions/workflows/native.yml) and select **Run workflow** on a public checkout with Actions enabled. The job requires AVX2 and has a 355-minute timeout. The workflow skips private repositories.

**Local Linux** — Use a trusted [bootstrapped Rattle checkout](https://github.com/anthropics/rattle/tree/main/rattle#building-from-source), Bazel, an isolated build cache and default proof settings. From this repository, pass the directory containing `build/rattle` and `tests/`.

```bash
./run.sh /path/to/anthropics-rattle/rattle
```

The script removes its temporary test package on exit. Local logs and the mutation diff remain in a `logs.*` directory beside the script. On Actions, inspect the **Verify payout, mutate and restore** step.

| Script exit | Interpretation |
| --- | --- |
| 1 | The mutant unexpectedly built, or another command failed. Inspect the log. |
| 2 | A prerequisite, baseline, mutation setup or recovery check failed. |
| 3 | Review the mutant diagnostic. Confirm both baseline passes and a failure specifically in the payout return proof. Syntax or infrastructure failures are inconclusive. |

## Roadmap

The following work is planned. Only the single capped payout experiment has been run natively.

- [ ] **Phase 2 — CI reliability.** Cache the pinned compiler, retain diagnostics, publish machine-readable results and return green only for a confirmed proof rejection between successful builds.
- [ ] **Phase 3 — Business rules.** Test commission splits, conservation of totals, rounding, discount combinations, eligibility and transaction transitions.
- [ ] **Phase 4 — Specification integrity.** Exercise incorrect or weakened contracts, contradictory assumptions and implementations that match an incorrect specification.
- [ ] **Phase 5 — AI-assisted repair.** Keep approved contracts fixed while evaluating generated implementations, proofs and counterexample-guided repairs. Track success rates and token use.
- [ ] **Phase 6 — Benchmarks.** Compare equivalent workloads across Rattle, Z3, property-based tests and unit tests. Measure cold and incremental builds as programs grow.

This independent experiment is not affiliated with or endorsed by Anthropic. It does not establish production readiness. See the upstream [language guide](https://github.com/anthropics/rattle/blob/main/rattle/docs/GUIDE.md) and [threat model](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md).
