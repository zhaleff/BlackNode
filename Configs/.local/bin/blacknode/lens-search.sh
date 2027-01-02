#!/usr/bin/env bash
# Based on end4's dots-hyprland lens-search.sh (GPL-3.0).
#
# Search an image with Google Lens in the default browser:
#   lens-search.sh <image.png> [text query]
# Lens ties results to the client that uploaded, so the browser does the
# upload. This writes a local page that holds the image inline and posts it
# to Lens as a form, then deletes the page a minute later.
set -euo pipefail

img=${1:?usage: lens-search.sh <image.png> [text]}
query=${2:-}
[[ -s $img ]] || { echo "lens-search: no image at $img" >&2; exit 1; }

query_b64=$(printf '%s' "$query" | base64 -w0)
dir=${XDG_RUNTIME_DIR:-/tmp}/blacknode-lens
mkdir -p -m 700 "$dir"
find "$dir" -name 'lens-*.html' -mmin +5 -delete 2>/dev/null || true
page=$(mktemp "$dir/lens-XXXXXXXX.html")

{
    printf '%s' '<!doctype html>
<html><head><meta charset="utf-8"><title>Google Lens</title>
<meta name="color-scheme" content="dark light">
<style>
  html, body { height: 100%; margin: 0; }
  body { display: grid; place-items: center; font: 15px system-ui, sans-serif;
         background: #fff; color: #5f6368; }
  @media (prefers-color-scheme: dark) { body { background: #1f1f1f; color: #9aa0a6; } }
  form { display: none; }
</style></head>
<body>
<p>Uploading to Google Lens…</p>
<form id="f" method="POST" enctype="multipart/form-data">
  <input type="file" name="encoded_image" id="i" hidden>
</form>
<script>
const b64 = "'
    base64 -w0 "$img"
    printf '%s' '";
const queryB64 = "'
    printf '%s' "$query_b64"
    printf '%s' '";
const bytesFromB64 = value => {
  const bin = atob(value);
  const bytes = new Uint8Array(bin.length);
  for (let k = 0; k < bin.length; k++) bytes[k] = bin.charCodeAt(k);
  return bytes;
};
const query = new TextDecoder().decode(bytesFromB64(queryB64)).trim();
const dt = new DataTransfer();
dt.items.add(new File([bytesFromB64(b64)], "image.png", { type: "image/png" }));
document.getElementById("i").files = dt.files;
const form = document.getElementById("f");
form.action = "https://lens.google.com/v3/upload?ep=ccm&s=&st=" + Date.now()
  + (query ? "&q=" + encodeURIComponent(query) : "");
form.submit();
</script>
</body></html>
'
} > "$page"

xdg-open "$page"
# The page holds the image: remove it once the browser has read it.
setsid -f sh -c 'sleep 60; rm -f "$1"' sh "$page" >/dev/null 2>&1
