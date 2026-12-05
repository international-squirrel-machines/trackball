# Output reproduction

Migrated from the International Squirrel Machines monorepo trackball tree. Device outputs are reproduced from this repository alone (no monorepo checkout).

The device-specific generator lives in `scripts/build_trackball.py`. CI pins the KiCad 8.0.9 container by digest, [`ism-kicad-library`](https://github.com/international-squirrel-machines/ism-kicad-library) at `03ef1296e7b5082cb1ba091fed146666599f1cbb`, and [`ism-hardware-build-tools`](https://github.com/international-squirrel-machines/ism-hardware-build-tools) at `c3c0c61636a2f96c0ee50e68ff98bfe933381b8f`. The build-tools checkout supplies `ism_hw` and `compare_openscad_stl.py` (oriented OpenSCAD STL facet comparison). CAD verification also pins [`ism-cad-verifier`](https://github.com/international-squirrel-machines/ism-cad-verifier) as `tools/` (`tools/cad_verify.py`).

For a local Linux regeneration, use KiCad 8 and its Python bindings:

```bash
git clone https://github.com/international-squirrel-machines/ism-kicad-library .deps/library
git -C .deps/library checkout 03ef1296e7b5082cb1ba091fed146666599f1cbb
git clone https://github.com/international-squirrel-machines/ism-hardware-build-tools .deps/build-tools
git -C .deps/build-tools checkout c3c0c61636a2f96c0ee50e68ff98bfe933381b8f
# Relative symlinks (required for KiCad Docker bind-mounts).
ln -sfn .deps/library common
ln -sfn library .deps/common
sudo /usr/bin/python3 -B .deps/build-tools/prepare_kicad_symbols.py /usr/share/kicad/symbols
PYTHONPATH="$PWD/.deps/build-tools" /usr/bin/python3 -B scripts/build_trackball.py
bash shell/export.sh
# Optional: confirm STLs match committed geometry
python3 -B .deps/build-tools/compare_openscad_stl.py shell/case_bottom.stl shell/case_bottom.stl
```
