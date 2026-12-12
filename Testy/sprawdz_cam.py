"""Inspect a KiCad Gerber X2 / Excellon bare-board package (Gerbonara 1.6)."""
import argparse
import hashlib
import json
import math
import tempfile
import zipfile
from collections import Counter
from pathlib import Path
from gerbonara import ExcellonFile, GerberFile, MM

def inspect(directory):
    job = json.loads(next(directory.glob("*.gbrjob")).read_text())
    spec = job["GeneralSpecs"]
    assert spec["LayerNumber"] == 6 and spec["BoardThickness"] == 1.6
    assert spec["Finish"] == "ENIG" and spec["ProjectId"]["Revision"] == "ALFA 0.2"
    assert abs(sum(v.get("Thickness", 0) for v in job["MaterialStackup"]) - 1.6) < 0.00001
    layers = {}
    gerbers = {p.name for p in directory.glob("*.gbr")}
    for entry in job["FilesAttributes"]:
        path = directory / entry["Path"]
        assert path.name in gerbers
        assert path.read_text().rstrip().endswith("M02*")
        layers[entry["FileFunction"]] = GerberFile.open(path)
    assert len(gerbers) == len(job["FilesAttributes"]) == len(layers) == 11
    copper = [layer for fn, layer in layers.items() if fn.startswith("Copper,")]
    assert len(copper) == 6 and all(layer.objects for layer in layers.values())
    profile = next(layer for fn, layer in layers.items() if fn.startswith("Profile"))
    # Arc rounding in the Gerber export is well below 1 micrometre.
    edges = [tuple(tuple(round(v, 3) for v in point) for point in (o.p1, o.p2)) for o in profile.objects]
    adjacent = {}
    for a,b in edges:
        adjacent.setdefault(a, []).append(b)
        adjacent.setdefault(b, []).append(a)
    assert len(edges) == 8 and all(len(neighbors) == 2 for neighbors in adjacent.values())
    seen = set()
    todo = [edges[0][0]]
    while todo:
        vertex = todo.pop()
        if vertex not in seen:
            seen.add(vertex)
            todo.extend(adjacent[vertex])
    assert len(seen) == len(adjacent)
    edge_y = min(y for x,y in seen)
    for layer in copper:
        assert layer.bounding_box(MM)[0][1] > edge_y + 1.0, "Copper in bevel"
    setbacks = []
    for side,number,first in [("Top",1,2),("Bot",6,1)]:
        layer = layers[f"Copper,L{number},{side}"]
        fingers = {}
        for o in layer.objects:
            attrs = o.attrs if isinstance(o.attrs,dict) else {}
            pin = attrs.get(".P",())
            if type(o).__name__ == "Flash" and pin and pin[0] == "CN1":
                fingers[int(pin[1])] = o
        assert sorted(fingers) == list(range(first,101,2))
        ordered = [fingers[i] for i in sorted(fingers)]
        assert all(abs(abs(a.x-b.x)-2.54) < 0.00001 for a,b in zip(ordered,ordered[1:]))
        boxes = [o.bounding_box(MM) for o in ordered]
        low_x = min(b[0][0] for b in boxes)
        high_x = max(b[1][0] for b in boxes)
        tip = min(b[0][1] for b in boxes)
        top = max(b[1][1] for b in boxes)
        setbacks.append(round(tip-edge_y,3))
        regions = [o for o in layers[f"SolderMask,{side}"].objects if type(o).__name__ == "Region" and o.polarity_dark]
        assert any(o.bounding_box(MM)[0][0] < low_x and o.bounding_box(MM)[1][0] > high_x and
                   o.bounding_box(MM)[0][1] < tip and o.bounding_box(MM)[1][1] > top and
                   len(set(x for x,y in o.outline)) == len(set(y for x,y in o.outline)) == 2
                   for o in regions), "Missing rectangular mask window"
    plated = ExcellonFile.open(next(directory.glob("*-PTH.drl")))
    unplated = ExcellonFile.open(next(directory.glob("*-NPTH.drl")))
    tools = Counter(round(o.aperture.diameter,3) for o in plated.objects)
    assert tools == {0.3:47,0.35:12,0.381:353,0.4:11,0.8:2,1.0:6}
    assert not unplated.objects
    return {"revision":"ALFA 0.2","layers":6,"thickness_mm":1.6,"finish":"ENIG","gerbers":len(layers),
            "outline_mm":[round(max(p[0] for p in seen)-min(p[0] for p in seen),3),
                          round(max(p[1] for p in seen)-edge_y,3)],
            "closed_outline_tolerance_mm":0.001,"fingers_per_side":50,"pitch_mm":2.54,
            "setback_mm_top_bottom":setbacks,"PTH":len(plated.objects),"NPTH":0,"drill_tools_mm":tools}

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive",type=Path)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as work, zipfile.ZipFile(args.archive) as z:
        assert z.testzip() is None
        for member in z.namelist():
            assert Path(member).name == member
        z.extractall(work)
        result = inspect(Path(work))
    result["archive_sha256"] = hashlib.sha256(args.archive.read_bytes()).hexdigest()
    print(json.dumps(result,indent=2))
