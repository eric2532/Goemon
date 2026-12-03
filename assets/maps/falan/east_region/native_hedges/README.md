# Source-native trimmed hedges

The source census identifies1426placements of10465/10467/10468on ten existing
East-region map owners. The original Minokia composition has two continuous
hedge walls, not a row of potted ferns. The runtime owner is
`scripts/forest/forest_east_native_hedges.gd`; source enrollment is original-map
group34. Navigation, NPCs, encounters and routes remain under their existing
owners. Other maps and East Gate Survival are excluded from this visual hook.

The authoritative preparation is `tools/prepare_east_native_hedges.gd`.
It reuses the960individual leaf quads from the existing editable
`assets/blender/environments/wind_meadow/leafy_shrub.blend` through its unchanged
export. Leaf centers are redistributed through a trimmed3Dcrown while retaining
separate leaf geometry; there is no solid green box or single billboard.
The original native leaf palette controls its instance-owned material.
Original bitmaps are preserved exactly in the native-reference PNGs.

The soil and three-dimensional masonry courses reuse
`forest_falan_street_details.gd`'s10453geometry, fitted to the original hedge
cell. Pale body/coping materials match this source family's masonry instead
of copying the red low-bed paint. Each prepared resource has four surfaces and
2572triangles. The2.2x3.01m base,2.7m crown height, leaf distribution and unseen
sides are reconstruction inferences, not measured original3Ddimensions.

```sh
python3 tools/prepare_east_native_hedges.py
GOEMON_WAIT_FOR_SCRIPT_SLOT=1 '/Users/eric/Desktop/Play Goemon.command' --headless --script res://tools/prepare_east_native_hedges.gd
GOEMON_WAIT_FOR_SCRIPT_SLOT=1 '/Users/eric/Desktop/Play Goemon.command' --headless --script res://tools/prepare_east_native_hedges.gd -- --check
python3 tools/prepare_east_hedge_review_sites.py
```

Do not edit generated `.res` resources or the shared shrub master for this fit.
The cached runtime loader checks native origins/RGBA and all preparation hashes.
The original source anchor and identity basis remain unchanged, and enrollment
skips the old extra generic shrubs on hedge ends.

Evidence belongs under
`build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/`.
The dedicated Minokia review retains six matched reachable eyes and both
adjacent roads. The regional review uses the frozen route ledger and records
the same deterministic run seed90824before/after, including generated links.
Framing/physics checks do not establish rendered visibility or whole-map
quality; foliage- and building-obscured frames stay unaccepted.

The other original hedge variants10466/10469/10470/10471are now active through
group35; see `variants/README.md` and the Remaining Variants publication. The
complete seven-type family has2688placements/11maps. Whole-map quality, source
join/material refinements, obscured review views and dense-forest foreground
performance remain separate unfinished requirements.
