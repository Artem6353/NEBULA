#!/usr/bin/env python3
"""Create and verify versioned NEBULA source archives.

Commands:
  create  --src DIR --out ZIP [--include-git]
  verify  --archive ZIP
  restore --archive ZIP --dest DIR

The manifest is stored inside the archive; verification recomputes every SHA-256.
Archives are never overwritten by this script.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import shutil
import sys
import zipfile
from datetime import datetime, timezone
from pathlib import Path

EXCLUDED_DIRS = {
    ".godot", ".next", "node_modules", "out", "builds", "__pycache__",
    ".venv", ".gimpprofile", "venv",
}
EXCLUDED_FILES = {"data.json", ".DS_Store", "Thumbs.db", "desktop.ini"}
EXCLUDED_SUFFIXES = {".tmp", ".pyc", ".blend1", ".blend2"}


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def should_skip(rel: Path, include_git: bool) -> bool:
    parts = rel.parts
    if not include_git and parts and parts[0] == ".git":
        return True
    if any(part in EXCLUDED_DIRS for part in parts[:-1]):
        return True
    if rel.name in EXCLUDED_FILES:
        return True
    if rel.suffix.lower() in EXCLUDED_SUFFIXES:
        return True
    # Keep report logs; skip ad-hoc logs at the repository root only.
    if rel.suffix.lower() == ".log" and len(parts) == 1:
        return True
    if rel.name.startswith(".env"):
        return True
    if rel.name in {"id_rsa", "id_ed25519"} or rel.name.endswith((".pem", ".key")):
        return True
    return False


def collect(src: Path, include_git: bool) -> list[Path]:
    files: list[Path] = []
    for path in sorted(src.rglob("*")):
        if not path.is_file() or path.is_symlink():
            continue
        rel = path.relative_to(src)
        if should_skip(rel, include_git):
            continue
        files.append(rel)
    return files


def build_manifest(src: Path, files: list[Path]) -> dict:
    entries = []
    total = 0
    for rel in files:
        path = src / rel
        size = path.stat().st_size
        entries.append({"path": rel.as_posix(), "size": size, "sha256": sha256(path)})
        total += size
    payload = {
        "format": 1,
        "created_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "source": str(src),
        "files": entries,
        "total_bytes": total,
        "total_files": len(entries),
    }
    canonical = json.dumps(payload, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")
    payload["manifest_sha256"] = hashlib.sha256(canonical).hexdigest()
    return payload


def create(src: Path, out: Path, include_git: bool) -> int:
    src = src.resolve()
    out = out.resolve()
    if not src.is_dir():
        print(f"RESULT: FAIL source is not a directory: {src}")
        return 1
    if out.exists():
        print(f"RESULT: FAIL archive already exists; refusing to overwrite: {out}")
        return 1
    out.parent.mkdir(parents=True, exist_ok=True)
    files = collect(src, include_git)
    manifest = build_manifest(src, files)
    tmp = out.with_suffix(out.suffix + ".tmp")
    if tmp.exists():
        print(f"RESULT: FAIL temporary file already exists: {tmp}")
        return 1
    try:
        with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
            for rel in files:
                archive.write(src / rel, rel.as_posix())
            archive.writestr("manifest.json", json.dumps(manifest, ensure_ascii=False, indent=2))
        tmp.replace(out)
    except Exception:
        if tmp.exists():
            tmp.unlink()
        raise
    print(f"CREATED: {out}")
    print(f"FILES: {manifest['total_files']}")
    print(f"BYTES: {manifest['total_bytes']}")
    print(f"MANIFEST_SHA256: {manifest['manifest_sha256']}")
    print("RESULT: PASS")
    return 0


def read_manifest(archive: zipfile.ZipFile) -> dict:
    try:
        raw = archive.read("manifest.json")
    except KeyError:
        raise ValueError("manifest.json is missing from the archive")
    manifest = json.loads(raw.decode("utf-8"))
    if manifest.get("format") != 1:
        raise ValueError("unsupported manifest format")
    return manifest


def safe_members(archive: zipfile.ZipFile) -> list[zipfile.ZipInfo]:
    result = []
    for info in archive.infolist():
        name = info.filename.replace("\\", "/")
        if name.startswith("/") or ".." in Path(name).parts:
            raise ValueError(f"unsafe archive member: {info.filename}")
        result.append(info)
    return result


def verify_archive(archive_path: Path) -> tuple[bool, dict | None, str]:
    if not archive_path.is_file() or archive_path.stat().st_size == 0:
        return False, None, "archive is missing or empty"
    try:
        with zipfile.ZipFile(archive_path) as archive:
            bad = archive.testzip()
            if bad:
                return False, None, f"corrupt member: {bad}"
            manifest = read_manifest(archive)
            safe_members(archive)
            names = set(archive.namelist())
            for entry in manifest.get("files", []):
                name = entry["path"]
                if name not in names:
                    return False, manifest, f"missing member: {name}"
                data = archive.read(name)
                if len(data) != entry["size"]:
                    return False, manifest, f"size mismatch: {name}"
                if hashlib.sha256(data).hexdigest() != entry["sha256"]:
                    return False, manifest, f"hash mismatch: {name}"
    except Exception as exc:
        return False, None, f"{type(exc).__name__}: {exc}"
    return True, manifest, "ok"


def verify(archive_path: Path) -> int:
    ok, manifest, message = verify_archive(archive_path)
    if not ok:
        print(f"RESULT: FAIL {message}")
        return 1
    assert manifest is not None
    print(f"ARCHIVE: {archive_path}")
    print(f"FILES: {len(manifest.get('files', []))}")
    print(f"BYTES: {manifest.get('total_bytes')}")
    print(f"CREATED_AT: {manifest.get('created_at')}")
    print("RESULT: PASS")
    return 0


def restore(archive_path: Path, dest: Path) -> int:
    dest = dest.resolve()
    if dest.exists() and any(dest.iterdir()):
        print(f"RESULT: FAIL destination is not empty: {dest}")
        return 1
    dest.mkdir(parents=True, exist_ok=True)
    ok, manifest, message = verify_archive(archive_path)
    if not ok or manifest is None:
        print(f"RESULT: FAIL source archive did not verify: {message}")
        return 1
    try:
        with zipfile.ZipFile(archive_path) as archive:
            for info in safe_members(archive):
                if info.is_dir():
                    continue
                target = dest / info.filename
                target.parent.mkdir(parents=True, exist_ok=True)
                with archive.open(info) as source, target.open("wb") as output:
                    shutil.copyfileobj(source, output)
    except Exception as exc:
        print(f"RESULT: FAIL restore failed: {type(exc).__name__}: {exc}")
        return 1
    for entry in manifest.get("files", []):
        target = dest / entry["path"]
        if not target.is_file():
            print(f"RESULT: FAIL restored file missing: {entry['path']}")
            return 1
        if target.stat().st_size != entry["size"] or sha256(target) != entry["sha256"]:
            print(f"RESULT: FAIL restored file mismatch: {entry['path']}")
            return 1
    print(f"RESTORED: {dest}")
    print(f"FILES: {len(manifest.get('files', []))}")
    print(f"BYTES: {manifest.get('total_bytes')}")
    print("RESULT: PASS")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    p_create = sub.add_parser("create")
    p_create.add_argument("--src", required=True, type=Path)
    p_create.add_argument("--out", required=True, type=Path)
    p_create.add_argument("--include-git", action="store_true")
    p_verify = sub.add_parser("verify")
    p_verify.add_argument("--archive", required=True, type=Path)
    p_restore = sub.add_parser("restore")
    p_restore.add_argument("--archive", required=True, type=Path)
    p_restore.add_argument("--dest", required=True, type=Path)
    args = parser.parse_args()
    if args.command == "create":
        return create(args.src, args.out, args.include_git)
    if args.command == "verify":
        return verify(args.archive)
    return restore(args.archive, args.dest)


if __name__ == "__main__":
    sys.exit(main())
