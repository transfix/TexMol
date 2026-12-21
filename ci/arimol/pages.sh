#!/usr/bin/env bash
# ci/arimol/pages.sh: arimol's browser page, for GitHub Pages: ariglx-web (ariglx built to wasm,
# with its embedded CPython) from cvcpkg.org, running share/arimol/main.ari, with 1GRL, the molecule
# libcvc's tests and demos read (its examples/data/molecules), opened at start.
#
#   ci/arimol/pages.sh ROOT SITE
#
#   ROOT/web   a cvcpkg prefix with ariglx-web (platform wasm)
#   SITE       the site, for actions/upload-pages-artifact:
#                index.html            a redirect to arimol/
#                arimol/               ariglx-web's page and module (share/ariglx-web)
#                arimol/main.ari       arimol and its library (arimol.ari), with its icons and
#                                      python/ (the arimol package)
#                arimol/data/          the demo dataset, fetched from transfix/libcvc at
#                                      $ARIMOL_DEMO_REF (or copied from $ARIMOL_DEMO_DIR, a libcvc
#                                      checkout's examples/data) and checked against its SHA-256
#                arimol/ariadne.config.json   the page's config: the dataset as arimol's argument,
#                                      every file the document reads preloaded
#
# The dataset is a copy on the page's own origin, so the page needs no network flag and no other
# origin's CORS. When the newest ariglx-web's libcvc is older than main.ari's meta.min_libcvc (the
# Docking poses window, transfix/libcvc#1882, first ships in 4.0.18), the page could not load
# arimol: the site is still built and checked, the step warns, and its output is deploy=false.
# Otherwise deploy=true ($GITHUB_OUTPUT, else printed).
set -euo pipefail

[[ $# -eq 2 ]] || { echo "usage: $0 ROOT SITE" >&2; exit 2; }
mkdir -p "$1"
root=$(cd "$1" && pwd)
web=$root/web
site=$2
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
share=$arimol_repo/share/arimol
PYTHON=${PYTHON:-$(command -v python3 || command -v python)}

# libcvc's demo data: a tag of transfix/libcvc, and each file's path under examples/data and hash.
ARIMOL_DEMO_REF=${ARIMOL_DEMO_REF:-v4.0.16}
demo_data=(
  "molecules/1grl.pdb 73e5b13d9a7a5875e855254c7e4098e983bf4cf37d4a48222ec7a1ec0a0ffc0e"
)

# --- ariglx-web, and whether its libcvc can load arimol -----------------------------------------
if [[ ! -f "$web/share/ariglx-web/index.html" ]]; then
  cvcpkg install ariglx-web --prefix "$web" --platform wasm --arch wasm32 --config release \
    --link static --no-fallback-to-source
fi
lock=$web/share/libcvc-deps/lockfile.yaml
have=
if [[ -f "$lock" ]]; then
  sed -n '/^- name: \(ariglx-web\|libcvc\|python312\)$/{p;n;p;}' "$lock"
  have=$(arimol_lock_version "$lock" libcvc)
  [[ -n "$have" ]] || have=$(arimol_lock_version "$lock" ariglx-web)
fi
want=$(arimol_min_libcvc)
[[ -n "$have" && -n "$want" ]] ||
  { echo "::error::could not read ariglx-web's libcvc ('$have') or arimol's min_libcvc ('$want')" >&2; exit 1; }
deploy=true
if ! arimol_at_least "$have" "$want"; then
  deploy=false
  msg="arimol needs libcvc $want or newer (share/arimol/main.ari, meta.min_libcvc); the newest"
  msg="$msg ariglx-web on cvcpkg.org has libcvc $have, which would refuse to load it. The page is"
  msg="$msg built and checked but not deployed until libcvc $want is released."
  echo "::warning::$msg"
  if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    printf '### arimol page: not deployed\n\n%s\n' "$msg" >>"$GITHUB_STEP_SUMMARY"
  fi
else
  echo "libcvc $have (arimol needs $want or newer)"
fi

# --- the site -----------------------------------------------------------------------------------
rm -rf "$site"
app=$site/arimol
mkdir -p "$app/icons" "$app/python/arimol" "$app/data"
site=$(cd "$site" && pwd)
cp -R "$web/share/ariglx-web/." "$app/"
cp "$share/main.ari" "$share/arimol.ari" "$app/"
cp "$share"/icons/*.png "$app/icons/"
cp "$share"/python/arimol/*.py "$app/python/arimol/"

data_args=()
for entry in "${demo_data[@]}"; do
  read -r path sum <<<"$entry"
  name=$(basename "$path")
  if [[ -n "${ARIMOL_DEMO_DIR:-}" ]]; then
    url=$ARIMOL_DEMO_DIR/$path
    cp "$url" "$app/data/$name"
  else
    url=https://raw.githubusercontent.com/transfix/libcvc/$ARIMOL_DEMO_REF/examples/data/$path
    curl -fsSL --retry 3 --retry-delay 2 -o "$app/data/$name" "$url"
  fi
  got=$(sha256sum <"$app/data/$name" | cut -d" " -f1)
  [[ $got == "$sum" ]] ||
    { echo "::error::$url: sha256 $got, expected $sum" >&2; exit 1; }
  data_args+=("data/$name")
done
cat >"$app/data/README.md" <<EOF
# arimol's demo dataset

The molecule libcvc's tests and demos read, from transfix/libcvc's \`examples/data\` at
$ARIMOL_DEMO_REF (its \`examples/data/molecules/README.md\` says more):

- \`1grl.pdb\`: PDB entry 1GRL, a subunit of the bacterial chaperonin GroEL (4,186 atoms), as the
  Protein Data Bank distributed it. Source: https://www.rcsb.org/structure/1GRL; Braig K et al.
  (1994), "The crystal structure of the bacterial chaperonin GroEL at 2.8 Å", Nature 371:
  578-586. License: CC0 1.0 (the PDB archive's files); cite the structure's authors.
EOF

# Every file the document reads that the page can't find by itself (doc_fetch fetches import:,
# load: and vinay: references, not a python: block's modules, the icons or a dataset).
preload=()
while IFS= read -r f; do preload+=("${f#"$app"/}"); done < <(
  find "$app/python" "$app/icons" "$app/data" -type f ! -name README.md | LC_ALL=C sort)

ARIMOL_TITLE="arimol: TexMol in the browser" "$PYTHON" - "$app/ariadne.config.json" \
  "${#preload[@]}" "${preload[@]}" "${data_args[@]}" <<'PY'
import json, os, sys
out, n = sys.argv[1], int(sys.argv[2])
preload, args = sys.argv[3:3 + n], sys.argv[3 + n:]
config = {
    "title": os.environ["ARIMOL_TITLE"],
    "src": "main.ari",
    # arimol's page runs arimol: a link can't swap in another document.
    "src_param": False,
    "args": args,
    # File > Search the PDB reaches the RCSB's services (each sends Access-Control-Allow-Origin:
    # *), as bin/arimol allows them natively. A page's flags come from its config only.
    "flags": ["--net-allow", "https://search.rcsb.org", "--net-allow", "https://data.rcsb.org",
              "--net-allow", "https://files.rcsb.org"],
    "preload": preload,
    "fullscreen_button": True,
}
with open(out, "w", encoding="utf-8") as f:
    json.dump(config, f, indent=2)
    f.write("\n")
PY

cat >"$site/index.html" <<'EOF'
<!doctype html>
<meta charset="utf-8">
<title>arimol</title>
<meta http-equiv="refresh" content="0; url=arimol/">
<link rel="canonical" href="arimol/">
<p><a href="arimol/">arimol</a>: TexMol as an Ariadne application, in the browser.</p>
EOF
touch "$site/.nojekyll"

# --- check it -----------------------------------------------------------------------------------
"$PYTHON" - "$app" <<'PY'
import json, os, sys
app = sys.argv[1]
config = json.load(open(os.path.join(app, "ariadne.config.json"), encoding="utf-8"))
problems = []
for f in ["index.html", "arigl-web.js", "ariglx.js", "ariglx.wasm", "python312.zip", config["src"],
          "arimol.ari"]:
    if not os.path.isfile(os.path.join(app, f)):
        problems.append("missing " + f)
for f in config["preload"] + config["args"]:
    if not os.path.isfile(os.path.join(app, f)):
        problems.append("config names " + f + ", which is not there")
if not any(p.startswith("python/arimol/") for p in config["preload"]):
    problems.append("the arimol package is not preloaded")
for origin in ["https://search.rcsb.org", "https://data.rcsb.org", "https://files.rcsb.org"]:
    if origin not in config.get("flags", []):
        problems.append("the page does not allow " + origin + " (File > Search the PDB)")
if problems:
    sys.exit("arimol page: " + "; ".join(problems))
print("arimol page: %d preloaded files, datasets %s" % (len(config["preload"]), config["args"]))
PY
du -sh "$site" | sed 's/^/site: /'
arimol_output "deploy=$deploy"
