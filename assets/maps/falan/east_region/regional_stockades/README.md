# Regional stockade placement contract

OriginalMaps group44 now uses forest_east_regional_stockades.gd at1,036exact original PG1tuples on27audited source maps. It shares the five saved masters in ../ghana_stockade/; no duplicate geometry is created. Source100/Survival is excluded. Il2000and Alyut2400keep their separate scenery owners and remain in the full-region review scope.

Authoritative placement recipe: tools/prepare_east_regional_stockades.py, derived from Stockade Shapes/Regional Rollout/region-placement-census.json in the existing717-map handoff. --check verifies the generated data.json. Runtime guards map size, complete raw/walk hashes and every graphic/cell tuple once per map; mesh loading delegates to the existing cached source-specific loader. Source59001uses runtime1059001.

The verified cause is the old direct Street wall recipe retaining0.1m/pixel in the0.045m/pixel Explore owner. Actual before882/0proved the renderer/frame at all eligible placements. The default rollout936/0retains52literal camera/cell matches,26normal crossings and complete original raw/walk/Native/obstacle/NPC/link/seed state across27maps. Both consoles have no ScriptError or Metal timeout.33298has ownership-only evidence at its recorded original entry, with no nearby connected stand recorded.

Rendered occlusion, native paint/masonry finish, other props/foliage/terrain, whole-map scenery and foreground forest performance remain separate requirements. See Stockade Shapes/Regional Rollout/publication.json and REVIEW.md for current image limits and supplemental references. Do not infer whole-map acceptance from the placement checks.
