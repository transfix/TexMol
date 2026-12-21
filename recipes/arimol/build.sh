#!/usr/bin/env bash
# arimol: the app's documents, its icons, its Python package and the launcher. Nothing to compile.
set -euo pipefail

: "${CVC_SOURCE_DIR:?CVC_SOURCE_DIR must be set}"   # the TexMol repo root (vendored)
: "${CVC_INSTALL_DIR:?CVC_INSTALL_DIR must be set}"

SRC="${CVC_SOURCE_DIR}/share/arimol"
SHARE="${CVC_INSTALL_DIR}/share/arimol"
DOC="${CVC_INSTALL_DIR}/share/doc/arimol"
install -d "${CVC_INSTALL_DIR}/bin" "${SHARE}/icons" "${SHARE}/python/arimol" "${DOC}"
install -m 0644 "${SRC}/main.ari" "${SRC}/arimol.ari" "${SHARE}/"
install -m 0644 "${SRC}"/icons/*.png "${SHARE}/icons/"
install -m 0644 "${SRC}"/python/arimol/*.py "${SHARE}/python/arimol/"
install -m 0755 "${CVC_SOURCE_DIR}/bin/arimol" "${CVC_INSTALL_DIR}/bin/arimol"
install -m 0644 "${CVC_SOURCE_DIR}/bin/arimol.cmd" "${CVC_INSTALL_DIR}/bin/arimol.cmd"
install -m 0644 "${CVC_SOURCE_DIR}/LICENSE" "${DOC}/"
install -m 0644 "${CVC_SOURCE_DIR}/share/arimol/README.md" "${DOC}/"
echo "cvcpkg: installed arimol -> ${SHARE}, ${CVC_INSTALL_DIR}/bin/arimol"
