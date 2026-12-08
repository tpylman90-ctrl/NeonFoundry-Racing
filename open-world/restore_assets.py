#!/usr/bin/env python3
"""Restore checked-in binary media used by the current Godot project."""
import hashlib
import json
import shutil
import tempfile
import zipfile
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parent
MEDIA = ROOT / "source-media"
# Keep byte-for-byte archive verification for historical builds, but don't
# unpack the retired Crosswind placeholder into fresh current checkouts.
RETIRED_ASSETS = {"assets/craft/fleet/crosswind.glb"}

def file_hash(path):
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()

def main():
    manifest = json.loads((MEDIA / "manifest.json").read_text())
    with tempfile.TemporaryDirectory() as scratch:
        packed = Path(scratch) / "source-media.zip"
        with packed.open("wb") as output:
            for part in manifest["parts"]:
                path = MEDIA / part["name"]
                if path.stat().st_size != part["size"] or file_hash(path) != part["sha256"]:
                    raise SystemExit(f"Missing or invalid part: {path.name}")
                with path.open("rb") as source:
                    shutil.copyfileobj(source, output)
        if file_hash(packed) != manifest["zip_sha256"]:
            raise SystemExit("Source media failed its full SHA-256 check.")

        with zipfile.ZipFile(packed) as bundle:
            contents = bundle.infolist()
            if len(contents) != manifest["files"] or bundle.testzip():
                raise SystemExit("The source media archive is incomplete or damaged.")
            for member in contents:
                path = PurePosixPath(member.filename)
                target = (ROOT / path).resolve()
                if (member.is_dir() or path.is_absolute() or ".." in path.parts
                        or not path.parts or path.parts[0] != "assets"
                        or not target.is_relative_to(ROOT)):
                    raise SystemExit(f"Unexpected asset path: {path}")
                if member.filename in RETIRED_ASSETS:
                    continue
                if target.exists():
                    with bundle.open(member) as source:
                        if file_hash(target) != hashlib.file_digest(source, "sha256").hexdigest():
                            raise SystemExit(f"Local asset differs; not overwriting {path}")
            for member in contents:
                if member.filename in RETIRED_ASSETS or (ROOT / member.filename).exists():
                    continue
                target = ROOT / member.filename
                target.parent.mkdir(parents=True, exist_ok=True)
                with bundle.open(member) as source, target.open("xb") as destination:
                    shutil.copyfileobj(source, destination)
    print(f"Verified {manifest['files']} binary assets. Open project.godot in the open-world directory in Godot 4.7.2.")

if __name__ == "__main__":
    main()
