#!/usr/bin/env bash
# In ra id của iPhone Simulator đầu tiên còn dùng được (để CI không phụ thuộc tên máy cụ thể)
set -euo pipefail
xcrun simctl list devices available -j | python3 -c '
import json, sys
data = json.load(sys.stdin)["devices"]
for runtime, devices in sorted(data.items(), reverse=True):
    if "iOS" not in runtime: continue
    for d in devices:
        if d["name"].startswith("iPhone"):
            print(d["udid"]); sys.exit(0)
sys.exit("Không tìm thấy iPhone Simulator")
'
