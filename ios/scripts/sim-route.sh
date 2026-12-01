#!/usr/bin/env bash
# Phát lộ trình giả (thu-ha-noi.gpx) vào simulator để thử dẫn đường.
# Dùng: ios/scripts/sim-route.sh <udid> [tốc độ m/s, mặc định 8]
set -euo pipefail

udid="${1:?Thiếu udid simulator (xcrun simctl list devices booted)}"
speed="${2:-8}"
gpx="$(cd "$(dirname "$0")" && pwd)/../MeChiDuong/Resources/thu-ha-noi.gpx"

points=()
while IFS= read -r point; do
  points+=("$point")
done < <(sed -nE 's/.*<trkpt lat="([^"]+)" lon="([^"]+)".*/\1,\2/p' "$gpx")

[ "${#points[@]}" -ge 2 ] || { echo "GPX không có đủ trkpt: $gpx" >&2; exit 1; }
xcrun simctl location "$udid" start --speed="$speed" "${points[@]}"
