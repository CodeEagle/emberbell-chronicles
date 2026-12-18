class_name StoryDirector
extends RefCounted
## Complete Chapter 1 Narrative Script, Story Beats, Post-Victory NPC Reactions,
## Portrait Resolution (WebAssembly-Safe) & End Credits Data (ZH / EN)

const CHAPTER_TITLE_ZH := "第一章 · 碎钟长夜"
const CHAPTER_TITLE_EN := "Chapter 1: Night of the Shattered Bell"
const KEY_ITEM_JADE_BELL_SHARD := "jade_bell_shard"

const SCENE_HEADERS: Dictionary = {
	"opening_prologue": {
		"title_zh": "序幕 · 暮雾裂钟",
		"title_en": "Prologue · The Cracked Mistbell",
	},
	"campfire_banter": {
		"title_zh": "萤火营地 · 炉畔夜话",
		"title_en": "Firefly Camp · Emberside Vows",
	},
	"sentinel_victory": {
		"title_zh": "古碑解封 · 翠钟玉片",
		"title_en": "Ancient Seal · The Jade Bell Shard",
	},
	"boss_confrontation": {
		"title_zh": "碎钟祭坛 · 山神之怒",
		"title_en": "Shattered Sanctum · Wrath of the Bell",
	},
	"boss_phase2_bark": {
		"title_zh": "余烬觉醒 · 破壳之刻",
		"title_en": "Ember Awakening · Shatter the Shell",
	},
	"ending_epilogue": {
		"title_zh": "终幕 · 雾散钟鸣",
		"title_en": "Epilogue · Dawn of the Mistbell",
	},
}

const MOOD_LABELS: Dictionary = {
	"solemn": {"zh": "肃然", "en": "Solemn"},
	"determined": {"zh": "坚定", "en": "Determined"},
	"focused": {"zh": "警觉", "en": "Focused"},
	"calm": {"zh": "沉稳", "en": "Steady"},
	"gentle": {"zh": "轻声", "en": "Gentle"},
	"warm": {"zh": "温润", "en": "Warm"},
	"reflective": {"zh": "追忆", "en": "Reflective"},
	"urgent": {"zh": "急切", "en": "Urgent"},
	"tense": {"zh": "紧绷", "en": "Tense"},
	"fierce": {"zh": "怒鸣", "en": "Fierce"},
	"awestruck": {"zh": "惊叹", "en": "Awestruck"},
	"hopeful": {"zh": "明朗", "en": "Hopeful"},
	"joyful": {"zh": "欣喜", "en": "Joyful"},
}

const SPEAKER_ACCENTS: Dictionary = {
	"lin_jin": Color(0.95, 0.56, 0.30),
	"su_li": Color(0.42, 0.86, 0.95),
	"xuan_tie": Color(0.74, 0.80, 0.90),
	"a_yin": Color(0.98, 0.85, 0.44),
	"innkeeper_mei": Color(0.96, 0.72, 0.44),
	"elder_shen": Color(0.84, 0.74, 0.52),
	"ferry_merchant": Color(0.54, 0.84, 0.76),
	"boss_bell_spirit": Color(0.94, 0.38, 0.34),
}

const FALLBACK_SPRITE_PATHS: Dictionary = {
	"lin_jin": ["res://assets/sprites/party/hero_lin_jin.png"],
	"su_li": ["res://assets/sprites/party/hero_su_li.png"],
	"xuan_tie": ["res://assets/sprites/party/hero_xuan_tie.png"],
	"a_yin": ["res://assets/sprites/party/hero_a_yin.png"],
	"innkeeper_mei": ["res://assets/sprites/cast/cast_innkeeper_mei.png"],
	"elder_shen": ["res://assets/sprites/cast/cast_elder_shen.png"],
	"ferry_merchant": [
		"res://assets/sprites/cast/cast_ferry_merchant.png",
		"res://assets/sprites/cast/cast_elder_shen.png",
	],
	"boss_bell_spirit": ["res://assets/sprites/boss/boss_bell_spirit.png"],
	"moss_wisp": ["res://assets/sprites/cast/cast_moss_wisp.png"],
	"stone_sentinel": ["res://assets/sprites/cast/cast_stone_sentinel.png"],
}

const CUTSCENES: Dictionary = {
	"opening_prologue": [
		{
			"speaker_id": "elder_shen",
			"name_zh": "守钟长老 · 沈伯",
			"name_en": "Elder Shen",
			"mood": "solemn",
			"text_zh": "暮雾压镇的第三夜，古雾钟终究裂开了一道深痕。青铜余韵断绝之后，山谷里的孤灯再也压不住北境渗来的寒潮。",
			"text_en": "On the third night beneath the twilight mist, the ancient Mistbell finally split. Without its bronze resonance, our valley lanterns can no longer hold back the northern chill.",
		},
		{
			"speaker_id": "lin_jin",
			"name_zh": "林烬 · 守钟剑士",
			"name_en": "Lin Jin · Bellblade",
			"mood": "determined",
			"text_zh": "沈伯，雾钟熄不了。只要这柄余烬铁剑还在手，我便亲自踏上北道，把断绝的钟火重新点燃。",
			"text_en": "Elder, the Mistbell will not go dark. As long as this ember blade remains in my hand, I swear to walk the northern road and rekindle its flame.",
		},
		{
			"speaker_id": "su_li",
			"name_zh": "苏璃 · 提灯术师",
			"name_en": "Su Li · Lantern Mage",
			"mood": "focused",
			"text_zh": "我的提灯刚捕捉到一阵紊乱的共鸣波——沿着北侧的萤火林径一路向上，无数失控的灵火正在回应碎钟的裂纹。",
			"text_en": "My lantern just caught a fractured resonance wave—all along Firefly Trail to the north, stray spirit echoes are answering the cracks in the bell.",
		},
		{
			"speaker_id": "xuan_tie",
			"name_zh": "玄铁 · 断桥枪卫",
			"name_en": "Xuan Tie · Bridge Lancer",
			"mood": "calm",
			"text_zh": "别轻敌。林径深处守着历代遗留的古桥石卫，没看清它们的护盾弱点前，贸然硬闯只会白白折损气力。",
			"text_en": "Stay sharp. Ancient bridge wardens still patrol deep inside that trail. Charge blindly before reading their shield weaknesses, and we will bleed for nothing.",
		},
		{
			"speaker_id": "a_yin",
			"name_zh": "阿音 · 聆钟巫女",
			"name_en": "A-Yin · Bell Maiden",
			"mood": "gentle",
			"text_zh": "请听……那道从祭坛传来的低鸣并不带着恶意，更像是被困在裂铜里的呜咽。山神不是在憎恨我们，它正在承受剧痛。",
			"text_en": "Listen closely... that low hum from the sanctum carries no malice—it sounds like weeping trapped inside cracked bronze. The Mountain Spirit is not hateful; it is in pain.",
		},
		{
			"speaker_id": "lin_jin",
			"name_zh": "林烬 · 守钟剑士",
			"name_en": "Lin Jin · Bellblade",
			"mood": "determined",
			"text_zh": "好，既然如此，先去东侧雾钟茶馆向梅姨整备行囊，再一同穿过萤火林径。今夜，我们去替山神解开这份苦厄。",
			"text_en": "Then our path is clear. Let us resupply at Mei's Teahouse to the east, then cross Firefly Trail together. Tonight, we free the Mountain Spirit from its torment.",
		},
	],
	"campfire_banter": [
		{
			"speaker_id": "su_li",
			"name_zh": "苏璃 · 提灯术师",
			"name_en": "Su Li · Lantern Mage",
			"mood": "warm",
			"text_zh": "趁萤火还暖，大家先喝一口梅姨临行前装进陶壶的余烬姜茶吧。林间夜露太重，灵力可经不起寒气磨蚀。",
			"text_en": "While the fireflies keep the glade warm, take a cup of the ember-ginger tea Mei packed for us. The night dew runs thick out here, and our focus cannot afford the chill.",
		},
		{
			"speaker_id": "a_yin",
			"name_zh": "阿音 · 聆钟巫女",
			"name_en": "A-Yin · Bell Maiden",
			"mood": "reflective",
			"text_zh": "小时候，我总躲在雾钟祠堂的回廊下听钟。那时我曾悄悄许愿，只要钟声还在，迷路的人就永远找得到回家的路。",
			"text_en": "When I was small, I used to sit beneath the Mistbell Shrine eaves and listen to every chime. I made a quiet vow back then—that as long as the bell sang, no lost traveler would ever miss home.",
		},
		{
			"speaker_id": "xuan_tie",
			"name_zh": "玄铁 · 断桥枪卫",
			"name_en": "Xuan Tie · Bridge Lancer",
			"mood": "reflective",
			"text_zh": "十年前劈裂古桥的那场暴雷夜，也是钟声撑住了河岸的最后一盏灯。我这杆旧枪，本就是为了还那一夜的情才握到今天。",
			"text_en": "Ten years ago, on the storm-torn night that cracked the old bridge, it was that very bell that kept the riverbank lantern alive. I still carry this lance to repay the debt of that night.",
		},
		{
			"speaker_id": "lin_jin",
			"name_zh": "林烬 · 守钟剑士",
			"name_en": "Lin Jin · Bellblade",
			"mood": "warm",
			"text_zh": "原来每个人行囊里，都藏着一段与古钟有关的旧事。有你们并肩在侧，这一程长夜倒也没那么冷了。",
			"text_en": "So every one of us carries an old promise tied to that bell. With the three of you beside me, this long night feels far less cold.",
		},
		{
			"speaker_id": "a_yin",
			"name_zh": "阿音 · 聆钟巫女",
			"name_en": "A-Yin · Bell Maiden",
			"mood": "hopeful",
			"text_zh": "火光稳了，心神也澄明了不少。待会儿踏入祭坛，就让我们的呼吸与钟律合拍，一起把黎明迎回来吧。",
			"text_en": "The embers burn steady, and our spirits feel clearer already. When we step into the sanctum, let us match our breath to the chime and bring the dawn home together.",
		},
	],
	"sentinel_victory": [
		{
			"speaker_id": "xuan_tie",
			"name_zh": "玄铁 · 断桥枪卫",
			"name_en": "Xuan Tie · Bridge Lancer",
			"mood": "calm",
			"text_zh": "石卫的护阵彻底碎裂了。看它胸口石匣里落出来的那枚青光碎片——正是失落多年的【翠钟玉片】！",
			"text_en": "The sentinel's ward has crumbled completely. Look at the jade fragment gleaming from its stone chest—that is the long-lost Jade Bell Shard!",
		},
		{
			"speaker_id": "su_li",
			"name_zh": "苏璃 · 提灯术师",
			"name_en": "Su Li · Lantern Mage",
			"mood": "awestruck",
			"text_zh": "玉片一入手，北端祭坛石门的封印纹路便逐一亮起了！古碑石卫并非有意阻拦，它只是在等候能唤醒玉片共鸣的旅人。",
			"text_en": "The moment we picked it up, the seal runes along the Northern Sanctum Gate flared awake! The sentinel was never guarding out of malice—it waited for travelers who could resonate with the shard.",
		},
		{
			"speaker_id": "lin_jin",
			"name_zh": "林烬 · 守钟剑士",
			"name_en": "Lin Jin · Bellblade",
			"mood": "determined",
			"text_zh": "收好翠钟玉片。前方就是碎钟祭坛——全员整装，去会一会沉眠在裂钟之下的山神！",
			"text_en": "Keep the Jade Bell Shard close. The Shattered Bell Sanctum lies just ahead—ready your arms, everyone. It is time to face the Mountain Spirit!",
		},
	],
	"boss_confrontation": [
		{
			"speaker_id": "boss_bell_spirit",
			"name_zh": "碎钟山神",
			"name_en": "Shattered Bell Spirit",
			"mood": "fierce",
			"text_zh": "嗡——！！裂纹未愈，钟火已熄……凡人，竟敢踏入崩鸣之坛，直视千载古铜的怒火么？！",
			"text_en": "BONG—!! The fracture bleeds, the ember fades... Mortals, dare you step upon the broken altar and meet the wrath of a thousand-year bronze?!",
		},
		{
			"speaker_id": "xuan_tie",
			"name_zh": "玄铁 · 断桥枪卫",
			"name_en": "Xuan Tie · Bridge Lancer",
			"mood": "tense",
			"text_zh": "好重的音压！它的青铜外壳厚得惊人，先稳住阵脚，瞄准剑、枪、霜、光四系破绽击碎护盾！",
			"text_en": "What crushing resonance! Its bronze shell is immense—hold the line and hammer its Sword, Spear, Frost, and Light weaknesses to shatter that guard!",
		},
		{
			"speaker_id": "a_yin",
			"name_zh": "阿音 · 聆钟巫女",
			"name_en": "A-Yin · Bell Maiden",
			"mood": "urgent",
			"text_zh": "我看见了！在它青铜心口正中，死死嵌着一根漆黑的雾棘！正是那道黑雾裂刺扭曲了山神的灵智！",
			"text_en": "I see it! Driven deep into its bronze heart is a splinter of black mist! That corrupted thorn is what twists the Mountain Spirit's mind!",
		},
		{
			"speaker_id": "su_li",
			"name_zh": "苏璃 · 提灯术师",
			"name_en": "Su Li · Lantern Mage",
			"mood": "focused",
			"text_zh": "霜灯已点亮它的灵脉节点！只要趁破防的一瞬将 BP 蓄至巅峰，就能一口气震碎包裹心口的腐浊铜壳！",
			"text_en": "My frost lantern has marked its spirit veins! The instant its guard breaks, unleash full Boost to crack open the corrupted shell around its heart!",
		},
		{
			"speaker_id": "lin_jin",
			"name_zh": "林烬 · 守钟剑士",
			"name_en": "Lin Jin · Bellblade",
			"mood": "determined",
			"text_zh": "听见了吗，山神！这一剑不为毁灭，只为斩断束缚你的黑雾枷锁——全员，拔剑破钟！",
			"text_en": "Hear me, Mountain Spirit! This blade strikes not to destroy you, but to shatter the black-mist chains binding your heart—everyone, break the shell!",
		},
	],
	"boss_phase2_bark": [
		{
			"speaker_id": "boss_bell_spirit",
			"name_zh": "碎钟山神",
			"name_en": "Shattered Bell Spirit",
			"mood": "fierce",
			"text_zh": "咔嚓——！！余烬核心正在灼烧……若你们真有承接古钟之重的心志，便接下这记【赤烬崩钟】吧！",
			"text_en": "KRACK—!! The ember core ignites... If your resolve can truly bear the weight of the ancient bell, then endure this Crimson Bell Cataclysm!",
		},
		{
			"speaker_id": "a_yin",
			"name_zh": "阿音 · 聆钟巫女",
			"name_en": "A-Yin · Bell Maiden",
			"mood": "urgent",
			"text_zh": "黑雾裂刺已经松动了！林烬，趁它的余烬核心袒露出来，再破一次护盾就能彻底净化山神！",
			"text_en": "The black-mist splinter is loosening! Lin Jin, its ember core is exposed—break its shield once more and we will purify the Spirit completely!",
		},
	],
	"ending_epilogue": [
		{
			"speaker_id": "a_yin",
			"name_zh": "阿音 · 聆钟巫女",
			"name_en": "A-Yin · Bell Maiden",
			"mood": "joyful",
			"text_zh": "黑雾散开了……你们看，碎钟山神化作漫天金烬归入山脉，沉寂三夜的雾钟终于在晨光里重新敲响了！",
			"text_en": "The black mist is clearing... Look—the Bell Spirit returns to the ridge as golden embers, and after three silent nights, the Mistbell chimes across the dawn valley once more!",
		},
		{
			"speaker_id": "elder_shen",
			"name_zh": "守钟长老 · 沈伯",
			"name_en": "Elder Shen",
			"mood": "warm",
			"text_zh": "多么清越的钟声啊……整座雾钟镇的灯火都安稳下来了。四位年轻的旅人，雾钟镇世代铭记你们今夜的恩情。",
			"text_en": "What a clear, soaring chime... Every lantern in Mistbell Town burns peacefully again. Young travelers, our town will remember your mercy tonight for generations.",
		},
		{
			"speaker_id": "xuan_tie",
			"name_zh": "玄铁 · 断桥枪卫",
			"name_en": "Xuan Tie · Bridge Lancer",
			"mood": "calm",
			"text_zh": "朝阳落到古桥石栏上了。十年前欠下的那份钟声人情，总算在今日堂堂正正还清了一半。",
			"text_en": "Morning gold has reached the old bridge stones. That debt I owed the bell ten years ago—I can finally say half of it is squarely repaid.",
		},
		{
			"speaker_id": "su_li",
			"name_zh": "苏璃 · 提灯术师",
			"name_en": "Su Li · Lantern Mage",
			"mood": "focused",
			"text_zh": "不过……刚才抽离山神心口的黑雾裂刺并未凭空消失。我的提灯火苗正指着更北方的雪岭，那边还有另一口古钟在低声回响。",
			"text_en": "Yet... the black-mist splinter we pulled from the Spirit did not simply vanish. My lantern flame leans toward the northern snow peaks—another ancient bell is echoing from beyond the pass.",
		},
		{
			"speaker_id": "lin_jin",
			"name_zh": "林烬 · 守钟剑士",
			"name_en": "Lin Jin · Bellblade",
			"mood": "hopeful",
			"text_zh": "看来，雾钟只是漫长旅途的第一声序曲。等回茶馆喝过梅姨的庆功热茶，我们便整装北上，去查明黑雾真正的源头。",
			"text_en": "Then Mistbell was only the opening chime of a far longer journey. Once we share a celebratory pot of tea at Mei's inn, we march north to uncover where that black mist truly begins.",
		},
		{
			"speaker_id": "a_yin",
			"name_zh": "阿音 · 聆钟巫女",
			"name_en": "A-Yin · Bell Maiden",
			"mood": "hopeful",
			"text_zh": "嗯！无论前路还有几座失声的钟楼，只要我们四人同行，余烬就永远不会熄灭。——第一章《碎钟长夜》，就此落幕。",
			"text_en": "Yes! No matter how many silent bell towers wait beyond the mist, as long as the four of us walk together, the ember will never die. Thus closes Chapter 1: Night of the Shattered Bell.",
		},
	],
}

const POST_VICTORY_NPC_LINES: Dictionary = {
	"innkeeper_mei": {
		"name_zh": "茶馆掌柜 · 梅姨",
		"name_en": "Innkeeper Mei",
		"lines_zh": [
			"听见方才那一声通透的晨钟了吗？茶炉里的炭火都跟着旺了几分，雾钟镇终于真正天亮啦！",
			"你们四位平安归来就是最好的喜讯！快坐下歇歇，今日热茶管够，行囊补给也随时替你们备着。",
			"听说苏璃姑娘的提灯又感应到了北岭的钟影……临行前可别忘了再多带几瓶余烬回春露！"
		],
		"lines_en": [
			"Did you hear that crystal-clear morning chime? Even my tea hearth flared brighter—dawn has truly returned to Mistbell Town!",
			"Seeing all four of you walk back safe is the finest news I could ask for! Sit and rest awhile; hot tea flows freely today, and my shelves remain open for you.",
			"I heard Su Li's lantern caught another echo from the northern peaks... Do not leave without packing extra Ember Tonics for the road ahead!"
		],
	},
	"elder_shen": {
		"name_zh": "守钟长老 · 沈伯",
		"name_en": "Elder Shen",
		"lines_zh": [
			"古钟的裂纹虽未完全弥合，但流淌其中的灵韵已经重归温润平和。山神得以安息，全赖你们仁心与勇气。",
			"那枚自山神心口坠落的黑雾裂刺，恐怕源自北境失落的【霜钟古刹】——旧典里曾记载过类似的灾兆。",
			"雾钟镇永远是你们的归处。待整备周全之时，便带着此地的晨光，去续写下一章旅途吧。"
		],
		"lines_en": [
			"Though the hairline crack still marks the bronze, the bell's spirit now rings warm and serene. The Mountain Spirit rests in peace thanks to your courage and mercy.",
			"That splinter of black mist pulled from its heart likely traces back to the lost Frostbell Monastery in the north—our oldest scrolls warned of such omens.",
			"Mistbell Town will always be a harbor for you four. Whenever you are ready, carry this morning's light into the next chapter of your journey."
		],
	},
	"ferry_merchant": {
		"name_zh": "渡口行商 · 陆舟",
		"name_en": "Ferry Merchant Lu",
		"lines_zh": [
			"哈哈，好身手！我在石桥渡口远远瞧见金烬冲霄，就知道你们把那尊青铜大块头的护盾敲得粉碎！",
			"晨雾一散，南北渡船午后就能复航，我的商队也能重新往北岭运货啦——这单生意可全托你们的福！",
			"往后若去了北边更险峻的古道，记住我的老话：破防叠满 BP 永远是最划算的买卖，祝你们一路顺风！"
		],
		"lines_en": [
			"Haha, splendid work! I watched those golden embers rise from the bridge pier and knew right away you had shattered that bronze titan's guard!",
			"With the dusk mist lifted, the river ferries resume this afternoon and my caravan can run north again—I owe this whole season's trade to you four!",
			"When you brave the steeper roads to the north, keep my old motto close: Break first, full Boost second—still the best bargain in the realm. Safe travels!"
		],
	},
}

const CREDITS_LINES_ZH: Array[String] = [
	"《烬钟旅人 · Emberbell Chronicles》",
	"第一章 · 碎钟长夜  —  剧情完结",
	"",
	"◆ 旅途主角 ◆",
	"林烬（守钟剑士） · 苏璃（提灯术师）",
	"玄铁（断桥枪卫） · 阿音（聆钟巫女）",
	"",
	"◆ 雾钟镇群像 ◆",
	"茶馆掌柜 梅姨 · 守钟长老 沈伯 · 渡口行商 陆舟",
	"",
	"◆ 制作与引擎 ◆",
	"叙事导演与演出设计：Emberbell Chronicles 制作组",
	"HD-2D 美术、程序音效与战斗系统：Godot 4.8",
	"",
	"◆ 下章预告 ◆",
	"第二章《霜钟雪岭》——北境钟鸣，未完待续……",
]

const CREDITS_LINES_EN: Array[String] = [
	"Emberbell Chronicles",
	"Chapter 1: Night of the Shattered Bell  —  Story Clear",
	"",
	"◆ Featured Travelers ◆",
	"Lin Jin (Bellblade) · Su Li (Lantern Mage)",
	"Xuan Tie (Bridge Lancer) · A-Yin (Bell Maiden)",
	"",
	"◆ People of Mistbell Town ◆",
	"Innkeeper Mei · Elder Shen · Ferry Merchant Lu",
	"",
	"◆ Production & Engine ◆",
	"Narrative Direction & Cinematics: Emberbell Chronicles Team",
	"HD-2D Art, Procedural Audio & Combat System: Godot 4.8",
	"",
	"◆ Next Chapter Preview ◆",
	"Chapter 2: Frostbell Ridge — Northern echoes await...",
]


static func has_cutscene(scene_key: String) -> bool:
	return CUTSCENES.has(scene_key)


static func get_cutscene(scene_key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not CUTSCENES.has(scene_key):
		return result
	var raw_lines: Array = CUTSCENES[scene_key]
	for item in raw_lines:
		if typeof(item) == TYPE_DICTIONARY:
			result.append((item as Dictionary).duplicate(true))
	return result


static func get_scene_header(scene_key: String, locale: String = "zh") -> String:
	var chap := CHAPTER_TITLE_ZH if locale == "zh" else CHAPTER_TITLE_EN
	if SCENE_HEADERS.has(scene_key):
		var meta: Dictionary = SCENE_HEADERS[scene_key]
		var sub := str(meta.get("title_zh" if locale == "zh" else "title_en", ""))
		if not sub.is_empty():
			return "◆ %s  |  %s ◆" % [chap, sub]
	return "◆ %s ◆" % chap


static func get_mood_label(mood: String, locale: String = "zh") -> String:
	if MOOD_LABELS.has(mood):
		var entry: Dictionary = MOOD_LABELS[mood]
		return str(entry.get("zh" if locale == "zh" else "en", ""))
	return ""


static func get_speaker_accent_color(speaker_id: String) -> Color:
	if SPEAKER_ACCENTS.has(speaker_id):
		return SPEAKER_ACCENTS[speaker_id]
	return Color(0.84, 0.70, 0.42)


static func get_post_victory_npc_lines(npc_id: String) -> Dictionary:
	if POST_VICTORY_NPC_LINES.has(npc_id):
		return (POST_VICTORY_NPC_LINES[npc_id] as Dictionary).duplicate(true)
	return {}


static func get_credits_lines(locale: String = "zh") -> Array[String]:
	if locale == "zh":
		return CREDITS_LINES_ZH.duplicate()
	return CREDITS_LINES_EN.duplicate()


static func get_portrait_path(speaker_id: String) -> String:
	var clean_id := speaker_id.strip_edges().to_lower()
	if clean_id.is_empty():
		return ""
	var dedicated_path := "res://assets/sprites/portraits/portrait_%s.png" % clean_id
	if ResourceLoader.exists(dedicated_path):
		return dedicated_path
	if FALLBACK_SPRITE_PATHS.has(clean_id):
		var candidates: Array = FALLBACK_SPRITE_PATHS[clean_id]
		for item in candidates:
			var fallback_path := str(item)
			if ResourceLoader.exists(fallback_path):
				return fallback_path
	return ""
