"""Read-only source-pinned study of transparent8px East branch grid cells.

This does not alter a PNG, imported mesh, runtime owner or material. Candidate
cell lists preserve the original grid coordinates; runtime/mip/render proof is
still required before using them in a live mesh.
"""
import base64
import argparse
import hashlib
import json
import math
import struct
import zlib
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "build/Other Files/Asset Toolkit/East Gate Region/Runtime Audit/Source100 Missing13/Tree Whole Canopy Candidate/Rounded Leaf Material Candidate/Transparent Branch Grid Study"
REVIEWED_FAMILIES = (10063,10064,10072,10074,10085,10086,10087,10088,10089,10090,10091,10093,10094,11692,11693,11694,12172,12173,12174)
PRODUCTION_RULE = "pad16_and_hypothetical_mips_union"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def keep_cells(alpha, width, height, padding, threshold=1):
    cells = []
    for y in range(0, height, 8):
        for x in range(0, width, 8):
            box = (max(0, x-padding), max(0, y-padding),
                   min(width, x+9+padding), min(height, y+9+padding))
            if alpha.crop(box).getextrema()[1] >= threshold:
                cells.append([x//8, y//8])
    return cells


def hypothetical_mip_keep(alpha, width, height):
    """Conservative BOX-mip reference, not a claim about absent imported mips.

    Keep all nonzero level0alpha and any cell touching a >=126/255sample at
    any hypothetical mip (two-texel guard). The shader cutout is.5;126includes
    a rounding margin. Actual imported mips must be inspected before activation.
    """
    levels = []
    size = alpha.size
    while size != (1, 1):
        size = (max(1, size[0]//2), max(1, size[1]//2))
        levels.append(alpha.resize(size, Image.Resampling.BOX))
    retained = {tuple(cell) for cell in keep_cells(alpha, width, height, 2)}
    for y in range(0, height, 8):
        for x in range(0, width, 8):
            for level in levels:
                sx, sy = level.width/width, level.height/height
                box = (max(0, math.floor(x*sx)-2), max(0, math.floor(y*sy)-2),
                       min(level.width, math.ceil(min(x+8, width)*sx)+3),
                       min(level.height, math.ceil(min(y+8, height)*sy)+3))
                if level.crop(box).getextrema()[1] >= 126:
                    retained.add((x//8, y//8))
                    break
    return [list(cell) for cell in sorted(retained, key=lambda cell:(cell[1],cell[0]))]


def production_cache(records, pins):
    result = {}
    for serial in REVIEWED_FAMILIES:
        record = records[str(serial)]
        assert not record["import_mipmap_generate"]
        columns = math.ceil(record["size"][0]/8)
        bits = bytearray(math.ceil(record["full_grid_cells"]/8))
        for x,y in record["candidate_cells"][PRODUCTION_RULE]:
            index=y*columns+x;bits[index//8] |= 1 << (index%8)
        result["res://"+record["source"]] = {
            key:record[key] for key in ("png_sha256","import_sha256","graphic_rgba_sha256","size","full_grid_cells")
        }
        result["res://"+record["source"]].update({"serial":serial,"columns":columns,"retained_cells":record["retained_counts"][PRODUCTION_RULE],"mask":base64.b64encode(bits).decode()})
    return {"schema":1,"cell_pixels":8,"vertices_per_cell":12,"policy":PRODUCTION_RULE,"reviewed_families":list(REVIEWED_FAMILIES),"records":result,"source_manifests":{key:value for key,value in pins.items()if key.endswith("/data.json")},"preparer":"tools/study_east_branch_alpha_grid.py","preparer_sha256":sha(Path(__file__)),"scope":"Only the19source families reviewed in the full965tree/240native-enemy TreeSea scene. Surviving grid attributes, original paint/materials and visible geometry unchanged. Original PNG/import pins require offline preservation checks. No frame-time/smoothness claim."}


def main():
    parser=argparse.ArgumentParser();parser.add_argument("--prepare-cache",type=Path);args=parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    records = {}
    pins = {}
    for name in ("forest_east_tree_families.gd", "forest_east_region_art.gd", "forest_coastal_mesh.gd", "forest_painterly_surface.gdshader", "forest_east_nature.gd", "forest_east_native_trees.gd"):
        source = ROOT / "scripts/forest" / name
        pins[str(source.relative_to(ROOT))] = sha(source)
    for folder in ("native_trees", "nature"):
        manifest = ROOT / "assets/maps/falan/east_region" / folder / "data.json"
        pins[str(manifest.relative_to(ROOT))] = sha(manifest)
        for serial, spec in json.loads(manifest.read_text())["graphics"].items():
            if "branches" not in spec:
                continue
            path = ROOT / spec["texture_root"].removeprefix("res://") / f'{spec["graphic_id"]}-branches.png'
            alpha = Image.open(path).convert("RGBA").getchannel("A")
            w, h = alpha.size
            total = math.ceil(w/8)*math.ceil(h/8)
            rules = {f"nonzero_pad{pad}": keep_cells(alpha,w,h,pad) for pad in (0,1,2,4,8,16)}
            rules["hypothetical_box_mips_pad2"] = hypothetical_mip_keep(alpha,w,h)
            union = {tuple(cell) for cell in rules["nonzero_pad16"]+rules["hypothetical_box_mips_pad2"]}
            rules["pad16_and_hypothetical_mips_union"] = [list(cell) for cell in sorted(union,key=lambda cell:(cell[1],cell[0]))]
            imports = path.with_suffix(".png.import")
            import_text = imports.read_text() if imports.exists() else ""
            records[serial] = {
                "owner":folder,"kind":spec["kind"],"source":str(path.relative_to(ROOT)),
                "png_sha256":sha(path),"import_sha256":sha(imports) if imports.exists() else None,
                "graphic_rgba_sha256":spec.get("source_rgba_sha256",spec.get("native_rgba_sha256")),
                "import_mipmap_generate":'mipmaps/generate=true' in import_text,
                "size":[w,h],"full_grid_cells":total,"full_grid_triangles":total*4,
                "nonzero_alpha_pixels":sum(v>0 for v in alpha.getdata()),
                "candidate_cells":rules,
                "retained_counts":{key:len(value) for key,value in rules.items()},
                "inferred":"Only entirely transparent source-grid cells are candidates for omission. Retained vertices/UVs/grid positions and all rods/projected rod paint stay exact. Padding/mip policies require actual imported texture and reachable-angle validation."
            }
    catalog = ROOT / "assets/maps/original_crossgate/east/catalog.json"
    pins[str(catalog.relative_to(ROOT))] = sha(catalog)
    row = json.loads(catalog.read_text())["maps"]["BlueCrossgate/map/0/11032.dat"]
    selected = row["reference_variant_raw"] if row.get("active_layout_variant")=="pinned-reference" else row.get("restored_raw",row["raw"])
    raw = zlib.decompress(base64.b64decode(selected));w,h=struct.unpack_from("<II",raw,12);n=w*h
    counts = {}
    for serial in struct.unpack_from(f"<{n}H",raw,20+n*2):
        serial = str(row.get("graphic_aliases",{}).get(str(serial),serial))
        if serial in records:
            counts[serial]=counts.get(serial,0)+1
    totals={"trees":sum(counts.values()),"full_grid_triangles":sum(count*records[serial]["full_grid_triangles"] for serial,count in counts.items())}
    totals["retained_triangles"]={key:sum(count*records[serial]["retained_counts"][key]*4 for serial,count in counts.items()) for key in next(iter(records.values()))["candidate_cells"]}
    output={"scope":"CPU-only transparent-grid study; no runtime/art/count changes, draw ownership or frame-time conclusion. Shader uses linear/mipmap/anisotropic sampler and alpha_cutout.5; import flags are reported, not silently changed. Hypothetical BOX mips are a study, not a verified reproduction of Godot mip generation.","source_hashes":pins,"fine_grid_cell_pixels":8,"triangles_per_cell":4,"records":records,"treesea_active_counts":counts,"treesea":totals}
    (OUT/"study.json").write_text(json.dumps(output,ensure_ascii=False,indent=2)+"\n")
    if args.prepare_cache:
        args.prepare_cache.parent.mkdir(parents=True,exist_ok=True)
        args.prepare_cache.write_text(json.dumps(production_cache(records,pins),ensure_ascii=False,indent=2)+"\n")
    print(json.dumps({"families":len(records),"imported_mip_families":sum(r["import_mipmap_generate"] for r in records.values()),"treesea":totals},indent=2))


if __name__ == "__main__":
    main()
