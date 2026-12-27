#!/usr/bin/env bash
# Fetch the Freesound preview MP3s the recipes use into ./previews, then run:
#   python3 render.py previews out
# Previews are 128 kbps. For release, download each original from its Freesound page
# (free account) and re-render from those.
set -euo pipefail
mkdir -p previews
for url in \
  "233044|https://cdn.freesound.org/previews/233/233044_181941-hq.mp3" \
  "234869|https://cdn.freesound.org/previews/234/234869_3883507-hq.mp3" \
  "239138|https://cdn.freesound.org/previews/239/239138_71257-hq.mp3" \
  "239596|https://cdn.freesound.org/previews/239/239596_109726-hq.mp3" \
  "346906|https://cdn.freesound.org/previews/346/346906_2963485-hq.mp3" \
  "384919|https://cdn.freesound.org/previews/384/384919_984733-hq.mp3" \
  "385785|https://cdn.freesound.org/previews/385/385785_7210612-hq.mp3" \
  "386842|https://cdn.freesound.org/previews/386/386842_932959-hq.mp3" \
  "466310|https://cdn.freesound.org/previews/466/466310_9395330-hq.mp3" \
  "482122|https://cdn.freesound.org/previews/482/482122_71257-hq.mp3" \
  "593908|https://cdn.freesound.org/previews/593/593908_12215188-hq.mp3" \
  "662875|https://cdn.freesound.org/previews/662/662875_14530623-hq.mp3" \
  "675624|https://cdn.freesound.org/previews/675/675624_2524442-hq.mp3" \
  "737570|https://cdn.freesound.org/previews/737/737570_15072041-hq.mp3" \
  "802673|https://cdn.freesound.org/previews/802/802673_4835746-hq.mp3" \
  "886465|https://cdn.freesound.org/previews/886/886465_9839964-hq.mp3" \
  ; do id="${url%%|*}"; curl -sSL -o "previews/$id.mp3" "${url#*|}"; done
