#!/usr/bin/env bash
# ci/arimol/install-hosts.sh: install ariglx from cvcpkg.org, as a person installs it
# (`cvcpkg install ariglx`: arigl with an embedded Python, arimol's host, with python312, numpy and
# pycvc), and Xvfb with Mesa's software GL so it can draw on a runner with no desktop. arimol
# targets the released hosts, never a libcvc build (cy-pca/nicotina's CI does the same): a libcvc
# feature arimol needs ships in a libcvc release first.
#
#   ci/arimol/install-hosts.sh ROOT
#
#   ROOT/deps   a cvcpkg prefix with ariglx and its runtime closure (libcvc and its component
#               library, cvcGL, vtk, ImGui, SDL3, CPython), and Xvfb and Mesa beside vtk's libglvnd
#
# When the newest ariglx's libcvc is older than share/arimol/main.ari's meta.min_libcvc, that host
# can't load arimol. Then it says so (a warning and the job summary), sets ARIMOL_SKIP_HOST_TESTS
# to the reason, so tests/arimol/run.sh runs only the tests that need no host (the launcher, the
# recipe, the Python package) and marks the others skipped, and stops there. Otherwise it starts
# Xvfb on :99. Settings go to $GITHUB_ENV, or are printed as exports when there is none.
set -euo pipefail

[[ $# -eq 1 ]] || { echo "usage: $0 ROOT" >&2; exit 2; }
mkdir -p "$1"
root=$(cd "$1" && pwd)
deps=$root/deps
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

cvcpkg install ariglx --prefix "$deps" --config release --link shared --no-fallback-to-source
lock=$deps/share/libcvc-deps/lockfile.yaml
sed -n '/^- name: \(ariglx\|libcvc\|python312\)$/{p;n;p;}' "$lock"

have=$(arimol_lock_version "$lock" libcvc)
want=$(arimol_min_libcvc)
[ -n "$have" ] && [ -n "$want" ] ||
  { echo "::error::could not read libcvc's version ('$have') or arimol's min_libcvc ('$want')" >&2; exit 1; }
if ! arimol_at_least "$have" "$want"; then
  msg="arimol needs libcvc $want or newer (share/arimol/main.ari, meta.min_libcvc); the newest"
  msg="$msg ariglx on cvcpkg.org has libcvc $have. The host tests (check, the snapshots, Python in"
  msg="$msg the host) are skipped until libcvc $want is released; the launcher, recipe and Python"
  msg="$msg package tests still run."
  echo "::warning::$msg"
  if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    printf '### arimol: host tests skipped\n\n%s\n' "$msg" >>"$GITHUB_STEP_SUMMARY"
  fi
  arimol_setenv "ARIMOL_SKIP_HOST_TESTS=libcvc $have, arimol needs $want"
  exit 0
fi
echo "libcvc $have (arimol needs $want or newer)"

cvcpkg install xvfb mesa --prefix "$deps" --config release --link shared

log=$root/xvfb.log
"$deps/bin/Xvfb" :99 -screen 0 1280x1024x24 >"$log" 2>&1 &
for _ in $(seq 1 50); do
  [ -e /tmp/.X11-unix/X99 ] && break
  sleep 0.2
done
[ -e /tmp/.X11-unix/X99 ] || { echo "::error::Xvfb did not come up on :99" >&2; cat "$log" >&2; exit 1; }

arimol_setenv "DISPLAY=:99" "LIBGL_ALWAYS_SOFTWARE=1" "GALLIUM_DRIVER=llvmpipe"
