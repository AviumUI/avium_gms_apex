#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

REPO_SLUG="${AVIUM_GMS_APEX_REPO:-AviumUI/avium_gms_apex}"
TOOLS_TAG="${AVIUM_GMS_TOOLS_TAG:-tools-v1}"
TOOLS_TARBALL="gms-apex-tools-linux-x86_64.tar.zst"
TOOLS_ROOT="${REPO_ROOT}/.cache/gms-apex-tools"

GMS_DIR=""
GMS_REPO="${GMS_REPO:-https://github.com/AviumUI/proprietary_vendor_pixel_gms.git}"
GMS_BRANCH="${GMS_BRANCH:-avium-17.2}"
OUT_DIR="${REPO_ROOT}/out"
KEY_DIR=""
VERSION_CODE="$(date -u +%Y%m%d)"
CHANNEL="cp4a"
VERSION_NAME=""
TAG=""
PACKAGE="all"
FS_TYPE="ext4"
CHANGELOG=""
PUBLISH=0
GH_PROXY="${GH_PROXY:-}"

usage() {
    cat <<USAGE
Usage: $(basename "$0") [OPTIONS]

Build signed Avium GMS APEX packages locally without an AOSP source tree.

Options:
  --gms-dir PATH         Use an existing local vendor/pixel/gms directory (recommended for CP4A)
  --gms-repo URL         Git URL to clone if --gms-dir is omitted (default: ${GMS_REPO})
  --gms-branch BRANCH    Git branch when cloning --gms-repo (default: ${GMS_BRANCH})
  --key-dir PATH         Directory with org.avium.gms.{pem,pk8,avbpubkey,x509.pem}
  --tools-root PATH      Extracted gms-apex-tools directory (auto-downloaded if absent)
  --out-dir PATH         Output directory (default: ${OUT_DIR})
  --version-code N       Integer APEX versionCode > 1 (default: ${VERSION_CODE})
  --channel NAME         Channel label in manifest.json (default: ${CHANNEL})
  --version-name STR     Display version name (default: <version-code>-<channel>)
  --tag TAG              Release tag for manifest URLs (default: v<version-name>)
  --package TARGET       core | apps | all (default: ${PACKAGE})
  --fs-type TYPE         ext4 (default, universal) | erofs
  --changelog TEXT       Optional changelog string in manifest.json
  --publish              Publish outputs + manifest.json to GitHub Releases via gh CLI
  -h, --help             Show this help
USAGE
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --gms-dir) GMS_DIR="$2"; shift 2 ;;
        --gms-repo) GMS_REPO="$2"; shift 2 ;;
        --gms-branch) GMS_BRANCH="$2"; shift 2 ;;
        --key-dir) KEY_DIR="$2"; shift 2 ;;
        --tools-root) TOOLS_ROOT="$2"; shift 2 ;;
        --out-dir) OUT_DIR="$2"; shift 2 ;;
        --version-code) VERSION_CODE="$2"; shift 2 ;;
        --channel) CHANNEL="$2"; shift 2 ;;
        --version-name) VERSION_NAME="$2"; shift 2 ;;
        --tag) TAG="$2"; shift 2 ;;
        --package) PACKAGE="$2"; shift 2 ;;
        --fs-type) FS_TYPE="$2"; shift 2 ;;
        --changelog) CHANGELOG="$2"; shift 2 ;;
        --publish) PUBLISH=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "ERROR: Unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
done

VERSION_NAME="${VERSION_NAME:-${VERSION_CODE}-${CHANNEL}}"
TAG="${TAG:-v${VERSION_NAME}}"

# 1. Resolve signing key directory
if [[ -z "${KEY_DIR}" ]]; then
    for cand in \
        "${REPO_ROOT}/apex/keys" \
        "${ANDROID_BUILD_TOP:-}/vendor/avium/apex/gms" \
        "/data/aosp17/vendor/avium/apex/gms" \
        "${HOME}/avium-certs/gms_apex"; do
        if [[ -n "${cand}" && -f "${cand}/org.avium.gms.pem" && -f "${cand}/org.avium.gms.pk8" ]]; then
            KEY_DIR="${cand}"
            break
        fi
    done
fi
if [[ -z "${KEY_DIR}" || ! -f "${KEY_DIR}/org.avium.gms.pem" || ! -f "${KEY_DIR}/org.avium.gms.pk8" ]]; then
    echo "ERROR: Missing private signing keys org.avium.gms.pem / org.avium.gms.pk8." >&2
    echo "Pass --key-dir <dir> (e.g. <aosp>/vendor/avium/apex/gms)." >&2
    exit 1
fi

# 2. Ensure standalone host tools bundle exists
if [[ ! -x "${TOOLS_ROOT}/bin/apexer" ]]; then
    mkdir -p "$(dirname "${TOOLS_ROOT}")"
    archive="$(dirname "${TOOLS_ROOT}")/${TOOLS_TARBALL}"
    dl_url="${GH_PROXY}https://github.com/${REPO_SLUG}/releases/download/${TOOLS_TAG}/${TOOLS_TARBALL}"
    echo "[local_build] Downloading standalone host tools from ${dl_url}..."
    curl -fL --retry 3 -o "${archive}" "${dl_url}"
    tar --zstd -xf "${archive}" -C "$(dirname "${TOOLS_ROOT}")"
    rm -f "${archive}"
fi

# 3. Resolve GMS directory (local or clone)
if [[ -z "${GMS_DIR}" ]]; then
    GMS_DIR="${REPO_ROOT}/.cache/vendor_pixel_gms"
    if [[ ! -d "${GMS_DIR}/.git" ]]; then
        echo "[local_build] Cloning ${GMS_REPO} (${GMS_BRANCH})..."
        git clone --depth=1 -b "${GMS_BRANCH}" "${GMS_REPO}" "${GMS_DIR}"
    else
        echo "[local_build] Updating cached ${GMS_DIR}..."
        git -C "${GMS_DIR}" fetch --depth=1 origin "${GMS_BRANCH}"
        git -C "${GMS_DIR}" checkout -f FETCH_HEAD
    fi
fi

mkdir -p "${OUT_DIR}"
export TMPDIR="${TMPDIR:-${OUT_DIR}/.tmp}"
mkdir -p "${TMPDIR}"

"${SCRIPT_DIR}/build_gms_apex.sh" \
    --gms-dir "${GMS_DIR}" \
    --out-dir "${OUT_DIR}" \
    --version-code "${VERSION_CODE}" \
    --package "${PACKAGE}" \
    --fs-type "${FS_TYPE}" \
    --key-dir "${KEY_DIR}" \
    --file-contexts "${REPO_ROOT}/apex/file_contexts" \
    --tools-dir "${TOOLS_ROOT}/bin" \
    --android-jar "${TOOLS_ROOT}/sdk/android.jar" \
    --framework-res "${TOOLS_ROOT}/sdk/framework-res.apk"

python3 "${SCRIPT_DIR}/generate_manifest.py" \
    --out-dir "${OUT_DIR}" \
    --repo "${REPO_SLUG}" \
    --tag "${TAG}" \
    --version-code "${VERSION_CODE}" \
    --version-name "${VERSION_NAME}" \
    --channel "${CHANNEL}" \
    --fs-type "${FS_TYPE}" \
    --changelog "${CHANGELOG}"

rm -rf "${TMPDIR}"

echo "[local_build] Done! Outputs in ${OUT_DIR}:"
ls -lh "${OUT_DIR}"

if (( PUBLISH == 1 )); then
    echo "[local_build] Publishing GitHub Release ${TAG} to ${REPO_SLUG}..."
    assets=()
    for f in org.avium.gms.core.apex org.avium.gms.core.apex.sha256sum org.avium.gms.apps.apex org.avium.gms.apps.apex.sha256sum manifest.json; do
        [[ -f "${OUT_DIR}/${f}" ]] && assets+=("${OUT_DIR}/${f}")
    done
    if gh release view "${TAG}" -R "${REPO_SLUG}" >/dev/null 2>&1; then
        gh release upload "${TAG}" -R "${REPO_SLUG}" --clobber "${assets[@]}"
    else
        gh release create "${TAG}" -R "${REPO_SLUG}" \
            --title "Avium GMS APEX ${VERSION_NAME}" \
            --notes "${CHANGELOG:-Automated build of AviumUI installable GMS APEX (${VERSION_NAME}, ${FS_TYPE}).}" \
            --latest \
            "${assets[@]}"
    fi
fi
