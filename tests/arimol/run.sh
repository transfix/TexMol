#!/usr/bin/env bash
# tests/arimol/run.sh: arimol's tests, on a released Ariadne host (ariglx, arimol's own).
#
#   tests/arimol/run.sh                       # ariglx from PATH (else arigl: no Python tests)
#   ARIGL=/path/to/ariglx tests/arimol/run.sh
#   ARIMOL_SKIP_HOST_TESTS=REASON tests/arimol/run.sh   # only 1 and 2; the rest are skipped,
#                                             # saying REASON (ci/arimol/install-hosts.sh sets it
#                                             # when the newest host's libcvc is older than
#                                             # meta.min_libcvc)
#
#  1. The launcher: bin/arimol --dry-run, from the checkout and from a prefix the recipe's
#     build.sh installed into (recipes/arimol), with each of its options.
#  2. The arimol Python package (share/arimol/python/arimol), with a stand-in host: no Ariadne
#     host needed (test_arimol_package.py).
#  3. check: share/arimol/main.ari loads with no warning (its imports resolve against the host's
#     component library, every unit it includes is there, every function its programs call
#     exists in this host).
#  4. snapshot --terminal: the main window as text, its menu bar and its data browser, empty, with
#     a molecule, a volume and a surface named on the command line, and with a docking run, its
#     receptor and its ligand (tests/arimol/data).
#  5. test: arimol's datasets, each of its tools on 1GRL (the HLS surface too), a docking run's
#     poses on 1ACB and each of its windows, through the app (`arigl test`, transfix/libcvc#1801),
#     from tests/arimol/*_test.ari: each is a `tests:` block, appended to a copy of
#     share/arimol/main.ari with the fixtures in data/ beside it. It needs a GL context, as 7 does
#     (Xvfb in CI, a desktop; ARIMOL_TEST_GL=1 tries anyway). With CVC_ARI_COVERAGE set (CI's
#     ari-coverage job reads it), fold_coverage.py then credits the copies' counts to share/arimol
#     and to the test documents, where their text is written.
#  6. Python in the host (a scripting host only): an extension ($ARIMOL_EXTENSIONS) loads and runs
#     in arimol's context, and a program does (bin/arimol --app's command line).
#  7. snapshot --png: the main window against tests/arimol/golden/arimol.png, or the machine's own
#     arimol-$(uname -m).png where there is one (png_compare.py, libcvc's tolerance), where there is
#     a display (Xvfb in CI).
#
# Outputs (snapshots, logs) go to $ARIMOL_TEST_OUT, else a temporary directory, and are kept.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
root=$(cd "$here/../.." && pwd -P)
share=$root/share/arimol
main=$share/main.ari

skip_host=${ARIMOL_SKIP_HOST_TESTS:-}
ARIGL=${ARIGL:-$(command -v ariglx || command -v arigl || true)}
if [ -z "$skip_host" ] && { [ -z "$ARIGL" ] || [ ! -x "$ARIGL" ]; }; then
  echo "tests: no host (put ariglx on PATH, or set ARIGL=/path/to/ariglx)" >&2
  exit 2
fi
case $ARIGL in /* | '') ;; *) ARIGL=$PWD/$ARIGL ;; esac
PYTHON=${PYTHON:-$(command -v python3 || command -v python || true)}

out=${ARIMOL_TEST_OUT:-$(mktemp -d "${TMPDIR:-/tmp}/arimol-test.XXXXXX")}
mkdir -p "$out" && out=$(cd "$out" && pwd -P)
work=$(mktemp -d "${TMPDIR:-/tmp}/arimol-work.XXXXXX")
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT

passed=0 failed=0 skipped=0
pass() { passed=$((passed + 1)); printf 'ok    %s\n' "$1"; }
fail() { failed=$((failed + 1)); printf 'FAIL  %s\n' "$1"; [ -n "${2:-}" ] && sed 's/^/      | /' "$2"; }
skip() { skipped=$((skipped + 1)); printf 'skip  %s\n' "$1"; }

# check NAME FILE TEXT...: FILE contains every TEXT, as fixed strings.
check() {
  local name=$1 file=$2 missing='' t
  shift 2
  for t in "$@"; do
    grep -qF -- "$t" "$file" || missing="$missing [$t]"
  done
  if [ -z "$missing" ]; then pass "$name"; else fail "$name: missing$missing" "$file"; fi
}
# check_not NAME FILE TEXT...: FILE contains none of them.
check_not() {
  local name=$1 file=$2 found='' t
  shift 2
  for t in "$@"; do
    grep -qiF -- "$t" "$file" && found="$found [$t]"
  done
  if [ -z "$found" ]; then pass "$name"; else fail "$name: found$found" "$file"; fi
}
summary() {
  echo
  echo "$passed passed, $failed failed, $skipped skipped"
  [ "$failed" -eq 0 ]
}

echo "host: ${ARIGL:-none}"
echo "outputs: $out"

# --- 1. the launcher ----------------------------------------------------------------------------
# Stand-in hosts in a prefix of their own, so the launcher's choice is what is checked, not the
# host's behaviour.
fake=$work/fake/bin
mkdir -p "$fake" "$work/data"
printf '#!/bin/sh\nexit 0\n' >"$fake/arigl"
printf '#!/bin/sh\nexit 0\n' >"$fake/ariglx"
chmod +x "$fake/arigl" "$fake/ariglx"
: >"$work/data/vol.rawiv"
printf 'import arimol\n' >"$work/data/prog.py"

launch() { # launch NAME [ENV=VALUE...] -- [arimol args...]: bin/arimol's output and exit status
  local name=$1
  shift
  local envs=()
  while [ $# -gt 0 ] && [ "$1" != -- ]; do envs+=("$1"); shift; done
  shift
  # ${envs[@]+...}: macOS's bash 3.2 calls an empty array unbound under set -u.
  (cd "$work/data" && env ${envs[@]+"${envs[@]}"} sh "$root/bin/arimol" "$@") \
    >"$out/$name.txt" 2>&1
  echo "exit $?" >>"$out/$name.txt"
}

# The host may reach the RCSB's PDB services (File > Search the PDB), unless --offline.
rcsb="'--net-allow' 'https://search.rcsb.org' '--net-allow' 'https://data.rcsb.org'"
rcsb="$rcsb '--net-allow' 'https://files.rcsb.org'"
launch launcher-default ARIMOL_ARIGL="$fake/ariglx" -- --dry-run
check "launcher: ariglx run on share/arimol/main.ari, the PDB's origins allowed" \
  "$out/launcher-default.txt" "$fake/ariglx 'run' $rcsb '$main'" "exit 0"
launch launcher-offline ARIMOL_ARIGL="$fake/ariglx" -- --dry-run --offline
check "launcher: --offline allows no origin" "$out/launcher-offline.txt" \
  "$fake/ariglx 'run' '$main'" "exit 0"
check_not "launcher: --offline, no --net-allow" "$out/launcher-offline.txt" "--net-allow"
launch launcher-path PATH="$fake:/usr/bin:/bin" -- --dry-run
check "launcher: ariglx from PATH" "$out/launcher-path.txt" "$fake/ariglx 'run' $rcsb '$main'" \
  "exit 0"
launch launcher-no-python PATH="$fake:/usr/bin:/bin" -- --dry-run --no-python
check "launcher: --no-python runs the stock arigl" "$out/launcher-no-python.txt" \
  "$fake/arigl 'run' $rcsb '$main'" "exit 0"
launch launcher-terminal ARIMOL_ARIGL="$fake/ariglx" -- --dry-run --terminal --fps 30
check "launcher: --terminal, host flags before the document" "$out/launcher-terminal.txt" \
  "$fake/ariglx 'run' '--terminal' $rcsb '--fps' '30' '$main'" "exit 0"
launch launcher-datasets ARIMOL_ARIGL="$fake/ariglx" -- --dry-run -- vol.rawiv \
  https://example.org/a.rawiv missing.rawiv
check "launcher: datasets after --, an existing relative path made absolute" \
  "$out/launcher-datasets.txt" \
  "'$main' '$work/data/vol.rawiv' 'https://example.org/a.rawiv' 'missing.rawiv'" "exit 0"
launch launcher-app ARIMOL_ARIGL="$fake/ariglx" -- --dry-run --app prog.py -- --x 1
check "launcher: --app runs the program with arimol's package on sys.path" \
  "$out/launcher-app.txt" \
  "$fake/ariglx 'run' $rcsb '--python-path' '$share/python' '$work/data/prog.py' '--x' '1'" \
  "exit 0"
launch launcher-app-no-python PATH="$fake:/usr/bin:/bin" -- --dry-run --no-python --app prog.py
check "launcher: --app with --no-python is refused" "$out/launcher-app-no-python.txt" \
  "needs ariglx" "exit 2"
launch launcher-app-missing ARIMOL_ARIGL="$fake/ariglx" -- --dry-run --app nope.py
check "launcher: --app with no such program is refused" "$out/launcher-app-missing.txt" \
  "no program nope.py" "exit 2"
launch launcher-none PATH=/usr/bin:/bin -- --dry-run
check "launcher: no ariglx says how to get one" "$out/launcher-none.txt" \
  "ariglx is not installed" "cvcpkg install ariglx" "--no-python" "exit 2"
launch launcher-help -- --help
check "launcher: --help" "$out/launcher-help.txt" "usage: arimol" "--no-python" "--app" \
  "--offline" "exit 0"

# The recipe's build.sh into a prefix, and the installed launcher finding its documents there.
prefix=$work/prefix
if CVC_SOURCE_DIR=$root CVC_INSTALL_DIR=$prefix bash "$root/recipes/arimol/build.sh" \
  >"$out/recipe-build.txt" 2>&1; then
  missing=''
  while read -r f; do
    case $f in */) [ -d "$prefix/$f" ] || missing="$missing $f" ;; *) [ -f "$prefix/$f" ] || missing="$missing $f" ;; esac
  done < <(sed -n '/^package:/,$s/^    - //p' "$root/recipes/arimol/recipe.yaml")
  while read -r f; do
    rel=${f#"$root"/}
    [ -f "$prefix/$rel" ] || missing="$missing $rel"
  done < <(find "$share/icons" "$share/python" -type f \( -name '*.png' -o -name '*.py' \))
  if [ -z "$missing" ]; then pass "recipe: build.sh installs every file the package lists"; else
    fail "recipe: build.sh did not install:$missing" "$out/recipe-build.txt"
  fi
  ARIMOL_ARIGL="$fake/ariglx" sh "$prefix/bin/arimol" --dry-run >"$out/launcher-installed.txt" 2>&1
  check "launcher, installed: the prefix's documents" "$out/launcher-installed.txt" \
    "'run' $rcsb '$prefix/share/arimol/main.ari'"
else
  fail "recipe: build.sh failed" "$out/recipe-build.txt"
fi

# --- 2. the arimol Python package, with a stand-in host -----------------------------------------
if [ -z "$PYTHON" ]; then
  skip "arimol package: no python"
elif "$PYTHON" "$here/test_arimol_package.py" >"$out/package-test.txt" 2>&1; then
  pass "arimol package: $(grep -m1 '^Ran ' "$out/package-test.txt")"
else
  fail "arimol package: test_arimol_package.py" "$out/package-test.txt"
fi

# A host too old to load arimol: 3-7 can't run on it.
if [ -n "$skip_host" ]; then
  for t in "check" "snapshot --terminal" "test" "Python in the host" "snapshot --png"; do
    skip "$t: $skip_host"
  done
  summary
  exit
fi

host=$(basename "$ARIGL")
# As bin/arimol runs it: the host may reach the RCSB's PDB services (File > Search the PDB). The
# search window calls http-get, so a host without the network warns at load. Nothing here sends a
# request.
net=(--net-allow https://search.rcsb.org --net-allow https://data.rcsb.org
  --net-allow https://files.rcsb.org)
# --- 3. check ------------------------------------------------------------------------------------
"$ARIGL" check "${net[@]}" "$main" >"$out/check.txt" 2>&1
echo "exit $?" >>"$out/check.txt"
check "$host check: it loads" "$out/check.txt" "exit 0"
check_not "$host check: with no warning" "$out/check.txt" "warning"

# arimol's library (share/arimol/arimol.ari) in a document other than main.ari, as FoldHub uses it:
# tests/arimol/compose.ari, beside a copy of share/arimol, imports it and includes its units. Not
# under coverage (CVC_ARI_COVERAGE unset): these copies are outside the checkout, and its tests in
# section 5 cover the same lines.
cdir=$work/compose
mkdir -p "$cdir"
cp -R "$share/." "$cdir/"
cp "$here/compose.ari" "$cdir/"
env -u CVC_ARI_COVERAGE "$ARIGL" check "$cdir/compose.ari" >"$out/check-compose.txt" 2>&1
echo "exit $?" >>"$out/check-compose.txt"
check "$host check: arimol.ari in another document loads" "$out/check-compose.txt" "exit 0"
check_not "$host check: arimol.ari in another document, with no warning" \
  "$out/check-compose.txt" "warning"
env -u CVC_ARI_COVERAGE "$ARIGL" snapshot --terminal --frames 60 --width 120 --height 40 \
  "$cdir/compose.ari" \
  >"$out/terminal-compose.txt" 2>&1
echo "exit $?" >>"$out/terminal-compose.txt"
check "$host snapshot --terminal: arimol.ari's menus and data browser in another document" \
  "$out/terminal-compose.txt" File Tools Docking Datasets Open... Outputs "exit 0"

# --- 4. snapshot --terminal ---------------------------------------------------------------------
"$ARIGL" snapshot --terminal --frames 60 --width 120 --height 40 "${net[@]}" "$main" \
  >"$out/terminal.txt" 2>&1
echo "exit $?" >>"$out/terminal.txt"
check "$host snapshot --terminal: the menu bar" "$out/terminal.txt" \
  File View Surfaces Tools Docking Help "exit 0"
check "$host snapshot --terminal: the data browser, empty" "$out/terminal.txt" \
  Data Open... Outputs
check_not "$host snapshot --terminal: no warning" "$out/terminal.txt" "warning"

# The datasets on the command line open at start, each in a slot of its own, and each is made the
# current one of its kind.
fixtures=$here/data
"$ARIGL" snapshot --terminal --frames 120 --width 140 --height 45 "${net[@]}" "$main" \
  "$fixtures/1grl.pdb" "$fixtures/tiny.rawiv" "$fixtures/tet.off" >"$out/terminal-datasets.txt" 2>&1
echo "exit $?" >>"$out/terminal-datasets.txt"
check "$host snapshot --terminal: datasets named on the command line open" \
  "$out/terminal-datasets.txt" "1grl" "tiny" "tet" "molecule" "volume" "geometry" \
  "Current molecule: < 1grl >" "Current volume: < tiny >" "exit 0"
check_not "$host snapshot --terminal, with datasets: no warning" \
  "$out/terminal-datasets.txt" "warning"
# A docking run with its receptor and ligand: the run is the current docking run, and the Docking
# poses window opens on it.
"$ARIGL" snapshot --terminal --frames 120 --width 160 --height 50 "${net[@]}" "$main" \
  "$fixtures/1ACB_R_U.pqr" "$fixtures/1ACB_L_U.pqr" "$fixtures/1ACB_smoke_out.txt" \
  >"$out/terminal-docking.txt" 2>&1
echo "exit $?" >>"$out/terminal-docking.txt"
check "$host snapshot --terminal: a docking run opens in the Docking poses window" \
  "$out/terminal-docking.txt" "1ACB_smoke_out" "poses" "Current docking run: < 1ACB_smoke_out >" \
  "Docked ligand" "Docking poses" "54 poses" "exit 0"
check_not "$host snapshot --terminal, with a docking run: no warning" \
  "$out/terminal-docking.txt" "warning"

# --- 5. test: the datasets, the tools, docking and the windows, through the app -------------------
# Each tests/arimol/*_test.ari is a tests: block: appended to a copy of main.ari, beside a copy of
# its icons, its Python package and the fixtures, it is a document `arigl test` runs.
if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || [ "${ARIMOL_TEST_GL:-}" = 1 ]; then
  tdir=$work/tests
  mkdir -p "$tdir"
  cp -R "$share/." "$tdir/"
  cp -R "$fixtures" "$tdir/data"
  docs=()
  for t in "$here"/*_test.ari; do
    doc=$tdir/$(basename "$t")
    { cat "$main"; printf '\n'; cat "$t"; } >"$doc"
    docs+=("$doc")
  done
  # compose.ari is a document of its own (arimol.ari imported, its units included), with its tests.
  cp "$here/compose.ari" "$tdir/"
  docs+=("$tdir/compose.ari")
  "$ARIGL" test --timeout 600 "${net[@]}" "${docs[@]}" >"$out/test.txt" 2>&1
  echo "exit $?" >>"$out/test.txt"
  for doc in "${docs[@]}"; do
    name=$(basename "$doc")
    if grep -q "^ok .*$name" "$out/test.txt"; then pass "$host test: $name"; else
      fail "$host test: $name" "$out/test.txt"
    fi
  done
  check "$host test: every document passed" "$out/test.txt" "${#docs[@]} documents, 0 failed" \
    "exit 0"
  # With CVC_ARI_COVERAGE set, each document's shard names its copy in $tdir, which the coverage
  # report leaves out: credit main.ari's lines to share/arimol/main.ari, the tests: block's to
  # tests/arimol, and those of share/arimol's other documents (read through main.ari's imports)
  # to theirs (fold_coverage.py).
  if [ -n "${CVC_ARI_COVERAGE:-}" ]; then
    folds=()
    for doc in "${docs[@]}"; do folds+=("$doc" "$here/$(basename "$doc")"); done
    while IFS= read -r f; do
      folds+=("$tdir/${f#"$share"/}" "$f")
    done < <(find "$share" -name '*.ari' -type f)
    if [ -z "$PYTHON" ]; then
      fail "$host test: coverage: no python to credit the copies' counts to main.ari"
    elif "$PYTHON" "$here/fold_coverage.py" "$CVC_ARI_COVERAGE" "$main" "${folds[@]}" \
      >"$out/fold-coverage.txt" 2>&1; then
      pass "$host test: coverage: $(tail -n 1 "$out/fold-coverage.txt")"
    else
      fail "$host test: coverage: fold_coverage.py" "$out/fold-coverage.txt"
    fi
  fi
else
  skip "test: no display for a GL context (ARIMOL_TEST_GL=1 tries offscreen anyway)"
fi

# --- 6. Python in the host ----------------------------------------------------------------------
# A scripting host runs `HOST python -c ...` as a plain python3; a stock one has no python command.
if "$ARIGL" python -c 'import sys' >/dev/null 2>&1; then
  ARIMOL_EXTENSIONS=ext_probe "$ARIGL" snapshot --terminal --frames 60 --width 120 --height 40 \
    --python-path "$here" "${net[@]}" "$main" >"$out/extension.txt" 2>&1
  echo "exit $?" >>"$out/extension.txt"
  check "$host: an extension loads and runs in arimol's context" "$out/extension.txt" \
    "ext_probe: 1 frame, 0 datasets" "exit 0"
  # A Python program runs in a window, not --terminal: a snapshot --png, which needs a display
  # (or ARIMOL_TEST_PNG=1 to try offscreen), as arirov's test does (transfix/volrover#55).
  if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || [ "${ARIMOL_TEST_PNG:-}" = 1 ]; then
    "$ARIGL" snapshot --frames 60 --width 480 --height 360 --png "$out/app.png" \
      --python-path "$share/python" "${net[@]}" "$here/app_probe.py" >"$out/app.txt" 2>&1
    echo "exit $?" >>"$out/app.txt"
    # libcvc 4.0.16's GL runtime binding has no set_document_args, which Host.load(path, args)
    # (arimol.start) calls: the program can't load arimol on that host. A host with the fix runs it.
    if grep -q "has no attribute 'set_document_args'" "$out/app.txt"; then
      skip "$host: a program in arimol's context (--app): this ariglx's AriRuntime has no \
set_document_args (a libcvc bug; $out/app.txt)"
    elif [ -s "$out/app.png" ]; then
      check "$host: a program runs in arimol's context (--app)" "$out/app.txt" \
        "status: app_probe: twice 21 = 42" "exit 0"
    else
      fail "$host: a program runs in arimol's context (--app): no picture" "$out/app.txt"
    fi
  else
    skip "$host: a program in arimol's context (--app): no display (ARIMOL_TEST_PNG=1: offscreen)"
  fi
else
  skip "Python in the host: $host is not a scripting host (ariglx)"
fi

# --- 7. snapshot --png against the golden -------------------------------------------------------
if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || [ "${ARIMOL_TEST_PNG:-}" = 1 ]; then
  "$ARIGL" snapshot --frames 60 --width 960 --height 720 --png "$out/arimol.png" "${net[@]}" \
    "$main" \
    >"$out/png.txt" 2>&1
  echo "exit $?" >>"$out/png.txt"
  # A machine's own golden where it has one: llvmpipe draws one-pixel lines a little differently
  # on aarch64 (arimol-aarch64.png) than on x86_64 (arimol.png).
  golden=golden/arimol.png
  [ -f "$here/golden/arimol-$(uname -m).png" ] && golden=golden/arimol-$(uname -m).png
  if [ -s "$out/arimol.png" ] && grep -q "exit 0" "$out/png.txt"; then
    if [ -z "$PYTHON" ]; then
      skip "$host snapshot --png: no python to compare it with its golden ($out/arimol.png)"
    elif "$PYTHON" "$here/png_compare.py" "$out/arimol.png" "$here/$golden" \
      >"$out/png-compare.txt" 2>&1; then
      pass "$host snapshot --png: $(cat "$out/png-compare.txt") ($golden)"
    else
      fail "$host snapshot --png: against tests/arimol/$golden" "$out/png-compare.txt"
    fi
  else
    fail "$host snapshot --png: no picture" "$out/png.txt"
  fi
else
  skip "snapshot --png: no display (ARIMOL_TEST_PNG=1 tries offscreen anyway)"
fi

summary
