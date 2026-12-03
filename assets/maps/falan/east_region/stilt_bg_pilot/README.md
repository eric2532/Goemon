# Minokia exact gold backgrounds

`gold-family.json` and the two retained/inferred-water atlases are active in
Explore map43500 through `scripts/forest/forest_east_stilt_backgrounds.gd`.
Four original gold cottages at(108,101),(125,124),(68,143),(49,189)share exactly
the same45relative source BGtuple/graphic/RGBAcontracts.42tuples per house
contain structure and are replaced; the three unchanged water tuples stay with
the existing floor owner. The southern fourth remains disconnected. No new
route, actor, Native data or collision ownership is introduced.

`tools/prepare_east_stilt_bg_pilot.py` is authoritative. Its editable
`mask-source.json` records observed body/stair/piling contours and separate
lantern contours. The gold-only blue-water criterion is confined to those
contours. Every original map/walk/PGbyte and master image is unchanged, as are
every RGBbyte in the derivative and five explicit water/reflection probes
(1,653opaque pixels per repeated source drawing). The pilot `data.json` and
private fixture remain as historical preparation evidence; runtime ownership
uses `gold-family.json`. Run the preparer with `--check` to verify all products.

`gold-water-atlas-0.png` is separately labeled inferred continuation sampled
from the nearest original5000..5008water at each placement. It has paint only
inside removed structural alpha and the sampled native tile's opaque water.
Original retained water is rendered above it unchanged. It does not repair the
preexisting green rectangular gaps elsewhere in the village water layout.

These BGrecords are legacy non-CUT3m floor tiles, not Elsa's CUTparallelograms.
The production owner skips only its168validated original tuples and batches
their original immutable CPU floor arrays with remapped derivative UVs. It
never reads or filters an uploaded ground batch. The two new meshes contain
336triangles each and two shared materials; original geometry and support stay
unchanged. Four gold PG1anchors use one cached complete cottage mesh.

`forest_east_stilt_camera.gd` independently refines only the exact17tuple east
fence run x114/y95..111. Its camera-ignore upper body starts at the measured
highest visible fence plus0.03m; the complete original8.5m player barrier union
is retained. Other fence proxies remain unchanged. The isolated three stair
cells x104/y102..104 remain disconnected and are never used for reachable proof.

Evidence and active-source hashes are under the Stilt Compounds toolkit
`gold-publication-2026-12-02.json`. Canonical90/2explicitly retains two original
normal-view camera limitations; all source/Native/collision/travel checks pass,
and each town-adjacent house has a clear reachable second angle. The village
water, stretched fences, other cottage drawings and whole-map acceptance remain
unfinished. Blue and other colours require their own native alpha review; the
gold colour criterion must never be applied to a blue roof.
