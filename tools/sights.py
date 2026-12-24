"""Puts what `exportSights()` (tools/export.js) says about the looks of the attractions into data/<city>.json; the ways of the people stay.
Run: python tools/sights.py <city>, then `_b.gd -- sights <city>` (a copy of tools/build_models.gd)."""
import json, pathlib, sys
ROOT = pathlib.Path(__file__).resolve().parent.parent
LOOK = ("h", "jets", "flames", "spin", "move", "chariots", "fighters", "beacon", "sparks", "patch", "halos")
city = sys.argv[1]; f = ROOT / "data" / f"{city}.json"; D = json.loads(f.read_text("utf-8")); new = json.loads((ROOT / "tools/raw" / city / "sights.json").read_text("utf-8"))
park = new.pop("parking", None)          # the car park, if asked for: only its looks, the ramp and the lane stay
if park:
    t = next(t for t in D["transit"] if t["id"] == "parking"); assert all(abs(a - t[k]) < 0.01 for a, k in zip(park["at"], ("x", "z", "ry"))), "the car park stands somewhere else now: build the whole city"
    t["looks"], t["tall"] = park["looks"], park["tall"]; print(city, "parking")
    g = ROOT / "data" / f"{city}_streets.json"; E = json.loads(g.read_text("utf-8")); u = next(u for u in E["transit"] if u["id"] == "parking")      # tools/crossings.py keeps a copy there, and the game takes that one
    u["looks"], u["tall"] = park["looks"], park["tall"]; g.write_text(json.dumps(E, separators=(",", ":"), ensure_ascii=False), "utf-8", newline="\n")
hubs = new.pop("hubs", [])            # station and airport: nothing but models
for id, looks in new.items():
    for old, st in zip(D["sites"][id]["stages"], looks, strict=True):
        for k in LOOK:
            if k in st: old[k] = st[k]
            else: old.pop(k, None)
f.write_text(json.dumps(D, separators=(",", ":"), ensure_ascii=False), "utf-8", newline="\n")
print(city, *new, *hubs)
