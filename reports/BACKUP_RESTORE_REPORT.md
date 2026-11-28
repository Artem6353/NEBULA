# Backup and Restore Rehearsal

**Project:** NEBULA — Echoes of the Lost Signal
**Date:** 2026-11-28
**Engineer role:** backup/recovery
**Result:** **PASS** — archive verified, restored, and the restored Godot project passed all 70 checks.

## 1. What was protected

| Included | Excluded (regenerable or non-source) |
|---|---|
| `content/`, `game/` source and `res://` assets | `game/.godot/` import cache |
| `web/` source, content, public assets, lockfiles | `web/node_modules/`, `web/.next/`, `web/out/` |
| `backend/` migration, adapter, tests, lockfile | `backend/local/data.json` local runtime data |
| `art-source/` XCF, blend, GLB/PNG exports | `builds/` (large binaries, separately checksummed) |
| `docs/`, `reports/` including screenshots/logs | root scratch logs, `.env*`, keys, temp files |
| `.gitignore`, README, licence, changelog |  |

The archive is a **source snapshot**, not a disk image. The Windows build can be regenerated from
the restored source and the recorded exporter version.

## 2. Archive

| Field | Value |
|---|---|
| Path | `D:\NEBULA-backups\2026-11-28-1119-nebula-pre-git.zip` |
| Archive size | 72,362,055 bytes |
| Source bytes in manifest | 74,813,166 bytes |
| Files | 478 |
| Manifest SHA-256 | `505e2ede45a4f3ca93ceb40d99229b98ed8e7373007bbf262e357ffba20e6438` |
| Archive SHA-256 | `34d12dc2597e203d982fa467bd063f5143a799e85bee91f574b98a4fdd4bf383` |
| Sidecar | `2026-11-28-1119-nebula-pre-git.sha256` |
| Encryption | none (plain ZIP); do not store secrets in it |

The archive lives outside the repository and is **not** a git artifact. The per-file manifest is
inside the ZIP; the sidecar records the archive hash.

## 3. Verification ladder

### Rung 1 — exists

Archive present, 72,362,055 bytes.

### Rung 2 — readable and hashes match

```text
python tools/backup_verify.py verify --archive D:\NEBULA-backups\2026-11-28-1119-nebula-pre-git.zip
FILES: 478
BYTES: 74813166
RESULT: PASS
```

The tool checked `zipfile.testzip()`, every manifest member, every size and every SHA-256.

### Rung 3 — restorable

```text
python tools/backup_verify.py restore --archive ... --dest D:\NEBULA-restore-rehearsal
RESTORED: D:\NEBULA-restore-rehearsal
FILES: 478
BYTES: 74813166
RESULT: PASS
```

The restore target was empty before extraction. All 478 extracted files matched the embedded
manifest.

### Rung 4 — usable in the real tool

```text
node tools/validate-content.mjs
content validation OK: 3 chapters, 8 puzzles, 12 artifacts, 14 logs, 3 levels

Godot --headless --editor --path ... --quit     # build import/class cache
Godot --headless --path ... res://tests/test_scene.tscn
TESTS: 70 checks, 0 failures
RESULT: PASS
```

**Important finding:** the first direct test run on the restored copy failed with
`StationDoor` / type-inference parse errors because `.godot` (the global class cache) is excluded.
Running the editor import once fixed it. This is expected for a fresh clone but must be documented
in onboarding and CI.

The restored run still printed the known shutdown diagnostics (`4 ObjectDB instances leaked`,
`2 resources still in use`); the test result was 0 failures.

## 4. Recovery objectives

| Term | Target | This rehearsal |
|---|---|---|
| RPO | snapshot at release/documentation boundary; no silent loss | pre-commit source snapshot |
| RTO | under 15 minutes to a runnable game on this machine | verify + restore + import + tests completed in one session, under 15 minutes of hands-on work |
| Retention | never delete the newest verified archive; keep at least one older | first archive; nothing deleted |

3-2-1 is **not** fully met: the archive is on the same machine/volume as the source. A GitHub push
is a second copy of the source history, but it is not a substitute for an off-machine backup of
art binaries and build artifacts.

## 5. Restore procedure for a new machine

1. Install Godot 4.7.2 and its export templates, Node.js 24 and Python 3 with Pillow/NumPy if
   rebuilding art/audio.
2. Verify and extract the archive with `tools/backup_verify.py`.
3. Install web/backend dependencies with `npm ci` (they are excluded).
4. Open the game once with `--headless --editor --path game --quit` to build the import/class cache.
5. Run `node tools/test-game.mjs`, `cd web; npm run build; npx playwright test`,
   `cd backend; npm test`.
6. Re-export the Windows build if needed; verify its checksum before publishing.

## 6. What this does not prove

- It does not prove recovery from disk failure, ransomware or off-site loss.
- It does not include `builds/` or `node_modules`; the release ZIP is separately checksummed but
  not in this archive.
- It does not restore `backend/local/data.json` (runtime data, intentionally excluded).
- The archive is unencrypted and contains no secrets by exclusion, not by encryption.
- A second archive should be created after the final commit/report and copied off-machine.
