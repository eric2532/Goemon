# Original hound cast and guard supplement

This additive bank contains the original Blue Cross Gate action 6 (cast) and
9 (guard) for the existing 21 hound source keys, in all eight directions.
The original `hounds/` bank remains intact. `motions.json` also retains each
hound's original clip metadata for idle, walking, running, attacks, hurt and
defeat. The shared composer uses that metadata without replacing the existing
hound variant records.

There are 336 directional clips, 3,712 frame references and six indexed atlas
pages. Native frame offsets, durations, colors and source release flags are
preserved. Transparent pixels use the indexed packer's transparent palette
entry; hidden RGB under zero alpha does not affect the rendered artwork.
The original cast metadata includes silent `10000` release markers as well as
sound-bearing release markers. Preserve them when rebuilding; treating sound
markers alone as contacts would lose original release timing.

The existing hound pixel density is `0.0375`; that is a rendering convention,
not verified original world-size evidence. World scale remains under the
shared pet dimension owner. No combat statistics, reach or source files change.
Original idle, walking, running, hurt and defeat clips contain no audio cues;
this supplement adds no invented cries.

Rebuild from Sonic:

```sh
python3 tools/recover_crossgate_hound_actions.py
python3 tools/recover_crossgate_hound_actions.py --verify
```

The verifier compares every distinct cast/guard frame against the preserved
original client pixels and anchors, plus all clip timing and audio metadata.
Composition is a separate step owned by `recover_crossgate_mantises.compose`.
It appends these palettes/pages and publishes `supplementary_clips`, cast and
guard tables through the existing shared runtime bank.
