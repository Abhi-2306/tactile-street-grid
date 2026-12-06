"""Print the UDID of an available iPhone simulator on the newest installed iOS runtime.

Prefers the plainest model name (e.g. "iPhone 16" over "iPhone 16 Pro Max").
Output: "<udid>\t<name>\t<runtime>".
"""
import json
import subprocess
import sys

raw = subprocess.run(
    ["xcrun", "simctl", "list", "devices", "available", "-j"],
    capture_output=True, text=True, check=True,
).stdout
devices = json.loads(raw)["devices"]


def runtime_version(runtime_id):
    tail = runtime_id.rsplit(".", 1)[-1]  # e.g. iOS-18-2
    if not tail.startswith("iOS-"):
        return None
    return tuple(int(part) for part in tail[4:].split("-") if part.isdigit())


candidates = []
for runtime_id, entries in devices.items():
    version = runtime_version(runtime_id)
    if version is None:
        continue
    for device in entries:
        if device.get("isAvailable", True) and device["name"].startswith("iPhone"):
            candidates.append((version, device["name"], device["udid"], runtime_id))

if not candidates:
    sys.exit("No available iPhone simulator found")

newest = max(c[0] for c in candidates)
pool = [c for c in candidates if c[0] == newest]
pool.sort(key=lambda c: (len(c[1]), c[1]))
version, name, udid, runtime_id = pool[0]
print(f"{udid}\t{name}\t{runtime_id}")
