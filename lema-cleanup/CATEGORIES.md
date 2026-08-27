# Categories and keep-rules

Twelve categories. For each: what counts, and the keep-rules that override a detector.

**The universal keep-rule:** a detector proves *"no static reference found."* It never proves *"unused."* Every category below lists the specific ways a live thing hides from static analysis. When you cannot resolve a candidate either way, spare it and say why — an unnecessary sparing costs a line of report, a wrong deletion costs a production incident.

---

## 1. Dead code

Unreferenced exports and functions, unreachable branches, orphaned files nothing imports, commented-out code blocks.

**Keep if:**
- Reached by dynamic `import()` / `require(variable)` / `importlib.import_module` with a computed path. Grep for the basename as a *string* before believing any detector.
- The file lives under a **file-convention route directory** — `src/pages/**`, `app/**`, `pages/**`, `routes/**`. Nothing imports these and they are still live entry points. This is the single most common false positive in Astro/Next/SvelteKit/Remix repos.
- Referenced only from a component template (`.astro`, `.vue`, `.svelte` markup) and your detector only parses JS. Verify by grepping the component's tag name.
- Reached via reflection, decorators, or a DI container.
- Declared as an entry point in config: `package.json` `exports`/`bin`/`main`, framework config `integrations`, CI job scripts, `Dockerfile` `CMD`.
- It is a **published package's public API**. Nothing in-repo using an export is expected for a library.
- Used only by tests — that makes it test-support code, not dead code. It is only dead if those tests are also dead.

**Commented-out code** is always safe to cut: git has it. Delete without ceremony. Say how many blocks.

---

## 2. Unused deps & config

`package.json` / `requirements.txt` / `Cargo.toml` entries nothing imports; dead CI jobs; unused env vars; stale `tsconfig` paths and build config.

**Keep if:**
- It is a **peer or transitive requirement** another dep needs but does not declare.
- It is a build-time-only tool invoked from a script string, not an import: `prettier`, `eslint`, `sharp` in a generator script, `png-to-ico`.
- It is a type-only package (`@types/*`) for a dep still in use.
- A framework loads it by name from config rather than import (`@astrojs/react`, `tailwindcss/vite`).
- An env var is read at build time, in CI, or by the host platform rather than in application code. Grep CI YAML and deploy config, not just `src/`.

`depcheck` and `knip` both over-report here. Verify every single dep candidate by grepping for its name across the whole repo including config and CI files.

---

## 3. Vestigial docs

READMEs and comments describing removed features, stale setup steps, dead TODOs, docs contradicting current code.

Nothing else installed covers this. Detection is doc-vs-code drift, so it is read-and-verify, not tool-driven:

1. For each claim in a doc — a command, a file path, an env var, a flag, an API — check it still resolves in the code.
2. Broken path or vanished symbol → the doc line is vestigial.
3. Command that no longer exists in `package.json` scripts → vestigial.

**Keep if:**
- It is aspirational-but-current design rationale (a WHY that still holds). Rationale outlives the code it describes and is the most expensive thing in the repo to regenerate.
- It documents a deliberate constraint or a past failed approach. A comment recording "we tried X, it broke because Y" prevents someone retrying X. That is not vestigial, that is the highest-value comment in a file.
- It is a changelog or ADR. Historical by design; staleness is the point.

**Cut:** setup steps for removed tooling, TODOs referencing closed work, doc sections for deleted features, commented-out config blocks.

---

## 4. Unused assets

Images, fonts, SVGs, videos no code or content references.

**Keep if:**
- Referenced from CSS `url()`, a markdown/MDX content file, CMS data, or a JSON manifest rather than a JS import.
- Referenced by a **constructed path** — `/assets/badges/${slug}.png`. Grep for the directory and the extension pattern, not just the filename.
- It is a favicon / OG image / `manifest.webmanifest` target, consumed by the platform not the code.
- It is a source master (a layered original, a full-resolution export) kept deliberately for regeneration. These look unused because they are inputs, not outputs. Check for a generator script that reads them.

**Report but do not auto-delete:** binary assets over ~1MB and anything in a directory that looks like a raw-source dump. Name them and let the user decide — you cannot tell a discarded file from an unreplaceable master.

---

## 5. Dead test scaffolding

Permanently skipped or `.only` tests, fixtures nothing loads, orphaned snapshots for deleted components, mocks for modules that no longer exist.

**Cut:** snapshots whose component no longer exists, mocks for deleted modules, fixtures no test imports.

**Keep if:**
- A skip carries a reason pointing at open work (a linked issue, "unskip when X ships"). Skipped-with-reason is a tracked deferral, not dead code.
- The fixture is loaded by path string or a glob (`fixtures/*.json`).

**Always flag loudly, never silently delete:** a `.only` left in the tree is a bug — it is silently disabling the rest of that file's suite. Remove the `.only` (do not remove the test) and call it out as a finding in its own right.

---

## 6. Dead styles

CSS classes and Tailwind utilities nothing references, unused custom properties, orphan `@keyframes` and media queries.

**Keep if:**
- The class name is **constructed by string concatenation** — `` `btn-${variant}` ``, `clsx` with template parts. This is the dominant false positive; check the Tailwind `safelist` and any variant map.
- Applied by JS at runtime via `classList.add` / `setAttribute`.
- It targets content authored elsewhere — markdown-rendered HTML, CMS body copy, third-party embeds. Prose styles look unused because the HTML is not in the repo.
- A custom property is read by JS (`getComputedStyle`) or overridden in a theme block.
- `@keyframes` referenced from a JS animation library rather than a CSS `animation` property.

---

## 7. Dead routes & endpoints

Pages nothing links to, API handlers no client calls, unreachable dynamic routes.

**Keep if:**
- It is a deliberate unlinked route — a dev/debug page, a legal page reachable only by direct URL, a webhook receiver, a redirect target. Check `robots.txt` and sitemap config: a route excluded there is often intentionally unlinked, not dead.
- It is called by an external system (a webhook, a partner integration, a cron). Nothing in-repo will reference it and deleting it breaks a caller you cannot see.
- It is linked from CMS content or a config-driven nav rather than hardcoded markup.

**This category needs explicit user confirmation before cutting.** A dead-looking route is the highest-consequence, lowest-confidence candidate in the sweep.

---

## 8. Dead feature flags

Flags pinned on or off for good, plus the now-unreachable branch behind them.

Cutting a flag means **choosing a branch and deleting the other** — a behaviour change, not a removal. Treat it as such.

**Process:** identify the flag's effective value in production config, keep that branch, delete the flag and the other branch, and state plainly in the report which behaviour you froze.

**Keep if:**
- The flag is set per-environment (on in staging, off in prod) — it is live, not spent.
- It is a kill switch. Kill switches look permanently on precisely because nothing has gone wrong yet. Never cut one without explicit confirmation.
- Its value comes from a runtime source (CMS, remote config, env at deploy time) you cannot read from the repo.

---

## 9. Redundant type shims

Hand-written `.d.ts` declarations for packages that now ship their own types.

**Detection:** for each local `.d.ts` shadowing a package name, check whether the installed version has `types`/`typings` in its `package.json` or a bundled `index.d.ts`. If it does, the shim is redundant.

**Keep if:**
- The shim is *wider or narrower on purpose* — it patches a wrong upstream type, or narrows an `any`. Deleting it will compile and then fail at runtime. Look for a comment explaining the divergence; if the shim's shape differs materially from upstream, that difference is the reason it exists.
- It covers a subpath the package does not type.
- Removing it fails typecheck — the gate catches this, but prefer catching it in triage.

---

## 10. Duplicate / near-duplicate code & assets

Two helpers doing the same job; near-identical asset sets.

**Consolidation is a refactor, not a deletion.** It is last in the batch order and it is the category most likely to be declined. Propose before executing.

**Keep both if:**
- They diverge in a way the names hide — different error handling, different edge-case behaviour, different precision. Diff them before assuming equivalence.
- They serve different surfaces on purpose: a colour and a monochrome variant, a light and a dark asset, a server and a client implementation. **Verify against the actual bytes, not the filename** — a `-colorido` suffix on a monochrome file means the naming lies, and consolidating on the name would delete the wrong one.
- One is generated and one is a source. Delete neither; the generator is the fix.

---

## 11. Repo hygiene artifacts

Committed build output, `.orig`/`.rej` merge leftovers, duplicate lockfiles, tracked scratch dumps, accidentally tracked `node_modules`.

**Cut freely:** `.orig`, `.rej`, `.DS_Store`, `Thumbs.db`, editor swap files, committed `dist/`/`build/` when `.gitignore` says it should be ignored.

**Resolve, do not just delete:** two lockfiles for different package managers. Determine which the project and CI actually use, delete the other, and say which you kept.

**Keep if:** the build output is committed *deliberately* (a `docs/` branch build, a vendored dependency, a committed binary needed at install time). Check for a comment or a CI step that depends on it.

**Untracked dumps are not yours to delete.** A directory that is untracked and not ignored is work in progress. Report it, do not cut it.

---

## 12. Dead i18n keys

Translation keys no template or component references.

**Keep if:**
- Built dynamically — `` t(`errors.${code}`) ``, `t(namespace + '.title')`. Any namespace touched by a computed key must be spared wholesale; you cannot enumerate the reachable subset.
- Present in one locale but missing in the default. That is a translation gap, not a dead key.
- Used by server-rendered emails, notifications, or PDFs that live outside the component tree.

Lowest value in a single-locale project. Skip this category entirely unless the repo has more than one locale file.
