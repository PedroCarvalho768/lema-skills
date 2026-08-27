#!/bin/sh
# lema-cleanup verification gate.
# Resolves and runs typecheck / tests / build for the current project.
# Prints exactly one result line: PASS  |  FAIL:<stage>
#
#   gate.sh              run the gate
#   gate.sh --dry-run    print the resolved commands without running them
#
# Override any stage explicitly (skips resolution):
#   ENX_TYPECHECK='pnpm check' ENX_TEST='pnpm test' ENX_BUILD='pnpm build' gate.sh
#
# A stage that genuinely does not exist resolves to MISSING and is skipped.
# MISSING stages are printed — never let a two-stage gate pass as a three-stage one.

set -u

DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

# ---------- package manager ----------
pm() {
  [ -f package.json ] && command -v node >/dev/null 2>&1 && {
    p=$(node -e 'try{const m=require("./package.json").packageManager||"";process.stdout.write(m.split("@")[0])}catch(e){}' 2>/dev/null)
    [ -n "$p" ] && { echo "$p"; return; }
  }
  [ -f pnpm-lock.yaml ]     && { echo pnpm; return; }
  [ -f yarn.lock ]          && { echo yarn; return; }
  [ -f bun.lockb ]          && { echo bun;  return; }
  [ -f package-lock.json ]  && { echo npm;  return; }
  echo npm
}

# first matching script name in package.json, else empty
script_for() {
  command -v node >/dev/null 2>&1 || return 0
  node -e '
    let s={};try{s=require("./package.json").scripts||{}}catch(e){}
    for(const n of process.argv.slice(1)) if(s[n]){process.stdout.write(n);break}
  ' "$@" 2>/dev/null
}

resolve() {  # resolve <stage>
  case "$1" in
    typecheck) ov="${ENX_TYPECHECK:-}"; names="typecheck check tsc lint:types types" ;;
    test)      ov="${ENX_TEST:-}";      names="test tests spec" ;;
    build)     ov="${ENX_BUILD:-}";     names="build compile dist" ;;
  esac
  [ -n "$ov" ] && { echo "$ov"; return; }

  if [ -f package.json ]; then
    # shellcheck disable=SC2086
    s=$(script_for $names)
    [ -n "$s" ] && { echo "$(pm) run $s"; return; }
    # no script — fall back to a direct tool invocation where one is obvious
    [ "$1" = typecheck ] && [ -f tsconfig.json ] && { echo "npx tsc --noEmit"; return; }
    echo MISSING; return
  fi

  if [ -f Cargo.toml ]; then
    case "$1" in
      typecheck) echo "cargo check --all-targets" ;;
      test)      echo "cargo test" ;;
      build)     echo "cargo build" ;;
    esac
    return
  fi

  if [ -f go.mod ]; then
    case "$1" in
      typecheck) echo "go vet ./..." ;;
      test)      echo "go test ./..." ;;
      build)     echo "go build ./..." ;;
    esac
    return
  fi

  if [ -f pyproject.toml ] || [ -f setup.py ] || [ -f requirements.txt ]; then
    case "$1" in
      typecheck) command -v mypy >/dev/null 2>&1 && echo "mypy ." || echo MISSING ;;
      test)      echo "python -m pytest -q" ;;
      build)     echo MISSING ;;
    esac
    return
  fi

  echo MISSING
}

TC=$(resolve typecheck)
TS=$(resolve test)
BD=$(resolve build)

if [ "$DRY" = 1 ]; then
  printf 'typecheck: %s\ntest:      %s\nbuild:     %s\n' "$TC" "$TS" "$BD"
  exit 0
fi

missing=''
for pair in "typecheck:$TC" "test:$TS" "build:$BD"; do
  stage=${pair%%:*}; cmd=${pair#*:}
  [ "$cmd" = MISSING ] && { missing="$missing $stage"; continue; }
  printf '>> %s: %s\n' "$stage" "$cmd" >&2
  # shellcheck disable=SC2086
  if ! sh -c "$cmd" >&2; then
    echo "FAIL:$stage"
    exit 1
  fi
done

[ -n "$missing" ] && printf 'MISSING:%s\n' "$(echo $missing | tr ' ' ',')"
echo PASS
