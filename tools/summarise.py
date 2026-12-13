#!/usr/bin/env python3
"""Summarise qw deaths from the crawl logfile. Usage: summarise.py [MIN_SEED] [MAX_SEED]"""
import sys, re, collections

import os
LOG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "work", "crawl", "crawl-ref", "source", "saves", "logfile-seeded")
lo = int(sys.argv[1]) if len(sys.argv) > 1 else 0
hi = int(sys.argv[2]) if len(sys.argv) > 2 else 10**9

def parse(line):
    line = line.strip().replace("::", "\x00")
    d = {}
    for kv in line.split(":"):
        if "=" in kv:
            k, v = kv.split("=", 1)
            d[k] = v.replace("\x00", ":")
    return d

rows = []
for line in open(LOG):
    d = parse(line)
    m = re.match(r"qw(\d+)$", d.get("name", ""))
    if not m or not (lo <= int(m.group(1)) <= hi):
        continue
    rows.append(d)

# keep the latest record per seed
latest = {}
for d in rows:
    latest[d["name"]] = d

print(f"{'game':8} {'XL':>3} {'place':10} {'turns':>6}  killer")
for name, d in sorted(latest.items(), key=lambda kv: int(kv[0][2:])):
    killer = d.get("killer") or d.get("ktyp", "")
    print(f"{name:8} {d.get('xl',''):>3} {d.get('place',''):10} {d.get('turn',''):>6}  {killer}")

xls = [int(d["xl"]) for d in latest.values()]
depths = collections.Counter(d.get("place", "").split(":")[0] for d in latest.values())
if xls:
    xls.sort()
    print(f"\n{len(xls)} games. Median XL {xls[len(xls)//2]}, max XL {xls[-1]}. Branches died in: {dict(depths)}")
