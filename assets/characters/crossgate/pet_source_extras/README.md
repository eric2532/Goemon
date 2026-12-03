# Extra original pet actions

This is the authoritative prepared archive for numeric source actions omitted
from the early hound bank. It is separate from the active companion bank.
`Before run` and `After run` are inspector labels, not verified client trigger
contracts. These assets are not bound to movement or combat controls.

Original action 2 is complete in all eight directions for `original:2820`,
`joy-ex:932`, `joy-ex:933`, `ex:1575`, `puk2:703` and `v3:1178`: 48 clips and
448 original frame records. The confirmed selection identity
`original:2820#pet-10005` shares its base archive without duplicated pictures.

Original `ch1:890` action 4 retains all eight source clips and their exact
600 ms clocks. Frames 2 and 3 of each direction are prepared (16 pictures).
Frames 0 and 1 remain unavailable: graphics 363455/363456, 363507/363508,
363559/363560, 363611/363612, 363663/363664, 363715/363716,
363767/363768 and 363819/363820 report
`The artwork key for this source has not been recovered yet`.
There are no substituted pictures or transparent placeholders for these gaps.

`motions.json` keeps the original key, source clip index, palette/flip flags,
duration, frame flags and per-frame time slots. A complete clip has `packed_row`
in `frames.bin`. A partial clip has `packed_row: null`; its `source_frame_slots`
point individually to readable pictures or an explicit unavailable slot.
All selected extra source frames carry flag 0, so their original cue lists are
empty. Storage density is not a verified original gameplay world scale.

Reproduce and verify with:

```sh
python3 tools/recover_crossgate_pet_extra_actions.py
python3 tools/recover_crossgate_pet_extra_actions.py --verify
```

The existing pet atlas writer and palette indexer preserve source pixels and
origins. Source and packed-file hashes are pinned in `motions.json`; the full
pixel/origin/timing/cue receipt is
`build/Other Files/Asset Toolkit/Blue Cross Gate Pets/source-extra-action-archive-recovery.json`.
The active bank, its normal/cast clocks, world scales and native capacity are
unchanged by this archive.
