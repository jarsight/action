#!/usr/bin/env bash
# Downloads a Jarsight release for this runner, checks its SHA-256 checksum
# and, unless disabled, its build provenance attestation, and puts the
# binary on the PATH.
set -euo pipefail

readonly repo=jarsight/jarsight
version=${JARSIGHT_VERSION#v}

if [[ ! $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]]; then
  echo "::error title=Jarsight::Invalid version \"${JARSIGHT_VERSION}\": expected something like 0.1.0 or 0.1.0-alpha.1."
  exit 1
fi

case "${RUNNER_OS}" in
  Linux) os=linux ext=tar.gz exe=jarsight ;;
  macOS) os=darwin ext=tar.gz exe=jarsight ;;
  Windows) os=windows ext=zip exe=jarsight.exe ;;
  *) echo "::error title=Jarsight::Unsupported runner OS: ${RUNNER_OS}"; exit 1 ;;
esac
case "${RUNNER_ARCH}" in
  X64) arch=amd64 ;;
  ARM64) arch=arm64 ;;
  *) echo "::error title=Jarsight::Unsupported runner architecture: ${RUNNER_ARCH}"; exit 1 ;;
esac

archive="jarsight_${version}_${os}_${arch}.${ext}"
checksums="jarsight_${version}_checksums.txt"
base="https://github.com/${repo}/releases/download/v${version}"
temp=$RUNNER_TEMP
if [[ $os == windows ]] && command -v cygpath >/dev/null; then
  temp=$(cygpath -u "$RUNNER_TEMP")
fi
dir="${temp}/jarsight-${version}-${os}-${arch}"
mkdir -p "$dir"
cd "$dir"

echo "Downloading Jarsight ${version} (${os}/${arch})"
curl -fsSL --retry 3 -o "$archive" "${base}/${archive}"
curl -fsSL --retry 3 -o "$checksums" "${base}/${checksums}"

expected=$(awk -v f="$archive" '$2 == f { print $1 }' "$checksums")
if [[ -z $expected ]]; then
  echo "::error title=Jarsight::${archive} is not listed in ${checksums}."
  exit 1
fi
if command -v sha256sum >/dev/null; then
  actual=$(sha256sum "$archive" | awk '{ print $1 }')
else
  actual=$(shasum -a 256 "$archive" | awk '{ print $1 }')
fi
if [[ $actual != "$expected" ]]; then
  echo "::error title=Jarsight::Checksum mismatch for ${archive}."
  exit 1
fi
echo "Checksum OK: ${actual}"

if [[ ${VERIFY_ATTESTATION:-true} == true ]]; then
  if ! command -v gh >/dev/null; then
    echo "::error title=Jarsight::The GitHub CLI (gh) is needed to verify the attestation. Install it, or set verify-attestation: false."
    exit 1
  fi
  gh attestation verify "$archive" --repo "$repo" \
    --signer-workflow "${repo}/.github/workflows/release.yml"
fi

if [[ $ext == zip ]]; then
  if command -v unzip >/dev/null; then
    unzip -oq "$archive" "$exe"
  else
    7z x -y "$archive" "$exe" >/dev/null
  fi
else
  tar -xzf "$archive" "$exe"
fi
chmod +x "$exe"

"./${exe}" version
path_entry=$dir
if [[ $os == windows ]] && command -v cygpath >/dev/null; then
  path_entry=$(cygpath -w "$dir")
fi
echo "$path_entry" >> "$GITHUB_PATH"
echo "binary=${dir}/${exe}" >> "$GITHUB_OUTPUT"
