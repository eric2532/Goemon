# Remaining native hedge variants

Original graphics10466/10469/10470/10471have1262placements across ten frozen
regional source maps. Together with the first three variants, the seven-ID
family has2688placements across eleven maps. The earlier11-map statement for
these four alone was a counting error; the source table itself was correct.

The authoritative preparation is `tools/prepare_east_hedge_variants.gd`, using
the existing complete `../10467.res` model. It rotates10466into its source
X-oriented run, keeps10470's Z-oriented volume, and fits10469/10471into compact
corner frames within the source cell. Corner depth/centers and unseen faces are
explicit reconstruction inferences. Original native PNGs/origins, source
anchors, source cells and collision are preserved.

All four retain960individual leaf quads,2572triangles and four separate soil,
masonry, coping and foliage surfaces. Their own native leaf palette is applied
through a duplicated material. The three accepted resources in the parent
folder are never overwritten; preparation checks their byte hashes before and
after. Do not edit generated `.res` files or duplicate the editable shrub master.

```sh
python3 tools/prepare_east_hedge_variants.py
GOEMON_WAIT_FOR_SCRIPT_SLOT=1 '/Users/eric/Desktop/Play Goemon.command' --headless --script res://tools/prepare_east_hedge_variants.gd
GOEMON_WAIT_FOR_SCRIPT_SLOT=1 '/Users/eric/Desktop/Play Goemon.command' --headless --script res://tools/prepare_east_hedge_variants.gd -- --check
python3 tools/prepare_east_hedge_variant_review_sites.py
```

Runtime enrollment belongs to original-map group35and
`scripts/forest/forest_east_hedge_variants.gd`. The loader validates native
identity/origin and preparation hashes once per selected resource; repeated
placements share immutable meshes/materials. Other source owners and Survival
are outside this visual hook.

Matched direct-map evidence, source census and preservation checks live under
`build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Tall Hedges/Remaining Variants/`.
The existing regional review pins seed90824, retains original camera/collision
behavior, checks every original placement and normal local crossings, and
records visibility limits separately from technical passes. It does not
establish whole-map quality or dense-forest foreground performance.
