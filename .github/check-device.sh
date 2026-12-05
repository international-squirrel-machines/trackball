#!/usr/bin/env bash
# Reproduce trackball outputs against committed artifacts (no SW checkout).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
artifacts="$root/artifacts"
mkdir -p "$artifacts"
git -C "$root" rev-parse HEAD > "$artifacts/revision.txt"

LIBRARY_REF=75ca79338607d014f96ca0aa0fdbeac130050ae1
BUILD_TOOLS_REF=3b97d05f6cf80709f677e56f173c223b32064c65

link_shared() {
  rm -f "$root/common" "$root/.deps/common"
  ln -s "$root/.deps/library" "$root/common"
  ln -s "$root/.deps/library" "$root/.deps/common"
  git -C "$root/.deps/library" rev-parse HEAD | tee "$artifacts/library-revision.txt"
  git -C "$root/.deps/build-tools" rev-parse HEAD | tee "$artifacts/build-tools-revision.txt"
  test "$(cat "$artifacts/library-revision.txt")" = "$LIBRARY_REF"
  test "$(cat "$artifacts/build-tools-revision.txt")" = "$BUILD_TOOLS_REF"
  test -d "$root/common/kicad"
  test -f "$root/.deps/common/kicad/ISM.kicad_sym"
  test -f "$root/.deps/build-tools/ism_hw/__init__.py"
  test -f "$root/.deps/build-tools/compare_openscad_stl.py"
}

build_firmware() {
  local work="$root/.deps/firmware-build"
  rm -rf "$work"
  mkdir -p "$work"
  cp -a "$root/firmware" "$work/src"
  cmake -S "$work/src" -B "$work/build" -G Ninja -DPICO_BOARD=pico
  cmake --build "$work/build" --target ism_trackball
  test -s "$work/build/ism_trackball.uf2"
  cp "$work/build/ism_trackball.uf2" "$artifacts/"
  sha256sum "$artifacts/ism_trackball.uf2"
}

generate_board() {
  local output="$artifacts/board"
  mkdir -p "$output"
  # Snapshot committed placement before regeneration overwrites fab/.
  cp "$root/fab/ism-trackball-cpl.csv" "$output/committed-cpl.csv"
  cp "$root/fab/BOM.csv" "$output/committed-bom.csv"
  rm -f "$root"/kicad/{erc,drc}.rpt \
    "$root"/kicad/ism-trackball.kicad_{pcb,sch,pro} \
    "$root"/fab/{BOM.csv,ism-trackball-cpl.csv,ism-trackball-gerbers.zip}
  PYTHONPATH="$root/.deps/build-tools" /usr/bin/python3 -B "$root/scripts/build_trackball.py" \
    2>&1 | tee "$output/generator.log"
  cp "$root"/kicad/{erc,drc}.rpt \
    "$root"/kicad/ism-trackball.kicad_{pcb,sch,pro} \
    "$root"/fab/{BOM.csv,ism-trackball-cpl.csv,ism-trackball-gerbers.zip} \
    "$output/"
  # Regenerated fab must match the branch-committed placement/BOM.
  cmp "$output/committed-cpl.csv" "$root/fab/ism-trackball-cpl.csv"
  cmp "$output/committed-bom.csv" "$root/fab/BOM.csv"
  grep -q 'ISM_OpticalSensor_8pad",45.000000,-46.000000' "$root/fab/ism-trackball-cpl.csv"
  ! grep -qi 'mouse' "$root/fab/BOM.csv"
}

export_shell() {
  local output="$artifacts/mechanical"
  local work="$root/.deps/mechanical"
  mkdir -p "$output" "$work"
  rm -f "$work"/case_{bottom,top}.stl
  cp "$root/shell/case.scad" "$root/shell/export.sh" "$work/"
  bash "$work/export.sh"
  for part in case_bottom case_top; do
    test -s "$work/$part.stl"
    test -s "$root/shell/$part.stl"
    /usr/bin/python3 -B "$root/.deps/build-tools/compare_openscad_stl.py" \
      "$root/shell/$part.stl" "$work/$part.stl"
    cp "$work/$part.stl" "$output/"
  done
}

case "${1:-}" in
  firmware)
    build_firmware
    ;;
  board)
    link_shared
    generate_board
    ;;
  mechanical)
    test -f "$root/.deps/build-tools/compare_openscad_stl.py"
    export_shell
    ;;
  *)
    echo "Expected firmware, board, or mechanical" >&2
    exit 2
    ;;
esac
