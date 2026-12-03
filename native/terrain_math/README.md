# Goemon terrain math

A small dependency-free Godot 4.6 GDExtension for sampled terrain corridors and wall contacts. It preserves the sampled GDScript math: float32 Vector2/Vector3 operations, double triangle interpolation and tolerances, covered terrain, eight disk offsets, trees, map bounds, five road offsets, and original wall contact checks. It does not handle custom rampart pieces; the caller must use the GDScript fallback for those.

The extension exposes `GoemonTerrainMath : RefCounted`:

- `configure_field(width, spacing, heights: PackedFloat32Array, covered: PackedByteArray)`
- `set_domain(origin, minimum: Vector2, maximum: Vector2, rect_bounds: bool)`
- `set_obstacles(trees: PackedVector2Array, roads: PackedVector2Array, walls: PackedVector3Array)`
- `sample(from: Vector3, to: Vector3, radius, spacing, horizontal: bool, on_road: bool) -> PackedVector3Array`
- `walls_clear(points: PackedVector3Array, radius) -> bool`
- `probe(points: PackedVector3Array, radii: PackedFloat64Array) -> PackedFloat64Array`

`probe` returns interleaved full precision ground heights and point-clearance flags.
Corpse presentation uses one batch per rendered frame, with the same disk, tree,
building and exclusive map-edge checks as GDScript. Authored ramparts and custom
terrain retain their original sampler. Unequal arrays return an empty result;
invalid points/radii return a NaN height and a false clearance flag.

Trees are world-space X/Z centers. Roads are integer grid cells represented by Vector2. Walls are alternating first/last Vector3 corners with first.y at the foundation height. `sample` excludes the starting point, includes the destination, returns at least one point for a valid zero-length path, and returns an empty array for an unsupported corridor. Walls remain a separate live check.

The default domain retains the original `+240` coordinate offset and inclusive `[-243,237]` clearance limits. `set_domain` supports scaled Blood Gulch fields without translating query points. With `rect_bounds=true`, clearance matches `Rect2.grow(-radius).has_point`, including float32 rounding and the exclusive upper edge. Exact Kai and Blood Gulch scripts can use the native sampler; custom terrain subclasses or authored rampart pieces retain GDScript sampling.

## Build

On macOS with the Xcode Command Line Tools installed, run `./build.sh`. The script compiles an ad-hoc signed universal arm64/x86_64 dylib at `bin/libgoemon_terrain_math.macos.universal.dylib`, with `-O3 -ffp-contract=off -fno-fast-math`. The extension uses the C ABI header dumped by Godot 4.6.1; it needs neither godot-cpp nor a third-party download. Standard float32 Godot builds on 64-bit macOS are supported. The library selectors require Godot’s `single` feature, so double-precision builds use the script fallback. See the [Godot GDExtension feature selector documentation](https://docs.godotengine.org/en/stable/engine_details/engine_api/gdextension/gdextension_file.html).

Godot discovers `terrain_math.gdextension` on editor import. Before import, the caller can explicitly run `GDExtensionManager.load_extension("res://native/terrain_math/terrain_math.gdextension")` and then `ClassDB.instantiate("GoemonTerrainMath")`. Keep the GDScript fallback when the class is unavailable or the platform is not macOS.

## Headless smoke checks

Standalone C++ regressions live in `crowd/*_test.cpp`. Compile each with the
non-test `crowd/*.cpp` sources, C++17, pthreads, `-ffp-contract=off` and
`-fno-fast-math`, with assertions enabled. Dark Lumina 3 includes its saved kit
from `tests/forest-shrine/reference/finale_kit.h`; no generated build-folder
header or extra include path is required. This fixture is excluded from game
exports with the rest of `tests/`.

Enemy and ally navigation retain separate blockers while reusing one immutable
air-collision mesh/index when field data, bounds, layers and physical faces/owners
match exactly. Standalone terrain copies retain their old geometry on revision.
Buffers reserve the same triangle stream and BVH capacity, including wall growth;
no geometry or contact samples are removed. `crowd/air_sharing_test.cpp` checks
sharing, copy isolation, clipped flat bounds, exact contacts and bounded capacity.

Waypoint certificates use exact root/goal/radius/layer inputs and are invalidated
by navigation configuration. The nearest-first goal connector preserves the
original strict-distance and row-order selection. `crowd/navigation_cache_test.cpp`
compares it with the uncached selector, including blocked repeats and map changes.

Long target-reachability queries use those same topology components and exact
local entry/exit checks before trying the direct corridor. Short queries retain
the direct check first, and a failed component proof still tries the exact direct
path. This preserves narrow paths that the coarse grid cannot represent.
`crowd/navigation_cache_test.cpp` compares both orders across terrain revisions,
obstacles, support layers, slopes, stairs and body sizes; its moving-root check
also measures avoided terrain samples.

Covered terrain corridor certificates include ordinary army bodies when their
radius plus the next .7 m sample fits inside two grid cells, with a rounding
margin. This reuses the existing neighbourhood bounds; terrain/obstacle contact
rules stay exact. The navigation cache regression compares normal/large spacing
and larger radii with uncached segments and checks reduced height-sample work.

Random map arrivals use `GoemonCrowdRuntime.can_reach(from, goal, radius)` to
query the army's existing terrain connectivity. It joins pending simulation
before reading the shared navigation data. Spawn clearance still checks scenery,
body spacing and player/worker distance. Closed castles admit arrivals through
reachable exterior approaches without pretending their gates are already open.
`tests/forest-shrine/random_enemy_spawn_test.gd` covers this binding and the
rendered assault; `crowd/navigation_cache_test.cpp` covers uphill progress and
immediate steps at narrow ramp shoulders.

Player and borrowed-skill candidate queries use
`GoemonCrowdRuntime.ordered_enemy_candidates(bounds, actors, source, extras)`.
It joins pending simulation, queries the existing native spatial grid, rejects
freed/queued owned proxies and projects candidates into the caller's current
source order. It retains no scene objects or cached query/order state. Exact
contacts, cover, hit history and damage remain in the existing combat owner.
Unknown/custom populations keep the script's conservative source-list path.
`army_candidate_marshalling_test.gd` checks this transfer, and
`army_rigid_sweep_test.gd` compares the rigid-proxy fast path against the original
prepared contact solver, including exact hit times and points.

Normal Cross Gate player melee marks `Hit.joint_attack` at the GDScript boundary;
native normal escort/bear delivery supplies the internal `joint_pet` flag.
The existing hit owner groups these on each victim for a fixed 0.35 seconds,
requires the player and counts at most ten distinct sources. After defenses,
total damage is the accumulated normal damage times `1 + 0.1 * participants`;
the current hit settles only the unpaid difference. Skills, counters and
projectiles do not join. DAMAGE events optionally carry `joint_count` and
`joint_total` for the existing presentation owner. State is fixed per unit,
expires on the shared simulation clock and resets on unit reuse; no target
selection or extra simulation owner is involved. `crowd/joint_attack_test.cpp`
covers order, expiry, defense, exclusions, native pet delivery and lethal reuse.

From the project root:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://native/terrain_math/smoke.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --script res://native/terrain_math/numeric_smoke.gd
```

The first verifies method registration, zero-length/flat samples, trees, roads, and wall decisions. The second compares every Vector3 component for 1,000 seeded sampled paths on a triangulated field against the GDScript arithmetic, using horizontal and full 3D sampling. These are math checks, not graphics or gameplay performance benchmarks.


Falken's `falken_boss` kit flag extends the existing native ward/cast owner.
`crowd/falken_spells_test.cpp` verifies the recovered conditional spell set,
matching-channel reflection, confirmed life-drain healing, half-HP recovery,
Holy Shield, exactly one death success per ten shuffled attempts and both
summon families. The original AI/tech evidence is pinned in
`assets/references/falken/original.json`. The source cast weights are adapted to
compact bags; real-time cadence remains fitted. Keep `ruby_spells_test.cpp`
passing when changing shared ward/cast behavior, and check the rendered full
tower through Play Goemon using `tests/forest-shrine/falken_route_test.gd`.

## Windows x64

`CROSS_GATE_WINDOWS_CXX=/path/to/llvm-mingw/bin/x86_64-w64-mingw32-clang++ ./build.sh --windows`
compiles the same native army/terrain owner into
`bin/goemon_terrain_math.windows.x86_64.dll`. The static C++ runtime keeps compiler
DLLs out of the delivery; Windows 10/11 supplies the Universal CRT. The Windows
export preset uses this library rather than selecting another army backend.
