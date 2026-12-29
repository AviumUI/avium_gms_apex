# Signing Keys

This directory contains only the **public** AVB key (`org.avium.gms.avbpubkey`) and
**public** APK signing certificate (`org.avium.gms.x509.pem`), matching the
preinstalled `v1` stubs in `vendor/avium/apex/gms/`.

Private keys (`org.avium.gms.pem` and `org.avium.gms.pk8`) are NEVER committed here:
- **GitHub Actions CI**: injected from Repository Secrets `AVIUM_GMS_AVB_PEM_B64` and `AVIUM_GMS_APK_PK8_B64`.
- **Local builds**: pass `--key-dir <path>` (e.g. `<aosp>/vendor/avium/apex/gms`).
