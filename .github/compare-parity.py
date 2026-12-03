"""Compare outputs produced from the two clean checkouts on the same runner."""

import json
import re
import sys
from pathlib import Path
from zipfile import ZipFile


def canonical_board(text):
    # pcbnew assigns random object identifiers while generating otherwise
    # equivalent boards. Keep the board data and discard those UUID fields.
    return re.sub(r'(?m)^\s*\(uuid "[0-9a-f-]+"\)\n', "", text)


def manufacture_archive(path):
    with ZipFile(path) as archive:
        assert archive.testzip() is None, path
        names = archive.namelist()
        assert sum(archive.read(name).rstrip().endswith(b"M02*") for name in names) == 11, names
        assert any(name.endswith(".drl") and archive.read(name).startswith(b"M48") for name in names), names
        files = {}
        for name in names:
            data = archive.read(name)
            if name.endswith(".gbrjob"):
                job = json.loads(data)
                job.get("Header", {}).pop("CreationDate", None)
                files[name] = job
            else:
                lines = data.splitlines()
                files[name] = [
                    line for line in lines
                    if b"TF.CreationDate" not in line
                    and not line.startswith((b"; Created by ", b"; DRILL file "))
                ]
        return files


def result(path):
    suffix = path.suffix
    if suffix == ".zip":
        return manufacture_archive(path)
    if suffix == ".kicad_pcb":
        return canonical_board(path.read_text())
    if suffix == ".rpt":
        # Generators must exit successfully and both runs must produce reports.
        text = path.read_text()
        assert text.strip(), path
        assert "; error" not in text, path
        return [
            line for line in text.splitlines()
            if not line.startswith(("** Created on", "ERC report ("))
        ]
    return path.read_bytes()


def main():
    source, destination = map(Path, sys.argv[1:])
    names = {
        "BOM.csv", "erc.rpt", "drc.rpt", "ism-trackball-cpl.csv", "ism-trackball-gerbers.zip",
        "ism-trackball.kicad_pcb", "ism-trackball.kicad_sch", "ism-trackball.kicad_pro", "ism_trackball.uf2",
        "case_bottom.stl", "case_bottom.step", "case_top.stl", "case_top.step",
    }
    different = []
    for name in sorted(names):
        if result(source / name) == result(destination / name):
            print(f"Equivalent: {name}")
        else:
            different.append(name)
    if different:
        raise SystemExit(f"Output differences: {', '.join(different)}")


if __name__ == "__main__":
    main()
