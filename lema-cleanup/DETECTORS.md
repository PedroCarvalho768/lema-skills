# Detectors per ecosystem

Run the detectors for the in-scope categories, then triage with [CATEGORIES.md](CATEGORIES.md). Prefer JSON output — it is parseable and does not truncate.

**If a detector is not installed:** run it through the ecosystem's ephemeral runner (`npx`, `uvx`, `pipx run`) rather than adding it as a project dependency. Never add a dev dependency to a repo whose whole purpose in this session is getting smaller. If no runner is available, fall back to the grep recipes at the bottom and say in the report that coverage was grep-level, not detector-level.

---

## JavaScript / TypeScript

`knip` is the one worth running — it covers dead files, dead exports, unused deps, and unresolved imports in a single pass.

```bash
npx knip --reporter json                    # everything
npx knip --include files,exports            # narrow
npx depcheck --json                         # deps, second opinion
npx madge --orphans --extensions ts,tsx src # files nothing imports
```

Read `knip` JSON as: `files` (orphans), `issues[].exports` (dead exports), `dependencies` / `devDependencies` (unused), `unlisted` (used but undeclared — a *bug*, report it, do not delete anything).

**Framework caveat, and it matters:** knip does not know your framework's entry points until told. Without config it reports every route file as an orphan. Before believing any orphan result, declare entry points:

```jsonc
// knip.json
{
  "entry": ["src/pages/**/*.{astro,ts,tsx}", "astro.config.mjs", "scripts/*.mjs"],
  "project": ["src/**", "scripts/**"]
}
```

If you cannot produce a correct config, **do not run the dead-files category at all** — an unconfigured knip run on a file-convention framework will confidently tell you to delete the entire site. Say so and skip.

For `.astro`, `.vue`, `.svelte`: knip needs the matching plugin/compiler to see template references. Verify any component flagged dead by grepping its tag name (`<ComponentName`) across the repo before cutting.

---

## Python

```bash
uvx vulture . --min-confidence 80    # dead code; below 80 is mostly noise
uvx deptry .                         # unused / missing / transitive deps
uvx vulture . --make-whitelist       # emit an allowlist for repeat false positives
```

`vulture` cannot see dynamic dispatch, `getattr`, or framework hooks. Anything decorated (`@app.route`, `@task`, `@pytest.fixture`, `@property`) is reachable by the framework and will still be flagged. Treat every decorated symbol as spared by default.

---

## Rust

```bash
cargo +nightly udeps --all-targets    # unused deps (needs nightly)
cargo clippy --all-targets -- -W dead_code
```

`dead_code` respects `pub` visibility: `pub` items in a library crate are never reported, which is correct — and means a library's dead public API needs manual review, not a detector.

---

## Go

```bash
staticcheck -checks U1000 ./...    # unused code
go mod tidy -diff                  # unused module requirements, no write
```

---

## Assets (any ecosystem)

No good off-the-shelf detector. Build the candidate list by difference:

```bash
# every asset in the tree
find src public -type f \( -name '*.png' -o -name '*.svg' -o -name '*.webp' \
  -o -name '*.jpg' -o -name '*.woff2' \) | sort > /tmp/lc-assets.txt

# for each, is the basename referenced anywhere at all?
while read -r f; do
  b=$(basename "$f")
  grep -rqF "$b" --exclude-dir=.git --exclude-dir=node_modules . || echo "UNREFERENCED $f"
done < /tmp/lc-assets.txt
```

Then, before cutting any of them, check the constructed-path escape hatch: grep for the containing **directory** name and for the extension used in a template literal. An asset loaded as `` `/badges/${slug}.png` `` has no literal basename anywhere in the repo and will show as unreferenced.

---

## Styles

```bash
# candidate class names defined in CSS but never referenced elsewhere
grep -rhoE '^\s*\.[a-zA-Z0-9_-]+' src --include='*.css' | tr -d ' .' | sort -u \
  > /tmp/lc-classes.txt
while read -r c; do
  grep -rqE "[\"'\` ]$c[\"'\` ]" src --include='*.astro' --include='*.tsx' \
    --include='*.ts' --include='*.html' || echo "UNREFERENCED .$c"
done < /tmp/lc-classes.txt
```

This is deliberately literal-match only, so it over-reports every dynamically composed class. Cross-check the Tailwind `safelist` and any variant map before cutting a single one.

---

## i18n

```bash
# keys defined in the default locale
node -e 'const f=require("./src/locales/en.json");
  const walk=(o,p="")=>Object.entries(o).flatMap(([k,v])=>
    typeof v==="object"?walk(v,p+k+"."):[p+k]);
  console.log(walk(f).join("\n"))' > /tmp/lc-keys.txt

while read -r k; do grep -rqF "$k" src || echo "UNREFERENCED $k"; done < /tmp/lc-keys.txt
```

Any namespace reachable by a computed key must be spared whole. Grep for `` t(` `` and `t(` with a variable argument first; if you find one, skip this category.

---

## Docs and duplicates — no detector

**Vestigial docs** is read-and-verify: walk each doc, resolve every path, command, symbol, env var and flag it names against the current tree. Broken reference → candidate.

**Duplicates**: `npx jscpd --min-lines 15 --reporter json src` finds copy-paste. It finds textual similarity, not semantic equivalence — diff every pair by hand before proposing a merge.

---

## Detector output is input, not conclusion

Every tool here answers *"is there a static reference?"* None answers *"is this used?"* The gap between those two questions is where this skill either earns its keep or breaks the repo. Triage every candidate.
