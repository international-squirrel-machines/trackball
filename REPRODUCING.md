# Output reproduction

Migrated from the International Squirrel Machines monorepo trackball tree. Device outputs are reproduced from this repository alone (no monorepo checkout).

The device-specific generator lives in `scripts/build_trackball.py`. CI pins the KiCad 8.0.9 container by digest, [`ism-kicad-library`](https://github.com/international-squirrel-machines/ism-kicad-library) at `75ca79338607d014f96ca0aa0fdbeac130050ae1`, and [`ism-hardware-build-tools`](https://github.com/international-squirrel-machines/ism-hardware-build-tools) at `3b97d05f6cf80709f677e56f173c223b32064c65`. The build-tools checkout supplies `ism_hw` and `compare_openscad_stl.py` (oriented OpenSCAD STL facet comparison).

For a local Linux regeneration, use KiCad 8 and its Python bindings:

```bash
git clone https://github.com/international-squirrel-machines/ism-kicad-library .deps/library
git -C .deps/library checkout 75ca79338607d014f96ca0aa0fdbeac130050ae1
git clone https://github.com/international-squirrel-machines/ism-hardware-build-tools .deps/build-tools
git -C .deps/build-tools checkout 3b97d05f6cf80709f677e56f173c223b32064c65
ln -sfn "$PWD/.deps/library" common
ln -sfn "$PWD/.deps/library" .deps/common
sudo /usr/bin/python3 -B .deps/build-tools/prepare_kicad_symbols.py /usr/share/kicad/symbols
PYTHONPATH="$PWD/.deps/build-tools" /usr/bin/python3 -B scripts/build_trackball.py
bash shell/export.sh
# Optional: confirm STLs match committed geometry
python3 -B .deps/build-tools/compare_openscad_stl.py shell/case_bottom.stl shell/case_bottom.stl
```
