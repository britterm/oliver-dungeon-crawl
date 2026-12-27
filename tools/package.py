"""Archive committed source and the matching, already-tested web build."""
from pathlib import Path
from subprocess import check_output
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent.parent
PREFIX = "The Dungeon Crawl Game"
output = ROOT / "output" / (PREFIX + ".zip")


def package():
    files = check_output(["git", "ls-files", "-z"], cwd=ROOT).decode().split("\0")
    names = [name for name in files if name]
    names.extend(p.relative_to(ROOT).as_posix() for p in sorted((ROOT / "web").glob("index.*")))
    for part in ["html", "wasm", "js", "pck", "licenses.txt"]:
        if f"web/index.{part}" not in names:
            raise RuntimeError("Export Web before packaging")
    output.parent.mkdir(exist_ok=True)
    with ZipFile(output, "w", ZIP_DEFLATED, compresslevel=7) as archive:
        for name in names:
            archive.write(ROOT / name, PREFIX + "/" + name)
    with ZipFile(output) as archive:
        assert archive.testzip() is None
        assert (archive.getinfo(PREFIX + "/Play.command").external_attr >> 16) & 0o111
        for name in names:
            assert archive.read(PREFIX + "/" + name) == (ROOT / name).read_bytes()
    print(f"Verified {len(names)} files in {output}")


if __name__ == "__main__":
    package()
