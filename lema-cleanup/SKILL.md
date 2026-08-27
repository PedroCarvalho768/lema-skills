---
name: lema-cleanup
description: Repo-wide removal of dead code, unused dependencies, vestigial docs, unused assets, dead styles, dead routes, spent feature flags, dead test scaffolding, redundant type shims, duplicate code and repo artifacts. Finds candidates with ecosystem detectors, deletes them, and reverts anything that fails typecheck, tests, or build. Use when the user says "lema-cleanup", "enxugar", "enxugador", "remove dead code", "clean up the repo", "what can we delete", "unused dependencies", "this codebase is bloated", or asks to slim down, prune, or trim a project. For diff-scoped over-engineering review use ponytail-review or /simplify instead; for a repo-wide report with no edits use ponytail-audit.
---

# LEMA Cleanup

Repo-wide fat removal. Detector-driven, every cut verified, anything that breaks the gate is reverted automatically.

Announce: "Using lema-cleanup to sweep [scope]." Then create a todo per phase below.

## Non-negotiables

These are not style preferences. Violating them loses the user's work.

1. **Baseline gate must pass before anything is deleted.** Run it first. If it already fails, STOP and report that — you cannot distinguish your breakage from pre-existing breakage, so every later result would be a guess.
2. **Refuse a dirty working tree.** `git status --porcelain` must be empty. Uncommitted work is not yours to risk. Tell the user to commit or stash.
3. **Work on a branch, one commit per batch.** Revert is then `git reset --hard HEAD~1`, never a hand-reconstructed undo.
4. **A detector finding is a candidate, not a verdict.** Nothing is deleted until it survives the keep-rules in [CATEGORIES.md](CATEGORIES.md). Detectors cannot see string references, file-convention routing, or reflection — that blindness is the entire risk surface of this skill.
5. **Never touch** `.git/`, anything outside the repo root, or paths the user declared off-limits.
6. **Report every sparing.** A candidate you chose not to cut, and why, is as much output as a deletion.

## Quick start

```bash
# 0. preflight — must be clean, must be on a branch you can throw away
git status --porcelain            # empty, or stop
git switch -c cleanup/$(date +%Y-%m-%d)

# 1. baseline — must pass, or stop
bash scripts/gate.sh   # path relative to this skill's directory

# 2. detect (see DETECTORS.md for your ecosystem)
npx knip --reporter json          # JS/TS: dead exports, files, deps
```

## The loop

Run phases in order. Do not skip phase 0 or 3.

- **Phase 0 — Preflight.** Clean tree, throwaway branch, baseline gate green. Record the exact gate commands you resolved; reuse them verbatim all run.
- **Phase 1 — Detect.** Run the detectors for each in-scope category ([DETECTORS.md](DETECTORS.md)). Build one ledger: candidate, category, evidence, detector that flagged it.
- **Phase 2 — Triage.** Apply the keep-rules per category ([CATEGORIES.md](CATEGORIES.md)). Move false positives to a spared list with the reason. Expect to spare a lot; that is the skill working, not failing.
- **Phase 3 — Cut in batches.** One category per batch, one commit per batch. Never mix categories in a commit — a mixed commit cannot be bisected cleanly.
- **Phase 4 — Gate each batch.** Green → keep the commit. Red → bisect the batch, revert only the offending candidates, re-commit the rest, move their entries to spared with the failure as evidence.
- **Phase 5 — Report.** Table of what was cut per category with deltas (files, LOC, deps), then the spared list with reasons.

## The gate

`scripts/gate.sh` resolves and runs typecheck, tests, and build from the project manifest, and prints one line: `PASS` or `FAIL:<stage>`.

All three must pass. Do not weaken this — typecheck alone misses runtime-only references, tests alone are blind wherever coverage is thin, and only the build catches references living in bundler config and asset pipelines. If a stage genuinely does not exist in the project, say so explicitly in the report rather than silently running a two-stage gate.

## Batch order

Cut in this order — cheap and safe first, so early wins land before the risky categories:

1. Repo hygiene artifacts, dead test scaffolding
2. Vestigial docs, dead comments
3. Unused deps, redundant type shims, dead config
4. Dead code, dead styles, dead i18n keys
5. Unused assets, dead routes, spent feature flags
6. Duplicate / near-duplicate consolidation

Categories 5 and 6 change behaviour most often. If the gate is weak in this repo, stop after 4 and hand the rest to the user as a report.

## Repeat false positives

If the same candidate is spared twice, fix it at the source instead of re-judging it every run: add it to the detector's own ignore config (`knip.json`, `vulture` allowlist, `depcheck` ignores, Tailwind `safelist`). One config line beats re-deriving the same judgment forever.

## Scope control

Default scope is the whole repo. Honour any narrower scope the user gives (a directory, a category, "docs only"). Never widen scope beyond what was asked — a request to prune dead code is not permission to consolidate duplicates.

See [CATEGORIES.md](CATEGORIES.md) for the twelve categories and their keep-rules, and [DETECTORS.md](DETECTORS.md) for per-ecosystem tooling.
