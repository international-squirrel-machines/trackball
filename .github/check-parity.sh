#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
device="trackball"
source="$root/.deps/source"
artifact_dir="$root/artifacts"
mode="${1:?choose cad, firmware or mechanical}"
parts=(case_bottom case_top)
mkdir -p "$artifact_dir"
git -C "$root" rev-parse HEAD > "$artifact_dir/destination-revision.txt"
git -C "$source" rev-parse HEAD > "$artifact_dir/source-revision.txt"

build_cad() {
  local project="$1"
  local generator="$2"
  local label="$3"
  local helpers="$4"
  local output="$artifact_dir/$label"
  mkdir -p "$output"

  # Build in fresh locations and require regeneration of every published artifact.
  rm -f "$project"/kicad/{erc,drc}.rpt \
    "$project"/kicad/ism-trackball.kicad_{pcb,sch,pro} \
    "$project"/fab/{BOM.csv,ism-trackball-cpl.csv,ism-trackball-gerbers.zip}
  PYTHONPATH="$helpers" /usr/bin/python3 "$generator" 2>&1 | tee "$output/generator.log"
  cp "$project"/kicad/{erc,drc}.rpt "$project"/kicad/ism-trackball.kicad_{pcb,sch,pro} "$output/"
  cp "$project"/fab/{BOM.csv,ism-trackball-cpl.csv,ism-trackball-gerbers.zip} "$output/"
}

build_mechanical() {
  local project="$1"
  local label="$2"
  local output="$artifact_dir/$label"
  mkdir -p "$output"
  for part in "${parts[@]}"; do
    rm -f "$project/shell/$part.stl" "$project/shell/$part.step"
  done
  bash "$project/shell/export.sh" 2>&1 | tee "$output/export.log"
  for part in "${parts[@]}"; do
    test -s "$project/shell/$part.stl"
    test -s "$project/shell/$part.step"
    cp "$project/shell/$part.stl" "$project/shell/$part.step" "$output/"
  done
}

build_firmware() {
  local project="$1"
  local label="$2"
  local output="$artifact_dir/$label"
  local input="$root/.deps/firmware-input"
  local build="$root/.deps/firmware-build"
  mkdir -p "$output"
  # Pico SDK supplies architecture flags. Use the same paths for both clean
  # builds so absolute paths cannot affect output comparisons.
  rm -rf "$input" "$build"
  cp -R "$project/firmware" "$input"
  cmake -S "$input" -B "$build" -G Ninja -DPICO_BOARD=pico
  cmake --build "$build" --target ism_trackball
  test -s "$build/ism_trackball.uf2"
  cp "$build/ism_trackball.uf2" "$output/"
  file "$output/ism_trackball.uf2"
  sha256sum "$output/ism_trackball.uf2"
}

case "$mode" in
  cad)
    # Restore the library paths expected by the independently checked out helpers.
    ln -sfn "$root/.deps/library/common" "$root/common"
    ln -sfn "$root/common" "$root/.deps/build-tools/common"
    build_cad "$source/$device" "$source/scripts/build_trackball.py" source "$source/scripts"
    build_cad "$root" "$root/scripts/build_trackball.py" destination "$root/.deps/build-tools/scripts"
    PYTHONPATH="$root/.deps/build-tools/scripts" /usr/bin/python3 "$root/.github/compare-parity.py" \
      "$artifact_dir/source" "$artifact_dir/destination"
    ;;
  firmware)
    build_firmware "$source/$device" source
    build_firmware "$root" destination
    cmp "$artifact_dir/source/ism_trackball.uf2" "$artifact_dir/destination/ism_trackball.uf2"
    ;;
  mechanical)
    build_mechanical "$source/$device" source
    build_mechanical "$root" destination
    for part in "${parts[@]}"; do
      /usr/bin/python3 -B "$root/.github/compare-stl.py" \
        "$artifact_dir/source/$part.stl" "$artifact_dir/destination/$part.stl"
      cmp "$artifact_dir/source/$part.step" "$artifact_dir/destination/$part.step"
    done
    ;;
  *)
    echo "unknown output mode: $mode" >&2
    exit 2
    ;;
esac
