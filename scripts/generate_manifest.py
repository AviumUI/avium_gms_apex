#!/usr/bin/env python3
import argparse
import datetime
import hashlib
import json
import os
import sys


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser(description="Generate Avium GMS APEX manifest.json")
    ap.add_argument("--out-dir", required=True, help="Directory containing built .apex files")
    ap.add_argument("--repo", default="AviumUI/avium_gms_apex", help="GitHub owner/repo")
    ap.add_argument("--tag", required=True, help="Release tag (e.g. v20261229-cp4a)")
    ap.add_argument("--version-code", type=int, required=True)
    ap.add_argument("--version-name", required=True)
    ap.add_argument("--channel", default="cp4a")
    ap.add_argument("--fs-type", default="ext4")
    ap.add_argument("--changelog", default="")
    ap.add_argument("--output", default="", help="Output manifest.json path (default: <out-dir>/manifest.json)")
    args = ap.parse_args()

    out_path = args.output or os.path.join(args.out_dir, "manifest.json")
    modules = {}
    for pkg in ("org.avium.gms.core", "org.avium.gms.apps"):
        fname = f"{pkg}.apex"
        fpath = os.path.join(args.out_dir, fname)
        if not os.path.isfile(fpath):
            continue
        size_bytes = os.path.getsize(fpath)
        digest = sha256_file(fpath)
        modules[pkg] = {
            "packageName": pkg,
            "fileName": fname,
            "versionCode": args.version_code,
            "versionName": args.version_name,
            "sizeBytes": size_bytes,
            "sha256": digest,
            "url": f"https://github.com/{args.repo}/releases/download/{args.tag}/{fname}",
        }

    if not modules:
        print(f"ERROR: No .apex files found in {args.out_dir}", file=sys.stderr)
        return 1

    manifest = {
        "schemaVersion": 1,
        "channel": args.channel,
        "releaseTag": args.tag,
        "updatedAt": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "fsType": args.fs_type,
        "minAndroidSdk": 35,
        "changelog": args.changelog,
        "modules": modules,
    }
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print(f"[generate_manifest] Wrote {out_path} ({len(modules)} modules)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
