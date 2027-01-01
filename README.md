# AviumUI Installable GMS APEX Builder & Releases

Standalone CI & local packager for AviumUI 17.2 installable GMS APEX modules (`org.avium.gms.core` and `org.avium.gms.apps`), without requiring an AOSP source tree.

All release APEX payloads use:
- Universal **ext4** filesystem (`min_sdk_version=35`) for broad kernel compatibility.
- Flat **`overlay/<name>.apk`** RRO layout directly under `/overlay` (required by AOSP `fd_utils.cpp` to avoid Zygote `SIGABRT` bootloops).
- Official AviumUI GMS APEX signing keys (`org.avium.gms.avbpubkey` SHA-256: `fff8228995e0987aa0dbea9a196f82a01cc66723467dff6b2e65052b9767f75a`).

---

## 1. For Third-Party Vanilla ROM Maintainers (Official Pre-signed v1 Stubs)

Community/third-party Vanilla builds do **not** have AviumUI's private release keys. To ship a Vanilla ROM whose v1 GMS APEX stubs can be updated online from official `AviumUI/avium_gms_apex` releases via Settings (without signature mismatch), download the official pre-signed v1 stubs:

```bash
. build/envsetup.sh
avium get_gms_apex --stubs
```

This downloads and SHA-256-verifies into `vendor/pixel/gms_apex/`:
- `org.avium.gms.core-stub.apex` (`versionCode=1`, `name="org.avium.gms.core"`)
- `org.avium.gms.apps-stub.apex` (`versionCode=1`, `name="org.avium.gms.apps"`)
- `org.avium.gms.avbpubkey`
- `Android.bp` (with `avium_gms_prebuilt_apex` modules for both stubs and full APEXes)

Then build Vanilla normally (`WITH_GMS=false`, `AVIUM_GMS_APEX_STUBS=true`). `vendor/avium/config/gms_apex.mk` automatically detects the pre-signed stubs in `AVIUM_GMS_APEX_PREBUILT_DIR` (`vendor/pixel/gms_apex`), installs `org.avium.gms.core.stub_prebuilt` and `org.avium.gms.apps.stub_prebuilt` as `/product/apex/org.avium.gms.{core,apps}.apex`, copies `org.avium.gms.avbpubkey` to `/product/etc/brand_new_apex/org.avium.gms.avbpubkey`, and sets `apexd.config.brand_new_apex=true`.

If you are integrating outside AviumUI's build rules, ensure your ROM ships:
1. `/product/apex/org.avium.gms.core.apex` (from `org.avium.gms.core-stub.apex`)
2. `/product/apex/org.avium.gms.apps.apex` (from `org.avium.gms.apps-stub.apex`)
3. `/product/etc/brand_new_apex/org.avium.gms.avbpubkey`
4. System property `apexd.config.brand_new_apex=true`

---

## 2. Built-in Full GMS APEX (`WITH_GMS=true`)

To preinstall the full signed GMS APEX modules directly into `/product/apex/`:

```bash
. build/envsetup.sh
avium get_gms_apex
```

This downloads `org.avium.gms.core.apex`, `org.avium.gms.apps.apex`, `org.avium.gms.avbpubkey`, and `manifest.json` into `vendor/pixel/gms_apex/`, verifies SHA-256 checksums, and generates `Android.bp`. Then build with `WITH_GMS=true` (`WITH_GMS_LEGACY=false`).

All RRO overlays inside both full APEX packages use the flat `overlay/<name>.apk` layout (`./overlay/*.apk`) with post-staging verification.

---

## 3. Local Build (Linux x86_64)

```bash
./scripts/local_build.sh \
  --gms-dir /data/aosp17/vendor/pixel/gms \
  --key-dir /data/aosp17/vendor/avium-priv/keys/gms_apex \
  --version-code 20270101 \
  --channel cp4a \
  --fs-type ext4
```

Add `--publish` to automatically upload `.apex`, `.sha256sum`, and `manifest.json` to GitHub Releases.

To build official-key-signed empty v1 stub APEXes directly with `build_gms_apex.sh`:

```bash
./scripts/build_gms_apex.sh \
  --stub \
  --key-dir /data/aosp17/vendor/avium-priv/keys/gms_apex \
  --version-code 1 \
  --fs-type ext4 \
  --out-dir ./out
```

---

## 4. GitHub Actions CI

Open **Actions → Build & Release Avium GMS APEX → Run workflow**:
- `gms_source=git`: builds directly from `AviumUI/proprietary_vendor_pixel_gms` (or any fork/branch; split `*.00.part` APKs are merged automatically).
- `gms_source=tarball_url`: builds from a direct archive URL of `vendor/pixel/gms` (useful before pushing a new Android version like CP4A to git).

---

## 5. Online Manifest URL (FeatureSettings)

Latest release manifest:
```text
https://github.com/AviumUI/avium_gms_apex/releases/latest/download/manifest.json
```
