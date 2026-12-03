# Original low brick planters

These are unchanged reusable Falan masters for original graphics10427,10452
and10453. The authoritative geometry/material owner remains
`scripts/forest/forest_falan_street_details.gd`, with measured source frames in
`assets/maps/falan/city_street_surfaces.gd`. Each saved resource combines its
two existing brick/soil surfaces and its existing volumetric shrub surface;
all original mesh arrays are preserved byte for byte. Do not edit generated
`.res` files or create a second editable master here.

Run through the development launcher:

```sh
GOEMON_WAIT_FOR_SCRIPT_SLOT=1 '/Users/eric/Desktop/Play Goemon.command' --headless --script res://tools/prepare_east_minokia_planters.gd
GOEMON_WAIT_FOR_SCRIPT_SLOT=1 '/Users/eric/Desktop/Play Goemon.command' --headless --script res://tools/prepare_east_minokia_planters.gd -- --check
```

The runtime owner `scripts/forest/forest_east_minokia_planters.gd` caches each
saved immutable resource once, checks native RGBA/origin and its source-input
hashes, and keeps the original identity basis/source anchor. Enrollment belongs
to `forest_original_maps.gd`; the wrapper's explicit source list is the frozen
regional census, not an invitation to change other source owners or Survival.
The generic extra shrub must be skipped when a complete master is enrolled.

The frozen census and matched direct-map reviews are under
`build/Other Files/Asset Toolkit/Waterfront Screenshot Defects 2026-12-03/Minokia Garden Source/`.
It contains940placements on22original-map owners, including72low Minokia beds.
Tall hedges10465/10467/10468 are a different source family and remain unfinished.
Source33298 and45014 require separate entry-context review; enrollment or a
mesh count does not prove a reachable view or whole-map quality.

`east_minokia_planters_canonical.gd` replays six exact before cameras and both
adjacent original roads. `east_reused_planters_region_review.gd -- --canonical`
replays each recorded regional pair and checks every source anchor, Native
navigation, obstacles, links and NPC identity. Invisible original navigation
barriers are recorded separately in its sightline diagnostic; the normal game
camera and player collisions are unchanged. Actual images require visual review.
