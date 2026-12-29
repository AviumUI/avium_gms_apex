# AviumUI Installable GMS APEX Builder & Releases

Standalone CI & local packager for AviumUI 17.2 installable GMS APEX modules (`org.avium.gms.core` and `org.avium.gms.apps`), without requiring an AOSP source tree.

## 1. Local Build (Linux x86_64)

```bash
./scripts/local_build.sh \
  --gms-dir /data/aosp17/vendor/pixel/gms \
  --key-dir /data/aosp17/vendor/avium/apex/gms \
  --version-code 20261229 \
  --channel cp4a \
  --fs-type ext4
```

Add `--publish` to automatically upload `.apex`, `.sha256sum`, and `manifest.json` to GitHub Releases.

## 2. GitHub Actions CI

Open **Actions → Build & Release Avium GMS APEX → Run workflow**:
- `gms_source=git`: builds directly from `AviumUI/proprietary_vendor_pixel_gms` (or any fork/branch; split `*.00.part` APKs are merged automatically).
- `gms_source=tarball_url`: builds from a direct archive URL of `vendor/pixel/gms` (useful before pushing a new Android version like CP4A to git).

## 3. Online Manifest URL (FeatureSettings)

Latest release manifest:
```text
https://github.com/AviumUI/avium_gms_apex/releases/latest/download/manifest.json
```
