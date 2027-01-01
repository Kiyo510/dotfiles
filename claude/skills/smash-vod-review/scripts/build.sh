#!/bin/bash
# Swift の道具をビルドする。ffmpeg は使わず、macOS 標準の AVFoundation と Vision だけで動く。
# usage: build.sh OUTDIR   （OUTDIR/grid などができる。ソースが新しいときだけビルドし直す）
set -euo pipefail
out=${1:?usage: build.sh OUTDIR}
src=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$out"
for n in grid ocr hudsheet crop; do
  if [[ ! -x "$out/$n" || "$src/$n.swift" -nt "$out/$n" ]]; then
    # copyCGImage は macOS 15 で非推奨だが動く。同期で書けて短いので使い続け、警告だけ消す
    swiftc -O -suppress-warnings "$src/$n.swift" -o "$out/$n"
  fi
done
echo "built: $out/{grid,ocr,hudsheet,crop}"
