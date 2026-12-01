#!/bin/bash
set -euo pipefail

# Run inside the release SDK, or set APK to its host apk binary.
apk=${APK:-/builder/staging_dir/host/bin/apk}
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

case "${1:-}" in
    --test) openssl ecparam -name prime256v1 -genkey -noout -out "$scratch/private.pem" ;;
    --release) (umask 077; printf '%s\n' "${APK_PRIVATE_KEY:?Missing APK signing key}" > "$scratch/private.pem") ;;
    *) echo "Usage: $0 --test|--release" >&2; exit 1 ;;
esac
unset APK_PRIVATE_KEY

mkdir -p "$scratch/keys" "$scratch/root" "$scratch/fetched" site/25.12
openssl pkey -in "$scratch/private.pem" -pubout -out "$scratch/keys/qosmate.pem"
cp "$scratch/keys/qosmate.pem" site/qosmate.pem

shopt -s nullglob
packages=(packages/*.apk)
[[ ${#packages[@]} == 2 ]] || { echo "Expected exactly two APK packages" >&2; exit 1; }
cp "${packages[@]}" site/25.12/
index=$PWD/site/25.12/packages.adb
"$apk" mkndx --allow-untrusted --sign "$scratch/private.pem" --output "$index" "${packages[@]}"

"$apk" adbdump --format json "$index" | python3 -c '
import json, sys
packages = json.load(sys.stdin)["packages"]
if any(package["arch"] != "noarch" for package in packages):
    sys.exit("The shared feed requires noarch packages")
'
"$apk" --root "$scratch/root" --arch aarch64_cortex-a53 --keys-dir "$scratch/keys" \
    --no-cache --repositories-file /dev/null --repository "$index" \
    fetch --output "$scratch/fetched" qosmate luci-app-qosmate
