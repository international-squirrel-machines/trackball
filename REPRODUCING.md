# Output reproduction

This device was migrated from [`98f5c515602d6a5f3428cb543b7c2596f46ca887`](https://github.com/squirelworks/international-squirrel-machines/tree/98f5c515602d6a5f3428cb543b7c2596f46ca887/trackball). The output parity workflow records the exact source and destination revisions and runs the matching builds in their own checkout directories.

The workflow uses KiCad 8 to regenerate the board, schematic, project, Gerber and drill archive, BOM, and placement CSV. It runs the generator’s ERC and DRC checks, compiles `ism_trackball.uf2` with the Pico SDK revision used by the original consumer firmware workflow, and generates the STL parts with OpenSCAD. The source STEP exporter writes bounding-box placeholders with a single Cartesian point. The migration preserves those files as mechanical scaffolds.

The device-specific generator lives in `scripts/build_trackball.py`. The workflow pins the organization’s KiCad library and build tools by commit and uploads both checkouts' results as `trackball-cad-parity` and `trackball-firmware-parity`. The shared build-tools checkout supplies `ism_hw`.
