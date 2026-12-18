extends Node
## Global Game State, 4-Hero Party Roster, Save/Load Persistence (`user://`), Settings & ZH/EN i18n

const SAVE_PATH := "user://emberbell_save_0.json"

var locale: String = "zh" # "zh" | "en"
var master_volume_db: float = -4.0
var muted: bool = false
var current_scene_id: String = "town" # "town" | "battle"
var boss_defeated: bool = false
var player_town_pos: Vector3 = Vector3(0.0, 0.2, 2.8)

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
			"hp": 660, "max_hp": 660, "sp": 96, "max_sp": 96, "bp": 1, "atk": 54, "spd": 51,
			"skills": [
				{"id": "light_chime", "name_zh": "圣钟余音", "name_en": "Sacred Chime", "sp": 8, "type": "light", "power": 1.3, "hits": 1, "target": "boss", "desc_zh": "光属性神圣钟鸣", "desc_en": "Light element chime"},
				{"id": "heal_bell", "name_zh": "回春钟律", "name_en": "Sanctuary Bell", "sp": 14, "type": "heal", "power": 1.0, "hits": 1, "target": "party", "desc_zh": "全体回复 HP 并提升士气", "desc_en": "Restore all allies HP"},
			],
		},
	]


func t(zh: String, en: String) -> String:
	return zh if locale == "zh" else en


func save_game() -> bool:
	var payload := {
		"locale": locale,
		"boss_defeated": boss_defeated,
		"player_pos": [player_town_pos.x, player_town_pos.y, player_town_pos.z],
		"party_hp": party.map(func(m): return m["hp"]),
		"party_sp": party.map(func(m): return m["sp"]),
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
	boss_defeated = bool(parsed.get("boss_defeated", false))
	var pos_arr = parsed.get("player_pos", [])
	if typeof(pos_arr) == TYPE_ARRAY and pos_arr.size() == 3:
		player_town_pos = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	return true
