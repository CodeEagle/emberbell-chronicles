class_name RPGData
extends RefCounted
## Static RPG Data, Machinations Source/Drain Economy Tables, Chapter 1 Quest Chain
## & Procedural 64x64 Nearest-Neighbor Pixel Art Enemy Texture Generator (ZH/EN)

const REST_COST: int = 30
const CHEST_GOLD_REWARD: int = 80
const CHEST_ITEM_REWARD: String = "ember_tonic"

const SHOP_ITEMS: Array[Dictionary] = [
	{
		"id": "ember_tonic",
		"name_zh": "余烬回春露",
		"name_en": "Ember Tonic",
		"desc_zh": "温润余烬草药酿制，回复 +280 HP（消耗品）",
		"desc_en": "Warm ember herbal brew; restores +280 HP (Consumable)",
		"price": 45,
		"category": "consumable",
		"effect_type": "heal_hp",
		"amount": 280,
		"target_hero": "",
	},
	{
		"id": "spirit_incense",
		"name_zh": "凝灵檀香",
		"name_en": "Spirit Incense",
		"desc_zh": "点染青烟稳固心神，回复 +45 SP（消耗品）",
		"desc_en": "Calming sanctuary incense; restores +45 SP (Consumable)",
		"price": 55,
		"category": "consumable",
		"effect_type": "heal_sp",
		"amount": 45,
		"target_hero": "",
	},
	{
		"id": "iron_bell_blade",
		"name_zh": "铁钟古刃",
		"name_en": "Iron Bell Blade",
		"desc_zh": "林烬专属配剑：铸入古钟精铁，永久提升 +14 ATK",
		"desc_en": "Lin Jin weapon: forged from bell iron, permanently +14 ATK",
		"price": 140,
		"category": "equipment",
		"effect_type": "atk_bonus",
		"amount": 14,
		"target_hero": "lin_jin",
	},
	{
		"id": "jade_lantern_charm",
		"name_zh": "翠灯灵符",
		"name_en": "Jade Lantern Charm",
		"desc_zh": "苏璃专属灵符：萤火翠玉雕琢，永久提升 +16 ATK",
		"desc_en": "Su Li charm: carved jade firefly talisman, permanently +16 ATK",
		"price": 150,
		"category": "equipment",
		"effect_type": "atk_bonus",
		"amount": 16,
		"target_hero": "su_li",
	},
]

const ENEMIES: Dictionary = {
	"moss_wisp": {
		"id": "moss_wisp",
		"name_zh": "青苔萤灵",
		"name_en": "Moss Wisp",
		"title_zh": "萤火林径 · 游荡灯灵",
		"title_en": "Firefly Trail · Wandering Lantern Spirit",
		"max_hp": 540,
		"max_shield": 3,
		"weaknesses": ["fire", "sword", "light"],
		"atk": 58,
		"gold_reward": 65,
		"exp_reward": 45,
		"sprite_path": "res://assets/sprites/cast/cast_moss_wisp.png",
		"frames_path": "res://assets/sprites/animated/moss_wisp_frames.tres",
		"use_procedural_sprite": false,
		"is_boss": false,
	},
	"stone_sentinel": {
		"id": "stone_sentinel",
		"name_zh": "古碑石卫",
		"name_en": "Stone Sentinel",
		"title_zh": "古林残阵 · 守径石傀",
		"title_en": "Ancient Path · Mossbound Guardian",
		"max_hp": 880,
		"max_shield": 4,
		"weaknesses": ["spear", "frost", "light"],
		"atk": 84,
		"gold_reward": 95,
		"exp_reward": 75,
		"sprite_path": "res://assets/sprites/cast/cast_stone_sentinel.png",
		"frames_path": "res://assets/sprites/animated/stone_sentinel_frames.tres",
		"use_procedural_sprite": false,
		"is_boss": false,
	},
	"boss_bell_spirit": {
		"id": "boss_bell_spirit",
		"name_zh": "碎钟山神",
		"name_en": "Shattered Bell Spirit",
		"title_zh": "碎钟祭坛 · 古林守灵",
		"title_en": "Shattered Sanctum · Ancient Mountain Guardian",
		"max_hp": 2400,
		"max_shield": 6,
		"weaknesses": ["sword", "spear", "frost", "light"],
		"atk": 118,
		"gold_reward": 320,
		"exp_reward": 260,
		"sprite_path": "res://assets/sprites/boss/boss_bell_spirit.png",
		"frames_path": "res://assets/sprites/animated/boss_bell_spirit_frames.tres",
		"use_procedural_sprite": false,
		"is_boss": true,
	},
}

const NPCS: Dictionary = {
	"innkeeper_mei": {
		"id": "innkeeper_mei",
		"name_zh": "茶馆掌柜 · 梅姨",
		"name_en": "Innkeeper Mei",
		"role_zh": "雾钟茶馆 · 歇脚与补给",
		"role_en": "Teahouse Inn · Rest & Supplies",
		"town_pos": Vector3(4.4, 0.0, 0.5),
		"rest_cost": REST_COST,
		"offers_shop": true,
		"offers_rest": true,
		"lines_zh": [
			"欢迎回到雾钟茶馆，旅人们。外头暮雾渐浓，先喝盏温茶暖暖身子吧。",
			"北边萤火林径里的林灵近来格外躁动，若要动身前往碎钟祭坛，记得备足余烬回春露与凝灵檀香。",
			"30 金币即可在茶馆安心歇脚回满元气，我这儿也替你们留了几件趁手货色，尽管挑选！"
		],
		"lines_en": [
			"Welcome back to the Mistbell Teahouse, travelers. Dusk mist is thickening outside—warm up first.",
			"The spirits along Firefly Trail have grown restless lately. Stock up on Ember Tonics and Spirit Incense before heading north.",
			"A 30G rest here restores your party completely, and I have fresh blades and charms ready if you wish to browse."
		],
	},
	"elder_shen": {
		"id": "elder_shen",
		"name_zh": "守钟长老 · 沈伯",
		"name_en": "Elder Shen",
		"role_zh": "镇钟守望者 · 第一章委托",
		"role_en": "Clocktower Elder · Chapter 1 Quest",
		"town_pos": Vector3(-2.4, 0.0, -4.4),
		"rest_cost": 0,
		"offers_shop": false,
		"offers_rest": false,
		"quest_giver": true,
		"lines_zh": [
			"听见了吗？古钟的余韵已经断了三夜，山中的《碎钟山神》因裂纹而失了心智。",
			"请先去东侧茶馆找梅姨整备行囊，随后沿北路穿过【萤火林径】，击退迷途的林灵。",
			"唯有让碎钟山神在祭坛中重归静谧，雾钟镇的灯火才能安稳度过今秋。"
		],
		"lines_en": [
			"Do you hear it? The ancient bell has fallen silent for three nights, and the Shattered Bell Spirit now rages in the hills.",
			"Visit Innkeeper Mei at the eastern Teahouse to gear up, then take the northern road through Firefly Trail to quell the roaming spirits.",
			"Only by calming the Bell Spirit at the Sanctum will Mistbell Town's lanterns burn peacefully again."
		],
	},
	"ferry_merchant": {
		"id": "ferry_merchant",
		"name_zh": "渡口行商 · 陆舟",
		"name_en": "Ferry Merchant Lu",
		"role_zh": "石桥旅商 · 破盾要诀",
		"role_en": "Bridge Trader · Battle Tips",
		"town_pos": Vector3(-6.2, 0.0, 2.4),
		"rest_cost": 0,
		"offers_shop": false,
		"offers_rest": false,
		"lines_zh": [
			"走南闯北这么多年，我最信奉两条保命铁律：先试弱点，再攒 BP！",
			"萤火林径的【青苔萤灵】惧怕火、剑与光，【古碑石卫】则忌惮长枪、冰霜与光系招式。",
			"等敌人护盾归零陷入【BREAK 破防】时，再用 [E] 蓄满 BP 倾泻连击，伤害可足足翻倍！"
		],
		"lines_en": [
			"Years of crossing foggy rivers taught me two iron rules: probe weaknesses first, then unleash Boost!",
			"Moss Wisps along Firefly Trail fear Fire, Sword, and Light; Stone Sentinels crack under Spear, Frost, and Light.",
			"Save your BP with [E] until an enemy's shield shatters into BREAK—every strike deals double damage while stunned!"
		],
	},
}

const QUEST_STEPS: Array[Dictionary] = [
	{
		"id": "talk_innkeeper",
		"index": 0,
		"title_zh": "第一章 · 雾钟整备",
		"title_en": "Ch.1 · Mistbell Prep",
		"objective_zh": "前往茶馆拜访梅姨整备补给，随后北行进入萤火林径",
		"objective_en": "Visit Innkeeper Mei at the Teahouse Inn, then head north to Firefly Trail",
	},
	{
		"id": "clear_firefly_trail",
		"index": 1,
		"title_zh": "第一章 · 萤火林径",
		"title_en": "Ch.1 · Firefly Trail",
		"objective_zh": "穿越萤火林径，击退游荡林灵并抵达北侧碎钟祭坛",
		"objective_en": "Traverse Firefly Trail, quell roaming spirits, and reach the North Sanctum",
	},
	{
		"id": "defeat_bell_spirit",
		"index": 2,
		"title_zh": "第一章 · 碎钟山神",
		"title_en": "Ch.1 · Shattered Bell",
		"objective_zh": "在碎钟祭坛破盾击败《碎钟山神》，令雾钟重鸣",
		"objective_en": "Break and defeat the Shattered Bell Spirit to restore Mistbell's chime",
	},
]

static var _enemy_tex_cache: Dictionary = {}


static func get_shop_item(item_id: String) -> Dictionary:
	for item in SHOP_ITEMS:
		if str(item.get("id", "")) == item_id:
			return item
	return {}


static func get_enemy(enemy_id: String) -> Dictionary:
	if ENEMIES.has(enemy_id):
		return ENEMIES[enemy_id]
	return ENEMIES["moss_wisp"]


static func get_npc(npc_id: String) -> Dictionary:
	if NPCS.has(npc_id):
		return NPCS[npc_id]
	return {}


static func get_quest_step(step_key: Variant) -> Dictionary:
	if typeof(step_key) == TYPE_INT:
		var idx := clampi(int(step_key), 0, QUEST_STEPS.size() - 1)
		return QUEST_STEPS[idx]
	var key_str := str(step_key)
	for step in QUEST_STEPS:
		if str(step.get("id", "")) == key_str:
			return step
	return QUEST_STEPS[0]


static func get_quest_banner_text(step_key: Variant, locale: String = "zh") -> String:
	var step := get_quest_step(step_key)
	if locale == "zh":
		return "%s：%s" % [step["title_zh"], step["objective_zh"]]
	return "%s: %s" % [step["title_en"], step["objective_en"]]


static func load_enemy_sprite_texture(enemy_id: String) -> Texture2D:
	if _enemy_tex_cache.has(enemy_id):
		return _enemy_tex_cache[enemy_id]
	var data := get_enemy(enemy_id)
	var sp_path := str(data.get("sprite_path", "res://assets/sprites/boss/boss_bell_spirit.png"))
	var tex: Texture2D = load(sp_path) as Texture2D
	if tex != null:
		_enemy_tex_cache[enemy_id] = tex
	return tex

