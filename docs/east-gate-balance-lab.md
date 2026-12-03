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

Open **Wave settings** beside **Waves** to set the playtest range and gap.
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

Count is the total of that enemy type scheduled across all sides. Enter
zero to remove its scheduled spawns. Boss abilities can still summon
extra enemies. The swarm fields edit regular stats and retain the existing
elite bonus. Hover over HP, attack damage or XP to see the elite value.
Use **Play Draft** to test the edits. Named presets and **Apply to Survival**
include them. **Advanced tuning** opens the other wave controls.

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

Press Enter or leave a numeric field to save it automatically. **Reset** beside
a stat restores that pet's original base and level gain. Defaults are keyed by
the exact pet identity, independent of the assigned slot, and survive restarts.
Assignment and pet defaults live in the ordinary preferences, separately from
Lab presets. They apply in Explore, normal Survival, Play draft and Play stock.
The Lab's **Restore stock** button resets its draft; use each pet stat's Reset
to restore pet defaults. Existing food, team bonuses, pet skills and XP remain.

### Food & Drops

Pick a wave in the playtest bar. Search for a food to see its icon, effect and
drop availability. Choose an enemy or chest source to see its scheduled
enemies and its drop settings. **All waves** applies to that source throughout
Survival, and **This wave** overrides it on the selected wave. Wave clear
awards a weapon. Food comes from the listed enemy and chest routes.

Use the **Food drop gate** for how often a drop happens and **bag tickets**
for which item is drawn. The stock death picker has 36 food tickets and
109 misses, including eight melon bread tickets among the food. Hover a
**Final** bag count for its share. An elite or enemy gear chest has its own
gear gate and filters its food bag by eligibility.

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
value. **Waves → Advanced tuning** also lets a wave override the shared rate.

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
| Enemies and bosses | Shared defaults for attack damage, attack speed and XP. Source level, HP, damage, XP, incoming damage reduction, movement, chase adjustment, close-in acceleration, attack wind-up and recovery, food and gear drops. Source HP per level where applicable. Type, primary encounter and individual phase member overrides. |
| Weapons | All equipment weapons, stat bonuses and existing on-hit effects. Normal damage, reach and attack tempo multipliers, plus the weapon accuracy adjustment. Character–weapon overrides. |
| Skills | Active and passive Cross Gate routes, with eligible weapons and fighters. The existing controls for damage, count, size, impact area and projectile speed, plus supported mana, cooldown, cast tempo, target range, status, heal and level-curve controls. Weapon–skill overrides. |
| Waves | All-wave and individual-wave settings for enemy budgets, lane openings and arrival pace, live cap, level and health scaling, default damage and XP, boss copies, themed packs and prepared thematic species, elites, food, rest time and weapons from the existing reward pool. |
| Food & Drops | All 29 items, healing and progression effects, timed effect strength and behavior, ground lifetime, wave and source drop gates, and food tickets. |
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
  Raw encounter rosters, lane geometry, additional reward pools, per-item food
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
