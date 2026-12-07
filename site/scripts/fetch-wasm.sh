#!/usr/bin/env bash
# Downloads the typstgen Wasm build for the playground (/demo/) into public/playground/.
# The version and SHA-256 come from tool-versions.json; the archive is the release asset built and
# attested by typstgen's release workflow. Needs curl, tar, jq and sha256sum or shasum.
set -euo pipefail
cd "$(dirname "$0")/.."
version="$(jq -r .typstgen_wasm.version ../tool-versions.json)"
sha="$(jq -r .typstgen_wasm.sha256 ../tool-versions.json)"
dest=public/playground
if [ -f "$dest/typstgen_bg.wasm" ] && [ "$(cat "$dest/.version" 2>/dev/null)" = "$version" ]; then
  echo "typstgen wasm $version already in $dest"
  exit 0
fi
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
archive="typstgen-wasm-$version.tar.gz"
curl -fsSL -o "$tmp/$archive" "https://github.com/casoon/typstgen/releases/download/v$version/$archive"
actual="$( (sha256sum "$tmp/$archive" 2>/dev/null || shasum -a 256 "$tmp/$archive") | cut -d' ' -f1)"
[ "$actual" = "$sha" ] || { echo "checksum mismatch for $archive: $actual" >&2; exit 1; }
tar -xzf "$tmp/$archive" -C "$tmp"
mkdir -p "$dest"
cp "$tmp/typstgen-wasm-$version/typstgen.js" "$tmp/typstgen-wasm-$version/typstgen_bg.wasm" "$dest/"
echo "$version" > "$dest/.version"
echo "typstgen wasm $version installed in $dest"
