#!/usr/bin/env python3
"""Tạo GPX từ log chuyến đi của app: lấy lộ trình ĐẦU TIÊN (dòng "route: lat,lon;lat,lon;…") và lấy mẫu lại ~20 m một điểm.

Dùng: python3 -I ios/scripts/gpx-from-log.py <trip.jsonl> [out.gpx]
Mặc định ghi ra ios/MeChiDuong/Resources/thu-ha-noi.gpx; phát lại bằng ios/scripts/sim-route.sh.
"""
import argparse
import json
import math
import sys
from pathlib import Path

ROUTE_PREFIX = "route: "
SPACING_METERS = 20.0
EARTH_RADIUS = 6_371_000.0
DEFAULT_OUT = Path(__file__).resolve().parent.parent / "MeChiDuong" / "Resources" / "thu-ha-noi.gpx"
GPX_HEADER = (
    '<?xml version="1.0" encoding="UTF-8"?>\n'
    '<gpx version="1.1" creator="me-chi-duong" xmlns="http://www.topografix.com/GPX/1/1">\n'
    "  <trk>\n    <name>{name}</name>\n    <trkseg>\n"
)
GPX_FOOTER = "    </trkseg>\n  </trk>\n</gpx>\n"


def first_route(log_path):
    """Đa tuyến của dòng route đầu tiên trong log, hoặc None."""
    with open(log_path, encoding="utf-8") as log:
        for line in log:
            try:
                event = json.loads(line)["e"]
            except (ValueError, KeyError, TypeError):
                continue
            if isinstance(event, str) and event.startswith(ROUTE_PREFIX):
                return parse_polyline(event[len(ROUTE_PREFIX):])
    return None


def parse_polyline(text):
    return [tuple(float(v) for v in pair.split(",")) for pair in text.split(";") if pair]


def meters_between(a, b):
    """Khoảng cách xấp xỉ phẳng (đủ chính xác ở cỡ vài chục mét)."""
    dy = math.radians(b[0] - a[0]) * EARTH_RADIUS
    dx = math.radians(b[1] - a[1]) * EARTH_RADIUS * math.cos(math.radians((a[0] + b[0]) / 2))
    return math.hypot(dx, dy)


def resample(points, spacing=SPACING_METERS):
    """Giữ điểm đầu, rồi một điểm mỗi `spacing` mét dọc tuyến, và luôn giữ điểm cuối."""
    if len(points) < 2:
        return list(points)
    result = [points[0]]
    carry = 0.0  # quãng đã đi kể từ điểm vừa phát
    for a, b in zip(points, points[1:]):
        length = meters_between(a, b)
        if length == 0:
            continue
        position = spacing - carry
        while position <= length:
            t = position / length
            result.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
            position += spacing
        carry = length - (position - spacing)
    if result[-1] != points[-1]:
        result.append(points[-1])
    return result


def write_gpx(points, out_path, name):
    body = "".join(f'      <trkpt lat="{lat:.6f}" lon="{lon:.6f}"/>\n' for lat, lon in points)
    Path(out_path).write_text(GPX_HEADER.format(name=name) + body + GPX_FOOTER, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("log", help="file trip .jsonl từ app (Documents/trips)")
    parser.add_argument("out", nargs="?", default=str(DEFAULT_OUT), help="file GPX đầu ra (mặc định: %(default)s)")
    args = parser.parse_args()

    route = first_route(args.log)
    if not route:
        sys.exit(f'Không có dòng "{ROUTE_PREFIX}…" trong {args.log}')
    points = resample(route)
    write_gpx(points, args.out, Path(args.log).stem)
    print(f"{len(route)} điểm lộ trình -> {len(points)} điểm GPX: {args.out}")


if __name__ == "__main__":
    main()
