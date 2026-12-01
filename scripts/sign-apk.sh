#!/usr/bin/env bash
# Sign an APK with the project's release key, then check the result carries that certificate.
# Usage: sign-apk.sh IN.apk OUT.apk
# Env: FILEN_KEYSTORE_BASE64 (PKCS12 keystore, base64), FILEN_KEYSTORE_PASSWORD,
#      ANDROID_HOME (newest build-tools is used) or BUILD_TOOLS_DIR,
#      EXPECTED_CERT_SHA256 (override for local tests only)
# Needs build-tools 35 or newer (--alignment-preserved) and python3.
set -euo pipefail

key_alias=filen
# Public certificate fingerprint of the release key; a different key must never publish.
expected=${EXPECTED_CERT_SHA256:-8ed4e4b3090d1025e951515f1bcaee3fe31850198c0a732f14b354c2aad681d3}

[ $# -eq 2 ] || { echo "usage: $0 IN.apk OUT.apk" >&2; exit 2; }
in=$1 out=$2
[ -f "$in" ] || { echo "::error::no such APK: $in" >&2; exit 2; }
[ -n "${FILEN_KEYSTORE_BASE64:-}" ] || { echo "::error::secret FILEN_KEYSTORE_BASE64 is not set" >&2; exit 2; }
[ -n "${FILEN_KEYSTORE_PASSWORD:-}" ] || { echo "::error::secret FILEN_KEYSTORE_PASSWORD is not set" >&2; exit 2; }

bt=${BUILD_TOOLS_DIR:-}
if [ -z "$bt" ]; then
  bt=$(ls -d "${ANDROID_HOME:?ANDROID_HOME is not set}"/build-tools/* | sort -V | tail -n1)
fi
echo "build tools: $bt"

umask 077
work=$(mktemp -d)
trap 'rm -rfv "$work"' EXIT
printf '%s' "$FILEN_KEYSTORE_BASE64" | base64 -d > "$work/release.p12"

echo "== sign"
"$bt/apksigner" sign --ks "$work/release.p12" --ks-key-alias "$key_alias" \
  --ks-pass env:FILEN_KEYSTORE_PASSWORD --key-pass env:FILEN_KEYSTORE_PASSWORD \
  --alignment-preserved true --v4-signing-enabled false --out "$out" "$in"

echo "== verify signature and certificate"
report=$("$bt/apksigner" verify --verbose --print-certs "$out")
printf '%s\n' "$report"
got=$(printf '%s\n' "$report" | grep -i 'certificate SHA-256 digest' | awk '{print $NF}' | sort -u)
if [ "$got" != "$expected" ]; then
  rm -fv "$out"
  echo "::error::signed with an unexpected certificate: ${got:-none} (wanted $expected)" >&2
  exit 4
fi

echo "== verify alignment"
if ! "$bt/zipalign" -c -p 4 "$out"; then
  rm -fv "$out"
  echo "::error::signed APK is not zip-aligned" >&2
  exit 4
fi
echo "== verify entry layout (keeps delta downloads small)"
if ! python3 -I "$(dirname "$0")/check-layout.py" "$in" "$out"; then
  rm -fv "$out"
  echo "::error::signing changed entry headers" >&2
  exit 4
fi
ls -l "$out"
echo "signed and verified: $out"
