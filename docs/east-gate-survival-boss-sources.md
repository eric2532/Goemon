# East Gate Survival boss provenance — 2026-11-30

Survival currently contains 261 playable encounter formations derived from
Explore's prepared encounter data. This is **not a verified complete BlueCG
server boss roster**. Four copies of the opening boss spawn per encounter;
required later phases and escorts stay with their original encounter. Identical
formation listings are deduplicated before sorting. A second pass compares the
prepared combat bank, floor, boss phases, escorts and themed reinforcements.
On 2026-12-03 this removed 18 equivalent fights whose source IDs differed.
Distinct encounters using the same character at different levels retain their
identity.

The order uses the original **opening boss level**, ascending, with a stable
encounter-ID tie break. It does not use a later phase's maximum level. For
example, 帕魯凱斯的亡靈 enters at level 80 and retains its level-90 second phase.
The HUD shows the opening boss level. Ten explicitly invented `Goemon 新遭遇`
dungeon guards have been excluded from this ladder; Explore keeps them.

## What was actually found

- The preserved `Magic Power/data/crossgate/source-manifest.json` verifies 4,908
  original BlueCG client resources against `BlueCrossgate_Codex.rar`, SHA-256
  `22860829114aad135bfc98ce5d2eeba88e00b1cf95b8b43b08e154bd301ff93b`.
  This is artwork/map/client provenance. The manifest contains no `enemy.txt`,
  `enemybase.txt`, `group.txt` or encounter tables. The recovered client Lua also
  does not provide a complete boss encounter table.
- Explore's server reference is the separate community CGMSV repository
  [linv2/Crossgate_Docker](https://github.com/linv2/Crossgate_Docker), pinned at
  `dd8690ed3df11e4eb5a038a54079a8f40d8e93b3`. Its tables are not authenticated
  BlueCG server source. See `docs/cave-monster-progression.md` for the existing
  source-level versus action-game HP/damage adaptation.
- [BlueCG's portal](https://www.bluecg.net/portal.php) links a player-maintained
  [quest guide](https://guide.bluecg.net/blue-cg/452863). The public client
  [download page](https://www.bluecg.net/new/BlueCG_Launcher.html) supplies client
  resources; no verified BlueCG server encounter source was found in the local
  projects or public sources inspected for this change.

## Published guide evidence

`python3 tools/audit_bluecg_boss_sources.py` caches the quest index and visits
its boss-marked quests plus boss-gated jobs. It records source URLs, HTML hashes
and name/level/count facts from formation tables. The parser self-check is
`python3 tools/audit_bluecg_boss_sources.py --self-test`.

The current audit visits 179 quest pages and extracts 403 formation tables.
One page (`454194`, 灰熊厲害) returns no usable guide tables. Five table leads
have no documented level. These are **table observations**, not 403 unique
bosses: phases, escorts, repeat fights, alternate listings, HTML rowspans and
missing levels require encounter-specific review. Quests omitted or not marked
in that index are outside this audit. Missing values are never guessed.

Useful confirmations include
[野狼船長, level 20](https://guide.bluecg.net/blue-cg/453484),
[歐茲 brothers, levels 25 and 40](https://guide.bluecg.net/blue-cg/453468), and
[帕魯凱斯, levels 80 then 90](https://guide.bluecg.net/blue-cg/453130).
The guide also documents bosses absent from the current native Explore roster,
including 樹精長老 and BlueCG custom/seasonal encounters. Do not substitute a
generic enemy or guessed AI and call that an original boss implementation.

Evidence, cached pages, the exported playable roster and test logs live under
`build/Other Files/Asset Toolkit/East Gate Survival/BlueCG Source/` and its parent.
`east_gate_survival_catalog_test.gd` verifies ordering, phase levels, uniqueness
and exclusion of invented guards, and exports `playable-catalog.json`.
`east_gate_survival_progression_test.gd` exercises all waves through native
damage and death, required phases, one weapon per clear, automatic intermission,
final victory and both retries. Its injected lethal hits test progression, not
normal-loadout difficulty or visual quality.
The November 30 run of the former 279-wave catalog passed 2,856 checks with zero assertion failures
or script errors, including both retries and return to menu. All three asset
preservation checks and the source parser self-check pass. Godot still reports
resource/RID cleanup messages at process shutdown; those are not represented as
a clean resource-lifecycle result.
The rendered launcher review also passes all 17 checks, including four 熊弟,
104 enemies, a single weapon reward, the final wave, actual F pickup, both retry
buttons and normal Explore launch/state isolation. The captured HUD displays
`58 / 279`, `Lv25`, `BOSSES LEFT 4/4` and `104 FOES` without clipping; the final
victory capture displays 279 cleared waves and the collected weapon. These
captures use the test's invulnerability and injected kills, not a balance run.

A complete original-BlueCG ladder still needs authenticated server encounter
records or individually reviewed guide encounters, plus prepared native assets
and the required behavior for bosses not yet present in Explore.
