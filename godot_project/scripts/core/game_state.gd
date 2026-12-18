extends Node
## Global Game State, 4-Hero Party Roster, Economy/Inventory/Quest State,
## Save/Load Persistence (`user://`), Accessibility & ZH/EN i18n

const SAVE_PATH := "user://emberbell_save_0.json"

var locale: String = "zh" # "zh" | "en"
var master_volume_db: float = -4.0
var muted: bool = false
var reduced_motion: bool = false

var current_scene_id: String = "town" # "town" | "trail" | "battle"
var active_enemy_id: String = "boss_bell_spirit"
var return_scene_after_battle: String = "town"

var boss_defeated: bool = false
var player_town_pos: Vector3 = Vector3(0.8, 0.2, 2.3)

var gold: int = 160
var party_exp: int = 0
var quest_step: String = "talk_innkeeper"
var firefly_chest_opened: bool = false
var defeated_trail_enemies: Array[String] = []
var story_flags: Dictionary = {}
var key_items: Array[String] = []
var inventory: Dictionary = {
	"ember_tonic": 2,
	"spirit_incense": 1,
}
var owned_equipment: Array[String] = []

var party: Array[Dictionary] = []


func _ready() -> void:
	reset_party()
	load_game()


func reset_party() -> void:
	party = [
		{
			"id": "lin_jin", "name_zh": "林烬", "name_en": "Lin Jin",
			"role_zh": "守钟剑士", "role_en": "Bellblade",
			"sprite": "res://assets/sprites/party/hero_lin_jin.png",
			"frames": "res://assets/sprites/animated/lin_jin_frames.tres",
			"hp": 760, "max_hp": 760, "sp": 68, "max_sp": 68, "bp": 1, "atk": 64, "spd": 54,
			"skills": [
				{"id": "slash", "name_zh": "瞬斩", "name_en": "Quick Slash", "sp": 0, "type": "sword", "power": 1.0, "hits": 1, "target": "boss", "desc_zh": "单体剑击，破盾稳健", "desc_en": "Single sword strike"},
				{"id": "ember_cross", "name_zh": "余烬十字斩", "name_en": "Ember Cross", "sp": 10, "type": "fire", "power": 1.35, "hits": 2, "target": "boss", "desc_zh": "2段火属性连斩", "desc_en": "2-hit Fire slash"},
			],
		},
		{
			"id": "su_li", "name_zh": "苏璃", "name_en": "Su Li",
			"role_zh": "提灯术师", "role_en": "Lantern Mage",
			"sprite": "res://assets/sprites/party/hero_su_li.png",
			"frames": "res://assets/sprites/animated/su_li_frames.tres",
			"hp": 620, "max_hp": 620, "sp": 108, "max_sp": 108, "bp": 1, "atk": 76, "spd": 48,
			"skills": [
				{"id": "staff_tap", "name_zh": "灯杖击", "name_en": "Lantern Tap", "sp": 0, "type": "staff", "power": 0.9, "hits": 1, "target": "boss", "desc_zh": "基础杖系攻击", "desc_en": "Basic staff strike"},
				{"id": "frost_veil", "name_zh": "霜灯冰华", "name_en": "Frost Blossom", "sp": 16, "type": "frost", "power": 1.65, "hits": 2, "target": "boss", "desc_zh": "高倍率2段冰霜秘术", "desc_en": "2-hit Frost spell"},
			],
		},
		{
			"id": "xuan_tie", "name_zh": "玄铁", "name_en": "Xuan Tie",
			"role_zh": "断桥枪卫", "role_en": "Bridge Lancer",
			"sprite": "res://assets/sprites/party/hero_xuan_tie.png",
			"frames": "res://assets/sprites/animated/xuan_tie_frames.tres",
			"hp": 860, "max_hp": 860, "sp": 56, "max_sp": 56, "bp": 1, "atk": 60, "spd": 42,
			"skills": [
				{"id": "lance", "name_zh": "穿云刺", "name_en": "Piercing Thrust", "sp": 0, "type": "spear", "power": 1.0, "hits": 1, "target": "boss", "desc_zh": "单体长枪突刺", "desc_en": "Single spear thrust"},
				{"id": "twin_spear", "name_zh": "断桥连突", "name_en": "Twin Bridge Lance", "sp": 12, "type": "spear", "power": 1.25, "hits": 2, "target": "boss", "desc_zh": "2段破盾枪击", "desc_en": "2-hit shield breaker"},
			],
		},
		{
			"id": "a_yin", "name_zh": "阿音", "name_en": "A-Yin",
			"role_zh": "聆钟巫女", "role_en": "Bell Maiden",
			"sprite": "res://assets/sprites/party/hero_a_yin.png",
			"frames": "res://assets/sprites/animated/a_yin_frames.tres",
			"hp": 660, "max_hp": 660, "sp": 96, "max_sp": 96, "bp": 1, "atk": 54, "spd": 51,
			"skills": [
				{"id": "light_chime", "name_zh": "圣钟余音", "name_en": "Sacred Chime", "sp": 8, "type": "light", "power": 1.3, "hits": 1, "target": "boss", "desc_zh": "光属性神圣钟鸣", "desc_en": "Light element chime"},
				{"id": "heal_bell", "name_zh": "回春钟律", "name_en": "Sanctuary Bell", "sp": 14, "type": "heal", "power": 1.0, "hits": 1, "target": "party", "desc_zh": "全体回复 HP 并提升士气", "desc_en": "Restore all allies HP"},
			],
		},
	]


func t(zh: String, en: String) -> String:
	return zh if locale == "zh" else en


func rest_at_inn(cost: int) -> bool:
	if gold < cost:
		return false
	gold -= cost
	for m in party:
		m["hp"] = int(m["max_hp"])
		m["sp"] = int(m["max_sp"])
		m["bp"] = 1
	save_game()
	return true


func buy_item(item_id: String, cost: int) -> Dictionary:
	var item := RPGData.get_shop_item(item_id)
	if item.is_empty():
		return {"ok": false, "msg": t("未找到该物品", "Item not found")}
	if gold < cost:
		return {"ok": false, "msg": t("金币不足！", "Not enough Gold!")}
	if str(item.get("category", "")) == "equipment":
		if owned_equipment.has(item_id):
			return {"ok": false, "msg": t("该装备已持有并生效", "Equipment already owned")}
		gold -= cost
		owned_equipment.append(item_id)
		var target_id := str(item.get("target_hero", ""))
		var bonus := int(item.get("amount", 0))
		for m in party:
			if str(m["id"]) == target_id:
				m["atk"] = int(m["atk"]) + bonus
		save_game()
		return {"ok": true, "msg": t("已装备 %s (+%d ATK)！" % [item["name_zh"], bonus], "Equipped %s (+%d ATK)!" % [item["name_en"], bonus])}
	gold -= cost
	inventory[item_id] = int(inventory.get(item_id, 0)) + 1
	save_game()
	return {"ok": true, "msg": t("购入 %s ×1！" % item["name_zh"], "Bought %s x1!" % item["name_en"])}


func use_consumable(item_id: String, target_hero_idx: int) -> Dictionary:
	var qty := int(inventory.get(item_id, 0))
	if qty <= 0:
		return {"ok": false, "msg": t("道具数量不足", "Out of item")}
	var item := RPGData.get_shop_item(item_id)
	if item.is_empty():
		return {"ok": false, "msg": t("未知道具", "Unknown item")}
	inventory[item_id] = qty - 1
	var eff := str(item.get("effect_type", ""))
	var amt := int(item.get("amount", 0))
	var hero := party[clampi(target_hero_idx, 0, party.size() - 1)]
	if eff == "heal_hp":
		for m in party:
			m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + amt)
		return {"ok": true, "msg": t("全队回复 +%d HP！" % amt, "Party restored +%d HP!" % amt)}
	if eff == "heal_sp":
		hero["sp"] = mini(int(hero["max_sp"]), int(hero["sp"]) + amt)
		return {"ok": true, "msg": t("%s 回复 +%d SP！" % [hero["name_zh"], amt], "%s restored +%d SP!" % [hero["name_en"], amt])}
	return {"ok": true, "msg": t("已使用道具", "Item used")}


func has_flag(flag_name: String) -> bool:
	return bool(story_flags.get(flag_name, false))


func set_flag(flag_name: String, val: bool = true) -> void:
	story_flags[flag_name] = val


func add_key_item(item_id: String) -> void:
	if not key_items.has(item_id):
		key_items.append(item_id)


func has_key_item(item_id: String) -> bool:
	return key_items.has(item_id)


func get_party_level() -> int:
	return 1 + int(party_exp / 120)


func reset_for_new_game() -> void:
	boss_defeated = false
	player_town_pos = Vector3(0.8, 0.2, 2.3)
	gold = 160
	party_exp = 0
	quest_step = "talk_innkeeper"
	firefly_chest_opened = false
	defeated_trail_enemies.clear()
	story_flags.clear()
	key_items.clear()
	inventory = {"ember_tonic": 2, "spirit_incense": 1}
	owned_equipment.clear()
	reset_party()


func award_battle_victory(enemy_id: String) -> Dictionary:
	var old_lv := get_party_level()
	var enemy := RPGData.get_enemy(enemy_id)
	var g_gain := int(enemy.get("gold_reward", 50))
	var e_gain := int(enemy.get("exp_reward", 35))
	gold += g_gain
	party_exp += e_gain
	var new_lv := get_party_level()
	var leveled_up := new_lv > old_lv
	if leveled_up:
		var delta_lv := new_lv - old_lv
		for m in party:
			m["max_hp"] = int(m["max_hp"]) + 40 * delta_lv
			m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + 60 * delta_lv)
			m["max_sp"] = int(m["max_sp"]) + 8 * delta_lv
			m["sp"] = mini(int(m["max_sp"]), int(m["sp"]) + 15 * delta_lv)
			m["atk"] = int(m["atk"]) + 5 * delta_lv
	if enemy_id == "boss_bell_spirit":
		boss_defeated = true
		quest_step = "defeat_bell_spirit"
	else:
		if not defeated_trail_enemies.has(enemy_id):
			defeated_trail_enemies.append(enemy_id)
		if enemy_id == "stone_sentinel":
			add_key_item(StoryDirector.KEY_ITEM_JADE_BELL_SHARD)
		if quest_step == "talk_innkeeper" or quest_step == "clear_firefly_trail":
			quest_step = "defeat_bell_spirit"
	save_game()
	return {"gold": g_gain, "exp": e_gain, "leveled_up": leveled_up, "new_level": new_lv}


func save_game() -> bool:
	var payload := {
		"locale": locale,
		"master_volume_db": master_volume_db,
		"muted": muted,
		"reduced_motion": reduced_motion,
		"boss_defeated": boss_defeated,
		"gold": gold,
		"party_exp": party_exp,
		"quest_step": quest_step,
		"firefly_chest_opened": firefly_chest_opened,
		"defeated_trail_enemies": defeated_trail_enemies,
		"story_flags": story_flags,
		"key_items": key_items,
		"inventory": inventory,
		"owned_equipment": owned_equipment,
		"player_pos": [player_town_pos.x, player_town_pos.y, player_town_pos.z],
		"party_hp": party.map(func(m): return m["hp"]),
		"party_sp": party.map(func(m): return m["sp"]),
		"party_atk": party.map(func(m): return m["atk"]),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	locale = str(parsed.get("locale", "zh"))
	master_volume_db = float(parsed.get("master_volume_db", -4.0))
	muted = bool(parsed.get("muted", false))
	reduced_motion = bool(parsed.get("reduced_motion", false))
	boss_defeated = bool(parsed.get("boss_defeated", false))
	gold = int(parsed.get("gold", 160))
	party_exp = int(parsed.get("party_exp", 0))
	quest_step = str(parsed.get("quest_step", "talk_innkeeper"))
	firefly_chest_opened = bool(parsed.get("firefly_chest_opened", false))
	var inv = parsed.get("inventory", null)
	if typeof(inv) == TYPE_DICTIONARY:
		inventory = inv
	var sf = parsed.get("story_flags", null)
	if typeof(sf) == TYPE_DICTIONARY:
		story_flags = sf
	var ki = parsed.get("key_items", [])
	if typeof(ki) == TYPE_ARRAY:
		key_items.clear()
		for k in ki:
			key_items.append(str(k))
	var eq = parsed.get("owned_equipment", [])
	if typeof(eq) == TYPE_ARRAY:
		owned_equipment.clear()
		for item_id in eq:
			owned_equipment.append(str(item_id))
	var def_arr = parsed.get("defeated_trail_enemies", [])
	if typeof(def_arr) == TYPE_ARRAY:
		defeated_trail_enemies.clear()
		for eid in def_arr:
			defeated_trail_enemies.append(str(eid))
	var pos_arr = parsed.get("player_pos", [])
	if typeof(pos_arr) == TYPE_ARRAY and pos_arr.size() == 3:
		player_town_pos = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	var hp_arr = parsed.get("party_hp", [])
	var sp_arr = parsed.get("party_sp", [])
	var atk_arr = parsed.get("party_atk", [])
	for i in range(party.size()):
		if typeof(hp_arr) == TYPE_ARRAY and i < hp_arr.size():
			party[i]["hp"] = clampi(int(hp_arr[i]), 1, int(party[i]["max_hp"]))
		if typeof(sp_arr) == TYPE_ARRAY and i < sp_arr.size():
			party[i]["sp"] = clampi(int(sp_arr[i]), 0, int(party[i]["max_sp"]))
		if typeof(atk_arr) == TYPE_ARRAY and i < atk_arr.size():
			party[i]["atk"] = maxi(10, int(atk_arr[i]))
	return true
