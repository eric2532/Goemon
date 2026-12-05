# East Gate Survival Balance Lab

Open **Play Goemon.command → Balance Lab** from the Cross Gate mode menu. This
entry is available in the local development launcher and editor. The old
Character Balance, Enemy Balance and Skill Balance entries are hidden. Their
settings still contribute the same baseline they did before.

Choose a fighter, weapon, six skill slots, fighter level, skill level and
wave along the top. Clicking a fighter in **Characters** also sets the
playtest fighter. **Play draft** starts the real Survival fight at that
wave. **Play stock** uses the same setup with the original balance. Press
Escape in a trial to retry, switch balance and retry, or return to the Lab.
Trials use a fixed run seed and a temporary copy of the equipment settings.
Playtest changes and earned trial loot stay out of the regular save.

**Save preset** also keeps all six selected skill slots, skill level, fighter,
weapon, fighter level and Use saved gear selection. Opening the preset restores
that compatible playtest setup. Empty saved slots clear earlier selections.
JSON import/export includes the setup. Older presets without a saved setup keep
your current selections. This playtest setup is stored separately from balance
overrides and does not replace your ordinary equipment or skill saves when you
apply balance to normal Survival.

Open **Wave settings** beside **Waves** to set the playtest range and gap.
**Save preset** now keeps the range, time between waves and time between enemy
spawns. Opening that preset restores all three fields, including zero and
fractional seconds. Import/export includes them too. **Apply to Survival** also
uses the saved times in normal Survival; the range limits playtests only.
Enter **10-30** to play waves 10 through 30 inclusive, or enter one wave
number for a single-wave trial. Leave the range blank to start at the Wave
picker and continue to the end. Leave the gap blank to use the wave's
balance setting, or enter a number of seconds including **0** for immediate
advancement. Stock uses **30 seconds**. After the last selected wave, claim
its weapon to finish. Draft, Stock and Retry share these settings.

Use **Time between enemy spawns (s)** to give all incoming enemies one shared
arrival timer during the playtest. Enter **1.5** to wait 1.5 seconds before
the next queued enemy arrives from any side. **Reset** restores the wave's
arrival pacing. The first enemy can arrive immediately, and the usual live
cap and refill timings still apply.

Stock wave one uses 0.6–1.8-second shuffle-bag arrival gaps and a 20-second
ordinary pack refill interval. Later waves rotate which sides send the largest
opening groups and vary the refill interval. Each encounter draws from its
own mix of eligible Falan enemies. Stock, Draft and Retry use the same mix
for the same encounter and settings, and saved balance overrides still take priority.

The ladder has 261 encounters. Equivalent source fights share a wave and
distinct phase, escort or reinforcement lineups keep their own entries.
Wave numbers shifted when duplicate entries were removed. Saved edits for
those entries follow the retained encounter, with its own edits taking priority
if the same field was set twice.

Open **Waves**, choose a wave, and click an enemy's count, HP, attack damage,
XP per kill or move speed to type a new value. Press Enter or leave the
field to commit it. Clear a field to inherit its original or broader
balance setting. Each edit applies to that row's wave and section.

For your own sequence, click **Add wave**. This switches on **Use custom waves**
and creates an empty wave. Name it, search for a boss, set **Copies**, and click
**Add boss fight**. Repeat to add different fights to this same wave. Added fights
run **together in the same arena**, alongside added enemies. Each fight keeps its
original phases, escorts, attacks and native combat. The added-fight list gives
each fight its own copy count and **Remove boss fight** button. Repeating Add boss
fight for an existing fight increases its count, up to 12. Custom waves start
without extra themed packs.

Search for a regular enemy and click **Add enemy**, then set its count and stats
in the table. Repeating Add enemy increases that entry's count. Set count to zero
to remove its arrivals. The old picker exposed only 29 Falan swarm types. The
expanded picker exposes 618 prepared enemy entries across the regional, cave,
maze, escort and original native sources, plus 263 playable boss encounters.
Entries can share an appearance across source regions; these are catalog counts,
not counts of unique drawings. Search accepts names, source regions and source IDs.
Five source entries remain unavailable because their original data is unprepared.
Skullpion and Dark Lumina 2 are visible but disabled: their original bodies cannot
navigate the Survival forest.

Arrivals share the wave's saved spawn timer and live cap, so a large lineup can
queue arrivals while its fights overlap. Each fight advances its own phases;
the wave clears after every fight and added enemy finishes. An enemy-only wave
needs no boss, and a blank wave clears immediately. Each cleared wave retains its
normal weapon chest. A single wave supports 304 selected sprite forms; an oversized
lineup must be split across waves. This limit concerns forms, not enemy copies.

**Add wave** appends another wave. **Duplicate**, **Move up**, **Move down** and
**Remove wave** edit the selected wave and its order. A preset supports up to 512
custom waves. Turning off Use custom waves returns to the stock ladder and keeps
your custom list in the draft. Saving, importing/exporting and applying a preset
include its wave list, assignments, stats and order. **Play stock** keeps a custom
sequence's assigned enemies, counts and fights while using original enemy stats;
Retry and the stock/draft switch retain that same sequence.

Count is the total of that enemy type scheduled across all sides. Enter
zero to remove its scheduled spawns. Boss abilities can still summon
extra enemies. The swarm fields edit regular stats and retain the existing
elite bonus. Hover over HP, attack damage or XP to see the elite value.
Use **Play Draft** to test the edits. Named presets and **Apply to Survival**
include them.

Boss rows also have **Size (%)**, from **10% to 200%**. **100%** is that boss's
original size; enter **50** to halve it. The size applies to that boss row in the
selected wave and phase, including each copy. Other bosses and escorts retain
their own sizes. Clear the field to reset it. Named presets, JSON import/export
and Apply to Survival include boss size. Artwork, collision and spawn clearance
use the same factor. Advanced tuning is removed from Waves; existing saved
advanced values remain compatible.

Search the Lab pages by name or source ID. Hover a field name for its
source. **Original** is the stock value. **Draft override** accepts a
replacement, and **Final** includes the inheritance that applies in the
current preview. Select **Override for playtest pairing** on a weapon or
skill to limit the change to a character–weapon or weapon–skill pairing.
Reset clears that field’s override, so any parent setting is inherited again.

### Pets

Open **Pets** to assign your five companion slots and edit an assigned pet
without finding it again in the full roster. Click a filled slot to edit that
pet; click an empty or filled slot, search the list by name or source ID, and
use **Assign to slot** to add or replace it. The race filter narrows the list.
**Remove from slot** removes that assignment and preserves the pet's defaults.

Each pet has editable **HP, MP, attack speed, damage and defense**, with a
separate **Added per level** amount for every stat. Base values apply at Lv 1;
entered level gains are added once for each subsequent level. Leave a level
gain blank to retain that pet's original diminishing growth curve. Attack speed is a
percentage: 100 is normal, and a gain of 5 adds five percentage points per level.
The existing 10%–1100% pet attack-speed range and 1,030 total MP cap apply.
Defense uses the player's defense curve: incoming damage is multiplied by
100 / (100 + Defense), so 100 defense halves damage.

**Size (%)** sets that pet's size from **10% to 200%**. **100%** is its original
size. Size has no per-level gain; it scales the artwork, collision body and summon
spacing together. Its **Reset** button restores 100% and keeps the other stats.

Press Enter or leave a numeric field to save it automatically. **Reset** beside
a stat restores that pet's original base and level gain. Defaults are keyed by
the exact pet identity, independent of the assigned slot, and survive restarts.
Assignment and pet defaults live in the ordinary preferences, separately from
Lab presets. They apply in Explore, normal Survival, Play draft and Play stock.
The Lab's **Restore stock** button resets its draft; use each pet stat's Reset
to restore pet defaults. Existing food, team bonuses, pet skills and XP remain.

### Food & Drops

The active food list has five items:

| Food | Default effect |
|---|---|
| Red jello | +50% physical damage for 20 seconds |
| Blue jello | +50% magic damage for 20 seconds |
| Green jello | +50% attack speed for 20 seconds |
| HP bread | Restore 25% maximum HP immediately |
| MP soup | Restore 25% maximum MP immediately |

Choose **Food drop settings** for the six shared controls:

- **Overall food drop chance**: how often a defeated enemy drops food. Stock is 25%.
- **Red jello, Blue jello, Green jello, HP bread, MP soup**: each food's percentage
  of successful drops. Stock is 20% each. Enter whole percentages totaling 100%.

The total updates while editing. Save, Apply, export and draft playtests reject
an invalid total; no automatic redistribution changes your other numbers. These
values apply to every Survival wave and enemy type. The playtest Wave picker
only changes where the trial starts. Source rows, per-wave food settings and
per-enemy food rates are removed. Old food-rate overrides are ignored on load;
other balance fields and each food's effects remain compatible.

Both chance and item selection use shuffle bags, drawing without replacement
before refill. A 25% overall chance and a 20% Red jello share mean 5% Red jello
per defeated enemy over complete bags. Chest food uses the same mix; the overall
chance is per enemy death, not a chance to empty an opened chest. Elite/enemy
gear chances remain in enemy settings, and wave-clear weapons retain their
existing rules. Normal Explore/arena runs use the same stock food rule.

The **Ground lifetime** starts at spawn. **Effect duration** starts at pickup
for timed foods. Refresh and stacking settings tell the pickup what to do
when the same effect is active. Foods that grant levels via XP expose the
existing level reward in levels. Melon bread attracts enemies across the
current map. Its timer is editable.

**Test this food** starts a single-wave trial at the selected wave and
spawns that food next to the fighter. **Playtest log** shows the spawn
source, pickup, effect and expiry. The pause menu has the same log.

### Level-Up Cards

Choose the fighter, weapon, skills and level in the playtest bar. Select a
card to view its eligibility and set the starting rank for the test.
**Full preview** shows the ranks, available tokens and exclusion reasons.
Stat cards have individual token counts, gains, rank scaling and caps.
**Offer bags** edits the shared skill rarity counts and level gains.
An individual skill card can inherit those gains or set its own.

Survival can also offer **Lower Mana Cost** and **Shorter Cooldown** for
eligible equipped player skills. These upgrades last for the run. Stock
Silver, Gold and Diamond picks reduce the selected skill's activation
cost by **1, 3 or 5 MP** or its base cooldown by **0.25, 0.75 or 1.25 s**.
Combo effects still modify the base cooldown when applicable. Use **Offer
bags** to set the mix of skill levels, mana cost and cooldown offers.
Individual skill cards set the reduction and maximum picks for each type.

The stat bag also includes **Max Mana**, **Mana Regeneration** and **Health Regeneration**
cards. A stock pick grants **+10 max MP**, **+1 MP/s** or **+1 HP/s**,
respectively, for the rest of the run.

The draft uses the existing stat and skill rarity shuffle bags. Eligible
skill targets still use the existing player and companion slot selection.
Use **Test next offer** to grant the XP needed for one real level-up on the
selected wave. The XP threshold remains on the Characters page. The log
records the offers and the picked result. In a trial, Escape offers **Retry
same setup** or **Switch to stock and retry** with the same seed.

On both pages, **Reset page** clears that page's draft values. **Save preset**
keeps the draft in the Lab's preset file. **Apply to Survival** activates it
for regular Survival runs.

To preview 熊弟, search for **熊弟** under **Enemies & bosses** and select
the entry marked **all primary phases**, or select one specific phase.
The summary shows the effective level, damage and HP for one copy. For
example, 100 HP per level, a +2 level offset and 1.5× wave HP produce
4,050 HP per copy. Source escorts and themed extras keep their own rows
and stay separate from that number.

Under **Enemies & bosses → Shared enemy defaults**, set **Enemy attack speed**
as a percentage. **100%** is each enemy's original timing and **150%** advances
its attack clock 1.5 times as fast. Search for an enemy, boss or phase to set
its own percentage. The **Final** column shows the inherited or overridden
value. Existing saved per-wave attack-speed settings remain compatible.

**Save preset** stores a named draft. JSON import opens a draft, and JSON
export writes the current draft. **Apply to Survival** publishes a snapshot
for the next normal Survival run. Restore stock in the editor and then
apply it to clear the active snapshot. The preset library and active snapshot
live in `user://east_gate_balance_lab.json` independently of ordinary game
preferences and saves. Explore keeps its existing balance. A Survival preset
that sets a skill cooldown takes precedence over the developer cooldown
bypass for that run.

Under **Characters**, pick a fighter and enter **Base attack damage** as a
number. The original is **50** per normal attack contact before gear and
combat modifiers. Damaging skills multiply that same base by their skill
coefficient. The Skills preview shows the calculation where there is a
single base value, such as **75 × 2 = 150** for level 1 Fire. Equipment
bonuses and magic power apply through their existing systems.

Under **Skills → 明鏡止水**, **Flat heal (HP)** adds a fixed amount to the
missing-HP heal when the cast completes, up to maximum HP. The stock flat
amount is 0. Set **Missing-HP healing ×** to 0 for a flat-only heal. The
preview shows both parts for the selected skill level and weapon.

Every skill on the **Skills** page has a **Cooldown (s)** field. An original
value of **0** indicates a skill with no stock cooldown. For toggled 陽炎, the
cooldown limits activation. For automatic 反擊 and 護衛, it limits repeated
triggers. **暗殺** is selectable in **Equipment → Skills** for any Cross Gate
fighter carrying a melee weapon. In the Lab, select a melee weapon and put
**暗殺** in a numbered playtest slot. Once equipped, it triggers from ordinary
melee attacks with a **25%** chance at level 1 and **99%** at level 30. It costs
**0 MP**. A triggered assassination uses the active weapon's normal attack
frames and contact timing. The charge shine grows through the original skill
level tiers. **Visual size ×** scales the shine and KILL effect. Its icon uses
Saizo's head and the red KILL mark.

Open **Characters → Shared XP thresholds** to enter one XP amount for every
fighter and level. A specific level's entry takes priority. With no edits,
the original amount is 16 XP at level 1, 32 at level 2, and so on.

Open **Enemies & bosses → Shared enemy defaults** to enter one attack damage
and one XP reward for the entire mode. Blank fields inherit each enemy's
original values. **Waves** can supply different defaults, and an enemy type,
boss or phase can supply more specific values. Elite bonuses still apply.
The shared and wave panels use the selected wave’s opening boss as their
example. Select an enemy or phase to see its own final damage and XP.

Older presets retain their original damage and XP adjustments until you
replace or reset the matching fields. Agreeing older per-fighter XP entries
carry over to the shared thresholds.

Open **Characters → Shared attack speed & level-up stats** to set the base animation speed
for every Survival fighter. Enter a percent, with **100%** for normal speed
and **50%** for half speed. Weapon bonuses, stat ranks and buffs continue
to apply. The Lab uses the same stat icons as Equipment. Older presets
carry over matching per-fighter attack speeds as a shared percentage.
Conflicting values inherit 100%.

Below base attack speed, **Hit combo bonus per hit** defaults to **10%**
for each confirmed normal attack. **Attack-chain bonus per link** defaults
to **5%**, starting with the second confirmed link. The fields set the
percentage points added per step. Enter 0% to disable that speed bonus.
Existing combo timers and the overall 300% normal attack speed cap apply.

The same panel sets what every Survival fighter gains automatically each
level. Stock gives **+20 max HP**, **+3% attack damage**, **+3% magic damage**,
**+2 physical defense**, **+2 magic defense**, and **1 stat point**. Individual
fighter previews include these gains at the selected level. Starting stats
and gains from spending a stat point are still set per fighter.

When an older preset contains per-fighter level growth, agreeing overrides
carry over to the shared panel. Conflicting values for the same gain inherit
its stock default. Explicit shared values take priority.

## What is editable

| Section | Runtime controls |
| --- | --- |
| Characters | Base HP, MP, damage, magic, physical and magic defense, accuracy, crit, dodge, counter, model size, movement, jump and melee reach. Shared base attack speed, automatic level gains and XP thresholds. Per-fighter starting stats, gains from spending points, and passive, kill and dodge recovery. |
| Pets | Five companion assignments, per-pet size percentage, HP, MP, attack speed, damage and defense. Optional per-level gains for the five stats; saved in ordinary preferences. |
| Enemies and bosses | Shared defaults for attack damage, attack speed and XP. Source level, HP, damage, XP, incoming damage reduction, movement, chase adjustment, close-in acceleration, attack wind-up and recovery, food and gear drops. Source HP per level where applicable. Type, primary encounter and individual phase member overrides. |
| Weapons | All equipment weapons, stat bonuses and existing on-hit effects. Normal damage, reach and attack tempo multipliers, plus the weapon accuracy adjustment. Character–weapon overrides. |
| Skills | Active and passive Cross Gate routes, with eligible weapons and fighters. The existing controls for damage, count, size, impact area and projectile speed, plus supported mana, cooldown, cast tempo, target range, status, heal and level-curve controls. Weapon–skill overrides. |
| Waves | Custom ordered waves with searchable enemy assignments and several simultaneous boss fights, each with its own copies and removal; per-row counts, stats and boss sizes. Saved wave and enemy spawn timers. Existing saved advanced settings retain compatibility. |
| Food & Drops | Three jellos, HP bread and MP soup; recovery amounts, timed jello behavior, ground lifetime, one overall drop chance and five food percentages. |
| Level-Up Cards | Stat card counts, gains, scaling, caps and availability. Global skill rarity counts and gains, plus individual skill card gain, scaling, cap and availability. |

## Values tied to source content

- Weapon and enemy clips retain their authored contact marks, hit directions,
  projectile patterns, frames, collision and sounds. Multipliers change
  gameplay reach or timing through the existing owners. Extra contacts require
  a route that already supports them, such as an existing repeat or skill volley.
- The wind-up and recovery controls adjust those sections of normal attacks.
  Enemy attack speed also adjusts counters and cast clocks. Charge travel,
  status durations, phase transitions and ability cooldowns retain their own timers.
  Boss and escort counts inside a source formation remain authored. Boss copies
  duplicate that formation and themed packs can be changed separately.
- Compatible ready-to-use thematic species and chest weapons can be selected.
  New source boss formations, lane geometry, additional reward pools, per-item food
  weights, item upgrade formulas and individual animation cue editing remain
  in the source systems that own them.
- New statuses, per-pet ability tuning, accessory definitions and retired
  fighters or skills are outside this editor. A skill without an implemented
  cost, cooldown, damage, range or status route has no corresponding control.
  Existing level curves can be scaled where shown. Animation-driven tier changes
  and source curve shapes remain in the skill definitions.
- The previews represent the selected setup before in-fight changes. Food,
  chains, active buffs, critical rolls, guarding, status and exact hit geometry
  still affect the results during combat. A retry uses the same encounter, setup
  and seed. Input-driven combat can play out differently.

## Verification

Run the playable fixture through the launcher.

```sh
"/Users/eric/Desktop/Play Goemon.command" --script res://tests/forest-shrine/balance_lab_test.gd
```

The fixture uses a separate temporary preset file. It checks the mode menu,
fields, reset, import/export, draft/stock retries, the live skill and weapon
paths, native boss HP and defense, preset application and Explore isolation.
It captures the editor and the native fight when run with a display.

The custom-wave fixture checks creation, enemy counts, boss formations, order,
named presets, JSON round trips, saved seconds, draft/stock retries, native
arrivals, wave completion and normal Survival application. It uses disposable
settings and presets and captures the editor, timer page and native fight.

```sh
"/Users/eric/Desktop/Play Goemon.command" --script res://tests/forest-shrine/balance_lab_custom_waves_test.gd
"/Users/eric/Desktop/Play Goemon.command" --headless --script res://tests/forest-shrine/balance_lab_custom_waves_test.gd -- --verify-custom-wave-preset
```

The second command verifies the fixture's saved preset in a fresh process.
Fresh checks on 2026-12-04 passed 41 rendered custom-wave assertions, 2
fresh-process assertions and 168 existing Lab assertions. Asset preservation
also passed. These focused results do not establish full-army frame rates.

For saved skill setups, run `tests/forest-shrine/balance_lab_loadout_test.gd`
through the launcher. The rendered fixture verifies all six slots, levels,
compatible weapon restoration, empty slots, older presets, JSON import/export
and the actual numbered gameplay HUD. Add `-- --verify-lab-skill-restart` to
verify its retained disposable preset in a new process.

For the expanded roster and simultaneous boss fights, run
`tests/forest-shrine/balance_lab_mixed_waves_test.gd` through the launcher.
It checks independent fight counts/removal, preset and JSON round trips, exact
native bodies, seven concurrent boss formations, cross-fight healing effects,
independent later phases, wave completion and warmed retries. The inventory
fixture `survival_roster_inventory.gd` writes the full searchable catalog and
unavailable source entries to
`build/Other Files/Asset Toolkit/Mixed Waves/roster-coverage.json`.
The final 2026-12-04 rendered mixed-wave run passes 109 assertions, with stable
nodes/resources across three retries. The updated custom-wave compatibility
fixture passes 38 headless assertions. These are focused correctness and reuse
checks, not a full-army performance claim.
