extends "res://tests/forest-shrine/bluecg_pet_enemy_scale_review.gd"
const CANDIDATE="res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/canonical-enemy-candidate.json"
const Ruby=preload("res://scripts/forest/crowd/ruby_boss_sprites.gd")
const Judas=preload("res://scripts/forest/crowd/cursed_maze_sprites.gd")
const East=preload("res://scripts/forest/crowd/east_region_sprites.gd")

func review_profile()->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(CANDIDATE))
func review_path()->String:return "res://build/Other Files/Asset Toolkit/Blue Cross Gate Pets/Canonical Source Review/"
func review_pairs()->Array:
 var rows=[
 {"key":"original:2833","title":"Ghost: original walk action preserved","source":Ruby,"skin":2},
 {"key":"original:2980","title":"Judas: original sprint preserved","source":Judas,"skin":2},
 {"key":"original:3170","title":"Yellow bee: archive defeat variant retained","source":Patrols,"skin":3},
 {"key":"original:2971","title":"Baros: original source cache repaired","source":East,"skin":87},
 {"key":"puk2:2","title":"Hill shark: original source cache repaired","source":East,"skin":159},
]
 return rows.filter(func(row):return row.source==East) if "--east" in OS.get_cmdline_user_args() else rows
func finish_review():
 var report=FileAccess.open(CANDIDATE.get_base_dir()+"/canonical-enemy-rendered-review.json",FileAccess.WRITE)
 report.store_string(JSON.stringify({"checks":checks,"failures":failures,"candidate_sha256":FileAccess.get_sha256(CANDIDATE),"camera":"normal Explore perspective","source_scale_status":"provisional","role_policies":[1.0,1.38]},"  "))
