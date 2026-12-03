"""Source/input preservation for the reviewed19-family branch-grid cache."""
import base64
import json
import os
import sys
import unittest
from pathlib import Path

from PIL import Image

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/"tools"))
import study_east_branch_alpha_grid as recipe


class BranchGridCache(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.path=Path(os.environ.get("EAST_BRANCH_GRID_CACHE",ROOT/"assets/maps/falan/east_region/native_trees/branch-grid-masks.json"))
        cls.data=json.loads(cls.path.read_text())

    def test_reviewed_png_import_and_graphic_binding(self):
        data=self.data
        self.assertEqual(data["reviewed_families"],list(recipe.REVIEWED_FAMILIES))
        self.assertEqual(len(data["records"]),19)
        self.assertEqual(data["preparer_sha256"],recipe.sha(Path(recipe.__file__)))
        for path,pin in data["source_manifests"].items():self.assertEqual(recipe.sha(ROOT/path),pin,path)
        for path,row in data["records"].items():
            source=ROOT/path.removeprefix("res://");imports=source.with_suffix(".png.import")
            self.assertEqual(recipe.sha(source),row["png_sha256"],path)
            self.assertEqual(recipe.sha(imports),row["import_sha256"],path)
            self.assertIn("mipmaps/generate=false",imports.read_text(),path)
            spec=json.loads((source.parent/"data.json").read_text())["graphics"][str(row["serial"])]
            self.assertEqual(row["graphic_rgba_sha256"],spec.get("source_rgba_sha256",spec.get("native_rgba_sha256")),path)
            with Image.open(source)as image:self.assertEqual(list(image.size),row["size"],path)

    def test_exact_mask_and_every_nonzero_source_pixel(self):
        for path,row in self.data["records"].items():
            alpha=Image.open(ROOT/path.removeprefix("res://")).convert("RGBA").getchannel("A");w,h=alpha.size
            expected={tuple(x)for x in recipe.keep_cells(alpha,w,h,16)+recipe.hypothetical_mip_keep(alpha,w,h)}
            bits=base64.b64decode(row["mask"]);columns=(w+7)//8
            self.assertEqual(len(bits),(row["full_grid_cells"]+7)//8,path)
            actual={(i%columns,i//columns)for i in range(row["full_grid_cells"])if bits[i//8]&(1<<(i%8))}
            self.assertEqual(actual,expected,path);self.assertEqual(len(actual),row["retained_cells"],path)
            for i,value in enumerate(alpha.getdata()):
                if value:self.assertIn(((i%w)//8,(i//w)//8),actual,(path,i))


if __name__=="__main__":unittest.main()
