"""Archive a committed source tree and the matching, tested Web export."""
import argparse
from io import BytesIO
from pathlib import Path
from subprocess import check_output
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent.parent
PREFIX = "Capes & Catacombs"
output = ROOT / "output" / (PREFIX + ".zip")


def package(ref):
    commit = check_output(["git", "rev-parse", "--verify", "--end-of-options",
                           ref + "^{commit}"], cwd=ROOT).decode().strip()
    data = check_output(["git", "archive", "--format=zip", "--prefix=" + PREFIX + "/",
                         commit], cwd=ROOT)
    files = sorted((ROOT / "web").glob("index.*"))
    for part in ["html", "wasm", "js", "pck", "licenses.txt"]:
        if ROOT / "web" / ("index." + part) not in files:
            raise RuntimeError("Export Web before packaging")
    output.parent.mkdir(exist_ok=True)
    with ZipFile(BytesIO(data)) as source:
        with ZipFile(output, "w", ZIP_DEFLATED, compresslevel=7) as archive:
            for info in source.infolist():
                if not info.is_dir():
                    blob = source.read(info)
                    archive.writestr(info, blob)
            for path in files:
                archive.write(path, PREFIX + "/web/" + path.name)
    with ZipFile(output) as archive:
        assert archive.testzip() is None
        assert (archive.getinfo(PREFIX + "/Play.command").external_attr >> 16) & 0o111
        for path in files:
            assert archive.read(PREFIX + "/web/" + path.name) == path.read_bytes()
        print(f"Verified {len(archive.namelist())} files in {output}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--ref", default="HEAD", help="Git revision for the source files")
    package(cli.parse_args().ref)
