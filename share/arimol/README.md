# arimol

**arimol** is TexMol as an [Ariadne](https://github.com/transfix/libcvc/blob/master/docs/ARIADNE.md)
application: open molecules, volumes and surfaces, browse them as datasets, draw molecules in their
styles, make their surfaces (the SES, a blur's, the HLS surface), pockets and tunnels, and secondary
structures, and page through a docking run's poses. It is documents
and a small Python package: `share/arimol/main.ari`, its library `share/arimol/arimol.ari`, its
icons and `share/arimol/python/arimol`.
Every node type, job and verb it uses is libcvc's, and every tool window is a component of
libcvc's library. It runs in `ariglx` (arigl with an embedded Python), so Python extensions and
Python programs work in its context. The stock `arigl` runs it too, without the Python.

It lives here, beside TexMol's Qt application, until it reaches parity (libcvc's
[apps roadmap](https://github.com/transfix/libcvc/blob/master/docs/roadmap/VOLROVER-TEXMOL-APPS-ROADMAP.md),
§6 and §9 item 2). It is built the way arirov is (transfix/volrover's `share/arirov`), and arirov
the way [nicotina](https://github.com/cy-pca/nicotina) is. It links nothing of TexMol's: the Qt
application's sources, the GPL-headed ones among them (`THIRD_PARTY_NOTICES.md`), are not part of
it.

> **Status: AM1, arimol v1, and the first of AM2.** It needs libcvc 4.0.18 or newer
> (`meta.min_libcvc`): the Docking poses window (`cvc://components/mol/dock_results.ari`, the
> `dock_results` decoder and the `mol.dock-*` intrinsics, transfix/libcvc#1882, in 4.0.18), the HLS
> surface window (`cvc://components/volume/hls_surface.ari`, transfix/libcvc#1816, in 4.0.17), the
> molecular surface window (`cvc://components/mol/surface.ari`, transfix/libcvc#1828), the PDB
> search window (`cvc://components/mol/rcsb.ari`, transfix/libcvc#1840), and `data-new`,
> `data-close`, the mesh encoder and optional `python:` blocks (transfix/libcvc#1755).

## Running it

```bash
cvcpkg install ariglx                # libcvc 4.0.18 or newer
bin/arimol                           # a window: ariglx run share/arimol/main.ari
bin/arimol -- 1grl.pdb map.rawiv     # with datasets open (files, or https:// with --net-allow)
bin/arimol --no-python               # the stock arigl: no Python console, extensions or programs
bin/arimol --terminal                # drawn in the terminal
bin/arimol --offline                 # no network: File > Search the PDB says it is off
bin/arimol --app myapp.py            # a Python program in arimol's context
ARIMOL_ARIGL=~/libcvc/build/bin/ariglx bin/arimol    # a libcvc build
```

By default the launcher lets the host reach the RCSB's three services (`--net-allow
https://search.rcsb.org`, `https://data.rcsb.org`, `https://files.rcsb.org`), for File > Search the
PDB, and no other origin. `--offline` allows none.

**From a release.** Each TexMol release (a `v*` tag) has arimol's archives beside the Qt
application's packages, `arimol-VERSION-PLATFORM-ARCH` (`.tar.gz` on Linux, `.zip` on macOS and
Windows), for Linux x86_64 and arm64, macOS arm64 and Windows x86_64. Each is a hermetic cvcpkg
prefix: ariglx and everything it needs to run from cvcpkg.org (libcvc, its component library, vtk,
SDL3, CPython with numpy), and arimol installed into it by its recipe; headers, static and import
libraries and debug symbols are left out. Unpack it anywhere and run `bin/arimol` (`bin\arimol.cmd`
on Windows); nothing else is installed. `.github/workflows/arimol-bundle.yml` builds them
(`ci/arimol/bundle.sh`), unpacks each in another directory and runs ariglx, its Python, the launcher
and `tests/arimol/run.sh` there, on each pull request that touches arimol and on the tag, where
`ci.yml`'s release job attaches them. A platform whose ariglx has a libcvc older than
`meta.min_libcvc` is left out of the release, with a warning.

Once the `arimol` recipe (`recipes/arimol`) is published, `cvcpkg install arimol` installs the
documents, the package and the launcher beside ariglx. On Windows the launcher is
`bin\arimol.cmd`.

## In a browser

https://transfix.github.io/TexMol/ (it redirects to `arimol/`) is arimol in ariglx-web, with 1GRL
open: `.github/workflows/arimol-pages.yml` builds the site with `ci/arimol/pages.sh` (ariglx-web
from cvcpkg.org, arimol's documents, icons and package, and libcvc's 1GRL copied onto the page's
origin and checked against its SHA-256). A pull request builds and checks it; master, a daily run
and `workflow_dispatch` deploy it, once ariglx-web's libcvc is 4.0.18 or newer (`meta.min_libcvc`).
Until then the deploy is skipped with a warning.

The page reads the user's own files: File > Open's dialog has a **From this computer...** button,
which opens the browser's file picker and brings the file into the page's private storage, where it
opens like any other. File > Save downloads the file. File > Search the PDB works there too: the
RCSB's services allow any origin, and the page's config (`flags`) allows the three of them.

## Python: extensions and programs

`main.ari`'s `python:` block puts `share/arimol/python` on `sys.path`, imports the `arimol`
package and calls `arimol.load_extensions()`. The console's cells (View > Dev tools > Python
console) run in the same namespace, with `arimol` imported.

**An extension** is a module with `setup(host)`, called with the `pycvc.ari.Host` running arimol:
it adds functions the document's programs can call (`host.function`), watches state
(`host.watch`), runs on each frame (`host.on_frame`) and calls arimol's helpers. Name it in
`ARIMOL_EXTENSIONS` (commas or spaces between names) and put its directory on the host's
`--python-path`, or register it from an installed package as an entry point in the group
`arimol.extensions`. One that fails to load is reported on stderr, and the others still load.

```python
# myext.py:  ARIMOL_EXTENSIONS=myext bin/arimol --python-path .
import arimol

def setup(host):
    @host.function("myext-count")
    def count():
        return len(arimol.datasets())

    arimol.status("myext: ready")
```

**A program** runs arimol inside itself: `arimol.start(args)` loads `main.ari` (with `args` as the
datasets to open) and returns the Host, and the program adds what it needs before `host.run()`.
`bin/arimol --app myapp.py` runs one with the package on its path.

```python
import arimol

host = arimol.start(["1grl.pdb"])
host.on_frame(lambda dt: None)       # the program's own work, each frame
host.run()
```

The package's helpers: `arimol.host()`, `arimol.datasets()` (the data browser's rows: name, kind,
key, shown), `arimol.open_dataset(uri)`, `arimol.status(text)`, `arimol.loaded` and
`arimol.failed` (the extensions), `arimol.DOCUMENT`.

## In another document

`share/arimol/arimol.ari` is arimol's library: its functions (`arimol-*`), its own windows (the data
browser, the dataset dialogs, Jobs) and its menus, as units. `main.ari` imports it and includes
them. Another document can do the same, as FoldHub does with aridock's library beside it:

```yaml
import:
  - arimol.ari                     # beside the document; or ../arimol/arimol.ari from share/<app>
init: |
  (arimol-init)
  (arimol-def-kind "atoms" "atom set" ".xyzr")      # a kind of the includer's own, after arimol's
on_tick: |
  (arimol-take-pdb)
  (arimol-tick)
menubar:
  - include: arimol_file_menu
  - include: arimol_tools_menu
    slots: { more: [ { menu_item: My tool, bind: tree.my_tool.open } ] }
windows:
  - include: arimol_data_browser
    args: { id: datasets, title: Datasets }
```

- **The includer seeds the keys the library reads.** An import brings units and functions, not
  `state:`, `init:`, `on_tick:` or `scene:`. `main.ari`'s `state:` block lists them, and
  `tests/arimol/compose.ari` seeds the least it needs.
- **The rest is `main.ari`'s to copy as needed:** the components the menus open, the tools' steps
  in `on_tick:` and the scene nodes.
- **Kinds and the tools' results are tables,** not lists in the functions: `app.kinds.<i>` (a
  kind, what the status line calls it, the extension Save starts from) and `app.results.<n>` (a
  tool's output, the dataset it becomes, its name, and whether it is drawn and made current).
  `(arimol-init)` adds arimol's rows. An includer adds its own after it, with `(arimol-def-kind ...)`
  and `(arimol-def-result ...)`, and puts a combo for its kind (`arimol_current_combo`) in the data
  browser's `more` slot. `tests/arimol/compose.ari` adds a kind and two results.
- **The library's header lists its units, args and functions.**
- **What arimol and aridock share** (the datasets, the current one of each kind, the receptor, the
  ligand, the poses and docking jobs) is libcvc's
  [`docs/roadmap/MOL-APPS-CONTRACT.md`](https://github.com/transfix/libcvc/blob/master/docs/roadmap/MOL-APPS-CONTRACT.md).

## What it does

- **Menus.** File (Open, Save, Close, Quit), View (the data browser, the Molecule window, the
  transfer function, the raycast, viewer settings, the camera, the lighting, Dev tools), Surfaces,
  Tools, Docking, and Help (About), which joins the shell's Help menu when arimol runs inside
  libcvc's shell.
- **Datasets.** Each file the user opens (File > Open, `file_dialog:` and `data-open`) is a dataset
  under the app's prefix, `data.d0`, `data.d1`, ..., never reused: a molecule (`.pdb`, `.ent`,
  PDBx/mmCIF's `.cif` and `.mmcif`, `.pqr`, `.xyzr`), a volume (`.rawiv`, `.mrc`, ...), a surface
  (`.off`, `.ply`, ...) or a docking run's poses (F2Dock's `.out`, or the `<name>_out.txt` its runs
  write, opened `as: dock_results`). The data browser lists them (a `table`: show, name, kind,
  status, current) with Make current, Rename, Save and Close, the selected one's outputs in a
  `tree`. Close frees the dataset (`data-close`).
- **The Protein Data Bank.** File > Search the PDB (and the data browser's button) opens libcvc's
  `mol/rcsb` window: type a PDB ID (`1GRL`) or words (`chaperonin`). An ID is looked up; words
  search the RCSB's archive, kept to entries with a PDB-format file, 25 to a page with each entry's
  title, method, resolution, atom count and year. Open (or a double-click) opens the entry's `.pdb`
  into a new dataset named by its ID. Entries with mmCIF coordinates only (the largest ones) are
  refused, saying so: libcvc does not read mmCIF yet. Entries and files are the RCSB PDB's
  (rcsb.org), under CC0 1.0.
- **The current molecule, volume and geometry.** Each tool takes the current dataset of its kind.
  `data.molecule` is a dataset of the app's own whose molecule is the chosen one's (`data-put` of
  that very molecule, no copy), and `data.volume` and `data.geometry` likewise. The main view draws
  the current molecule in the Molecule window's style (libcvc's `mol/molecule_view`: ball and
  stick, space filling, sticks or a cartoon, coloured by element, chain, residue, B-factor or
  secondary structure, its chains each shown or hidden), framed once its view is built; each other
  shown molecule and surface; and the current volume, raycast.
- **Tools.** Each window is `include:`d from libcvc's collections:
  - Surfaces > Molecular surface (`mol/surface`): the current molecule's solvent-excluded surface
    or a Gaussian blur's, with its area and the volume it encloses;
  - Surfaces > HLS surface (`volume/hls_surface`): TexMol's surface by higher-order level sets on
    the current molecule's atoms. Its result is the level-set function, a new volume that is not
    made current; the main view draws the last one as its isosurface, at the level its run found
    (-1.4, the water probe's radius), while its dataset is shown;
  - Tools > Pockets and tunnels and Secondary structures (`mesh/pocket_tunnel`,
    `mesh/secondary_structures`), on the current surface;
  - the transfer function and raycast settings (`volume/`) for the current volume;
  - `dev/`: processes, the state inspector, the exec console and the Python console.

  Each tool runs as a job beside the frame; its result becomes a new dataset (`data-new`, then
  `data-put`), named for the tool and its input. A new surface is made the current geometry, so
  pockets and tunnels and the secondary structures take it next. A Jobs window lists every tool's
  progress, with Stop.
- **Docking runs.** Docking > Docking poses is libcvc's `mol/dock_results` window over the current
  docking run (`data.poses`, a dataset of kind poses): the run's statistics, its poses a page at a
  time (rank, score, shape, electrostatics, hydrophobicity, van der Waals, clashes, RMSD), and Show
  (or a double-click), which puts the ligand under the picked pose. The receptor is the current
  molecule; the ligand is the data browser's Docked ligand (`data.ligand`), at first the first
  molecule that is not the receptor. The posed ligand (`data.pose`) is drawn beside the receptor,
  and the ligand's own node is hidden meanwhile. Opening a run makes it current and opens the
  window. arimol fills the window's page when a run is made current, not from `on_tick`: libcvc's
  `dock-results-step` (4.0.18 to 4.0.21) refills it every frame for a dataset filled by
  `data-put`. Docking > Dock two structures is shown, disabled, until `cvc::dock` is in a libcvc
  release.

## Tests

`tests/arimol/run.sh` runs on ariglx (`.github/workflows/arimol.yml` installs it from cvcpkg.org
with `ci/arimol/install-hosts.sh`):

- the launcher, from the checkout and from a prefix the recipe's `build.sh` installed into;
- the `arimol` package against a stand-in host (`tests/arimol/test_arimol_package.py`, no
  Ariadne host needed);
- `ariglx check`: it loads with no warning, and so does `tests/arimol/compose.ari`, a document
  that imports `arimol.ari` and includes its units (its terminal snapshot shows arimol's menus and
  data browser, and its tests run with the others);
- `ariglx snapshot --terminal`: the menu bar and the data browser as text, empty, with a molecule,
  a volume and a surface open, and with a docking run, its receptor and its ligand;
- `ariglx test`: the datasets (`tests/arimol/datasets_test.ari`), an entry the PDB window opened
  (`tests/arimol/pdb_test.ari`, with the fixture's path for its URL: nothing reaches rcsb.org; the
  window itself is tested in libcvc against a stand-in for the RCSB), each tool on 1GRL
  (`tests/arimol/tools_test.ari`, the HLS surface in `tests/arimol/hls_test.ari`), F2Dock's 1ACB
  run in the Docking poses window (`tests/arimol/dock_test.ari`: opening, paging, Show, another
  ligand, closing) and every window drawn with data in it, with the Outputs tree
  (`tests/arimol/windows_test.ari`) through the app. Each is a `tests:` block that `run.sh`
  appends to a copy of `main.ari`, with the fixtures (`tests/arimol/data`) beside it;
- Python in the host: an extension (`tests/arimol/ext_probe.py`, through `ARIMOL_EXTENSIONS`) and
  a program (`tests/arimol/app_probe.py`, as `--app` runs it) each run in arimol's context;
- `ariglx snapshot --png`: the main window against `tests/arimol/golden/arimol.png`, with libcvc's
  tolerance for its goldens (`tests/arimol/png_compare.py`).

While the newest ariglx on cvcpkg.org has a libcvc older than `meta.min_libcvc`, the workflow runs
only the launcher, recipe and package tests and marks the others skipped, with a warning in the
job's summary. After a libcvc release, re-run the job (or `workflow_dispatch`).

The tests run with `CVC_ARI_COVERAGE` set, so each ariglx writes which parts of `main.ari` and
`arimol.ari` it used, and the workflow's `ari-coverage` job reports them over
`ci/arimol/code_base.txt` with libcvc's reusable workflow (libcvc's `docs/ARIADNE.md` §13): the
figure in its log (`ari-coverage.txt`) and its summary, genhtml's pages in the artifact
`ari-coverage-html`. It only reports, for now. `run.sh` runs each test document as a copy, beside
a copy of `share/arimol`, so `tests/arimol/fold_coverage.py` credits a copy's counts to the file
they were written in: `main.ari`'s lines to `main.ari`, those of the `tests:` block appended to it
to the test document, and `arimol.ari`'s (and `compose.ari`'s) to theirs.

## Not here yet

- **Morphological pockets** (`mol/pockets`, T2), the molecular characteristics, interfaces and the
  docking filters (T3), curvatures and Coulomb colouring (T6). They come with their libcvc ports
  (AM2).
- **Docking itself**: F2Dock's engine as libcvc's `cvc::dock` (libcvc's TEXMOL-F2DOCK-ARISRV
  roadmap §3.2: F1 `libf2dock`, F2 its A/B, F4 `cvc::dock`) and the input preparation it needs
  (PQR charges and radii; `.quad` quadrature points). Until then arimol shows the poses of a run
  made elsewhere (Docking > Docking poses).
- **Picking an atom** in the main view: the Molecule window's Picked section shows what an
  `input: pick` view picked, and the main view has none yet.
- Save asks for a name, not a place; Download PDB (a fetch through the shell's network policy,
  SH11).
