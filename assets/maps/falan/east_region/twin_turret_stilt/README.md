# Minokia twin-turret cottage

`tools/prepare_east_twin_turret_stilt.py` prepares only original43500/1233285
at(67,115), using the existing source audit. The incomplete southern(37,186)
copy keeps its original owner. Original images, PG1/raw/walk, actors and travel
are preserved; the original door is(68,118)→43540.

`forest_east_twin_turret_stilt.gd` reuses the red cottage's main body, roof,
stairs, supports and crest at native pixel offset(-64,-96), omitting its roof
wing. Eight closed source-specific modules form the two stacked dark flower
turrets. Both floors attach to the75pixel house loft; the exact hidden supports,
rear finish and crown depth are inferred from the single native view. One owner
height conversion and one cached immutable model use the existing renderer.

The new roof UVs use continuous planar coordinates through the crown/cap.
Source paint faces are selected in the native camera frame. Keep the complete
source RGBA: a color-threshold roof mask discarded dark petal/carved pixels and
was rejected. The earlier angular crown UVs created radial fans and were also
rejected. These changes are scoped to this cottage, without modifying accepted
red/green meshes or the shared primitive builders.

`forest_east_twin_turret_backgrounds.gd` owns exactly53changed BG tuples and97
audited closed water cells, disjoint from the other four cottage owners. It
uses their existing CPU floor builder; original floor vertices/UVs and RGB stay
exact. Only structural alpha is removed from the listed BG pieces. Hidden water
uses nearby original water pixels; no path or source tuple is invented.

Focused source/studio and actual-map fixtures are `east_twin_turret_source_review`,
`east_twin_turret_baseline`, and `east_twin_turret_canonical_review` under
`tests/forest-shrine/`. Evidence is under
`build/Other Files/Asset Toolkit/East Gate Region/Stilt Compounds/Twin Turret/`.
The baseline uses two original reachable roads74.875degrees apart and checks the
normal64,123→72,123crossing plus original door entry and return.

This is a bounded geometry repair, not whole-village acceptance. Roof material
transitions, shallow crest/hanging details, rear paint and the other cottage
forms and surroundings still need refinement. Do not substitute technical
checks or this short static review for foreground forest performance evidence.
