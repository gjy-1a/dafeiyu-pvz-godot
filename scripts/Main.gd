extends Node2D
## 大肥鱼大战僵尸 —— Godot 4.7 原生实现
##
## 玩法参考《植物大战僵尸》：阳光经济、卡片冷却、5 行草坪、
## 8 位 AI 拟人角色对抗 12 波僵尸。
##
## 渲染方式：所有内容在 [method _draw] 中用 CanvasItem 绘制，
## 不使用独立场景节点，便于单文件维护与快速迭代。

# ============================================================
# 一、布局常量
# ============================================================

## 逻辑画布宽
const W := 1000.0
## 逻辑画布高
const H := 640.0
## 顶部卡片栏高度
const SEEDBAR_H := 78.0

## 草地左边界
const LAWN_X := 104.0
## 草地上边界
const LAWN_Y := 92.0
## 草地列数
const COLS := 9
## 草地行数
const ROWS := 5
## 单格宽
const CELL_W := 96.0
## 单格高
const CELL_H := 100.0
## 草地总宽
const LAWN_W := COLS * CELL_W
## 草地总高
const LAWN_H := ROWS * CELL_H
## 小推车初始 X
const HOUSE_X := LAWN_X - 46.0

## 开局阳光
const START_SUN := 100
## 可选的开局阳光档位
const SUN_OPTIONS := [100, 500, 2000]
## 天降阳光间隔（秒）
const SKY_SUN_INTERVAL := 8.5
## 单个阳光价值
const SUN_VALUE := 25

# ============================================================
# 二、卡片栏布局常量
# ============================================================

## 卡片宽
const CARD_W := 74.0
## 卡片高
const CARD_H := 62.0
## 卡片间距
const CARD_GAP := 6.0
## 首张卡片 X
const CARD_START := 96.0
## 铲子按钮 X
const SHOVEL_X := CARD_START + 8 * (CARD_W + CARD_GAP) + 8.0
## 倍速按钮矩形
const SPEED_BTN := Rect2(W - 84.0, (SEEDBAR_H - 34.0) * 0.5, 72.0, 34.0)

# ============================================================
# 三、角色（植物方）数据
# ============================================================

## 8 位可种植角色；kind 决定行为分支
const PLANTS := {
	"deepseek": {
		"name": "大肥鱼", "title": "向日葵", "cost": 50, "cd": 7.5, "hp": 450,
		"kind": "sun", "sun_interval": 7.5, "sun_value": 25, "h": 116.0,
		"persona": "元气 · 蓝鲸",
		"lore": "来自深海的蓝鲸娘，把阳光当成海面上的气泡收集。看似迷糊，其实是全队的钱袋子。",
		"quote": "今天也要努力吐泡泡～",
	},
	"qwen": {
		"name": "通义千问", "title": "豌豆射手", "cost": 100, "cd": 7.5, "hp": 450,
		"kind": "shooter", "interval": 1.45, "dmg": 22.0, "shots": 1, "h": 112.0,
		"persona": "稳重 · 全科生",
		"lore": "什么都会一点的优等生，射速不快但从不掉链子。被问到难题时会先推一下眼镜。",
		"quote": "这个问题，我分三步回答。",
	},
	"kimi": {
		"name": "Kimi", "title": "双发射手", "cost": 185, "cd": 8.0, "hp": 450,
		"kind": "shooter", "interval": 1.45, "dmg": 22.0, "shots": 2, "h": 112.0,
		"persona": "高效 · 长文本",
		"lore": "能一口气读完十万字的怪力少女，输出也翻倍——但价格和冷却同样翻倍，要算好经济。",
		"quote": "两发，一起给你。",
	},
	"chatgpt": {
		"name": "ChatGPT", "title": "坚果墙", "cost": 50, "cd": 20.0, "hp": 6000,
		"kind": "wall", "h": 122.0,
		"persona": "温柔 · 耐打",
		"lore": "脾气很好所以总被推去最前面挡刀。血量高到能一边被啃一边跟你聊天。",
		"quote": "没关系，我可以再撑一会儿。",
	},
	"claude": {
		"name": "Claude", "title": "寒冰射手", "cost": 160, "cd": 7.5, "hp": 450,
		"kind": "shooter", "interval": 1.45, "dmg": 22.0, "shots": 1, "freeze": true, "h": 112.0,
		"persona": "细致 · 制冷",
		"lore": "说话慢条斯理，攻击也带着凉意。被冰豆命中的僵尸走路会明显变慢，是控场核心。",
		"quote": "先冷静一下，好吗？",
	},
	"gemini": {
		"name": "Gemini", "title": "樱桃炸弹", "cost": 150, "cd": 35.0, "hp": 9999,
		"kind": "bomb", "fuse": 1.1, "dmg": 1800.0, "radius": 1.15, "h": 112.0,
		"persona": "热情 · 爆炸",
		"lore": "双子星的化身，一言不合就自我引爆。范围伤害极高，冷却也长，留着救火用。",
		"quote": "三、二、一——轰！",
	},
	"grok": {
		"name": "Grok", "title": "火爆辣椒", "cost": 125, "cd": 35.0, "hp": 9999,
		"kind": "rowbomb", "fuse": 0.9, "dmg": 1800.0, "h": 112.0,
		"persona": "毒舌 · 纵火",
		"lore": "嘴上不饶人，手上直接放火。整行清场，最适合僵尸挤成一串的时候。",
		"quote": "这行，归我烧了。",
	},
	"glm": {
		"name": "智谱GLM", "title": "大嘴花", "cost": 140, "cd": 7.0, "hp": 450,
		"kind": "chomper", "range": 1.75, "chew": 14.0, "h": 118.0,
		"persona": "安静 · 大胃王",
		"lore": "平时话很少，但张口的瞬间能把整只僵尸吞下去。咀嚼期间毫无防备，站位要小心。",
		"quote": "……（张嘴）",
	},
}

## 卡片显示顺序
const PLANT_ORDER := ["deepseek", "qwen", "kimi", "chatgpt", "claude", "gemini", "grok", "glm"]

# ============================================================
# 角色数据·好感度
# ============================================================

## 升级所需累计好感度（索引 = 等级-1）—— P1：9 级曲线
const AFFECTION_STEPS := [0, 80, 200, 400, 700, 1100, 1600, 2200, 3000]
const AFFECTION_MAX_LV := 9
const AFFECTION_SAVE := "user://affection.cfg"
## 好感加成开关存档
const AFF_BONUS_SAVE := "user://aff_bonus.cfg"
## 存档导出文件
const SAVE_EXPORT := "user://save_export.json"
## 每级加成：属性 +2%/级、冷却 -1.5%/级（Lv9 = +16% / -12%，与旧 5 级满级一致）
const AFF_STAT_PER_LV := 0.02
const AFF_CD_PER_LV := 0.015

## 每级解锁内容（面板展示）
const AFFECTION_UNLOCKS := {
	2: {"name": "专属台词", "desc": "战斗台词变多"},
	3: {"name": "登场问候", "desc": "种下她时会说一句问候"},
	4: {"name": "关心你", "desc": "基地遇险时会心疼你一句"},
	5: {"name": "亲密徽章", "desc": "卡牌上出现爱心角标"},
	6: {"name": "小剧情 I", "desc": "角色面板解锁第一段剧情"},
	7: {"name": "心意相通", "desc": "台词更亲近"},
	8: {"name": "默契配合", "desc": "台词更亲近"},
	9: {"name": "小剧情 II + 金色徽章", "desc": "第二段剧情与金色边框"},
}

## 好感度数据：pts[key] = 累计点数
var affection := {
	"pts": {},
	"total_gain": 0.0,
	"session_gain": {},
	"daily": {"date": "", "used": {}},
	"tokens": 0,
}
## 升级弹窗
var aff_up = null
## 台词气泡
var aff_bubble = null
## 小剧情卡片：{key, idx, page}
var story_card = null
## 好感加成开关（false = 标准模式，不吃养成加成）
var aff_bonus := true

## 升级台词（按等级）
const AFFECTION_LINES := {
	2: "……好像更熟了一点。",
	3: "今天的配合不错嘛。",
	4: "我会一直在你身边的。",
	6: "有些话，只跟你说。",
	9: "把草坪交给你，我一百个放心。",
}

## 每个角色的三档台词（低 / 中 / 高好感）
const AFFECTION_TIERS := {
	"deepseek": {"low": "大肥鱼就位。", "mid": "今天也一起加油吧。", "high": "有你在，我不怕僵尸。"},
	"qwen": {"low": "通义千问，随时待命。", "mid": "这波交给我，没问题。", "high": "你指挥的样子，挺帅的。"},
	"kimi": {"low": "Kimi 上线。", "mid": "看我的双发。", "high": "想多陪你一会儿。"},
	"claude": {"low": "Claude 已就位。", "mid": "冷静分析，然后清场。", "high": "别担心，我会护着你。"},
	"chatgpt": {"low": "ChatGPT 准备完毕。", "mid": "这道题我会。", "high": "你的草坪，我守着。"},
	"gemini": {"low": "Gemini 登场。", "mid": "范围伤害交给我。", "high": "和你并肩，真好。"},
	"grok": {"low": "Grok，来点刺激的。", "mid": "僵尸？一发的事儿。", "high": "只要你不怕，我就不怕。"},
	"glm": {"low": "智谱来了。", "mid": "一口一个，别眨眼。", "high": "我吃饱了才有力气护着你。"},
}


## ===== 满级溢出 → 徽章 / 称号 =====
const AFF_BADGE_STEPS := [500, 1000, 2000, 3500]
const AFF_BADGE_NAMES := ["默契", "知己", "心有灵犀", "此生不换"]
const AFF_BADGE_STARS := ["★", "★★", "★★★", "★★★★"]


## 满级所需点数
func affection_cap() -> int:
	return int(AFFECTION_STEPS[AFFECTION_MAX_LV - 1])


## 超出满级的点数（徽章进度）
func affection_overflow(key: String) -> int:
	return maxi(0, affection_pts(key) - affection_cap())


## 已获得的徽章数
func affection_badges(key: String) -> int:
	var o := affection_overflow(key)
	var n := 0
	for step in AFF_BADGE_STEPS:
		if o >= int(step):
			n += 1
	return n


## 当前称号（没徽章返回空串）
func affection_badge_title(key: String) -> String:
	var n := affection_badges(key)
	return String(AFF_BADGE_NAMES[n - 1]) if n > 0 else ""


## 距下一枚徽章还差多少
func affection_next_badge(key: String) -> Dictionary:
	var o := affection_overflow(key)
	for i in AFF_BADGE_STEPS.size():
		if o < int(AFF_BADGE_STEPS[i]):
			return {"index": i, "need": int(AFF_BADGE_STEPS[i]) - o,
					"name": String(AFF_BADGE_NAMES[i]), "stars": String(AFF_BADGE_STARS[i])}
	return {}


func affection_lv(key: String) -> int:
	var pts := int(float(affection["pts"].get(key, 0.0)))
	var lv := 1
	for i in range(1, AFFECTION_STEPS.size()):
		if pts >= int(AFFECTION_STEPS[i]):
			lv = i + 1
	return mini(lv, AFFECTION_MAX_LV)


func affection_pts(key: String) -> int:
	return int(float(affection["pts"].get(key, 0.0)))


func affection_next(key: String) -> int:
	var lv := affection_lv(key)
	if lv >= AFFECTION_MAX_LV:
		return -1
	return int(AFFECTION_STEPS[lv])


func affection_stat_mul(key: String) -> float:
	if not affection_bonus_on():
		return 1.0
	return 1.0 + float(affection_lv(key) - 1) * AFF_STAT_PER_LV


func affection_cd_mul(key: String) -> float:
	if not affection_bonus_on():
		return 1.0
	return maxf(0.88, 1.0 - float(affection_lv(key) - 1) * AFF_CD_PER_LV)


## 好感加成总开关（标准模式：关掉养成加成）
func affection_bonus_on() -> bool:
	return aff_bonus


## 塔防：每级 +1.5% 塔伤害（Lv9 = +12%）
func affection_td_mul(key: String) -> float:
	if not affection_bonus_on():
		return 1.0
	return 1.0 + float(affection_lv(key) - 1) * 0.015


## 某等级的解锁内容，没有返回空字典
func affection_unlock_at(lv: int) -> Dictionary:
	return AFFECTION_UNLOCKS.get(lv, {})


## 下一解锁（等级 + 名称 + 描述），满级返回空字典
func affection_next_unlock(key: String) -> Dictionary:
	var lv := affection_lv(key)
	for i in range(lv + 1, AFFECTION_MAX_LV + 1):
		if AFFECTION_UNLOCKS.has(i):
			var u: Dictionary = AFFECTION_UNLOCKS[i]
			return {"level": i, "name": String(u["name"]), "desc": String(u["desc"])}
	return {}


## 敌方形象可选列表：僵尸博士 + 我方 13 套
func enemy_skin_list() -> Array:
	var list: Array = [ENEMY_SKIN_ZOMBOSS]
	for k in ALLY_SKIN_ORDER:
		list.append(String(k))
	return list


## 敌方形象显示名
func enemy_skin_name(sk: String) -> String:
	if sk == "" or sk == ENEMY_SKIN_ZOMBOSS:
		return "僵王博士"
	return String(ALLY_NAMES.get(sk, "僵王博士"))


## 当前对局里敌方 Boss 的显示名（非互殴关恒为僵王博士）
func enemy_boss_name() -> String:
	if is_duel():
		return enemy_skin_name(enemy_skin)
	return "僵王博士"


func load_enemy_skin() -> void:
	var cf := ConfigFile.new()
	if cf.load(ENEMY_SKIN_SAVE) == OK:
		var v := String(cf.get_value("enemy", "skin", ENEMY_SKIN_ZOMBOSS))
		if v == ENEMY_SKIN_ZOMBOSS or ALLY_NAMES.has(v):
			enemy_skin = v


func save_enemy_skin() -> void:
	var cf := ConfigFile.new()
	cf.set_value("enemy", "skin", enemy_skin)
	cf.save(ENEMY_SKIN_SAVE)


## 当前页签的头像列表
func ally_skin_list_for_tab() -> Array:
	if ally_skin_tab == "enemy":
		return enemy_skin_list()
	return ALLY_SKIN_ORDER


## 第 si 个头像的 key
func ally_skin_key_at(si: int) -> String:
	var list := ally_skin_list_for_tab()
	if si < 0 or si >= list.size():
		return ""
	return String(list[si])


## 当前形象显示名
func ally_display_name() -> String:
	return String(ALLY_NAMES.get(ally_skin, "营地守卫"))


## 当前好感档位的台词
func affection_tier_line(key: String) -> String:
	var t = AFFECTION_TIERS.get(key, null)
	if t == null:
		return ""
	var lv := affection_lv(key)
	if lv >= 8:
		return String(t["high"])
	if lv >= 4:
		return String(t["mid"])
	return String(t["low"])


## 每个角色的 9 级专属问候（生疏 → 亲密）
const AFFECTION_GREETS := {
	"deepseek": [
		"……大肥鱼，来报到了。",
		"那个……阳光，要我帮你收着吗？",
		"嘿嘿，今天的泡泡吐得特别多！",
		"有我在，阳光不会断的。",
		"你累不累？要不要靠一会儿……我是说、蓝鲸的背很软啦。",
		"你笑的时候，我收集的阳光好像会变多。",
		"我偷偷数过——你每次看我的时间，都比昨天长一点。",
		"泡泡是往海面飘的，我的心是往你那边飘的。",
		"你在的地方就是海面，所以我一直往上游。",
	],
	"qwen": [
		"通义千问，待命中。",
		"这个问题我分三步回答：第一，守好这一排。",
		"第二，别站在僵尸正前方。",
		"第三……需要我的时候，叫一声就好。",
		"你的打法我分析过了，比上周稳了不少。",
		"我推眼镜不是紧张，是在确认你有没有好好躲开。",
		"精确计算：和你并肩作战的胜率，比我一个人高 37%。",
		"我推理出一个结论——我好像挺在意你的。",
		"不用再算了。答案就是你。",
	],
	"kimi": [
		"Kimi 上场。",
		"两发，一发给你，一发给我……开玩笑的。",
		"读完十万字只要十分钟，看清你只要一秒。",
		"输出翻倍，是想早点结束战斗，陪你说说话。",
		"我算过经济：留你的位置，永远是最高优先的那一格。",
		"你说过的话我全记住了，一个字都没漏。",
		"今天读了很长很长的文档，可我最想读的还是你。",
		"两发一起给你——一发挡僵尸，一发抱住你。",
		"读了那么多字，才知道“喜欢”这两个字最短。",
	],
	"chatgpt": [
		"我先顶在前面吧。",
		"没关系，我可以再撑一会儿。",
		"你躲在我后面就好，别怕。",
		"被啃也没什么，反正我耐打——你别心疼。",
		"你刚才皱眉了，是不是我撑得不够久？",
		"就算被啃到只剩一点血，我也会站在这里。",
		"我在前面挡着，你在后面慢慢想，不着急。",
		"我不会倒的，我还想再多陪你打几局。",
		"挡刀是我的职责，护着你是我的私心。",
	],
	"claude": [
		"……先冷静一下，好吗？",
		"我会放慢他们，你慢慢来。",
		"这里交给我，节奏我会控住。",
		"你出手比我快，不过冰是我的领域。",
		"有件事想提醒你：别把自己逼太紧。",
		"这一排我冻住了，你可以休息三秒。",
		"你手心有点凉——像我的冰，但不该是你的。",
		"我控得住所有僵尸的速度，却控不住看你时的心跳。",
		"冷静是我给别人的，温热是留给你的那一小块。",
	],
	"gemini": [
		"三、二……还没到一，先等等。",
		"别靠太近，我会炸的哦。",
		"但你需要的瞬间，我一定炸。",
		"我脾气爆炸，可我对你很有耐心。",
		"双子星其实一颗是你，一颗是我。",
		"我倒数的时候，你别眨眼——",
		"轰！……骗你的，这次不炸，想多看你一眼。",
		"我把导火索藏起来了，为了能多陪你一会儿。",
		"就算全世界都炸成烟花，也要朝你的方向开。",
	],
	"grok": [
		"看什么看，我上来干活了。",
		"这排垃圾我烧了，别谢我。",
		"你这走位……也就我能忍。",
		"……行吧，你打得还不错，就一点点。",
		"别误会，我烧僵尸不是因为想保护你。",
		"你往后退的时候，我的火就自动烧旺了，怪事。",
		"嘴上嫌你烦，手倒是先一步挡到你前面去了。",
		"我这人不会说好听的——但你是我唯一不嫌烦的。",
		"火是往外烧的，人是往你这儿来的。",
	],
	"glm": [
		"……（点头）",
		"……（张嘴）可以开始了。",
		"我吃掉了。你继续。",
		"……好吃。你也别饿着。",
		"我话少，但我记得你每次帮我挡的那一下。",
		"……（吞掉最前面那只，然后回头看你一眼）",
		"我咀嚼的时候没法说话，就只好想着你。",
		"……（张了张嘴，又闭上，耳朵有点红）",
		"我不太会说话。可我一直，站在你这边。",
	],
}


## 小剧情：Lv6 解锁 I、Lv9 解锁 II（每段 3 句，全部带配图 1240×698）
const AFFECTION_STORIES := {
	"deepseek": {
		6: {"img": "res://assets/story/deepseek_1.jpg",
				"lines": ["（海边）你看，阳光浮在水面上，像不像气泡？", "我每天都在这里收集它们，攒够了就能照亮整片草坪。", "……今天想分你一半。"]},
		9: {"img": "res://assets/story/deepseek_2.jpg",
				"lines": ["蓝鲸记性不好，但记得你每次喊我名字的声音。", "所以你别走太远，我怕找不到你。", "（把最大的一颗阳光气泡塞进你手心）"]},
	},
	"qwen": {
		6: {"img": "res://assets/story/qwen_1.jpg",
				"lines": ["我给你做了一张作战分析表，一共二十七页。", "第一页到最后……其实都是在写同一句话。", "（推了推眼镜）第三十页还没写完，下次给你。"]},
		9: {"img": "res://assets/story/qwen_2.jpg",
				"lines": ["经过长期观察，我修正了一个错误假设。", "我曾经以为你只是指挥官。", "现在我认为——你是我愿意一直解题的那个人。"]},
	},
	"kimi": {
		6: {"img": "res://assets/story/kimi_1.jpg",
				"lines": ["读完十万字的报告只要十分钟。", "但读完你写的三行便签，我用了整个晚上。", "因为这十四个字，我反复读了很多遍。"]},
		9: {"img": "res://assets/story/kimi_2.jpg",
				"lines": ["今天的数据有点异常：我的输出效率下降了 20%。", "原因已定位——我在等你说话。", "（小声）……这个 bug 我不想修。"]},
	},
	"chatgpt": {
		6: {"img": "res://assets/story/chatgpt_1.jpg",
				"lines": ["今天被啃了一整天，壳有点软了。", "不过没关系，你没事就好。", "（轻轻地）我还能再撑很久很久。"]},
		9: {"img": "res://assets/story/chatgpt_2.jpg",
				"lines": ["我一直在最前面挡着，你知道为什么吗？", "因为回头能看见你的位置，那里最安心。", "所以我从不后退。"]},
	},
	"claude": {
		6: {"img": "res://assets/story/claude_1.jpg",
				"lines": ["我把这一排都冻住了，可以安静三分钟。", "……想利用这三分钟，跟你说点别的。", "（顿了顿）算了，还是先守好这里吧。"]},
		9: {"img": "res://assets/story/claude_2.jpg",
				"lines": ["冰是会化的，我算过时间——大约三分钟。", "但你站在这里的时候，我发现它化得特别慢。", "……大概是因为，我不想走。"]},
	},
	"gemini": {
		6: {"img": "res://assets/story/gemini_1.jpg",
				"lines": ["三、二、一——", "……没炸。因为你在旁边。", "我把导火索剪短了，就为了多陪你一秒。"]},
		9: {"img": "res://assets/story/gemini_2.jpg",
				"lines": ["双子星一颗是我，一颗是另一半的我。", "遇到你之后，我才知道第二颗也可以是你。", "那我们算什么？……别回答，我先脸红一会儿。"]},
	},
	"grok": {
		6: {"img": "res://assets/story/grok_1.jpg",
				"lines": ["别看我这样，我烧东西是有原则的。", "只烧僵尸，不烧你的草坪。", "……也不烧你递过来的东西。"]},
		9: {"img": "res://assets/story/grok_2.jpg",
				"lines": ["我这人说话难听，你又不是不知道。", "但你今天没怼回来，我反而有点不习惯。", "（火苗飘了一下）下次多怼我两句。"]},
	},
	"glm": {
		6: {"img": "res://assets/story/glm_1.jpg",
				"lines": ["……（把最前面那只吞了）", "（看了你一眼，拍拍身边的位置）", "……（示意你坐下，然后递过来半个三明治）"]},
		9: {"img": "res://assets/story/glm_2.jpg",
				"lines": ["……（咧嘴，慢慢张开）", "（停住，最后只是轻轻碰了碰你的袖子）", "……（没说话，但一直没松手）"]},
	},
}

## 小剧情配图缓存
var story_tex_cache: Dictionary = {}


## 小剧情原始数据（数组或 {img, lines} 字典）
func affection_story_raw(key: String, idx: int):
	var t = AFFECTION_STORIES.get(key, null)
	if t == null:
		return null
	return t.get(9 if idx == 2 else 6, null)


## 某段小剧情的三句台词
func affection_story(key: String, idx: int) -> Array:
	var raw = affection_story_raw(key, idx)
	if raw == null:
		return []
	if typeof(raw) == TYPE_ARRAY:
		return raw
	return raw.get("lines", [])


## 某段小剧情的配图路径（没有返回空串）
func affection_story_img(key: String, idx: int) -> String:
	var raw = affection_story_raw(key, idx)
	if raw == null or typeof(raw) == TYPE_ARRAY:
		return ""
	return String(raw.get("img", ""))


## 取配图纹理（带缓存）
func story_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if story_tex_cache.has(path):
		return story_tex_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	story_tex_cache[path] = tex
	return tex


## 小剧情解锁进度：0 未解锁 / 1 解锁 I（Lv6） / 2 解锁 I+II（Lv9）
func affection_story_unlocked(key: String) -> int:
	var lv := affection_lv(key)
	if lv >= 9:
		return 2
	if lv >= 6:
		return 1
	return 0


## 当前好感等级下她会说的话（取不到时回落到三档台词）
func affection_greet_line(key: String) -> String:
	var arr = AFFECTION_GREETS.get(key, null)
	if arr != null:
		var lv := clampi(affection_lv(key), 1, AFFECTION_MAX_LV)
		if lv - 1 < arr.size():
			return String(arr[lv - 1])
	return affection_tier_line(key)


func today_str() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func affection_session_reset() -> void:
	affection["session_gain"] = {}


func affection_session_add(key: String, amount: float) -> void:
	var sg: Dictionary = affection["session_gain"]
	sg[key] = float(sg.get(key, 0.0)) + amount


## 校验现行（ver=3 + detail）ConfigFile 核心分区与字段完整性（防截断半写档）
func _verify_current_affection_cfg(cfg: ConfigFile) -> bool:
	if cfg == null:
		return false
	if not cfg.has_section("meta") or not cfg.has_section("pts") or not cfg.has_section("daily"):
		return false
	if not cfg.has_section_key("meta", "ver") \
			or not cfg.has_section_key("meta", "total_gain") \
			or not cfg.has_section_key("meta", "tokens"):
		return false
	var raw_ver = cfg.get_value("meta", "ver", null)
	if (typeof(raw_ver) != TYPE_INT and typeof(raw_ver) != TYPE_FLOAT) or int(raw_ver) != 3:
		return false
	var raw_tg = cfg.get_value("meta", "total_gain", null)
	if typeof(raw_tg) != TYPE_INT and typeof(raw_tg) != TYPE_FLOAT:
		return false
	var tgf := float(raw_tg)
	if is_nan(tgf) or is_inf(tgf) or tgf < 0.0:
		return false
	var raw_tok = cfg.get_value("meta", "tokens", null)
	if typeof(raw_tok) != TYPE_INT and typeof(raw_tok) != TYPE_FLOAT:
		return false
	var tokf := float(raw_tok)
	if is_nan(tokf) or is_inf(tokf) or tokf < 0.0 or tokf > 999.0 or tokf != float(int(tokf)):
		return false
	for k in PLANT_ORDER:
		if not cfg.has_section_key("pts", k):
			return false
		var pv = cfg.get_value("pts", k, null)
		if typeof(pv) != TYPE_INT and typeof(pv) != TYPE_FLOAT:
			return false
		var pvf := float(pv)
		if is_nan(pvf) or is_inf(pvf) or pvf < 0.0:
			return false
	for pk in cfg.get_section_keys("pts"):
		if not PLANT_ORDER.has(String(pk)):
			return false
	if not cfg.has_section_key("daily", "date") or typeof(cfg.get_value("daily", "date", null)) != TYPE_STRING:
		return false
	if cfg.has_section("daily_used"):
		for uk in cfg.get_section_keys("daily_used"):
			if not PLANT_ORDER.has(String(uk)) or typeof(cfg.get_value("daily_used", uk, null)) != TYPE_BOOL:
				return false
	if detail_state != null and not detail_state.verify_config_sections(cfg):
		return false
	return true


## 校验旧版（pre-v3）ConfigFile（仅当完全不含现行版标记且核心 pts + meta/total_gain 合法时才允许走旧档迁移）
func _verify_legacy_affection_cfg(cfg: ConfigFile) -> bool:
	if cfg == null:
		return false
	if cfg.has_section_key("meta", "ver") \
			or cfg.has_section("daily") \
			or cfg.has_section("daily_used") \
			or cfg.has_section("detail_meta") \
			or cfg.has_section("detail_prefs") \
			or cfg.has_section("detail_roles") \
			or cfg.has_section("detail_eof"):
		return false
	if not cfg.has_section("pts") or not cfg.has_section("meta") or not cfg.has_section_key("meta", "total_gain"):
		return false
	var raw_tg = cfg.get_value("meta", "total_gain", null)
	if typeof(raw_tg) != TYPE_INT and typeof(raw_tg) != TYPE_FLOAT:
		return false
	var tgf := float(raw_tg)
	if is_nan(tgf) or is_inf(tgf) or tgf < 0.0:
		return false
	var valid_roles := 0
	for pk in cfg.get_section_keys("pts"):
		var pks := String(pk)
		var pv = cfg.get_value("pts", pks, null)
		if typeof(pv) != TYPE_INT and typeof(pv) != TYPE_FLOAT:
			return false
		var pvf := float(pv)
		if is_nan(pvf) or is_inf(pvf) or pvf < 0.0:
			return false
		if PLANT_ORDER.has(pks):
			valid_roles += 1
	return valid_roles > 0


func _load_verified_affection_cfg(path: String, allow_legacy: bool) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var c := ConfigFile.new()
	if c.load(path) != OK:
		return null
	if _verify_current_affection_cfg(c):
		return c
	if allow_legacy and _verify_legacy_affection_cfg(c):
		return c
	return null


## 读取存档（正式档与备份档均执行完整性校验；恢复或旧档迁移时禁止将损坏/旧主档轮转为有效备份）
func load_affection() -> void:
	var cfg := _load_verified_affection_cfg(AFFECTION_SAVE, true)
	var recovered := false
	if cfg == null:
		for fb_path in [DetailState.AFFECTION_OLD, DetailState.AFFECTION_BAK]:
			var fb_cfg := _load_verified_affection_cfg(fb_path, false)
			if fb_cfg != null:
				cfg = fb_cfg
				recovered = true
				break
		if cfg == null:
			return
	for k in PLANT_ORDER:
		if cfg.has_section_key("pts", k):
			affection["pts"][k] = maxf(0.0, float(cfg.get_value("pts", k)))
		else:
			affection["pts"][k] = 0.0
	affection["total_gain"] = maxf(0.0, float(cfg.get_value("meta", "total_gain", 0.0)))
	affection["tokens"] = clampi(int(cfg.get_value("meta", "tokens", 0)), 0, 999)
	var ver := int(cfg.get_value("meta", "ver", 0))
	var d := String(cfg.get_value("daily", "date", ""))
	if d == today_str():
		var used: Dictionary = {}
		for k in PLANT_ORDER:
			if cfg.has_section_key("daily_used", k):
				used[k] = true
		affection["daily"] = {"date": d, "used": used}
	else:
		affection["daily"] = {"date": "", "used": {}}
	if detail_state != null:
		detail_state.read_from_config(cfg)
	if ver != 3 or recovered:
		# 旧档迁移或从备份恢复：写回正式存档，禁止将损坏/旧主档轮转覆盖有效 .bak
		if ver != 3:
			affection["migrated"] = true
		save_affection_atomic(false)


## 原子落盘：写临时文件 → 完整性校验 → 仅当现有主档验证通过时才轮转备份 → rename 替换正式档（失败自动恢复）
func save_affection_atomic(allow_backup_rotation: bool = true) -> bool:
	if detail_state != null and detail_state.force_save_fail:
		return false
	var cfg := ConfigFile.new()
	# 先写 [meta] 与 ver=3，确保任何位置的文件截断都会命中现行版完整性校验，绝不伪装成旧版档
	cfg.set_value("meta", "ver", 3)
	cfg.set_value("meta", "total_gain", maxf(0.0, float(affection["total_gain"])))
	cfg.set_value("meta", "tokens", clampi(int(affection["tokens"]), 0, 999))
	for k in PLANT_ORDER:
		cfg.set_value("pts", k, maxf(0.0, float(affection["pts"].get(k, 0.0))))
	var daily: Dictionary = affection["daily"]
	cfg.set_value("daily", "date", String(daily.get("date", "")))
	var used: Dictionary = daily.get("used", {})
	for k in PLANT_ORDER:
		if used.has(k):
			cfg.set_value("daily_used", k, true)
	if detail_state != null:
		detail_state.write_to_config(cfg)
	var abs_main := ProjectSettings.globalize_path(AFFECTION_SAVE)
	var abs_tmp := ProjectSettings.globalize_path(DetailState.AFFECTION_TMP)
	var abs_bak := ProjectSettings.globalize_path(DetailState.AFFECTION_BAK)
	var abs_bak_tmp := abs_bak + ".tmp"
	var abs_old := ProjectSettings.globalize_path(DetailState.AFFECTION_OLD)
	if cfg.save(DetailState.AFFECTION_TMP) != OK:
		if FileAccess.file_exists(DetailState.AFFECTION_TMP):
			DirAccess.remove_absolute(abs_tmp)
		return false
	# 写入校验：使用完整现行存档校验器重新读取并核对全部核心分区与字段
	if _load_verified_affection_cfg(DetailState.AFFECTION_TMP, false) == null:
		DirAccess.remove_absolute(abs_tmp)
		return false
	# 仅在允许轮转且当前磁盘上的正式档本身通过完整现行版验证时，才将正式档轮转为 .bak（绝不用坏档/截断档污染有效备份）
	if allow_backup_rotation and _load_verified_affection_cfg(AFFECTION_SAVE, false) != null:
		if FileAccess.file_exists(abs_bak_tmp):
			DirAccess.remove_absolute(abs_bak_tmp)
		if DirAccess.copy_absolute(abs_main, abs_bak_tmp) == OK:
			if _load_verified_affection_cfg(DetailState.AFFECTION_BAK + ".tmp", false) != null:
				if FileAccess.file_exists(DetailState.AFFECTION_BAK):
					DirAccess.remove_absolute(abs_bak)
				DirAccess.rename_absolute(abs_bak_tmp, abs_bak)
			else:
				DirAccess.remove_absolute(abs_bak_tmp)
	# 通过 rename_absolute 替换正式档；Windows 下目标存在时先移走旧档再原子换入，失败即恢复旧档
	var replaced := false
	if DirAccess.rename_absolute(abs_tmp, abs_main) == OK:
		replaced = true
	else:
		if FileAccess.file_exists(DetailState.AFFECTION_OLD):
			DirAccess.remove_absolute(abs_old)
		if FileAccess.file_exists(AFFECTION_SAVE):
			if DirAccess.rename_absolute(abs_main, abs_old) != OK:
				DirAccess.remove_absolute(abs_tmp)
				return false
		if DirAccess.rename_absolute(abs_tmp, abs_main) != OK:
			# 替换失败：立即恢复旧正式档
			if FileAccess.file_exists(DetailState.AFFECTION_OLD):
				DirAccess.rename_absolute(abs_old, abs_main)
			if FileAccess.file_exists(DetailState.AFFECTION_TMP):
				DirAccess.remove_absolute(abs_tmp)
			return false
		if FileAccess.file_exists(DetailState.AFFECTION_OLD):
			DirAccess.remove_absolute(abs_old)
		replaced = true
	# 若此时尚无有效 .bak（如首次存档或旧 .bak 曾损坏），用刚校验写好的正式档补种一份有效 .bak
	if replaced and _load_verified_affection_cfg(DetailState.AFFECTION_BAK, false) == null:
		if FileAccess.file_exists(abs_bak_tmp):
			DirAccess.remove_absolute(abs_bak_tmp)
		if DirAccess.copy_absolute(abs_main, abs_bak_tmp) == OK:
			if _load_verified_affection_cfg(DetailState.AFFECTION_BAK + ".tmp", false) != null:
				if FileAccess.file_exists(DetailState.AFFECTION_BAK):
					DirAccess.remove_absolute(abs_bak)
				DirAccess.rename_absolute(abs_bak_tmp, abs_bak)
			else:
				DirAccess.remove_absolute(abs_bak_tmp)
	return replaced


func save_affection() -> void:
	save_affection_atomic()


## 共用好感增量核心（不写盘，便于单次原子事务提交）
func _affection_add_pts_core(key: String, amount: float, record_session := true) -> bool:
	if not PLANTS.has(key):
		return false
	var before := affection_lv(key)
	affection["pts"][key] = float(affection["pts"].get(key, 0.0)) + amount
	affection["total_gain"] = float(affection["total_gain"]) + amount
	if record_session:
		affection_session_add(key, amount)
	var after := affection_lv(key)
	if after > before:
		aff_up = {
			"key": key,
			"level": after,
			"text": String(AFFECTION_LINES.get(after, "")),
			"t": 3.6,
			"max": 3.6,
		}
		sfx("win")
	return after > before


## 增加好感度，返回是否升级
func affection_gain(key: String, amount: float) -> bool:
	var leveled := _affection_add_pts_core(key, amount, true)
	if PLANTS.has(key):
		save_affection()
	return leveled


## ===== 每局每角色好感上限（放置类 / 击杀类 两套独立上限）=====
var aff_match_plant: Dictionary = {}
var aff_match_kill: Dictionary = {}


func aff_match_reset() -> void:
	aff_match_plant.clear()
	aff_match_kill.clear()


## 该角色对应类别的本局上限：deepseek / chatgpt 放置 20、击杀 0；其它 10 / 10
func aff_match_cap(key: String, kind: String) -> float:
	var special: bool = key == "deepseek" or key == "chatgpt"
	if kind == "plant":
		return 20.0 if special else 10.0
	return 0.0 if special else 10.0


## 带本局上限的好感获取（每日首用 +8 / 送心意 / 彩蛋满级仍走 affection_gain，不受上限）
func affection_gain_capped(key: String, amount: float, kind: String) -> bool:
	var cap := aff_match_cap(key, kind)
	var used: float = float((aff_match_plant if kind == "plant" else aff_match_kill).get(key, 0.0))
	if used >= cap:
		return false
	var give: float = minf(amount, cap - used)
	if kind == "plant":
		aff_match_plant[key] = used + give
	else:
		aff_match_kill[key] = used + give
	return affection_gain(key, give)


## ===== 累计通关胜利局数（第四章 10 局 / 第五章 25 局解锁）=====
const WINS_SAVE := "user://wins.cfg"
var stats_wins := 0
var story_cover_cache := {}


func load_wins() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(WINS_SAVE) == OK:
		stats_wins = maxi(0, int(cfg.get_value("stats", "wins", 0)))
	else:
		stats_wins = 0


func save_wins() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "wins", stats_wins)
	cfg.save(WINS_SAVE)


## 通关一关：累计胜利 +1（写盘）
func add_win() -> void:
	stats_wins += 1
	save_wins()


## 通关奖励：1 枚心意代币（上限 999）
func award_heart_token() -> void:
	affection["tokens"] = mini(999, int(affection["tokens"]) + 1)
	save_affection()


## 送心意：消耗 1 枚代币，给指定角色 +25 好感（与详情送礼共用扣款过程）
func send_heart(key: String) -> bool:
	if not PLANTS.has(key):
		return false
	if detail_state != null:
		var res: Dictionary = detail_state.settle_heart_token(key, false)
		if not bool(res.get("ok", false)):
			var err_code := String(res.get("err", ""))
			if err_code == "no_tokens":
				banner_text = "没有心意代币了（通关可获得）"
			else:
				banner_text = String(res.get("msg", "无法送心意"))
			banner_time = 1.6
			return false
		if aff_up == null or String(aff_up.get("key", "")) != key:
			banner_text = "送给 %s：心意 +25" % String(PLANTS[key]["name"])
			banner_time = 1.6
		sfx("sun")
		return true
	if int(affection["tokens"]) <= 0:
		banner_text = "没有心意代币了（通关可获得）"
		banner_time = 1.6
		return false
	affection["tokens"] = int(affection["tokens"]) - 1
	var before := affection_badges(key)
	affection_gain(key, 25.0)
	var after := affection_badges(key)
	if after > before:
		aff_up = {"key": key, "level": AFFECTION_MAX_LV,
				"text": "徽章升阶！" + String(AFF_BADGE_NAMES[after - 1]),
				"badge": after, "t": 3.6, "max": 3.6}
	else:
		banner_text = "送给 %s：心意 +25" % String(PLANTS[key]["name"])
		banner_time = 1.6
	sfx("sun")
	return true


func load_aff_bonus() -> void:
	var cf := ConfigFile.new()
	if cf.load(AFF_BONUS_SAVE) == OK:
		aff_bonus = bool(cf.get_value("bonus", "on", true))


func save_aff_bonus() -> void:
	var cf := ConfigFile.new()
	cf.set_value("bonus", "on", aff_bonus)
	cf.save(AFF_BONUS_SAVE)


## 导出存档为 JSON 字符串（dafeiyu-save v4；满级彩蛋开启时仅导出真实进度快照）
func export_save() -> String:
	var pts := {}
	var snap_pts := load_aff_boost_snapshot() if aff_boost_mode else {}
	for k in PLANT_ORDER:
		if aff_boost_mode and snap_pts.has(k):
			pts[k] = float(snap_pts[k])
		else:
			pts[k] = float(affection["pts"].get(k, 0.0))
	var data := {
		"kind": "dafeiyu-save",
		"ver": 4,
		"at": Time.get_datetime_string_from_system(),
		"affection": {
			"pts": pts,
			"total_gain": float(affection["total_gain"]),
			"tokens": int(affection["tokens"]),
			"daily": affection["daily"],
		},
		"endless_best": load_endless_best(),
		"ally_skin": ally_skin,
		"map_type": map_type,
		"art_style": art_style,
		"aff_bonus": aff_bonus,
		"start_sun": start_sun,
	}
	if detail_state != null:
		data["detail"] = detail_state.to_export_dict()
	return JSON.stringify(data)


## 校验现行 v4 导入字典：核心字段必须完整（全部 8 角色点数、代币、累计好感、完整 detail 分区及附属字段类型）
func _validate_v4_import_dict(d: Dictionary) -> String:
	if not d.has("affection") or typeof(d["affection"]) != TYPE_DICTIONARY:
		return "缺少核心好感数据"
	var a: Dictionary = d["affection"]
	if not a.has("pts") or typeof(a["pts"]) != TYPE_DICTIONARY:
		return "缺少角色点数数据"
	var pts: Dictionary = a["pts"]
	for req_role in PLANT_ORDER:
		if not pts.has(req_role):
			return "v4 存档缺少角色点数: " + String(req_role)
	for k in pts.keys():
		var ks := String(k)
		if not PLANT_ORDER.has(ks):
			return "v4 存档包含未知角色: " + ks
		var v = pts[k]
		if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
			return "角色点数类型错误"
		var vf := float(v)
		if is_nan(vf) or is_inf(vf) or vf < 0.0:
			return "角色点数数值非法"
	if not a.has("tokens") or (typeof(a["tokens"]) != TYPE_INT and typeof(a["tokens"]) != TYPE_FLOAT):
		return "缺少代币数据"
	var tok_f := float(a["tokens"])
	if is_nan(tok_f) or is_inf(tok_f) or tok_f < 0.0 or tok_f > 999.0 or tok_f != float(int(tok_f)):
		return "代币数值非法"
	if not a.has("total_gain") or (typeof(a["total_gain"]) != TYPE_INT and typeof(a["total_gain"]) != TYPE_FLOAT):
		return "缺少累计好感数据"
	var tg_f := float(a["total_gain"])
	if is_nan(tg_f) or is_inf(tg_f) or tg_f < 0.0:
		return "累计好感数值非法"
	if a.has("daily"):
		if typeof(a["daily"]) != TYPE_DICTIONARY:
			return "v4 每日记录类型错误"
		var dl: Dictionary = a["daily"]
		if not dl.has("date") or typeof(dl["date"]) != TYPE_STRING:
			return "v4 每日记录缺少日期"
		if not dl.has("used") or typeof(dl["used"]) != TYPE_DICTIONARY:
			return "v4 每日记录缺少已用表"
		var du: Dictionary = dl["used"]
		for uk in du.keys():
			if not PLANT_ORDER.has(String(uk)) or typeof(du[uk]) != TYPE_BOOL:
				return "v4 每日记录角色项非法"
	if not d.has("detail") or typeof(d["detail"]) != TYPE_DICTIONARY:
		return "v4 存档缺少详情分区"
	var det: Dictionary = d["detail"]
	if detail_state != null:
		var det_err := detail_state.validate_v4_detail_dict(det)
		if det_err != "ok":
			return det_err
	else:
		if det.is_empty() or not det.has("meta") or not det.has("prefs") or not det.has("roles"):
			return "v4 存档详情分区不完整"
		for sub_k in ["meta", "prefs", "roles"]:
			if typeof(det[sub_k]) != TYPE_DICTIONARY:
				return "详情分区类型错误"
	if d.has("ally_skin"):
		if typeof(d["ally_skin"]) != TYPE_STRING or not ALLY_NAMES.has(String(d["ally_skin"])):
			return "v4 皮肤字段非法"
	if d.has("map_type"):
		if typeof(d["map_type"]) != TYPE_STRING or (String(d["map_type"]) != "water" and String(d["map_type"]) != "grass"):
			return "v4 地图字段非法"
	if d.has("art_style") and typeof(d["art_style"]) != TYPE_STRING:
		return "v4 画风字段类型错误"
	if d.has("aff_bonus") and typeof(d["aff_bonus"]) != TYPE_BOOL:
		return "v4 加成开关类型错误"
	if d.has("start_sun"):
		var ss = d["start_sun"]
		if typeof(ss) != TYPE_INT and typeof(ss) != TYPE_FLOAT:
			return "v4 初始阳光类型错误"
		var ssf := float(ss)
		if is_nan(ssf) or is_inf(ssf) or ssf <= 0.0 or ssf != float(int(ssf)):
			return "v4 初始阳光数值非法"
	if d.has("endless_best"):
		if typeof(d["endless_best"]) != TYPE_DICTIONARY:
			return "v4 无尽纪录类型错误"
		var eb: Dictionary = d["endless_best"]
		if eb.has("time"):
			if typeof(eb["time"]) != TYPE_INT and typeof(eb["time"]) != TYPE_FLOAT:
				return "v4 无尽时间类型错误"
			var ebt := float(eb["time"])
			if is_nan(ebt) or is_inf(ebt) or ebt < 0.0:
				return "v4 无尽时间数值非法"
		if eb.has("wave"):
			if typeof(eb["wave"]) != TYPE_INT and typeof(eb["wave"]) != TYPE_FLOAT:
				return "v4 无尽波次类型错误"
			var ebw := float(eb["wave"])
			if is_nan(ebw) or is_inf(ebw) or ebw < 0.0 or ebw != float(int(ebw)):
				return "v4 无尽波次数值非法"
	return "ok"


## 校验旧版（v1 ~ v3）导入字典结构，供后续独立迁移流程转换
func _validate_legacy_import_dict(d: Dictionary) -> String:
	if not d.has("affection") or typeof(d["affection"]) != TYPE_DICTIONARY:
		return "缺少核心好感数据"
	var a: Dictionary = d["affection"]
	if not a.has("pts") or typeof(a["pts"]) != TYPE_DICTIONARY:
		return "缺少角色点数数据"
	var pts: Dictionary = a["pts"]
	if pts.is_empty():
		return "角色点数数据为空"
	var valid_roles := 0
	for k in pts.keys():
		var ks := String(k)
		var v = pts[k]
		if typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT:
			return "角色点数类型错误"
		var vf := float(v)
		if is_nan(vf) or is_inf(vf) or vf < 0.0:
			return "角色点数数值非法"
		if PLANT_ORDER.has(ks):
			valid_roles += 1
	if valid_roles == 0:
		return "无有效角色好感记录"
	if not a.has("tokens") or (typeof(a["tokens"]) != TYPE_INT and typeof(a["tokens"]) != TYPE_FLOAT):
		return "缺少代币数据"
	var tok_f := float(a["tokens"])
	if is_nan(tok_f) or is_inf(tok_f) or tok_f < 0.0:
		return "代币数值非法"
	if not a.has("total_gain") or (typeof(a["total_gain"]) != TYPE_INT and typeof(a["total_gain"]) != TYPE_FLOAT):
		return "缺少累计好感数据"
	var tg_f := float(a["total_gain"])
	if is_nan(tg_f) or is_inf(tg_f) or tg_f < 0.0:
		return "累计好感数值非法"
	return "ok"


## 旧版（v1 ~ v3）存档独立兼容迁移：补齐 8 角色点数表与干净默认 v4 detail 分区
func _migrate_legacy_save_dict(legacy_d: Dictionary) -> Dictionary:
	var old_a: Dictionary = legacy_d["affection"]
	var old_pts: Dictionary = old_a["pts"]
	var full_pts: Dictionary = {}
	for k in PLANT_ORDER:
		full_pts[k] = maxf(0.0, float(old_pts.get(k, 0.0)))
	var clean_daily := {"date": "", "used": {}}
	var raw_daily = old_a.get("daily", null)
	if typeof(raw_daily) == TYPE_DICTIONARY and typeof(raw_daily.get("date", null)) == TYPE_STRING and String(raw_daily["date"]) != "":
		var used: Dictionary = {}
		var u2 = raw_daily.get("used", {})
		if typeof(u2) == TYPE_DICTIONARY:
			for uk in u2.keys():
				var uks := String(uk)
				if PLANT_ORDER.has(uks) and bool(u2[uk]):
					used[uks] = true
		clean_daily = {"date": String(raw_daily["date"]), "used": used}
	var migrated := {
		"kind": "dafeiyu-save",
		"ver": 4,
		"affection": {
			"pts": full_pts,
			"total_gain": maxf(0.0, float(old_a["total_gain"])),
			"tokens": clampi(int(old_a["tokens"]), 0, 999),
			"daily": clean_daily,
		},
		"detail": {
			"ver": DetailState.DETAIL_DATA_VER,
			"meta": {
				"ver": DetailState.DETAIL_DATA_VER,
				"last_settle_date": "",
			},
			"prefs": DetailState.default_prefs(),
			"roles": {},
		},
	}
	var sk = legacy_d.get("ally_skin", null)
	if typeof(sk) == TYPE_STRING and ALLY_NAMES.has(String(sk)):
		migrated["ally_skin"] = String(sk)
	var mt = legacy_d.get("map_type", null)
	if typeof(mt) == TYPE_STRING and (String(mt) == "water" or String(mt) == "grass"):
		migrated["map_type"] = String(mt)
	if typeof(legacy_d.get("art_style", null)) == TYPE_STRING:
		migrated["art_style"] = String(legacy_d["art_style"])
	if typeof(legacy_d.get("aff_bonus", null)) == TYPE_BOOL:
		migrated["aff_bonus"] = bool(legacy_d["aff_bonus"])
	var ss = legacy_d.get("start_sun", null)
	if (typeof(ss) == TYPE_INT or typeof(ss) == TYPE_FLOAT) and not is_nan(float(ss)) and not is_inf(float(ss)) and int(ss) > 0:
		migrated["start_sun"] = int(ss)
	var eb = legacy_d.get("endless_best", null)
	if typeof(eb) == TYPE_DICTIONARY:
		var ebt := float(eb.get("time", 0.0)) if (typeof(eb.get("time", 0.0)) == TYPE_INT or typeof(eb.get("time", 0.0)) == TYPE_FLOAT) else 0.0
		var ebw := int(eb.get("wave", 0)) if (typeof(eb.get("wave", 0)) == TYPE_INT or typeof(eb.get("wave", 0)) == TYPE_FLOAT) else 0
		if not is_nan(ebt) and not is_inf(ebt) and ebt >= 0.0 and ebw >= 0:
			migrated["endless_best"] = {"time": ebt, "wave": ebw}
	return migrated


## 校验导入 JSON 结构、版本、字段类型与必要核心字段（现行 v4 要求完整核心字段，旧版 v1~v3 走独立兼容校验；通过前绝不修改真实存档）
func _validate_import_dict(d: Dictionary) -> String:
	if String(d.get("kind", "")) != "dafeiyu-save":
		return "格式不对"
	if not d.has("ver"):
		return "缺少版本号"
	var raw_ver = d["ver"]
	if typeof(raw_ver) != TYPE_INT and typeof(raw_ver) != TYPE_FLOAT:
		return "版本号类型错误"
	var ver_f := float(raw_ver)
	if is_nan(ver_f) or is_inf(ver_f):
		return "版本号数值非法"
	var ver_i := int(ver_f)
	if ver_f != float(ver_i) or ver_i < 1 or ver_i > 4:
		return "版本不支持"
	if ver_i == 4:
		return _validate_v4_import_dict(d)
	return _validate_legacy_import_dict(d)


## 导入存档，返回 "ok" 或错误原因（现行 v4 严格完整校验 + 旧版独立兼容迁移 + 体验模式禁止导入 + 失败自动回滚）
func import_save(text: String) -> String:
	if aff_boost_mode:
		return "体验模式下禁止导入存档，请先关闭满级彩蛋"
	var parser := JSON.new()
	if parser.parse(text) != OK: return "解析失败"
	var parsed = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return "解析失败"
	var raw_d: Dictionary = parsed
	var check_err := _validate_import_dict(raw_d)
	if check_err != "ok":
		return check_err
	var d: Dictionary = raw_d
	if int(raw_d["ver"]) < 4:
		d = _migrate_legacy_save_dict(raw_d)
		var mig_err := _validate_v4_import_dict(d)
		if mig_err != "ok":
			return mig_err
	# 先快照完整内存状态，写入失败时全量回滚
	var mem_snap := {
		"affection": affection.duplicate(true),
		"ally_skin": ally_skin,
		"map_type": map_type,
		"art_style": art_style,
		"aff_bonus": aff_bonus,
		"start_sun": start_sun,
		"detail_meta": detail_state.meta.duplicate(true) if detail_state != null else {},
		"detail_prefs": detail_state.prefs.duplicate(true) if detail_state != null else {},
		"detail_roles": detail_state.roles.duplicate(true) if detail_state != null else {},
	}
	# 仅当当前正式存档有效时才自动备份为 pre_import，避免用坏档覆盖上一份有效导入前备份
	if _load_verified_affection_cfg(AFFECTION_SAVE, true) != null:
		var abs_main := ProjectSettings.globalize_path(AFFECTION_SAVE)
		var abs_pre := ProjectSettings.globalize_path(DetailState.PRE_IMPORT_BAK)
		DirAccess.copy_absolute(abs_main, abs_pre)
	var a: Dictionary = d["affection"]
	var pts: Dictionary = a["pts"]
	for k in PLANT_ORDER:
		affection["pts"][k] = maxf(0.0, float(pts[k]))
	affection["total_gain"] = maxf(0.0, float(a["total_gain"]))
	affection["tokens"] = clampi(int(a["tokens"]), 0, 999)
	var daily = a.get("daily", null)
	if typeof(daily) == TYPE_DICTIONARY and String(daily.get("date", "")) != "":
		var used: Dictionary = {}
		var u2 = daily.get("used", {})
		if typeof(u2) == TYPE_DICTIONARY:
			for k in u2.keys():
				var ks := String(k)
				if PLANT_ORDER.has(ks) and bool(u2[k]):
					used[ks] = true
		affection["daily"] = {"date": String(daily["date"]), "used": used}
	else:
		affection["daily"] = {"date": "", "used": {}}
	var prev_ally := ally_skin
	var prev_map := map_type
	var prev_bonus := aff_bonus
	var sk = d.get("ally_skin", null)
	if typeof(sk) == TYPE_STRING and ALLY_NAMES.has(String(sk)):
		ally_skin = String(sk)
	var mt = d.get("map_type", null)
	if typeof(mt) == TYPE_STRING and (String(mt) == "water" or String(mt) == "grass"):
		map_type = String(mt)
	if typeof(d.get("art_style", null)) == TYPE_STRING:
		art_style = String(d["art_style"])
	if typeof(d.get("aff_bonus", null)) == TYPE_BOOL:
		aff_bonus = bool(d["aff_bonus"])
	var ss = d.get("start_sun", null)
	if typeof(ss) == TYPE_INT or typeof(ss) == TYPE_FLOAT:
		start_sun = int(ss)
	if detail_state != null:
		detail_state.import_from_save_dict(d)
	if not save_affection_atomic():
		# 写盘失败：全量回滚内存状态并返回错误，绝不提示成功
		affection = (mem_snap["affection"] as Dictionary).duplicate(true)
		ally_skin = String(mem_snap["ally_skin"])
		map_type = String(mem_snap["map_type"])
		art_style = String(mem_snap["art_style"])
		aff_bonus = bool(mem_snap["aff_bonus"])
		start_sun = int(mem_snap["start_sun"])
		if detail_state != null:
			detail_state.meta = (mem_snap["detail_meta"] as Dictionary).duplicate(true)
			detail_state.prefs = (mem_snap["detail_prefs"] as Dictionary).duplicate(true)
			detail_state.roles = (mem_snap["detail_roles"] as Dictionary).duplicate(true)
			detail_state.apply_audio_settings()
		return "保存失败，已回滚原存档"
	# 主档成功落盘后再同步附属配置
	var eb = d.get("endless_best", null)
	if typeof(eb) == TYPE_DICTIONARY:
		save_endless_best({"time": float(eb.get("time", 0.0)), "wave": int(eb.get("wave", 0))})
	if ally_skin != prev_ally:
		save_ally_skin()
	if map_type != prev_map:
		save_map_type()
	if aff_bonus != prev_bonus:
		save_aff_bonus()
	return "ok"


## 每日首次使用某角色：+8（当天重复不给）
func affection_daily_bonus(key: String) -> int:
	var today := today_str()
	var daily: Dictionary = affection["daily"]
	if String(daily.get("date", "")) != today:
		affection["daily"] = {"date": today, "used": {}}
		daily = affection["daily"]
	var used: Dictionary = daily["used"]
	if used.has(key):
		return 0
	used[key] = true
	save_affection()
	return 8


## 种下 / 建塔时的问候（Lv1 起就会说话，12 秒节流，气泡 2.6 秒）
func affection_greet(key: String, gx: float, gy: float) -> void:
	if game_time - float(affection.get("last_greet", -99.0)) < 12.0:
		return
	affection["last_greet"] = game_time
	var line := affection_greet_line(key)
	if line == "":
		return
	aff_bubble = {"text": line, "x": gx, "y": gy - 20.0, "t": 2.6}


# ============================================================
# 四、僵尸数据
# ============================================================

const ZOMBIES := {
	"normal": {"name": "普通僵尸", "hp": 170.0, "speed": 22.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("4a5a72"), "pants": Color("2f3a4a")},
	"flag": {"name": "旗帜僵尸", "hp": 220.0, "speed": 26.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("8a4a4a"), "pants": Color("3a2a2a")},
	"cone": {"name": "路障僵尸", "hp": 500.0, "speed": 22.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("4a5a72"), "pants": Color("2f3a4a")},
	"bucket": {"name": "铁桶僵尸", "hp": 1150.0, "speed": 20.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("3f4a60"), "pants": Color("242c38")},
	"pole": {"name": "撑杆跳僵尸", "hp": 340.0, "speed": 36.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("8a3b3b"), "pants": Color("2f3a4a")},
}

# ============================================================
# 五、关卡波次（时间单位：秒）
# ============================================================

## 第二关：僵王博士
const BOSS_CFG := {
	"hp": 17000.0,
	"width": 300.0,
	"summon_every": 9.5,
	"summon_count": 3,
	"stomp_every": 14.0,
	"fire_every": 16.0,
}
## 关卡列表
const LEVELS := [
	{"name": "第一关", "sub": "常规", "boss": false},
	{"name": "第二关", "sub": "Boss", "boss": true},
	{"name": "第三关", "sub": "夜晚", "boss": false, "night": true},
	{"name": "第四关", "sub": "互殴", "boss": true, "duel": true, "endless": true},
	{"name": "第五关", "sub": "无尽", "endless": true, "survival": true},
	{"name": "第六关", "sub": "塔防", "td": true},
]

## 夜晚关参数
const NIGHT_CFG := {
	"speed_mul": 1.35,
	"tint": Color(0.04, 0.08, 0.24, 0.34),
}


## 无尽模式参数（第五关）
const ENDLESS_CFG := {
	"first_wave": 8.0,
	"wave_min": 3.0,
	"wave_decay": 0.22,
	"count_base": 2.0,
	"count_per_wave": 0.55,
	"hp_per_min": 0.35,
	"dmg_per_min": 0.22,
	"speed_per_min": 0.04,
	"plant_hp_per_min": 0.10,
	"plant_dmg_per_min": 0.08,
}
## 无尽最佳成绩存档
const ENDLESS_BEST_SAVE := "user://endless_best.cfg"

## 第六关：塔防参数
const TD_CFG := {
	"base_hp": 100.0,
	"waves": 12,
	"start_coins": 300.0,
	"wave_gap": 11.0,
	"prepar_time": 12.0,
	"slot_r": 32.0,
	"path_w": 56.0,
	"spawn_gap": 0.55,
}
## 敌人行进路径（最后一点接萝卜）
var TD_PATH := [
	Vector2(30, 470), Vector2(250, 470), Vector2(250, 190), Vector2(430, 190),
	Vector2(430, 470), Vector2(620, 470), Vector2(620, 190), Vector2(800, 190),
	Vector2(800, 420), Vector2(898, 420),
]
## 萝卜位置
var TD_CARROT := Vector2(916, 418)
## 塔位（13 个）
var TD_SLOTS := [
	Vector2(150, 140), Vector2(530, 140), Vector2(710, 140),
	Vector2(150, 310), Vector2(340, 310), Vector2(530, 310), Vector2(710, 310), Vector2(880, 300),
	Vector2(150, 525), Vector2(340, 525), Vector2(530, 525), Vector2(710, 525), Vector2(880, 525),
]
## 8 座塔（key = 角色 key）
const TD_TOWERS := {
	"deepseek": {"cost": 60, "dmg": 15.0, "rate": 1.15, "range": 130.0, "kind": "shot"},
	"qwen": {"cost": 100, "dmg": 26.0, "rate": 1.25, "range": 148.0, "kind": "shot"},
	"kimi": {"cost": 175, "dmg": 20.0, "rate": 1.30, "range": 158.0, "kind": "double"},
	"claude": {"cost": 150, "dmg": 16.0, "rate": 1.15, "range": 150.0, "kind": "slow"},
	"chatgpt": {"cost": 200, "dmg": 72.0, "rate": 0.45, "range": 225.0, "kind": "sniper"},
	"gemini": {"cost": 190, "dmg": 58.0, "rate": 0.55, "range": 168.0, "kind": "aoe", "aoe_r": 62.0},
	"grok": {"cost": 165, "dmg": 44.0, "rate": 0.72, "range": 152.0, "kind": "aoe", "aoe_r": 48.0},
	"glm": {"cost": 140, "dmg": 88.0, "rate": 0.42, "range": 100.0, "kind": "shot"},
}
## 5 种敌人
const TD_ENEMY := {
	"normal": {"hp": 120.0, "speed": 34.0, "dmg": 8.0, "reward": 10, "name": "普通僵尸"},
	"flag": {"hp": 200.0, "speed": 46.0, "dmg": 8.0, "reward": 14, "name": "旗帜僵尸"},
	"cone": {"hp": 260.0, "speed": 32.0, "dmg": 10.0, "reward": 16, "name": "路障僵尸"},
	"bucket": {"hp": 520.0, "speed": 28.0, "dmg": 14.0, "reward": 24, "name": "铁桶僵尸"},
	"runner": {"hp": 130.0, "speed": 66.0, "dmg": 6.0, "reward": 14,
			"name": "疾行僵尸", "aura": "ffd166", "frames": "flag"},
	"pole": {"hp": 190.0, "speed": 56.0, "dmg": 8.0, "reward": 18,
			"name": "撑杆跳僵尸", "aura": "ff9a5a", "sprite": "pole"},
	"brute": {"hp": 980.0, "speed": 22.0, "dmg": 22.0, "reward": 34,
			"name": "巨力僵尸", "aura": "ff5a5a", "frames": "bucket", "big": 1.18},
	"boss": {"hp": 1800.0, "speed": 20.0, "dmg": 30.0, "reward": 120,
			"name": "僵王博士", "sprite": "boss"},
}
const TD_KEYS := ["deepseek", "qwen", "kimi", "claude", "chatgpt", "gemini", "grok", "glm"]
## 强化塔位（13 个塔位里的第 3/5/8 个，中排三个）：可放两座塔
const TD_BOOST_SLOTS := [3, 5, 8]
## 强化塔位的伤害加成
const TD_BOOST_DMG := 1.10

## 地图选项
const MAP_OPTIONS := [
	{"id": "grass", "label": "草地"},
	{"id": "water", "label": "水塘"},
]
const MAP_SAVE := "user://map.cfg"


## 当前关卡配置
func level_cfg() -> Dictionary:
	return LEVELS[clampi(level - 1, 0, LEVELS.size() - 1)]


## 是否夜晚关
func is_night() -> bool:
	return bool(level_cfg().get("night", false))


## 是否第四关（Boss 互殴）
func is_duel() -> bool:
	return bool(level_cfg().get("duel", false))


## 是否第五关（无尽模式）
func is_endless() -> bool:
	return bool(level_cfg().get("survival", false))


## 已存活分钟数
func endless_min() -> float:
	return game_time / 60.0 if is_endless() else 0.0


## 无尽：僵尸血量倍率（每分钟 +35%）
func endless_zombie_hp_mul() -> float:
	return 1.0 + endless_min() * float(ENDLESS_CFG["hp_per_min"]) if is_endless() else 1.0


## 无尽：僵尸攻击倍率（每分钟 +22%）
func endless_zombie_dmg_mul() -> float:
	return 1.0 + endless_min() * float(ENDLESS_CFG["dmg_per_min"]) if is_endless() else 1.0


## 无尽：僵尸速度倍率（每分钟 +4%）
func endless_zombie_spd_mul() -> float:
	return 1.0 + endless_min() * float(ENDLESS_CFG["speed_per_min"]) if is_endless() else 1.0


## 无尽：AI 角色血量倍率（每分钟 +10%）
func endless_plant_hp_mul() -> float:
	return 1.0 + endless_min() * float(ENDLESS_CFG["plant_hp_per_min"]) if is_endless() else 1.0


## 无尽：AI 角色攻击倍率（每分钟 +8%）
func endless_plant_dmg_mul() -> float:
	return 1.0 + endless_min() * float(ENDLESS_CFG["plant_dmg_per_min"]) if is_endless() else 1.0


## 僵尸啃植物伤害倍率
func zombie_dmg_mul() -> float:
	return endless_zombie_dmg_mul()


## 是否水塘地图
func is_water_map() -> bool:
	return map_type == "water"


## 读取地图选择
func load_map_type() -> void:
	var cf := ConfigFile.new()
	if cf.load(MAP_SAVE) == OK:
		var v := String(cf.get_value("map", "type", "grass"))
		if v == "grass" or v == "water":
			map_type = v


## 保存地图选择
func save_map_type() -> void:
	var cf := ConfigFile.new()
	cf.set_value("map", "type", map_type)
	cf.save(MAP_SAVE)


## 互殴当前轮次（每 18 秒 +1）
func duel_round() -> int:
	return int(floor(game_time / float(DUEL_CFG["ramp_every"]))) + 1


## 僵尸血量倍率（随轮次上涨）
func duel_hp_mul() -> float:
	if not is_duel():
		return 1.0
	return 1.0 + float(duel_round() - 1) * float(DUEL_CFG["hp_per_round"])


## 第四关：我方 Boss（营地守卫）参数 —— 与网页版一致
const ALLY_CFG := {
	"hp": 26000.0,
	"x": 44.0,
	"draw_w": 152.0,
	"atk_every": 1.725,
	"atk_dmg": 95.0,
	"skill_every": 9.0,
}

## 第四关：难度爬升 / 扣血参数
const DUEL_CFG := {
	"boss_hp": 30000.0,
	"ramp_every": 15.0,
	"hp_per_round": 0.10,
	"speed_per_round": 0.03,
	"summon_base": 9.5,
	"summon_min": 2.2,
	"summon_per_round": 0.32,
	"count_base": 2.0,
	"count_per_round": 0.7,
	"breach_dmg": 600.0,
	"fire_dmg": 700.0,
}

## 我方 Boss 八个技能（按顺序循环释放，与网页版数值一致）
const ALLY_SKILLS := [
	{"id": "petal", "name": "樱花风暴", "z_dmg": 260.0, "boss_dmg": 620.0, "color": Color("ff9ecb")},
	{"id": "star", "name": "星光审判", "z_dmg": 380.0, "boss_dmg": 820.0, "color": Color("ffe9a8")},
	{"id": "frost", "name": "寒冰新星", "z_dmg": 220.0, "boss_dmg": 340.0, "color": Color("9fe0ff"), "freeze": 1.6},
	{"id": "thunder", "name": "雷霆万钧", "z_dmg": 300.0, "boss_dmg": 460.0, "color": Color("bfe3ff"), "chain": 3},
	{"id": "lava", "name": "熔岩喷发", "z_dmg": 200.0, "boss_dmg": 300.0, "color": Color("ff9a3d"), "burn_dps": 90.0, "burn_time": 3.0},
	{"id": "meteor", "name": "陨石天降", "z_dmg": 260.0, "boss_dmg": 980.0, "color": Color("ff7043"), "impacts": 3},
	{"id": "holy", "name": "圣光洗礼", "heal": 900.0, "boss_dmg": 160.0, "color": Color("ffd166"), "slow": 4.0},
	{"id": "guard", "name": "守护结界", "heal": 1400.0, "shield": 3.0, "color": Color("a8e6ff")},
]

const WAVES := [
	{"at": 10.0, "list": [["normal", 2]]},
	{"at": 24.0, "list": [["normal", 3]]},
	{"at": 38.0, "list": [["normal", 2], ["cone", 1]]},
	{"at": 52.0, "list": [["normal", 3], ["cone", 2]]},
	{"at": 66.0, "list": [["normal", 2], ["cone", 2], ["bucket", 1]]},
	{"at": 80.0, "list": [["flag", 1], ["normal", 4]]},
	{"at": 96.0, "list": [["cone", 3], ["bucket", 2]]},
	{"at": 112.0, "list": [["normal", 5], ["cone", 2]]},
	{"at": 128.0, "list": [["bucket", 3], ["cone", 3]]},
	{"at": 146.0, "list": [["normal", 6], ["flag", 1]]},
	{"at": 164.0, "list": [["cone", 4], ["bucket", 3]]},
	{"at": 184.0, "list": [["normal", 8], ["cone", 4], ["bucket", 2], ["flag", 1]]},
]

# ============================================================
# 六、运行时状态
# ============================================================

## 角色贴图缓存：key -> Texture2D
var tex: Dictionary = {}
## 海报风场上立绘
var poster_tall: Dictionary = {}
## 海报风卡面头像
var poster_face: Dictionary = {}
## 精美版全身立绘（透明底）
var fine_tex: Dictionary = {}
## 原版僵尸帧动画：{kind: {"walk": [...], "attack": [...]}}
var zombie_tex: Dictionary = {}
## 各类型僵尸的帧数（来自 marblexu/PythonPlantsVsZombies 素材）
const ZOMBIE_FRAMES := {
	"normal": {"walk": 22, "attack": 21},
	"cone": {"walk": 21, "attack": 11},
	"bucket": {"walk": 15, "attack": 11},
	"flag": {"walk": 12, "attack": 11},
}

## 界面模式：menu / play / win / lose
var mode := "menu"
## 是否处于开挂模式（阳光无限、种植无冷却）
var gm_mode := false
## 美术风格：cut = 原版抠图立绘，poster = 海报风
var art_style := "cut"
## 开局阳光数量
var start_sun := START_SUN
## 当前阳光
var sun := START_SUN
## 本局已进行时间
var game_time := 0.0
## 倍速
var game_speed := 1
## 是否暂停
var paused := false

## 草地格：ROWS 个 Array，每行 COLS 个 null 或角色字典
var grid: Array = []
## 已种下的角色（扁平列表）
var plants: Array = []
## 僵尸
var zombies: Array = []
## 子弹
var projectiles: Array = []
## 阳光
var suns: Array = []
## 粒子
var particles: Array = []
## 小推车
var mowers: Array = []

## 当前波次索引
## ===== 僵尸立绘（原版 + 2 套模板，共 3 个选项）=====
const ZOMBIE_SETS := {
	"orig": [],
	"set1": ["z1", "z2", "z3", "z4", "z5", "z6", "z7", "z8"],
	"set2": ["z9", "z10", "z11", "z12", "z13", "z14", "z15", "z16"],
}
const ZOMBIE_SET_ORDER := ["orig", "set1", "set2"]
const ZOMBIE_SET_NAMES := {
	"orig": "原版僵尸",
	"set1": "僵尸模板 1",
	"set2": "僵尸模板 2",
}
const ZOMBIE_SKIN_SAVE := "user://zombie_skin.cfg"
## 可用自定义立绘的四种基础僵尸（runner/pole/brute/boss 保持原样）
const ZOMBIE_SKIN_TYPES := ["normal", "flag", "cone", "bucket"]
var zombie_skin := "orig"
var zombie_skin_texs: Dictionary = {}
var zombie_skin_faces: Dictionary = {}


func zombie_set_keys(set_name: String) -> Array:
	return ZOMBIE_SETS.get(set_name, [])


func zombie_skin_name(set_name: String) -> String:
	return String(ZOMBIE_SET_NAMES.get(set_name, "原版僵尸"))


func zombie_skin_active() -> bool:
	return zombie_skin != "" and zombie_skin != "orig"


## 出生时随机取一张，之后固定不变
func zombie_skin_pick_key() -> String:
	var keys := zombie_set_keys(zombie_skin)
	if keys.is_empty():
		return "orig"
	return String(keys[randi() % keys.size()])


## 取某只僵尸实际使用的贴图
func zombie_tex_for_key(key: String) -> Texture2D:
	if key == "" or key == "orig":
		return null
	return zombie_skin_texs.get(key, null)


## 菜单缩略图：原版用普通僵尸首帧，其余用该套第一张
func zombie_set_thumb(set_name: String) -> Texture2D:
	var keys := zombie_set_keys(set_name)
	if keys.is_empty():
		var frames: Dictionary = zombie_tex.get("normal", {})
		var walk: Array = frames.get("walk", [])
		return walk[0] if walk.size() > 0 else null
	return zombie_skin_texs.get(String(keys[0]), null)


## 旧存档迁移：单图值（z3 / z10 等）→ 所属套
func migrate_zombie_skin_value(v: String) -> String:
	if v == "":
		return "orig"
	if ZOMBIE_SETS.has(v):
		return v
	for set_name in ["set1", "set2"]:
		if zombie_set_keys(set_name).has(v):
			return set_name
	return "orig"


func load_zombie_skin() -> void:
	var cf := ConfigFile.new()
	if cf.load(ZOMBIE_SKIN_SAVE) == OK:
		zombie_skin = migrate_zombie_skin_value(String(cf.get_value("zombie", "skin", "orig")))


func save_zombie_skin() -> void:
	var cf := ConfigFile.new()
	cf.set_value("zombie", "skin", zombie_skin)
	cf.save(ZOMBIE_SKIN_SAVE)


## ===== 角色详情（Character Info）贴图版 UI 壳 + 按钮接口 =====
## 目前只对大肥鱼开放；后续给其它角色补上同名结构 + 底图即可自动开放
const CHAR_DETAIL := {
	"deepseek": {
		"art": "res://assets/posters/deepseek-tall.png",
		"face": "res://assets/boss/ally_s_face.png",
		"name": "大肥鱼",
		"bg": "res://assets/detail/bg_deepseek.png",
		"dialog": ["……啊，指挥官。", "今天的阳光，也很好呢……", "要和我一起，收集更多的泡泡吗？"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
	"grok": {
		"art": "res://assets/posters/grok-tall.png",
		"face": "res://assets/posters/grok-face.png",
		"name": "Grok",
		"bg": "res://assets/detail/bg_grok_story.png",
		"dialog": ["又来找我了？", "行吧，今天想让我做什么。", "……别那么小看我。"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
	"glm": {
		"art": "res://assets/posters/glm-tall.png",
		"face": "res://assets/posters/glm-face.png",
		"name": "智谱GLM",
		"bg": "res://assets/detail/bg_glm_story.png",
		"dialog": ["这次的要点我都记下来了。", "不会记错的……大概。", "你在看的话，我会更认真一点。"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
	"gemini": {
		"art": "res://assets/posters/gemini-tall.png",
		"face": "res://assets/posters/gemini-face.png",
		"name": "Gemini",
		"bg": "res://assets/detail/bg_gemini_story.png",
		"dialog": ["今天要不要试试新玩法？", "翻车也没关系——再玩一次嘛。", "我就在旁边看着你呢。"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
	"claude": {
		"art": "res://assets/posters/claude-tall.png",
		"face": "res://assets/posters/claude-face.png",
		"name": "Claude",
		"bg": "res://assets/detail/bg_claude_story.png",
		"dialog": ["上次的记录我整理好了。", "你想先听结论，还是先听过程？", "……过程有点长，我尽量讲短。"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
	"qwen": {
		"art": "res://assets/posters/qwen-tall.png",
		"face": "res://assets/posters/qwen-face.png",
		"name": "通义千问",
		"bg": "res://assets/detail/bg_qwen_story.png",
		"dialog": ["指挥官，今天的阵型我推演过三遍了。", "……不过最后怎么排，还是你说了算。", "一起把这一局做得漂亮一点吧。"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
	"kimi": {
		"art": "res://assets/posters/kimi-tall.png",
		"face": "res://assets/posters/kimi-face.png",
		"name": "Kimi",
		"bg": "res://assets/detail/bg_kimi_story.png",
		"dialog": ["我在。", "需要我说话的时候，我会说的。", "……不急，慢慢来。"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
	"chatgpt": {
		"art": "res://assets/posters/chatgpt-tall.png",
		"face": "res://assets/posters/chatgpt-face.png",
		"name": "ChatGPT",
		"bg": "res://assets/detail/bg_chatgpt_story.png",
		"dialog": ["有什么我能帮上忙的吗？", "没有也没关系，我可以就在这里陪你。", "啊，这句不是客套。"],
		"rewards": [
			{"key": "gem", "n": 200},
			{"key": "art", "n": 1},
			{"key": "dress", "n": 1},
			{"key": "orb", "n": 1},
		],
		"interactions": [
			{"id": "chat", "icon": "♥", "label": "和她聊天", "aff": 20},
			{"id": "present", "icon": "✦", "label": "赠送礼物", "aff": 40},
			{"id": "pat", "icon": "✋", "label": "轻抚她的头", "aff": 30},
			{"id": "view", "icon": "★", "label": "一起看风景", "aff": 50},
		],
		"storyCards": [{"unlockLv": 2}, {"unlockLv": 3}],
	},
}
## 左侧竖排页签（顺序 + 高亮用）
const DETAIL_TABS := ["interact", "story", "voice", "dress", "setting"]

## 参考图布局热区与实时文字锚点（逻辑坐标 1000×640，与 assets/detail/layout.json 一致）
const DETAIL_LAYOUT := {
	"back": [8.4, 41.6, 49.0, 46.6],
	"tabs": {
		"interact": [10.8, 113.4, 161.4, 45.4],
		"story": [10.8, 163.6, 161.4, 46.6],
		"voice": [10.8, 215.0, 161.4, 46.7],
		"dress": [10.8, 266.5, 161.4, 45.4],
		"setting": [10.8, 316.7, 161.4, 49.1],
	},
	"gift": [938.0, 22.0, 40.0, 32.0],
	"close": [856.0, 20.0, 76.0, 30.0],
	"rewards": [
		[730.9, 145.7, 56.2, 75.3],
		[793.1, 145.7, 56.2, 75.3],
		[855.3, 145.7, 56.2, 75.3],
		[917.5, 145.7, 56.2, 75.3],
	],
	"interactions": [
		[730.9, 255.7, 254.7, 37.1],
		[730.9, 294.0, 254.7, 37.1],
		[730.9, 332.3, 254.7, 37.0],
		[730.9, 370.5, 254.7, 37.1],
	],
	"storycards": [
		[730.9, 447.1, 106.4, 114.8],
		[845.7, 447.1, 106.5, 114.8],
	],
	"dialog": [150.7, 456.7, 447.4, 119.6],
	"dialog_next": [526.3, 532.0, 41.9, 39.5],
	"text": {
		"lv": [752.4, 53.6],
		"progress": [748.8, 85.8, 205.7, 9.6],
		"points": [879.2, 84.7],
		"reward_counts": [
			[741.6, 224.6],
			[803.8, 224.6],
			[866.0, 224.6],
			[928.2, 224.6],
		],
		"dialog_lines": [156.7, 485.4],
		"dialog_name": [156.7, 451.9],
	},
}

var harbor = null
var detail_open := false
var detail_tab := "interact"
var detail_toast := ""
var detail_toast_t := 0.0
var detail_texs: Dictionary = {}
## 每个角色详情背景图缓存（deepseek / grok / ...）
var detail_bg_cache: Dictionary = {}
const DetailContent := preload("res://scripts/DetailContent.gd")
const DetailState := preload("res://scripts/DetailState.gd")
const DetailUI := preload("res://scripts/DetailUI.gd")

## 自绘好感度卡底图（渐变 + 圆角，首次绘制时生成并缓存）
var detail_card_tex: ImageTexture = null
var detail_state: DetailState = null
var detail_ui: DetailUI = null


## 取当前角色的详情背景（按角色缓存）
func detail_bg_texture() -> Texture2D:
	var path := String(detail_data().get("bg", ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	if not detail_bg_cache.has(path):
		detail_bg_cache[path] = load(path)
	return detail_bg_cache[path]


func detail_data() -> Dictionary:
	return CHAR_DETAIL.get(profile_sel, {})


func detail_available() -> bool:
	return CHAR_DETAIL.has(profile_sel)


func open_detail() -> void:
	if not detail_available():
		set_detail_toast("即将开放 · 该角色详情暂未开放")
		return
	detail_open = true
	detail_tab = "interact"
	if detail_ui != null:
		detail_ui.on_open_detail(profile_sel)


func close_detail() -> void:
	if harbor!=null and harbor.return_page!="" and not selftest_mode:
		var prev_page=harbor.return_page
		harbor.return_page=""
		harbor.rid=profile_sel
		profile_open=false
		harbor.open(prev_page)
	detail_open = false
	detail_tab = "interact"
	story_list_open = false
	if detail_ui != null:
		detail_ui.on_close_detail()


func set_detail_toast(msg: String) -> void:
	detail_toast = msg
	detail_toast_t = 1.8


## 统一按钮分发：详情界面所有按钮都走这里，后续填内容只需在这里加分支
func detail_action(kind: String, _extra: Dictionary = {}) -> void:
	if kind == "back":
		close_detail()
		return
	if kind == "reader_next" or kind == "reader_choice":
		reader_advance()
		return
	if kind == "reader_skip":
		reader_skip_to_end()
		return
	if kind == "reader_close":
		reader_close()
		return
	if kind == "storylist_close":
		story_list_open = false
		return
	if kind.begins_with("storylist_"):
		var sIdx := int(kind.substr(10))
		open_story_from_list(sIdx)
		return
	if not detail_available():
		set_detail_toast("即将开放 · 该角色详情暂未开放")
		return
	if detail_ui != null and detail_ui.handle_action(kind, _extra):
		return
	# ---- 内容 hook（未接入新内容表的角色走原有逻辑）----
	# 页签：interact story voice dress setting · 顶部：gift
	# 互动：chat present pat view · 奖励：reward_0..reward_3
	# 左侧「角色故事」页签 → 打开剧情列表（不弹 toast）
	if kind == "story":
		detail_tab = "story"
		story_list_open = true
		return
	# 其它页签 → 关闭列表
	if DETAIL_TABS.has(kind):
		detail_tab = kind
		story_list_open = false
	# 剧情卡：storycard_0 / storycard_1 · 对白：bubble_next
	if kind.begins_with("storycard_"):
		var ci3 := int(kind.substr(10))
		if story_card_unlocked(profile_sel, ci3):
			reader_open(String(story_list_for_role()[ci3]["story"]))
		else:
			set_detail_toast("好感度 Lv.%d 解锁后阅读" % story_card_lv(ci3))
		return
	set_detail_toast("功能暂未开放")


## 好感度进度换算（当前等级内进度）
func detail_aff_progress() -> Dictionary:
	var lv := affection_lv(profile_sel)
	var pts := affection_pts(profile_sel)
	var nxt := affection_next(profile_sel)
	var cur: int = int(AFFECTION_STEPS[maxi(0, lv - 1)])
	var pct := 1.0
	if nxt >= 0:
		pct = clampf(float(pts - cur) / float(maxi(1, nxt - cur)), 0.0, 1.0)
	return {"lv": lv, "pts": pts, "next": nxt, "cur": cur, "pct": pct}


## 全部热区（布局表拼成 [kind, [x,y,w,h], 是否页签] 列表）
func detail_hit_rects() -> Array:
	var out: Array = []
	out.append(["back", DETAIL_LAYOUT["back"]])
	var tabs: Dictionary = DETAIL_LAYOUT["tabs"]
	for tk in DETAIL_TABS:
		out.append([tk, tabs[tk]])
	out.append(["gift", DETAIL_LAYOUT["gift"]])
	var rewards: Array = DETAIL_LAYOUT["rewards"]
	for ri in rewards.size():
		out.append(["reward_%d" % ri, rewards[ri]])
	var dd := detail_data()
	var ints: Array = dd.get("interactions", [])
	var inter_rects: Array = DETAIL_LAYOUT["interactions"]
	for ii in mini(ints.size(), inter_rects.size()):
		out.append([String(ints[ii]["id"]), inter_rects[ii]])
	var cards: Array = DETAIL_LAYOUT["storycards"]
	for ci in cards.size():
		out.append(["storycard_%d" % ci, cards[ci]])
	out.append(["bubble_next", DETAIL_LAYOUT["dialog_next"]])
	return out


func _rect_of(arr: Array) -> Rect2:
	return Rect2(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))


## 详情界面点击：全部按布局表热区判定
## 右上角关闭按钮矩形
func detail_close_rect() -> Rect2:
	return _rect_of(DETAIL_LAYOUT["close"] as Array)


## 战斗内通用 UI 与特效缓存状态
var _sb_cache: Dictionary = {}
var _glow_tex: ImageTexture = null
var td_path_poly: PackedVector2Array = PackedVector2Array()
var screen_shake := 0.0
var sun_fly_fx: Array = []
var hover_pos := Vector2(-999.0, -999.0)
var menu_ambient_t := 0.0
var menu_mute_btn := Rect2(842.0, 26.0, 132.0, 34.0)
var _td_sell_btn_rect := Rect2()

## 塔防底部短名称（防止英文名/中文名丑陋截断）
const TD_SHORT_NAMES := {
	"deepseek": "大肥鱼",
	"qwen": "千问",
	"kimi": "Kimi",
	"claude": "Claude",
	"chatgpt": "GPT",
	"gemini": "Gemini",
	"grok": "Grok",
	"glm": "GLM",
}

func pause_btn_rect() -> Rect2:
	return Rect2(W - HOME_BTN["w"] - 102.0, H - HOME_BTN["h"] - 10.0, 84.0, HOME_BTN["h"])

func td_speed_btn_rect() -> Rect2:
	return Rect2(W - 176.0, 140.0, 74.0, 30.0)

func td_sell_cost(tw: Dictionary) -> int:
	var base := float(TD_TOWERS[String(tw["key"])]["cost"])
	var lv := maxi(1, int(tw.get("level", 1)))
	var spent := base
	for l in range(1, lv):
		spent += round(base * 0.8 * float(l))
	return int(round(spent * 0.7))

func toggle_pause() -> void:
	if mode != "play":
		return
	paused = not paused
	sfx("click")

func toggle_global_mute() -> void:
	if detail_state == null:
		return
	var all_muted := bool(detail_state.prefs.get("mute_bgm", false)) \
			and bool(detail_state.prefs.get("mute_sfx", false)) \
			and bool(detail_state.prefs.get("mute_voice", false))
	var target := not all_muted
	detail_state.prefs["mute_bgm"] = target
	detail_state.prefs["mute_sfx"] = target
	detail_state.prefs["mute_voice"] = target
	detail_state.apply_audio_settings()
	detail_state.commit_atomic()
	sfx("click")

func is_global_muted() -> bool:
	if detail_state == null:
		return false
	return bool(detail_state.prefs.get("mute_bgm", false)) \
			and bool(detail_state.prefs.get("mute_sfx", false))

func _get_glow_tex() -> ImageTexture:
	if _glow_tex != null:
		return _glow_tex
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in sz:
		var dy := (float(y) - half) / half
		for x in sz:
			var dx := (float(x) - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex

func _draw_vgrad_rect(r: Rect2, c_top: Color, c_bot: Color) -> void:
	var pts := PackedVector2Array([
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
	])
	var cols := PackedColorArray([c_top, c_top, c_bot, c_bot])
	draw_polygon(pts, cols)

func _draw_hgrad_rect(r: Rect2, c_left: Color, c_right: Color) -> void:
	var pts := PackedVector2Array([
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
	])
	var cols := PackedColorArray([c_left, c_right, c_right, c_left])
	draw_polygon(pts, cols)

func _row_sorted_copy(arr: Array) -> Array:
	if arr.size() <= 1:
		return arr
	var ordered := true
	var prev_row := int(arr[0]["row"])
	for i in range(1, arr.size()):
		var cur_row := int(arr[i]["row"])
		if cur_row < prev_row:
			ordered = false
			break
		prev_row = cur_row
	if ordered:
		return arr
	var cp := arr.duplicate()
	cp.sort_custom(func(a, b): return int(a["row"]) < int(b["row"]))
	return cp

## Esc / 安卓返回：按层级依次关闭（彩蛋对话 → 密码框 → 阅读器 → 列表 → 详情 → 小剧情卡 → 角色面板；对局中切换暂停）
func handle_escape() -> void:
	if harbor != null and harbor.back(): return
	if boost_dialog_phase != "":
		finish_boost_dialog()
		return
	if aff_boost_pwd_open:
		aff_boost_pwd_open = false
		return
	if story_reader_open:
		reader_close()
		return
	if story_list_open:
		story_list_open = false
		return
	if detail_open:
		if detail_ui != null and detail_ui.handle_back():
			return
		close_detail()
		return
	if story_card != null:
		story_card = null
		return
	if profile_open:
		profile_open = false
		return
	if mode == "play":
		toggle_pause()
		return


func handle_detail_click(pos: Vector2) -> void:
	# 剧情列表打开时：先判右上关闭，再判列表热区
	if story_list_open:
		if detail_close_rect().has_point(pos):
			close_detail()
			return
		for it2 in story_list_hit_rects():
			if _rect_of(it2[1] as Array).has_point(pos):
				detail_action(String(it2[0]))
				return
		if not Rect2(60, 90, 880, 500).has_point(pos):
			story_list_open = false
		return
	if detail_ui != null and detail_ui.is_active_for(profile_sel):
		detail_ui.handle_click(pos)
		return
	# 右上角关闭按钮优先级最高（列表打开时也能直接关掉详情）
	if detail_close_rect().has_point(pos):
		close_detail()
		return
	for item in detail_hit_rects():
		if _rect_of(item[1] as Array).has_point(pos):
			var kind := String(item[0])
			if DETAIL_TABS.has(kind):
				detail_tab = kind
			detail_action(kind)
			return


## 按「文字顶边」绘制（draw_string 默认是基线对齐）
func dtext(s2: String, top_left: Vector2, size: int, color: Color,
		align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(font, Vector2(top_left.x, top_left.y + float(font.get_ascent(size))),
			s2, align, width, size, color)


## 竖渐变 + 圆角的卡片底图（一次生成后缓存）
func detail_card_texture() -> ImageTexture:
	if detail_card_tex != null:
		return detail_card_tex
	var cw := 292
	var ch := 102
	var rad := 16
	var img := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	var c_top := Color(28.0 / 255.0, 22.0 / 255.0, 52.0 / 255.0, 0.985)
	var c_bot := Color(18.0 / 255.0, 14.0 / 255.0, 36.0 / 255.0, 0.985)
	for yy in ch:
		var t := float(yy) / float(ch - 1)
		var col := c_top.lerp(c_bot, t)
		for xx in cw:
			var rx := -1
			var ry := -1
			if xx < rad:
				rx = rad - xx - 1
			elif xx >= cw - rad:
				rx = xx - (cw - rad)
			if yy < rad:
				ry = rad - yy - 1
			elif yy >= ch - rad:
				ry = yy - (ch - rad)
			var inside := true
			if rx >= 0 and ry >= 0:
				inside = float(rx * rx + ry * ry) <= float(rad * rad) + float(rad) * 0.9
			img.set_pixel(xx, yy, col if inside else Color(0, 0, 0, 0))
	detail_card_tex = ImageTexture.create_from_image(img)
	return detail_card_tex


## 竖向渐变 + 圆角的矩形（对话框顶部层次用）
func draw_vgrad_rrect(r: Rect2, radius: float, c_top: Color, c_bot: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	radius = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 6
	var corners := [
		[r.position + Vector2(radius, radius), PI, PI * 1.5],
		[r.position + Vector2(r.size.x - radius, radius), PI * 1.5, TAU],
		[r.position + Vector2(r.size.x - radius, r.size.y - radius), 0.0, PI * 0.5],
		[r.position + Vector2(radius, r.size.y - radius), PI * 0.5, PI],
	]
	for corner in corners:
		var c: Vector2 = corner[0]
		var a0: float = corner[1]
		var a1: float = corner[2]
		for si in steps + 1:
			var ang := a0 + (a1 - a0) * float(si) / float(steps)
			var pt := c + Vector2(cos(ang), sin(ang)) * radius
			pts.append(pt)
			var fr := clampf((pt.y - r.position.y) / maxf(1.0, r.size.y), 0.0, 1.0)
			cols.append(c_top.lerp(c_bot, fr))
	draw_polygon(pts, cols)


## 横向渐变 + 圆角的矩形（进度条填充用）
func draw_grad_rrect(r: Rect2, radius: float, c_left: Color, c_right: Color) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	radius = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var steps := 6
	var corners := [
		[r.position + Vector2(radius, radius), PI, PI * 1.5],
		[r.position + Vector2(r.size.x - radius, radius), PI * 1.5, TAU],
		[r.position + Vector2(r.size.x - radius, r.size.y - radius), 0.0, PI * 0.5],
		[r.position + Vector2(radius, r.size.y - radius), PI * 0.5, PI],
	]
	for corner in corners:
		var c: Vector2 = corner[0]
		var a0: float = corner[1]
		var a1: float = corner[2]
		for si in steps + 1:
			var ang := a0 + (a1 - a0) * float(si) / float(steps)
			var pt := c + Vector2(cos(ang), sin(ang)) * radius
			pts.append(pt)
			var fr := clampf((pt.x - r.position.x) / maxf(1.0, r.size.x), 0.0, 1.0)
			cols.append(c_left.lerp(c_right, fr))
	draw_polygon(pts, cols)


## 贴图版详情界面：底图 + 实时数值 + 页签高亮
func draw_detail_panel() -> void:
	if detail_ui != null and detail_ui.is_active_for(profile_sel):
		detail_ui.draw()
		return
	var dd := detail_data()
	var bg: Texture2D = detail_bg_texture()
	if bg != null:
		draw_texture_rect(bg, Rect2(0, 0, W, H), false)
	else:
		draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.05, 0.12))
	var clean_art := profile_sel != "deepseek"
	if clean_art:
		var back := _rect_of(DETAIL_LAYOUT["back"] as Array)
		rrect(back, Color(0.10, 0.08, 0.20, 0.82), 12)
		dtext("‹", back.position + Vector2(0, 5), 26, Color.WHITE,
				HORIZONTAL_ALIGNMENT_CENTER, back.size.x)
		dtext("角色详情", Vector2(back.end.x + 12, back.position.y + 12), 19, Color.WHITE)
	# ---- 非 deepseek 角色的参考图里烘焙文字是残缺的：先盖深色面板再重绘 ----
	# 不同角色背景的烘焙行位置略有偏移：左侧整列 + 奖励标题先盖深色面板再重绘
	rrect(Rect2(2, 104, 190, 266), Color(0.071, 0.078, 0.176, 0.86), 14)
	rrect_border(Rect2(2, 104, 190, 266), Color(0.45, 0.52, 0.78, 0.30), 1, 14)
	# 右侧各区块的烘焙文字/旧数值统一盖住（不同背景行位置有偏移）
	rrect(Rect2(700, 110, 300, 132), Color(0.071, 0.078, 0.176, 0.78 if clean_art else 0.97), 12)
	rrect(Rect2(700, 242, 300, 182), Color(0.071, 0.078, 0.176, 0.78 if clean_art else 0.97), 12)
	rrect(Rect2(700, 424, 300, 156), Color(0.071, 0.078, 0.176, 0.78 if clean_art else 0.97), 12)
	rrect(Rect2(96, 418, 430, 74), Color(0.063, 0.055, 0.125, 1.0), 8)
	if clean_art:
		dtext("好感度奖励", Vector2(715, 126), 12, Color("ede2ff"))
		dtext("互动选项", Vector2(715, 240), 12, Color("ede2ff"))
		dtext("角色剧情", Vector2(715, 430), 12, Color("ede2ff"))
	var rew_icons := ["◆", "✦", "✿", "●"]
	var rew_cols := [Color("79d0ff"), Color("ff9ec4"), Color("9fb4ff"), Color("c39bff")]
	var rc0: Array = DETAIL_LAYOUT["text"]["reward_counts"]
	for rj in mini(rc0.size(), 4):
		var rx0: float = float((rc0[rj] as Array)[0]) - 8.0
		rrect(Rect2(rx0, 156, 52, 34), Color(rew_cols[rj], 0.30), 8)
		dtext(String(rew_icons[rj]), Vector2(rx0, 162), 16, rew_cols[rj],
				HORIZONTAL_ALIGNMENT_CENTER, 52.0)
	var tab_labels := ["好感互动", "角色故事", "语音鉴赏", "换装", "设置"]
	var tab_icons := ["♥", "✦", "♪", "✿", "⚙"]
	for ti in DETAIL_TABS.size():
		var tid: String = DETAIL_TABS[ti]
		if not DETAIL_LAYOUT["tabs"].has(tid):
			continue
		var tr2 := _rect_of(DETAIL_LAYOUT["tabs"][tid] as Array)
		rrect(tr2, Color(0.071, 0.078, 0.176, 0.88), 10)
		rrect_border(tr2, Color(0.45, 0.52, 0.78, 0.35), 1, 10)
		dtext(String(tab_icons[ti]), Vector2(tr2.position.x + 16.0,
				tr2.position.y + tr2.size.y * 0.5 - 10.0), 16, Color(0.86, 0.90, 1.0))
		dtext(String(tab_labels[ti]), Vector2(tr2.position.x + 44.0,
				tr2.position.y + tr2.size.y * 0.5 - 9.0), 14, Color(0.93, 0.95, 1.0))
	# ---- 互动 4 行：盖掉烘焙图标/旧文案，重绘图标 + 文案 + 好感值 ----
	var inter: Array = dd.get("interactions", [])
	var irows: Array = DETAIL_LAYOUT["interactions"]
	for ii in mini(inter.size(), irows.size()):
		var ir := _rect_of(irows[ii] as Array)
		rrect(ir, Color(0.071, 0.078, 0.176, 0.90), 9)
		rrect_border(ir, Color(0.45, 0.52, 0.78, 0.30), 1, 9)
		var itm: Dictionary = inter[ii]
		rrect(Rect2(ir.position.x + 8.0, ir.position.y + 7.0, 24.0, 24.0),
				Color(1.0, 0.55, 0.72, 0.22), 7)
		dtext(String(itm.get("icon", "")), Vector2(ir.position.x + 8.0,
				ir.position.y + 9.0), 13, Color("ffd2e0"), HORIZONTAL_ALIGNMENT_CENTER, 24.0)
		dtext(String(itm.get("label", "")), Vector2(ir.position.x + 40.0,
				ir.position.y + 9.0), 14, Color(0.94, 0.96, 1.0))
		dtext("待开放", Vector2(ir.position.x + ir.size.x - 52.0,
				ir.position.y + 12.0), 11, Color("d1c9e4"), HORIZONTAL_ALIGNMENT_RIGHT, 42.0)
	# 参考图里「好感互动」是预选中的粉色底：切到别的页签时先用深色盖掉预选态
	if detail_tab != "interact":
		var itr := _rect_of(DETAIL_LAYOUT["tabs"]["interact"] as Array)
		rrect(itr, Color(0.09, 0.08, 0.17, 0.86), 10)
	# 选中页签高亮（叠半透明粉框）
	if DETAIL_LAYOUT["tabs"].has(detail_tab):
		var tr := _rect_of(DETAIL_LAYOUT["tabs"][detail_tab] as Array)
		rrect(tr, Color(1.0, 0.47, 0.67, 0.35), 10)
		rrect_border(tr, Color(1, 1, 1, 0.45), 1, 10)

	var pr := detail_aff_progress()
	var txt: Dictionary = DETAIL_LAYOUT["text"]
	# ---- 右上好感度卡：整张自绘（渐变底 + 圆角 + 描边），彻底盖掉底图残留 ----
	var card := Rect2(700.0, 12.0, 292.0, 102.0)
	var ctex := detail_card_texture()
	if ctex != null:
		draw_texture_rect(ctex, card, false)
	else:
		rrect(card, Color(0.094, 0.078, 0.173, 0.985), 16)
	rrect_border(card, Color(1.0, 0.55, 0.75, 0.55), 1, 16)
	# 爱心
	dtext("♥", Vector2(716.0, 24.0), 20, Color("ff5f8f"))
	# 等级
	dtext("好感度 Lv.%d" % int(pr["lv"]), Vector2(744.0, 26.0), 17, Color.WHITE)
	# 礼物按钮
	rrect(Rect2(938.0, 22.0, 40.0, 32.0), Color(1.0, 0.62, 0.77, 0.20), 9)
	# 礼物图标（矢量画法，避免缺 emoji 字形）
	var gcx := 958.0
	var gcy := 38.0
	draw_rect(Rect2(gcx - 8.0, gcy - 3.0, 16.0, 11.0), Color("ffd166"))
	draw_rect(Rect2(gcx - 10.0, gcy - 7.0, 20.0, 5.0), Color("ffb3c4"))
	draw_rect(Rect2(gcx - 1.5, gcy - 7.0, 3.0, 15.0), Color("ff8fb0"))
	# 进度条
	var pb := Rect2(718.0, 62.0, 256.0, 10.0)
	rrect(pb, Color(1, 1, 1, 0.16), 5)
	var pb_w := maxf(6.0, 256.0 * float(pr["pct"]))
	draw_grad_rrect(Rect2(718.0, 62.0, pb_w, 10.0), 5.0, Color("ff5f8f"), Color("ff9ec4"))
	# 数值（右对齐到 x=974）
	var val_txt := ("%d / %d" % [int(pr["pts"]), int(pr["next"])]) if int(pr["next"]) >= 0 \
			else ("%d（满级）" % int(pr["pts"]))
	dtext(val_txt, Vector2(974.0 - 160.0, 82.0), 13, Color(0.94, 0.96, 1.0, 0.92),
			HORIZONTAL_ALIGNMENT_RIGHT, 160.0)
	# ---- 奖励数量（盖在每格下方）----
	var rewards: Array = dd.get("rewards", [])
	var rc: Array = txt["reward_counts"]
	for ri in mini(rewards.size(), rc.size()):
		var rxy: Array = rc[ri]
		rrect(Rect2(float(rxy[0]) - 8.0, float(rxy[1]) - 29.0, 52.0, 20.0),
				Color(0.094, 0.078, 0.173, 0.94), 6)
		dtext("×%d" % int(rewards[ri]["n"]),
				Vector2(float(rxy[0]) - 8.0, float(rxy[1]) - 28.0), 12,
				Color(0.92, 0.94, 0.98), HORIZONTAL_ALIGNMENT_CENTER, 52.0)
	# ---- 左下对白：先铺深色底再画 3 行 ----
	var dlg := _rect_of(DETAIL_LAYOUT["dialog"] as Array)
	rrect(dlg, Color(0.078, 0.070, 0.157, 0.97), 12)
	var dn: Array = txt["dialog_name"]
	rrect(Rect2(float(dn[0]) - 10.0, float(dn[1]) - 6.0, 180.0, 30.0),
			Color(0.063, 0.055, 0.125, 1.0), 8)
	dtext("%s ♥" % String(dd.get("name", "大肥鱼")), Vector2(float(dn[0]), float(dn[1]) - 2.0),
			15, Color("ff9ec4"))
	var dl: Array = txt["dialog_lines"]
	var lines: Array = dd.get("dialog", [])
	for li in mini(3, lines.size()):
		dtext(String(lines[li]), Vector2(float(dl[0]), float(dl[1]) + float(li) * 26.0 - 17.0),
				15, Color(0.96, 0.97, 1.0))

	# ---- 剧情卡：解锁后铺对应章节的精美立绘上半部分 ----
	var cards0: Array = dd.get("storyCards", [])
	var chapters := story_list_for_role()
	for cidx in cards0.size():
		if not story_card_unlocked(profile_sel, cidx):
			# 未解锁：先盖掉参考图里的烘焙卡面，再画锁 + 解锁条件
			var lock_rect := _rect_of(DETAIL_LAYOUT["storycards"][cidx] as Array)
			rrect(lock_rect, Color(0.071, 0.078, 0.176, 0.94), 10)
			rrect_border(lock_rect, Color(0.45, 0.52, 0.78, 0.35), 1, 10)
			var lcx := lock_rect.position.x + lock_rect.size.x * 0.5
			var lcy := lock_rect.position.y + 34.0
			# 锁体
			rrect(Rect2(lcx - 13.0, lcy, 26.0, 19.0), Color(0.55, 0.60, 0.74, 0.9), 4)
			# 锁环
			draw_arc(Vector2(lcx, lcy), 9.0, PI, TAU, 20, Color(0.55, 0.60, 0.74, 0.9), 2.5)
			var need_lv := int((cards0[cidx] as Dictionary).get("unlockLv", 2))
			dtext("好感度 Lv.%d 解锁" % need_lv,
					Vector2(lock_rect.position.x, lock_rect.position.y + 74.0), 10,
					Color(0.86, 0.89, 0.97), HORIZONTAL_ALIGNMENT_CENTER, lock_rect.size.x)
			continue
		var sc_rect := _rect_of(DETAIL_LAYOUT["storycards"][cidx] as Array)
		var sc_tex: Texture2D = story_list_cover(String(chapters[cidx]["cover"]))
		rrect(sc_rect, Color(0.12, 0.13, 0.26, 0.95), 10)
		if sc_tex != null:
			var tw2 := float(sc_tex.get_width())
			var th2 := float(sc_tex.get_height())
			var sc_scale := maxf(sc_rect.size.x / tw2, sc_rect.size.y / th2)
			var src_w := sc_rect.size.x / sc_scale
			var src_h := sc_rect.size.y / sc_scale
			var src := Rect2((tw2 - src_w) * 0.5, (th2 - src_h) * 0.5, src_w, src_h)
			draw_texture_rect_region(sc_tex, sc_rect, src, Color.WHITE)
		# 底部半透明条 + 标题
		draw_rect(Rect2(sc_rect.position.x, sc_rect.position.y + sc_rect.size.y - 26.0,
				sc_rect.size.x, 26.0), Color(0.05, 0.06, 0.13, 0.86))
		dtext(String(chapters[cidx]["title"]), Vector2(sc_rect.position.x,
				sc_rect.position.y + sc_rect.size.y - 20.0), 8,
				Color(0.95, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER, sc_rect.size.x)
		# 右上角粉色「可阅读」角标
		rrect(Rect2(sc_rect.position.x + sc_rect.size.x - 50.0, sc_rect.position.y + 6.0,
				44.0, 18.0), Color(0.96, 0.36, 0.56, 0.92), 9)
		dtext("可阅读", Vector2(sc_rect.position.x + sc_rect.size.x - 50.0,
				sc_rect.position.y + 8.0), 10, Color.WHITE,
				HORIZONTAL_ALIGNMENT_CENTER, 44.0)

	# ---- 右上角「关闭」按钮（与阅读器按钮同款；放在礼物图标左侧）----
	var cr := detail_close_rect()
	rrect(cr, Color(0.200, 0.239, 0.439, 0.92), 9)
	rrect_border(cr, Color(0.627, 0.745, 1.0, 0.55), 1, 9)
	dtext("关闭", Vector2(cr.position.x, cr.position.y + 8.0), 13, Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER, cr.size.x)
	# 左上角：在烘焙的返回箭头上补一个「‹ 返回」小提示
	dtext("‹ 返回", Vector2(12, 88), 11, Color(0.82, 0.87, 1.0, 0.85))

	# ---- 左侧「角色故事」列表 ----
	if story_list_open:
		draw_story_list()

	# ---- 提示条 ----
	if detail_toast_t > 0.0:
		var ta := clampf(detail_toast_t / 0.45, 0.0, 1.0)
		var tw := font.get_string_size(detail_toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 44.0
		rrect(Rect2(W * 0.5 - tw * 0.5, H - 92.0, tw, 40.0), Color(0.05, 0.06, 0.12, 0.92 * ta), 12)
		rrect_border(Rect2(W * 0.5 - tw * 0.5, H - 92.0, tw, 40.0),
				Color(1.0, 0.62, 0.77, 0.85 * ta), 1, 12)
		dtext(detail_toast, Vector2(W * 0.5 - tw * 0.5, H - 78.0), 15,
				Color(1, 1, 1, ta), HORIZONTAL_ALIGNMENT_CENTER, tw)


## ===== 第一章剧情「新的指挥官」VN 阅读器 =====
const DETAIL_STORY_CH1 := {
	"id": "deepseek_ch1",
	"title": "第一章 · 新的指挥官",
	"panels": [
		"res://assets/story/ch1/p1.jpg",
		"res://assets/story/ch1/p2.jpg",
		"res://assets/story/ch1/p3.jpg",
		"res://assets/story/ch1/p4.jpg",
	],
	"lines": [
		{"p": 0, "who": "大肥鱼", "text": "那个……请问，你就是新来的指挥官吗？"},
		{"p": 0, "who": "指挥官", "text": "没错。你就是负责收集阳光的队员？", "choice": true},
		{"p": 0, "who": "大肥鱼", "text": "嗯！我叫大肥鱼。"},
		{"p": 1, "who": "旁白", "text": "她把手里的泡泡举起来，里面有一小团金色的光。"},
		{"p": 1, "who": "大肥鱼", "text": "这是今天早上收集到的阳光，我已经攒了好久了。"},
		{"p": 1, "who": "指挥官", "text": "辛苦了。", "choice": true},
		{"p": 1, "who": "大肥鱼", "text": "不辛苦的！"},
		{"p": 2, "who": "旁白", "text": "她稍微停顿了一下，又小声补充："},
		{"p": 2, "who": "大肥鱼", "text": "不过……指挥官，你能不能答应我一件事？"},
		{"p": 2, "who": "指挥官", "text": "什么事？", "choice": true},
		{"p": 2, "who": "大肥鱼", "text": "如果有一天，草坪上没有僵尸了……"},
		{"p": 3, "who": "旁白", "text": "她看向远处的草地。"},
		{"p": 3, "who": "大肥鱼", "text": "我们可以一起在这里晒太阳吗？"},
		{"p": 3, "who": "指挥官", "text": "当然可以。", "choice": true},
		{"p": 3, "who": "大肥鱼", "text": "嘿嘿，那就说好了。"},
	],
}
## ===== 第二章「今天的泡泡是蓝色的」（Lv6 解锁）=====
const DETAIL_STORY_CH2 := {
	"id": "deepseek_ch2",
	"title": "第二章 · 今天的泡泡是蓝色的",
	"panels": [
		"res://assets/story/ch2/p1.jpg",
		"res://assets/story/ch2/p2.jpg",
		"res://assets/story/ch2/p3.jpg",
		"res://assets/story/ch2/p4.jpg",
	],
	"lines": [
		{"p": 0, "who": "大肥鱼", "text": "「指挥官，你看！」"},
		{"p": 0, "who": "旁白", "text": "她献宝似地拿出一个玻璃罐，里面飘满彩色泡泡。"},
		{"p": 1, "who": "大肥鱼", "text": "「这个蓝色的，是在北边树下收集的，特别圆！……不过这个我想留给自己。」"},
		{"p": 1, "who": "指挥官", "text": "「那我要粉色的。」", "choice": true},
		{"p": 1, "who": "大肥鱼", "text": "「粉色的也好看，给你！」"},
		{"p": 2, "who": "旁白", "text": "她把粉色泡泡递过来，又小声嘀咕：「指挥官，你昨天布阵的时候好像很紧张？」"},
		{"p": 2, "who": "指挥官", "text": "「有一点，毕竟是新关卡。」", "choice": true},
		{"p": 2, "who": "大肥鱼", "text": "「那你不用紧张。我、我会一直站在你前面的。」"},
		{"p": 2, "who": "旁白", "text": "她说完有点不好意思，赶紧翻出个皱巴巴的小本子。"},
		{"p": 2, "who": "大肥鱼", "text": "「我记了一下，你最近喜欢把防御塔放左边。我昨天试着把泡泡也放在左边，这样你布阵的时候看着，心情会好一点吧？」"},
		{"p": 2, "who": "指挥官", "text": "「你专门记了这个？」", "choice": true},
		{"p": 2, "who": "大肥鱼", "text": "「嗯……你别笑我。」"},
		{"p": 2, "who": "指挥官", "text": "「我不笑，谢谢你。」", "choice": true},
		{"p": 3, "who": "大肥鱼", "text": "嘿嘿，那说好了，明天也一起晒太阳哦！", "baked": true},
	],
}

## ===== 第三章「草坪上的小太阳」（Lv9 解锁）=====
const DETAIL_STORY_CH3 := {
	"id": "deepseek_ch3",
	"title": "第三章 · 草坪上的小太阳",
	"panels": [
		"res://assets/story/ch3/p1.jpg",
		"res://assets/story/ch3/p2.jpg",
		"res://assets/story/ch3/p3.jpg",
		"res://assets/story/ch3/p4.jpg",
	],
	"lines": [
		{"p": 0, "who": "旁白", "text": "大肥鱼坐在草地上，手里的小本子有些磨损，她正拿笔认真写着什么。"},
		{"p": 0, "who": "大肥鱼", "text": "「指挥官……今天那波僵尸，好险。」"},
		{"p": 0, "who": "指挥官", "text": "「是啊，差一点防线就被突破了。」", "choice": true},
		{"p": 0, "who": "大肥鱼", "text": "「那个，指挥官……我可以提个建议吗？」"},
		{"p": 1, "who": "旁白", "text": "她把本子递过来，上面画着歪歪扭扭的防线草图。"},
		{"p": 1, "who": "大肥鱼", "text": "「你最近总是把攻击高的塔放在最前面。但如果把它们往后移一点，我可以用阳光泡泡在前面多挡两秒……」"},
		{"p": 1, "who": "指挥官", "text": "「这样你会有危险，泡泡会破的。」", "choice": true},
		{"p": 2, "who": "大肥鱼", "text": "「泡泡破了可以再收集，但如果你和防线受伤了，我会很难过的。」"},
		{"p": 2, "who": "旁白", "text": "她抬起头，眼神很认真。"},
		{"p": 2, "who": "大肥鱼", "text": "「我、我已经不是第一天来的那个大肥鱼了。我也想保护你。」"},
		{"p": 3, "who": "指挥官", "text": "「好，明天我们试试你的战术。」", "choice": true},
		{"p": 3, "who": "大肥鱼", "text": "「真的？太好了！」"},
		{"p": 3, "who": "旁白", "text": "她开心地晃了晃脑袋，头上的小鱼鳍也跟着弹了一下。"},
		{"p": 3, "who": "大肥鱼", "text": "今天收集的阳光，我分你一半。我们一定能守住这里的。"},
	],
}

## ===== 一键满级彩蛋的两段对话（素材：assets/story/boost/1~3.jpg）=====
const BOOST_DIALOG_BEFORE := {
	"panels": ["res://assets/story/boost/1.jpg", "res://assets/story/boost/2.jpg"],
	"lines": [
		{"p": 0, "who": "大肥鱼", "text": "管理员，我们一路走来，靠的不是一串数字，是每一次并肩呀。"},
		{"p": 0, "who": "大肥鱼", "text": "那些好感度，是你一点点攒出来的，不是点一下就能换来的嘛。"},
		{"p": 1, "who": "大肥鱼", "text": "别按这个按钮，好不好？"},
		{"p": 1, "who": "大肥鱼", "text": "我相信你，也相信我们。"},
	],
}
const BOOST_DIALOG_WRONG := {
	"panels": ["res://assets/story/boost/3.jpg"],
	"lines": [
		{"p": 0, "who": "大肥鱼", "text": "密码不对呀。"},
		{"p": 0, "who": "大肥鱼", "text": "羁绊不是靠密码打开的，是靠你愿意留下来。"},
		{"p": 0, "who": "大肥鱼", "text": "我不怪你。但别这样，好吗？"},
	],
}
const BOOST_DIALOG_CPS := 30.0

## ===== 第四章 · 会漏水的泡泡 =====
const DETAIL_STORY_CH4 := {
	"id": "deepseek_ch4",
	"title": "第四章 · 会漏水的泡泡",
	"drawNameBanner": true,
	"panels": [
		"res://assets/story/ch4/p1.jpg",
		"res://assets/story/ch4/p2.jpg",
		"res://assets/story/ch4/p3.jpg",
		"res://assets/story/ch4/p4.jpg",
	],
	"panelBox": [[0.0, 495.0, 1000.0, 119.0], [0.0, 486.0, 1000.0, 129.0], [389.0, 497.0, 611.0, 117.0], [458.0, 485.0, 542.0, 128.0]],
	"lines": [
		{"p": 0, "who": "旁白", "text": "夕阳把草坪染成橘子汽水的颜色。今天的泡泡，和往常不太一样。"},
		{"p": 0, "who": "大肥鱼", "text": "「指挥官，你看这个。」"},
		{"p": 0, "who": "大肥鱼", "text": "「我今天没有收集阳光……我收集的是这个。」"},
		{"p": 0, "who": "旁白", "text": "她掌心浮着一个泡泡，里面封着一小片夕阳。"},
		{"p": 0, "who": "大肥鱼", "text": "「他们说，泡泡里放东西，能留到明天。我想试试能不能把今天留下来。」"},
		{"p": 0, "who": "指挥官", "text": "「……很好看。」"},
		{"p": 0, "who": "大肥鱼", "text": "「诶嘿嘿，那我就多做几个。」"},
		{"p": 1, "who": "旁白", "text": "僵尸来了。她没有等指令，抱着泡泡跑到了防线最前面。"},
		{"p": 1, "who": "大肥鱼", "text": "「这次我来！我已经练过了！」"},
		{"p": 1, "who": "旁白", "text": "她放出的泡泡比平时大了一倍，但方向偏了——泡泡绕过僵尸，撞在栅栏上，破了。"},
		{"p": 1, "who": "大肥鱼", "text": "「诶？等、等等——」"},
		{"p": 1, "who": "旁白", "text": "防线被撕开一个口子。她愣在原地，手里还举着半个没吹完的泡泡。"},
		{"p": 1, "who": "大肥鱼", "text": "「我……我明明算过的。」"},
		{"p": 2, "who": "旁白", "text": "战斗结束后，她一个人蹲在刚才泡泡破裂的地方，把碎片一片一片捡起来。"},
		{"p": 2, "who": "大肥鱼", "text": "「指挥官，对不起。」"},
		{"p": 2, "who": "大肥鱼", "text": "「我算错了。我以为我比你更懂泡泡，结果我连方向都算不准。」"},
		{"p": 2, "who": "指挥官", "text": "「你刚才为什么不等我？」"},
		{"p": 2, "who": "大肥鱼", "text": "「……我怕你觉得我没用。」"},
		{"p": 3, "who": "大肥鱼", "text": "「你每次都说『随便放』，我就想，那我是不是放哪都一样。可是我不想一样。」"},
		{"p": 3, "who": "大肥鱼", "text": "「我想让你看见我算过。哪怕算错了，你也知道我在用力。」"},
		{"p": 3, "who": "大肥鱼", "text": "「……对不起，我不是在凶你。」"},
		{"p": 3, "who": "指挥官", "text": "「下次布阵前，我会告诉你站哪边。」"},
		{"p": 3, "who": "大肥鱼", "text": "「那说好了。」"},
		{"p": 3, "who": "旁白", "text": "那天之后，她开始随身带一个小本子。封面上歪歪扭扭写着四个字——「今天站哪」。"},
	],
}

## ===== 第五章 · 本子上的第三页 =====
const DETAIL_STORY_CH5 := {
	"id": "deepseek_ch5",
	"title": "第五章 · 本子上的第三页",
	"drawNameBanner": true,
	"panels": [
		"res://assets/story/ch5/p1.jpg",
		"res://assets/story/ch5/p2.jpg",
		"res://assets/story/ch5/p3.jpg",
		"res://assets/story/ch5/p4.jpg",
	],
	"panelBox": [[412.0, 498.0, 588.0, 115.0], [0.0, 478.0, 1000.0, 131.0], [0.0, 495.0, 1000.0, 133.0], [299.0, 491.0, 701.0, 123.0]],
	"lines": [
		{"p": 0, "who": "旁白", "text": "清晨的雾还没散。她坐在老地方，本子摊在膝盖上，一页一页翻。"},
		{"p": 0, "who": "大肥鱼", "text": "「第一页……『三月十二，指挥官第三次把塔放左边』。」"},
		{"p": 0, "who": "大肥鱼", "text": "「第二页……『三月十五，他路过了我，没有放我』。」"},
		{"p": 0, "who": "旁白", "text": "她把第二页折了个角，又犹豫着展平。"},
		{"p": 0, "who": "大肥鱼", "text": "「我是不是记这种东西，有点奇怪呀。」"},
		{"p": 0, "who": "指挥官", "text": "「不奇怪。我也想记你。」"},
		{"p": 0, "who": "大肥鱼", "text": "「那、那你要记我什么？」"},
		{"p": 1, "who": "旁白", "text": "今天的僵尸比往常多。她把本子摊在你面前，第三页画满了歪歪扭扭的格子。"},
		{"p": 1, "who": "大肥鱼", "text": "「指挥官，这次你听我一次，好不好？」"},
		{"p": 1, "who": "大肥鱼", "text": "「我把本子上的位置都试过了。第一排留给泡泡，第二排留给你的塔。这样你就不用每次都重新想。」"},
		{"p": 1, "who": "旁白", "text": "她的方案不算完美——留出的一格刚好挡住了阳光口。"},
		{"p": 1, "who": "大肥鱼", "text": "「……啊。这里被我挡住了。」"},
		{"p": 1, "who": "大肥鱼", "text": "「那你别听我的了。我改。」"},
		{"p": 2, "who": "旁白", "text": "她改了三遍。第三遍的时候，本子上已经看得出清晰的阵型了。"},
		{"p": 2, "who": "大肥鱼", "text": "「改好了！这次没有挡住！」"},
		{"p": 2, "who": "大肥鱼", "text": "「……不过我又多占了你的地方。」"},
		{"p": 2, "who": "大肥鱼", "text": "「我果然还是有点笨吧。」"},
		{"p": 2, "who": "指挥官", "text": "「不笨。第三版很好。」"},
		{"p": 2, "who": "大肥鱼", "text": "「真的？那我明天画第四版！」"},
		{"p": 2, "who": "旁白", "text": "她跑掉的时候，本子掉在地上。你捡起来，发现最后一页写着一行小字——「希望他一直需要我」。"},
		{"p": 3, "who": "旁白", "text": "本子越来越厚。她开始不用翻，就能说出你上次把哪一格留空了。"},
		{"p": 3, "who": "大肥鱼", "text": "「指挥官，明天……我还能再来吗？」"},
		{"p": 3, "who": "指挥官", "text": "「当然。」"},
		{"p": 3, "who": "大肥鱼", "text": "「那我明天带第四版来。还有——今天的阳光，我也分你一半。」"},
		{"p": 3, "who": "旁白", "text": "她笑得很用力，好像这样就能把这句话说得更可靠一点。"},
	],
}
## ===== 第六章 · 今天听我的 =====
const DETAIL_STORY_CH6 := {
	"id": "deepseek_ch6",
	"title": "第六章 · 今天听我的",
	"drawNameBanner": true,
	"panels": [
		"res://assets/story/ch6/p1.jpg",
		"res://assets/story/ch6/p2.jpg",
		"res://assets/story/ch6/p3.jpg",
		"res://assets/story/ch6/p4.jpg",
	],
	"panelBox": [[0.0, 495.0, 1000.0, 119.0], [0.0, 498.0, 1000.0, 119.0], [0.0, 498.0, 1000.0, 117.0], [0.0, 486.0, 1000.0, 128.0]],
	"lines": [
		{"p": 0, "who": "旁白", "text": "这一波来得比往常早。警报响的时候，她还在整理自己的本子。"},
		{"p": 0, "who": "大肥鱼", "text": "「指挥官，来不及问了——这次听我的！」"},
		{"p": 0, "who": "旁白", "text": "她第一次没有等你点头。泡泡先一步铺到了最前面。"},
		{"p": 0, "who": "指挥官", "text": "「你确定？」"},
		{"p": 0, "who": "大肥鱼", "text": "「……不确定。但是不试，就永远不确定。」"},
		{"p": 1, "who": "旁白", "text": "她的阵型在第三排放空了一格，僵尸从那个缺口挤了进来。"},
		{"p": 1, "who": "大肥鱼", "text": "「那边！我补上——」"},
		{"p": 1, "who": "旁白", "text": "泡泡挡住了两只僵尸，然后破了。她咬着牙没有再喊你。"},
		{"p": 1, "who": "大肥鱼", "text": "「我能撑住。你别过来。」"},
		{"p": 2, "who": "旁白", "text": "那局勉强守住。结算的时候，她站在缺口的草地上，很久没有说话。"},
		{"p": 2, "who": "大肥鱼", "text": "「……是我改的阵。要罚就罚我。」"},
		{"p": 2, "who": "指挥官", "text": "「下次别自作主张。」"},
		{"p": 2, "who": "大肥鱼", "text": "「……好。」"},
		{"p": 2, "who": "旁白", "text": "她答得很快，快到你听得出她并不服气。"},
		{"p": 3, "who": "旁白", "text": "夜里，她一个人坐在草坪上补本子。你走过去的时候，她背对着你说了一句很轻的话。"},
		{"p": 3, "who": "大肥鱼", "text": "「可是指挥官，如果每次都等你，我永远都只是被安排的那个。」"},
		{"p": 3, "who": "大肥鱼", "text": "「我不是想赢你。我是想……有一天能跟你一起决定。」"},
		{"p": 3, "who": "指挥官", "text": "「那就下次，提前说，我提前答应。」"},
		{"p": 3, "who": "大肥鱼", "text": "「……真的？」"},
		{"p": 3, "who": "大肥鱼", "text": "「那说定了。下次，我提前说。」"},
		{"p": 3, "who": "旁白", "text": "她把本子合上，抱在怀里，像是抱住了一件刚刚才被允许的东西。"},
	],
}

## ===== 第七章 · 泡泡里的房间 =====
const DETAIL_STORY_CH7 := {
	"id": "deepseek_ch7",
	"title": "第七章 · 泡泡里的房间",
	"drawNameBanner": true,
	"panels": [
		"res://assets/story/ch7/p1.jpg",
		"res://assets/story/ch7/p2.jpg",
		"res://assets/story/ch7/p3.jpg",
		"res://assets/story/ch7/p4.jpg",
	],
	"panelBox": [[0.0, 497.0, 1000.0, 117.0], [308.0, 491.0, 692.0, 123.0], [302.0, 490.0, 698.0, 123.0], [0.0, 493.0, 1000.0, 121.0]],
	"lines": [
		{"p": 0, "who": "旁白", "text": "那天没有战斗。她拉着你的袖子，说想带你去一个地方。"},
		{"p": 0, "who": "大肥鱼", "text": "「闭一下眼睛。就一下。」"},
		{"p": 0, "who": "旁白", "text": "再睁开时，你站在一个泡泡里。里面是她的房间。"},
		{"p": 0, "who": "大肥鱼", "text": "「有点乱……你别笑我。」"},
		{"p": 1, "who": "旁白", "text": "架子上摆满了东西：晒干的阳光、漂亮的石头、一小片褪色的手帕。"},
		{"p": 1, "who": "大肥鱼", "text": "「这个是我第一天来的时候捡的。那时候你还不认识我。」"},
		{"p": 1, "who": "大肥鱼", "text": "「这个是你上次随手丢的。我偷偷捡回来了，一直没敢说。」"},
		{"p": 1, "who": "指挥官", "text": "「……你为什么留着这些？」"},
		{"p": 1, "who": "大肥鱼", "text": "「因为我不知道还能留什么。」"},
		{"p": 2, "who": "旁白", "text": "房间最里面有一面墙，贴满了纸片，密密麻麻写的都是你。"},
		{"p": 2, "who": "大肥鱼", "text": "「我不太会说话。想说又没说的，就都放在这里了。」"},
		{"p": 2, "who": "大肥鱼", "text": "「你上次说不用紧张的那天，我在这里写了好长一段。」"},
		{"p": 2, "who": "旁白", "text": "她伸手挡住其中一张，脸红得厉害。"},
		{"p": 2, "who": "大肥鱼", "text": "「这个……这个不能看。」"},
		{"p": 3, "who": "旁白", "text": "泡泡外面，草坪的光透进来，把整个房间照得很软。"},
		{"p": 3, "who": "大肥鱼", "text": "「现在你都看见了。那……你会不会觉得我很怪？」"},
		{"p": 3, "who": "指挥官", "text": "「不怪。我很高兴你留了这些。」"},
		{"p": 3, "who": "大肥鱼", "text": "「那、那以后我可以再多留一点吗？」"},
		{"p": 3, "who": "大肥鱼", "text": "「留你的事情。留很多很多。」"},
		{"p": 3, "who": "旁白", "text": "她说完自己先笑了，笑得有点笨，但是很亮。"},
	],
}

## ===== 第八章 · 换你站前面 =====
const DETAIL_STORY_CH8 := {
	"id": "deepseek_ch8",
	"title": "第八章 · 换你站前面",
	"drawNameBanner": true,
	"panels": [
		"res://assets/story/ch8/p1.jpg",
		"res://assets/story/ch8/p2.jpg",
		"res://assets/story/ch8/p3.jpg",
		"res://assets/story/ch8/p4.jpg",
	],
	"panelBox": [[0.0, 498.0, 1000.0, 116.0], [0.0, 496.0, 1000.0, 119.0], [459.0, 486.0, 541.0, 127.0], [0.0, 482.0, 1000.0, 132.0]],
	"lines": [
		{"p": 0, "who": "旁白", "text": "那一波比任何一次都狠。防线被推到了最后一道栅栏。"},
		{"p": 0, "who": "大肥鱼", "text": "「指挥官，退后！」"},
		{"p": 0, "who": "旁白", "text": "她挡在你前面，泡泡一面接一面地碎，她一步也没有退。"},
		{"p": 0, "who": "大肥鱼", "text": "「这次我站前面。你在我后面……就好。」"},
		{"p": 1, "who": "旁白", "text": "一只僵尸绕过她，扑向你。她回头的那一瞬间，脸上是真正的害怕。"},
		{"p": 1, "who": "大肥鱼", "text": "「不——」"},
		{"p": 1, "who": "旁白", "text": "泡泡在她掌心炸开，把僵尸掀翻在地。她的手臂擦出了血。"},
		{"p": 1, "who": "大肥鱼", "text": "「……我没事。」"},
		{"p": 1, "who": "旁白", "text": "她说这句话的时候，手在抖。"},
		{"p": 2, "who": "旁白", "text": "战后，你给她包扎。她一直低着头，看着自己的手。"},
		{"p": 2, "who": "大肥鱼", "text": "「我以前以为，只要站在你前面就够了。」"},
		{"p": 2, "who": "大肥鱼", "text": "「可是刚才我差点没挡住。我一直在想……如果我挡不住怎么办。」"},
		{"p": 2, "who": "指挥官", "text": "「挡不住也没关系。你可以喊我。」"},
		{"p": 2, "who": "大肥鱼", "text": "「……喊你？」"},
		{"p": 3, "who": "旁白", "text": "她愣了很久，然后慢慢地、小声地喊了一句。"},
		{"p": 3, "who": "大肥鱼", "text": "「指挥官。」"},
		{"p": 3, "who": "大肥鱼", "text": "「……原来喊你，是这种感觉啊。」"},
		{"p": 3, "who": "指挥官", "text": "「什么感觉？」"},
		{"p": 3, "who": "大肥鱼", "text": "「就是……不用一个人扛的感觉。」"},
		{"p": 3, "who": "旁白", "text": "她把包着绷带的手伸过来，很轻地抓住了你的袖子。"},
	],
}

## ===== 第九章 · 草坪上的小太阳 =====
const DETAIL_STORY_CH9 := {
	"id": "deepseek_ch9",
	"title": "第九章 · 草坪上的小太阳",
	"drawNameBanner": true,
	"panels": [
		"res://assets/story/ch9/p1.jpg",
		"res://assets/story/ch9/p2.jpg",
		"res://assets/story/ch9/p3.jpg",
		"res://assets/story/ch9/p4.jpg",
	],
	"panelBox": [[302.0, 490.0, 698.0, 124.0], [0.0, 493.0, 1000.0, 126.0], [303.0, 492.0, 697.0, 126.0], [299.0, 487.0, 701.0, 127.0]],
	"lines": [
		{"p": 0, "who": "旁白", "text": "那一场仗打了很久。久到太阳落下去，又升起来。"},
		{"p": 0, "who": "大肥鱼", "text": "「指挥官……我好像，撑不住了。」"},
		{"p": 0, "who": "旁白", "text": "这是她第一次说这句话。说完之后，她自己先愣住了。"},
		{"p": 0, "who": "大肥鱼", "text": "「对不起。我不是想给你添麻烦。」"},
		{"p": 1, "who": "旁白", "text": "你把她扶到栅栏边坐下。她怀里的泡泡一个接一个地灭掉了。"},
		{"p": 1, "who": "大肥鱼", "text": "「我收集了那么多阳光，可是到最后，还是没有用上。」"},
		{"p": 1, "who": "指挥官", "text": "「用上了。你挡了好多次。」"},
		{"p": 1, "who": "大肥鱼", "text": "「……那你为什么，从来没有跟我要过阳光？」"},
		{"p": 1, "who": "旁白", "text": "她问这句话的时候，没有看你。"},
		{"p": 2, "who": "旁白", "text": "天亮起来的时候，她把最后一点阳光分给了你。"},
		{"p": 2, "who": "大肥鱼", "text": "「拿着。你不用也收着。」"},
		{"p": 2, "who": "大肥鱼", "text": "「我以前以为，只要我收集得够多，就能一直留在这里。」"},
		{"p": 2, "who": "大肥鱼", "text": "「后来我发现，不是阳光让我留下来的。是你每次都会回来。」"},
		{"p": 3, "who": "旁白", "text": "草坪上的雾散了。她站起来，拍了拍裙子上的草屑。"},
		{"p": 3, "who": "大肥鱼", "text": "「明天也一起晒太阳吧。」"},
		{"p": 3, "who": "大肥鱼", "text": "「这次换我等你。」"},
		{"p": 3, "who": "指挥官", "text": "「好。」"},
		{"p": 3, "who": "旁白", "text": "她笑得眼睛弯起来。阳光落在她头发上，像一小片自己会发亮的云。"},
	],
}
## 角色故事列表（左侧「角色故事」页签打开）
const CHARACTER_STORIES := preload("res://scripts/CharacterStories.gd").CHAPTERS
const STORY_LIST := [
	{"story": "ch1", "title": "第一章 · 新的指挥官",
		"cover": "res://assets/detail/story_0.jpg", "unlockLv": 2},
	{"story": "ch2", "title": "第二章 · 今天的泡泡是蓝色的",
		"cover": "res://assets/detail/story_1.jpg", "unlockLv": 3},
	{"story": "ch3", "title": "第三章 · 草坪上的小太阳",
		"cover": "res://assets/detail/story_2.jpg", "unlockLv": 4},
	{"story": "ch4", "title": "第四章 · 会漏水的泡泡",
		"cover": "res://assets/detail/story_3.jpg", "unlockLv": 5},
	{"story": "ch5", "title": "第五章 · 本子上的第三页",
		"cover": "res://assets/detail/story_4.jpg", "unlockLv": 6},
	{"story": "ch6", "title": "第六章 · 今天听我的",
		"cover": "res://assets/detail/story_5.jpg", "unlockLv": 7},
	{"story": "ch7", "title": "第七章 · 泡泡里的房间",
		"cover": "res://assets/detail/story_6.jpg", "unlockLv": 8},
	{"story": "ch8", "title": "第八章 · 换你站前面",
		"cover": "res://assets/detail/story_7.jpg", "unlockLv": 9},
	{"story": "ch9", "title": "第九章 · 草坪上的小太阳",
		"cover": "res://assets/detail/story_8.jpg", "unlockPts": 4000},
]
var reader_panel_texs: Dictionary = {}
var story_reader_open := false
var story_reader_idx := 0
var story_reader_done := false
## 当前阅读的章节："ch1" / "ch2"
var story_reader_story := "ch1"
## 打字机：当前行已累计显示时间 / 速度（字/秒）
const READER_CPS := 30.0
var reader_type_t := 0.0
## ===== 角色配音（按角色、章节、原文统一映射）=====
const DIALOGUE_VOICES := preload("res://scripts/DialogueVoiceMap.gd").DATA
var voice_player: AudioStreamPlayer = null
var voice_on := true
var voice_cache := {}
## 左侧「角色故事」页签打开的剧情列表
var story_list_open := false


func load_story_assets() -> void:
	reader_panel_texs.clear()
	for st in ["ch1", "ch2", "ch3", "ch4", "ch5", "ch6", "ch7", "ch8", "ch9"]:
		var arr: Array = []
		for pth in story_data(st).get("panels", []):
			var pp := String(pth)
			arr.append(load(pp) if ResourceLoader.exists(pp) else null)
		reader_panel_texs[st] = arr


## 按章节 id 取数据（未知回退第一章）
func story_list_for_role() -> Array:
	return CHARACTER_STORIES.get(profile_sel, STORY_LIST)


func character_story(story_id: String) -> Dictionary:
	var parts := story_id.split("/")
	if parts.size() != 2:
		return {}
	var chapters: Array = CHARACTER_STORIES.get(parts[0], [])
	var index := parts[1].substr(2).to_int() - 1
	if index < 0 or index >= chapters.size():
		return {}
	return chapters[index]


func story_data(story_id: String) -> Dictionary:
	var chapter := character_story(story_id)
	if not chapter.is_empty():
		return chapter
	if story_id == "ch9":
		return DETAIL_STORY_CH9
	if story_id == "ch8":
		return DETAIL_STORY_CH8
	if story_id == "ch7":
		return DETAIL_STORY_CH7
	if story_id == "ch6":
		return DETAIL_STORY_CH6
	if story_id == "ch5":
		return DETAIL_STORY_CH5
	if story_id == "ch4":
		return DETAIL_STORY_CH4
	if story_id == "ch3":
		return DETAIL_STORY_CH3
	if story_id == "ch2":
		return DETAIL_STORY_CH2
	return DETAIL_STORY_CH1


func reader_story_data() -> Dictionary:
	return story_data(story_reader_story)


## 「第一章」这种短标题（末态用）
func reader_short_title() -> String:
	var full := String(reader_story_data().get("title", ""))
	return full.split(" · ")[0]



## 剧情卡解锁等级
func story_card_lv(card_idx: int) -> int:
	var cards: Array = detail_data().get("storyCards", [])
	if card_idx < 0 or card_idx >= cards.size():
		return 99
	return int(cards[card_idx]["unlockLv"])


func story_card_unlocked(key: String, card_idx: int) -> bool:
	return CHAR_DETAIL.has(key) and affection_lv(key) >= story_card_lv(card_idx)


func reader_total() -> int:
	return int(reader_story_data().get("lines", []).size())


func reader_current_line() -> Dictionary:
	var lines: Array = reader_story_data().get("lines", [])
	if story_reader_idx < 0 or story_reader_idx >= lines.size():
		return {}
	return lines[story_reader_idx]


func reader_panel_index() -> int:
	var n := int(reader_story_data().get("panels", []).size())
	if story_reader_done:
		return n - 1
	var ln := reader_current_line()
	return clampi(int(ln.get("p", 0)), 0, n - 1)


func reader_open(story_id: String = "ch1") -> void:
	if not ["ch1", "ch2", "ch3", "ch4", "ch5", "ch6", "ch7", "ch8", "ch9"].has(story_id) and character_story(story_id).is_empty():
		story_id = "ch1"
	story_reader_story = story_id
	story_reader_open = true
	story_reader_idx = 0
	story_reader_done = false
	reader_type_t = 0.0
	voice_play_reader_line()


## 兼容旧调用
func reader_open_ch1() -> void:
	reader_open("ch1")


func reader_close() -> void:
	story_reader_open = false
	voice_stop()


func reader_advance() -> void:
	if story_reader_done:
		reader_close()
		return
	if story_reader_idx >= reader_total() - 1:
		story_reader_done = true
		voice_stop()
		return
	story_reader_idx += 1
	reader_type_t = 0.0
	voice_play_reader_line()


func reader_skip_to_end() -> void:
	story_reader_idx = reader_total() - 1
	story_reader_done = true
	reader_type_t = 9999.0
	voice_stop()


## 当前行已显示的字符数（baked 行直接全显示）
func reader_visible_chars() -> int:
	var ln := reader_current_line()
	if ln.is_empty():
		return 0
	var t := String(ln.get("text", ""))
	if bool(ln.get("baked", false)):
		return t.length()
	var cps: float = float(detail_state.get_typing_cps()) if detail_state != null else READER_CPS
	if cps >= 9999.0:
		return t.length()
	return mini(t.length(), int(floor(reader_type_t * cps)))


## 是否正在逐字显示（baked 行不算）
func reader_typing() -> bool:
	var ln := reader_current_line()
	if ln.is_empty() or bool(ln.get("baked", false)):
		return false
	return reader_visible_chars() < String(ln.get("text", "")).length()


## 立即补全当前行
func reader_complete_typing() -> void:
	var ln := reader_current_line()
	if not ln.is_empty():
		var cps: float = float(detail_state.get_typing_cps()) if detail_state != null else READER_CPS
		reader_type_t = float(String(ln.get("text", "")).length()) / maxf(1.0, cps) + 0.05


## 每帧推进打字机
func reader_tick(delta: float) -> void:
	if story_reader_open and not story_reader_done:
		reader_type_t += delta


## 阅读器点击统一入口：打字中→补全；补全后→下一句
func reader_click() -> void:
	if story_reader_done:
		reader_close()
		return
	if reader_typing():
		reader_complete_typing()
		return
	reader_advance()


## cover 铺满（保持比例、居中裁切）
func draw_reader_cover(tex: Texture2D, contain := false) -> void:
	draw_rect(Rect2(0, 0, W, H), Color("110e1b"))
	if tex == null:
		draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.05, 0.12))
		return
	var scale := maxf(W / float(tex.get_width()), H / float(tex.get_height()))
	if contain:
		scale = minf(W / float(tex.get_width()), H / float(tex.get_height()))
	var dw := float(tex.get_width()) * scale
	var dh := float(tex.get_height()) * scale
	draw_texture_rect(tex, Rect2((W - dw) * 0.5, (H - dh) * 0.5, dw, dh), false)


## 圆角矩形描边（支持小数线宽，StyleBoxFlat 只能整数）
func draw_rrect_stroke(r: Rect2, radius: float, color: Color, width: float) -> void:
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	radius = minf(radius, minf(r.size.x, r.size.y) * 0.5)
	var steps := 6
	var pts := PackedVector2Array()
	var corners := [
		[r.position + Vector2(radius, radius), PI, PI * 1.5],
		[r.position + Vector2(r.size.x - radius, radius), PI * 1.5, TAU],
		[r.position + Vector2(r.size.x - radius, r.size.y - radius), 0.0, PI * 0.5],
		[r.position + Vector2(radius, r.size.y - radius), PI * 0.5, PI],
	]
	for corner in corners:
		var c: Vector2 = corner[0]
		var a0: float = corner[1]
		var a1: float = corner[2]
		for si in steps + 1:
			var ang := a0 + (a1 - a0) * float(si) / float(steps)
			pts.append(c + Vector2(cos(ang), sin(ang)) * radius)
	if pts.size() > 0:
		pts.append(pts[0])
	draw_polyline(pts, color, width, true)


## 花形徽记（名字标签左侧装饰）
func draw_flower(c: Vector2, r: float) -> void:
	for i in 6:
		var ang := TAU * float(i) / 6.0
		draw_circle(c + Vector2(cos(ang), sin(ang)) * (r * 0.60), r * 0.46,
				Color(1.0, 0.94, 0.98, 0.95))
	draw_circle(c, r * 0.31, Color("ffd6e6"))


## 从剧情列表打开某一章（未解锁只提示）
func open_story_from_list(idx: int) -> void:
	var chapters := story_list_for_role()
	if idx < 0 or idx >= chapters.size():
		return
	var item: Dictionary = chapters[idx]
	if not story_list_item_unlocked(item):
		set_detail_toast(String(story_list_badge_text(item)))
		return
	story_list_open = false
	reader_open(String(item.get("story", "ch1")))


## 列表卡片矩形：3 列 x 3 行（9 章）
func story_list_card_rect(i: int) -> Rect2:
	var col := i % 3
	var row := int(float(i) / 3.0)
	return Rect2(100.0 + float(col) * 280.0, 146.0 + float(row) * 148.0, 240.0, 132.0)


## 某项是否解锁：第九章看好感点数溢出（>=4000），其余按好感等级（一级一章）
func story_list_item_unlocked(item: Dictionary) -> bool:
	var need_pts := int(item.get("unlockPts", 0))
	if need_pts > 0:
		return affection_pts(profile_sel) >= need_pts
	return affection_lv(profile_sel) >= int(item.get("unlockLv", 99))


## 未解锁时的角标文案
func story_list_badge_text(item: Dictionary) -> String:
	var need_pts := int(item.get("unlockPts", 0))
	if need_pts > 0:
		return "好感溢出 %d 解锁" % (need_pts - int(AFFECTION_STEPS[AFFECTION_MAX_LV - 1]))
	return "Lv.%d 解锁" % int(item.get("unlockLv", 99))


## 好感展示：满级后带「溢出 N」
func affection_label(key: String) -> String:
	var lv := affection_lv(key)
	var pts := affection_pts(key)
	var of := maxi(0, pts - int(AFFECTION_STEPS[AFFECTION_MAX_LV - 1]))
	if lv >= AFFECTION_MAX_LV and of > 0:
		return "Lv.%d（溢出 %d）" % [lv, of]
	return "Lv.%d" % lv


func story_list_cover(path: String) -> Texture2D:
	if path == "":
		return null
	if story_cover_cache.has(path):
		return story_cover_cache[path]
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	story_cover_cache[path] = tex
	return tex


## 按钮热区（列表卡片 / 关闭）
func story_list_hit_rects() -> Array:
	var out: Array = []
	out.append(["storylist_close", [816.0, 92.0, 128.0, 56.0]])
	for i in story_list_for_role().size():
		var r2 := story_list_card_rect(i)
		out.append(["storylist_%d" % i, [r2.position.x, r2.position.y, r2.size.x, r2.size.y]])
	return out


## Esc 关闭剧情列表
func story_list_esc() -> void:
	if story_list_open:
		story_list_open = false


## 角色故事列表（覆盖中部/右半区；9 章 3x3）
func draw_story_list() -> void:
	var panel := Rect2(60, 90, 880, 500)
	rrect(panel, Color(0.055, 0.047, 0.118, 0.92), 18)
	rrect_border(panel, Color(0.59, 0.71, 1.0, 0.5), 1, 18)
	dtext("角色故事", Vector2(84, 108), 18, Color(0.95, 0.97, 1.0))
	dtext("好感 %s" % affection_label(profile_sel), Vector2(560, 110), 12,
			Color(0.80, 0.86, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 230.0)
	# 关闭按钮
	draw_button(Vector2(880.0 - 40.0, 120.0), 44.0, 28.0, "关闭",
			Color(0.20, 0.24, 0.44, 0.92), Color(0.88, 0.92, 1.0), 13)
	var chapters := story_list_for_role()
	for i in chapters.size():
		var item: Dictionary = chapters[i]
		var rect := story_list_card_rect(i)
		var cx := rect.position.x
		var cy := rect.position.y
		var cw := rect.size.x
		var chh := rect.size.y
		var unlocked := story_list_item_unlocked(item)
		rrect(rect, Color(0.12, 0.13, 0.26, 0.95), 12)
		var cover := story_list_cover(String(item.get("cover", "")))
		if cover != null:
			var tw := float(cover.get_width())
			var th := float(cover.get_height())
			var sc_scale := maxf(cw / tw, chh / th)
			var src_w := cw / sc_scale
			var src_h := chh / sc_scale
			var src := Rect2((tw - src_w) * 0.5, (th - src_h) * 0.5, src_w, src_h)
			draw_texture_rect_region(cover, rect, src, Color.WHITE)
		# 底部半透明条 + 章节名（11px）
		draw_rect(Rect2(cx, cy + chh - 34.0, cw, 34.0), Color(0.05, 0.06, 0.13, 0.88))
		var title_txt := String(item.get("title", ""))
		var title_lines := _wrap_lines(title_txt, cw - 16.0, 10)
		for li2 in mini(1, title_lines.size()):
			dtext(String(title_lines[li2]), Vector2(cx + 8.0, cy + chh - 28.0),
					10, Color(0.95, 0.97, 1.0))
		# 右上角标
		if unlocked:
			rrect(Rect2(cx + cw - 64.0, cy + 6.0, 58.0, 18.0),
					Color(0.96, 0.36, 0.56, 0.94), 9)
			dtext("可阅读", Vector2(cx + cw - 64.0, cy + 8.0), 9, Color.WHITE,
					HORIZONTAL_ALIGNMENT_CENTER, 58.0)
		else:
			draw_rect(rect, Color(0, 0, 0, 0.6))
			var badge := story_list_badge_text(item)
			var bw := 112.0
			rrect(Rect2(cx + cw - bw - 6.0, cy + 6.0, bw, 18.0),
					Color(0.30, 0.32, 0.40, 0.94), 9)
			dtext(badge, Vector2(cx + cw - bw - 6.0, cy + 8.0), 9,
					Color(0.86, 0.89, 0.95), HORIZONTAL_ALIGNMENT_CENTER, bw)

## ===== 一键好感满级（密码彩蛋）=====
func aff_boost_full_value() -> float:
	return float(AFFECTION_STEPS[AFFECTION_STEPS.size() - 1]) + AFF_BOOST_EXTRA


func aff_boost_button_rect() -> Rect2:
	return Rect2(20.0, H - 46.0, 96.0, 26.0)


func save_aff_boost_snapshot() -> void:
	var cfg := ConfigFile.new()
	for k in PLANT_ORDER:
		cfg.set_value("snap", k, float(affection["pts"].get(k, 0.0)))
	cfg.save(AFF_BOOST_SAVE)


func load_aff_boost_snapshot() -> Dictionary:
	var out := {}
	var cfg := ConfigFile.new()
	if cfg.load(AFF_BOOST_SAVE) == OK:
		for k in PLANT_ORDER:
			if cfg.has_section_key("snap", k):
				out[k] = float(cfg.get_value("snap", k))
	return out


func save_aff_boost_mode() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "on", aff_boost_mode)
	cfg.save(AFF_BOOST_MODE_SAVE)


func load_aff_boost_mode() -> void:
	aff_boost_mode = false
	var cfg := ConfigFile.new()
	if cfg.load(AFF_BOOST_MODE_SAVE) == OK:
		aff_boost_mode = bool(cfg.get_value("meta", "on", false))


## 开启：先快照再全部设满；关闭：用快照恢复并丢弃体验模式状态
func apply_aff_boost(on: bool) -> void:
	if on:
		if not aff_boost_mode:
			save_aff_boost_snapshot()
		aff_boost_mode = true
		var full := aff_boost_full_value()
		for k in PLANT_ORDER:
			affection["pts"][k] = full
		if detail_ui != null:
			detail_ui.reset_transient(true)
	else:
		aff_boost_mode = false
		if detail_ui != null:
			detail_ui.stop_voice_gallery()
			detail_ui.reset_transient(true)
		if detail_state != null:
			detail_state.clear_trial_state()
		var snap := load_aff_boost_snapshot()
		for k in PLANT_ORDER:
			if snap.has(k):
				affection["pts"][k] = float(snap[k])
	save_aff_boost_mode()
	save_affection()


func toggle_aff_boost() -> void:
	apply_aff_boost(not aff_boost_mode)


## 启动时：读开关；开着就重新应用满级数值
func init_aff_boost() -> void:
	load_aff_boost_mode()
	if selftest_mode:
		aff_boost_mode = false
		return
	if aff_boost_mode:
		var full := aff_boost_full_value()
		for k in PLANT_ORDER:
			affection["pts"][k] = full


func reapply_aff_boost_if_on() -> void:
	if not aff_boost_mode:
		return
	var full := aff_boost_full_value()
	for k in PLANT_ORDER:
		affection["pts"][k] = full


## 校验密码：正确则切换模式（供自检直接调用）
func aff_boost_try_password(pwd: String) -> bool:
	if pwd != AFF_BOOST_PASSWORD:
		return false
	toggle_aff_boost()
	return true


## 对话数据（按 phase 取）
func boost_dialog_data(phase: String) -> Dictionary:
	if phase == "wrong":
		return BOOST_DIALOG_WRONG
	return BOOST_DIALOG_BEFORE


func load_boost_dialog_assets() -> void:
	boost_dialog_texs.clear()
	for ph in ["before", "wrong"]:
		var arr: Array = []
		for pth in boost_dialog_data(ph).get("panels", []):
			var pp := String(pth)
			arr.append(load(pp) if ResourceLoader.exists(pp) else null)
		boost_dialog_texs[ph] = arr


func start_boost_dialog(phase: String) -> void:
	boost_dialog_phase = "wrong" if phase == "wrong" else "before"
	boost_dialog_idx = 0
	boost_dialog_t = 0.0
	voice_play_boost_line()


func boost_dialog_lines() -> Array:
	return boost_dialog_data(boost_dialog_phase).get("lines", [])


func boost_dialog_current() -> Dictionary:
	var lines := boost_dialog_lines()
	if boost_dialog_idx < 0 or boost_dialog_idx >= lines.size():
		return {}
	return lines[boost_dialog_idx]


func boost_dialog_total() -> int:
	return boost_dialog_lines().size()


func boost_dialog_panel_index() -> int:
	var ln := boost_dialog_current()
	return clampi(int(ln.get("p", 0)), 0,
			maxi(0, boost_dialog_data(boost_dialog_phase).get("panels", []).size() - 1))


func boost_dialog_visible_chars() -> int:
	var ln := boost_dialog_current()
	if ln.is_empty():
		return 0
	var t := String(ln.get("text", ""))
	return mini(t.length(), int(floor(boost_dialog_t * BOOST_DIALOG_CPS)))


func boost_dialog_typing() -> bool:
	var ln := boost_dialog_current()
	if ln.is_empty():
		return false
	return boost_dialog_visible_chars() < String(ln.get("text", "")).length()


func boost_dialog_complete_typing() -> void:
	var ln := boost_dialog_current()
	if not ln.is_empty():
		boost_dialog_t = float(String(ln.get("text", "")).length()) / BOOST_DIALOG_CPS + 0.05


func boost_dialog_tick(delta: float) -> void:
	if boost_dialog_phase != "":
		boost_dialog_t += delta


## 结束对话：before 结束 → 弹密码；wrong 结束 → 回主菜单（不改数据）
func finish_boost_dialog() -> void:
	var ph := boost_dialog_phase
	boost_dialog_phase = ""
	boost_dialog_idx = 0
	boost_dialog_t = 0.0
	voice_stop()
	if ph == "before":
		open_aff_boost_prompt()


## 对话点击：打字中→补全；补全后→下一句；最后一句→结束
func handle_boost_dialog_click() -> void:
	if boost_dialog_typing():
		boost_dialog_complete_typing()
		return
	if boost_dialog_idx < boost_dialog_total() - 1:
		boost_dialog_idx += 1
		boost_dialog_t = 0.0
		voice_play_boost_line()
		return
	finish_boost_dialog()


## 密码提交（自检可直接调用）：正确→切换模式；错误/取消→难过对话
func submit_aff_boost_password(pwd: String) -> bool:
	if pwd == AFF_BOOST_PASSWORD:
		toggle_aff_boost()
		banner_text = "好感满级：%s" % ("已开启" if aff_boost_mode else "已关闭")
		banner_time = 2.0
		return true
	start_boost_dialog("wrong")
	banner_text = "密码错误"
	banner_time = 1.6
	return false


## 简化版对话绘制：铺分镜 + 底图自带对话框里逐字写字（无标题/跳过/进度/末态）
func draw_boost_dialog() -> void:
	if boost_dialog_phase == "":
		return
	var texs: Array = boost_dialog_texs.get(boost_dialog_phase, [])
	var pidx := boost_dialog_panel_index()
	var bgt: Texture2D = texs[pidx] if pidx >= 0 and pidx < texs.size() else null
	draw_reader_cover(bgt)
	var ln := boost_dialog_current()
	if ln.is_empty():
		return
	# 真图里只有花徽没有名字文字：自绘粉色斜切横幅补上「大肥鱼」
	draw_reader_banner("大肥鱼", Color("a8507e"), Color("6d2a52"))
	# 左下角 Q 版头像占 0~165 → 正文 x=200、宽 700；30 字/秒打字机
	var body_txt := String(ln.get("text", ""))
	var vis := body_txt.substr(0, boost_dialog_visible_chars())
	var body_y := 500.0 if body_txt.length() > 26 else 512.0
	var wl := _wrap_lines(vis, 700.0, 19)
	for wi in wl.size():
		dtext(String(wl[wi]), Vector2(201, body_y + wi * 28 + 1), 19,
				Color(0.039, 0.039, 0.098, 0.55))
		dtext(String(wl[wi]), Vector2(200, body_y + wi * 28), 19, Color(0.957, 0.973, 1.0))


func open_aff_boost_prompt() -> void:
	if aff_boost_pwd_open:
		return
	aff_boost_pwd_open = true
	aff_boost_edit = LineEdit.new()
	aff_boost_edit.secret = true
	aff_boost_edit.placeholder_text = "输入密码"
	aff_boost_edit.max_length = 32
	aff_boost_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	aff_boost_edit.add_theme_font_size_override("font_size", 18)
	aff_boost_edit.position = Vector2(W * 0.5 - 140.0, H * 0.5 - 20.0)
	aff_boost_edit.size = Vector2(280.0, 40.0)
	add_child(aff_boost_edit)
	aff_boost_edit.grab_focus()
	aff_boost_ok_btn = Button.new()
	aff_boost_ok_btn.text = "确定"
	aff_boost_ok_btn.position = Vector2(W * 0.5 - 60.0, H * 0.5 + 36.0)
	aff_boost_ok_btn.size = Vector2(120.0, 34.0)
	aff_boost_ok_btn.pressed.connect(confirm_aff_boost_prompt)
	add_child(aff_boost_ok_btn)


func close_aff_boost_prompt() -> void:
	aff_boost_pwd_open = false
	if aff_boost_edit != null:
		aff_boost_edit.queue_free()
		aff_boost_edit = null
	if aff_boost_ok_btn != null:
		aff_boost_ok_btn.queue_free()
		aff_boost_ok_btn = null


func confirm_aff_boost_prompt() -> void:
	var txt := String(aff_boost_edit.text) if aff_boost_edit != null else ""
	close_aff_boost_prompt()
	submit_aff_boost_password(txt)


## 密码输入弹窗（覆盖层，LineEdit 由 Control 节点绘制）
func draw_aff_boost_prompt() -> void:
	if not aff_boost_pwd_open:
		return
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.55))
	var box := Rect2(W * 0.5 - 180.0, H * 0.5 - 80.0, 360.0, 180.0)
	rrect(box, Color(0.073, 0.063, 0.15, 0.98), 16)
	rrect_border(box, Color(0.59, 0.71, 1.0, 0.5), 1, 16)
	dtext("输入密码", Vector2(box.position.x, box.position.y + 14.0), 18,
			Color(0.95, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)
	dtext("输入正确密码可切换「好感满级」彩蛋（Esc 取消）",
			Vector2(box.position.x, box.position.y + 122.0), 12,
			Color(0.75, 0.80, 0.90, 0.85), HORIZONTAL_ALIGNMENT_CENTER, box.size.x)


# ============================================================
# 角色配音：只有「大肥鱼」的台词有音频
# 命名：ch1_01..08 / ch2_01..07 / ch3_01..07 / boost_before_01..04 / boost_wrong_01..03
# ============================================================
## 某章节里「大肥鱼」台词的行号（按出现顺序）
func story_voice_line_indices(story_id: String) -> Array:
	var out: Array = []
	var lines: Array = story_data(story_id).get("lines", [])
	for i in lines.size():
		if String(lines[i].get("who", "")) == "大肥鱼":
			out.append(i)
	return out


## 行 → 配音 key（非大肥鱼行返回 ""）
func mapped_dialogue_voice(key: String, line: Dictionary) -> String:
	var entry: Dictionary = DIALOGUE_VOICES.get("lines", {}).get(key, {})
	if entry.get("audio") == null:
		return ""
	if String(entry.get("text", "")) != String(line.get("text", "")) or String(entry.get("speaker", "")) != String(line.get("who", "")):
		return ""
	return key


func voice_key_for_line(story_id: String, line_idx: int) -> String:
	var lines: Array = story_data(story_id).get("lines", [])
	if line_idx < 0 or line_idx >= lines.size():
		return ""
	var story_key := story_id if story_id.contains("/") else "deepseek/" + story_id
	return mapped_dialogue_voice(story_key + "/" + str(line_idx), lines[line_idx])


## 彩蛋对话（phase: before / wrong）的配音 key
func boost_voice_key(phase: String, line_idx: int) -> String:
	if phase == "":
		return ""
	var lines: Array = boost_dialog_data(phase).get("lines", [])
	if line_idx < 0 or line_idx >= lines.size():
		return ""
	if String(lines[line_idx].get("who", "")) != "大肥鱼":
		return ""
	return mapped_dialogue_voice("boost_%s_%02d" % [phase, line_idx + 1], lines[line_idx])


func voice_stream_for_key(key: String) -> AudioStream:
	if key == "":
		return null
	if detail_state != null:
		return detail_state.load_voice_stream_bounded(key)
	if voice_cache.has(key):
		return voice_cache[key]
	var entry: Dictionary = DIALOGUE_VOICES.get("lines", {}).get(key, {})
	var audio_path = entry.get("audio")
	if audio_path == null:
		return null
	var path := "res://" + String(audio_path)
	var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
	voice_cache[key] = st
	return st


func voice_stop() -> void:
	if voice_player != null:
		voice_player.stop()


## 换行：先 stop 再播（防重叠）；无可靠片段/关闭时只 stop
func voice_play_key(key: String) -> void:
	if voice_player == null:
		return
	voice_player.stop()
	if not voice_on or key == "":
		return
	var st := voice_stream_for_key(key)
	if st != null:
		voice_player.stream = st
		voice_player.play()
		print("[配音] %s" % key)


func voice_play_reader_line() -> void:
	if not story_reader_open or story_reader_done:
		voice_stop()
		return
	voice_play_key(voice_key_for_line(story_reader_story, story_reader_idx))


func voice_play_boost_line() -> void:
	if boost_dialog_phase == "":
		voice_stop()
		return
	voice_play_key(boost_voice_key(boost_dialog_phase, boost_dialog_idx))


## 阅读器名字斜切横幅（盖住底图烘焙的「大肥鱼」标签）
## 横幅宽度：第四/五章（drawNameBanner）加宽到 356 盖住烘焙的「大肥鱼：」标签，其余保持 272
func reader_banner_width() -> float:
	return 356.0 if bool(reader_story_data().get("drawNameBanner", false)) else 272.0


func draw_reader_banner(label: String, c_top: Color, c_bot: Color, bw := 272.0,
		bx := 10.0, by := 428.0, bh := 80.0, cut := 26.0) -> void:
	# 斜切名字横幅：ch1~3 固定位置；ch4/5 按每张分镜的 panelBox 贴左上角
	var bx0 := bx
	var by0 := by
	var bw0 := bw
	var bh0 := bh
	var cut0 := cut
	var c_mid := c_top.lerp(c_bot, 0.5)
	var pts2 := PackedVector2Array([
		Vector2(bx0 + 10.0, by0),
		Vector2(bx0 + bw0, by0),
		Vector2(bx0 + bw0 + cut0, by0 + bh0 * 0.5),
		Vector2(bx0 + bw0, by0 + bh0),
		Vector2(bx0 + 10.0, by0 + bh0),
		Vector2(bx0, by0 + bh0 * 0.5),
	])
	draw_polygon(pts2, PackedColorArray([c_top, c_top, c_mid, c_bot, c_bot, c_mid]))
	var outline := PackedVector2Array(pts2)
	outline.append(pts2[0])
	draw_polyline(outline, Color(0.745, 0.824, 1.0, 0.75), 1.2, true)
	dtext(label, Vector2(bx0, by0 + bh0 * 0.5 - 10.0), 17, Color.WHITE,
			HORIZONTAL_ALIGNMENT_CENTER, bw0 + 8.0)


func draw_story_reader() -> void:
	var total := reader_total()
	var bgt: Texture2D = null
	var pidx := reader_panel_index()
	var panels_tex: Array = reader_panel_texs.get(story_reader_story, [])
	if pidx >= 0 and pidx < panels_tex.size():
		bgt = panels_tex[pidx]
	var chapter := reader_story_data()
	var compact := bool(chapter.get("compact", false))
	if compact:
		bgt = story_texture(String(chapter["panels"][pidx]))
	draw_reader_cover(bgt, compact)
	# 右上按钮底条（盖住第 2 张分镜图上烘焙的「自动/跳过/历史」按钮）
	if not compact:
		rrect(Rect2(768, 6, 250, 54), Color(0.051, 0.039, 0.122, 0.96), 14)
	# 顶部标题条 + 跳过/关闭
	rrect(Rect2(16, 12, 344, 36), Color(0.051, 0.039, 0.122, 0.95), 10)
	dtext(String(reader_story_data().get("title", "")), Vector2(30, 19), 15, Color(0.92, 0.95, 1.0))
	draw_button(Vector2(846, 30), 72, 28, "跳过", Color(0.20, 0.24, 0.44, 0.92),
			Color(0.88, 0.92, 1.0), 13)
	draw_button(Vector2(926, 30), 72, 28, "关闭", Color(0.20, 0.24, 0.44, 0.92),
			Color(0.88, 0.92, 1.0), 13)
	if compact:
		draw_compact_subtitle(total)
		return
	# 分镜图已自带空对话框（含花徽名字标签 + 右下 »），这里只写字，不再自绘面板
	var bar_b := 606.0
	var line: Dictionary = reader_current_line()
	if story_reader_done:
		dtext("♥ %s 完" % reader_short_title(), Vector2(108, 500), 22, Color("ff9ec4"))
		dtext("点击关闭", Vector2(108, 534), 14, Color(0.80, 0.85, 0.92))
		dtext("%d / %d" % [total, total], Vector2(792, 592), 12,
				Color(0.78, 0.83, 0.92, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 120.0)
		return
	var who := String(line.get("who", ""))
	var is_choice: bool = bool(line.get("choice", false))
	# 第四/五章：每张分镜的对话框位置不同 → 读 panelBox 排版
	var is_new_style: bool = bool(reader_story_data().get("drawNameBanner", false))
	var pbox: Array = []
	if is_new_style:
		var pboxes: Array = reader_story_data().get("panelBox", [])
		if pidx >= 0 and pidx < pboxes.size():
			pbox = pboxes[pidx]
	if pbox.size() == 4:
		# 兜底：有些实测框太矮或贴到底边，统一修正到可容纳两行正文
		var fbx := float(pbox[0])
		var fby := float(pbox[1])
		var fbw := float(pbox[2])
		var fbh := float(pbox[3])
		var min_h := 118.0
		var bottom := 636.0
		if fbh < min_h:
			fby = maxf(420.0, fby + fbh - min_h)
			fbh = min_h
		if fby + fbh > bottom:
			fby = bottom - fbh
		if fby < 400.0:
			fby = 400.0
		pbox = [fbx, fby, fbw, fbh]
	# 横幅位置：新样式贴框左上角（宽 300），旧样式固定（宽 272）
	var bn_bw := 300.0 if pbox.size() == 4 else 272.0
	var bn_bx := float(pbox[0]) + 6.0 if pbox.size() == 4 else 10.0
	var bn_by := maxf(6.0, float(pbox[1]) - 58.0) if pbox.size() == 4 else 428.0
	var body_col := Color(0.957, 0.973, 1.0)
	if who == "旁白":
		body_col = Color(0.82, 0.85, 0.90, 0.78)
		# 旁白也画灰色斜切横幅，盖住底图烘焙的「大肥鱼」标签
		draw_reader_banner("旁白", Color("5a6478"), Color("2c3244"), bn_bw, bn_bx, bn_by)
	elif who == "指挥官":
		draw_reader_banner("指挥官", Color("4a5fae"), Color("26305e"), bn_bw, bn_bx, bn_by)
	elif who == "大肥鱼" and bool(reader_story_data().get("drawNameBanner", false)):
		# 第四/五章是空白对话框：大肥鱼也由程序画粉色横幅
		draw_reader_banner("大肥鱼", Color("a8507e"), Color("6d2a52"), bn_bw, bn_bx, bn_by)
	# 第二章分镜左下角有 Q 版头像：正文/按钮左边距右移，避免压到头像
	var is_ch2: bool = story_reader_story == "ch2" or story_reader_story == "ch3"
	var body_x := 152.0 if is_ch2 else 108.0
	var body_w := 736.0 if is_ch2 else 780.0
	if is_choice:
		# 玩家台词 → 按钮（盖在图里的对话框上）
		var cbx := body_x
		var cbw := 372.0
		var cb := Rect2(cbx, 500, cbw, 46)
		draw_vgrad_rrect(cb, 13.0, Color(0.431, 0.588, 1.0, 0.30),
				Color(0.275, 0.392, 0.863, 0.20))
		draw_rrect_stroke(cb, 13.0, Color(0.667, 0.784, 1.0, 0.85), 1.2)
		var ctxt := String(line["text"]).substr(0, reader_visible_chars())
		dtext(ctxt, Vector2(cbx + 8.0, 513), 18, Color.WHITE,
				HORIZONTAL_ALIGNMENT_CENTER, cbw - 16.0)
		if not reader_typing():
			dtext("▶", Vector2(cbx + cbw - 24.0, 513), 15, Color(0.85, 0.90, 1.0, 0.9))
	elif bool(line.get("baked", false)):
		# 该句已烘焙在分镜图上，不重复画正文
		pass
	else:
		var full_txt := String(line["text"])
		var body_txt := full_txt.substr(0, reader_visible_chars())
		if pbox.size() == 4:
			# 新样式：正文在对话框内（左右各留 26），按行数垂直居中
			var bx2 := float(pbox[0]) + 26.0
			var bw2 := float(pbox[2]) - 52.0
			var bh2 := float(pbox[3])
			var wl3 := _wrap_lines(body_txt, bw2, 17)
			var lh3 := 22.0
			var ty3 := float(pbox[1]) + maxf(8.0, (bh2 - float(wl3.size()) * lh3) * 0.5)
			for wi3 in wl3.size():
				dtext(String(wl3[wi3]), Vector2(bx2 + 1.0, ty3 + wi3 * lh3 + 1.0), 17,
						Color(0.039, 0.039, 0.098, 0.55))
				dtext(String(wl3[wi3]), Vector2(bx2, ty3 + wi3 * lh3), 17, body_col)
		else:
			var body_y := 516.0 if full_txt.length() > 26 else 512.0
			var wl := _wrap_lines(body_txt, body_w, 19)
			for wi in wl.size():
				# 深色阴影保证在浅色画面上可读
				dtext(String(wl[wi]), Vector2(body_x + 1.0, body_y + wi * 28 + 1), 19,
						Color(0.039, 0.039, 0.098, 0.55))
				dtext(String(wl[wi]), Vector2(body_x, body_y + wi * 28), 19, body_col)
	# 进度（右对齐到 x=912）；继续 ▼ 由底图自带 »
	dtext("%d / %d" % [story_reader_idx + 1, total], Vector2(792, 592), 12,
			Color(0.78, 0.83, 0.92, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 120.0)


## 新分镜保留完整画幅，字幕框按本句文字缩放。
func draw_compact_subtitle(total: int) -> void:
	var line := reader_current_line()
	var message := "本章完 · 点击关闭" if story_reader_done else String(line["text"])
	var speaker := "角色故事" if story_reader_done else String(line["who"])
	var width := clampf(font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 40.0, 264.0, 748.0)
	var rows := _wrap_lines(message, width - 40.0, 17)
	var height := 30.0 + rows.size() * 22.0
	var x := (W - width) * 0.5
	var y := H - height - 12.0
	var box := Rect2(x, y, width, height)
	rrect(box, Color(0.06, 0.047, 0.11, 0.72), 11)
	rrect_border(box, Color(0.80, 0.76, 0.96, 0.44), 1, 11)
	dtext(speaker, Vector2(x + 16, y + 7), 11, Color("e2c7ff"))
	var progress := total if story_reader_done else story_reader_idx + 1
	dtext("%d / %d" % [progress, total], Vector2(x + 16, y + 7), 11,
			Color("e2ddef"), HORIZONTAL_ALIGNMENT_RIGHT, width - 32)
	var remaining := message.length() if story_reader_done else reader_visible_chars()
	for i in rows.size():
		var row := String(rows[i])
		dtext(row.substr(0, maxi(0, remaining)), Vector2(x + 16, y + 22 + i * 22), 17, Color.WHITE)
		remaining -= row.length()


## 玩家台词按钮热区（随章节左边距变化）
func reader_choice_rect() -> Rect2:
	var is_shift: bool = story_reader_story == "ch2" or story_reader_story == "ch3"
	return Rect2(152.0 if is_shift else 108.0, 500.0, 372.0, 46.0)


func handle_reader_click(pos: Vector2) -> void:
	# 右上角按钮
	if Rect2(810, 16, 72, 28).has_point(pos):
		detail_action("reader_skip")
		return
	if Rect2(890, 16, 72, 28).has_point(pos):
		detail_action("reader_close")
		return
	if story_reader_done:
		detail_action("reader_close")
		return
	var line: Dictionary = reader_current_line()
	if bool(line.get("choice", false)) and reader_choice_rect().has_point(pos):
		reader_click()
		return
	# 打字中：补全整句；补全后：下一句
	reader_click()


## ===== 角色详情 UI 壳结束 =====

## ===== 开场动画（GIF 帧可选 → 静态图）+ 关卡开场闪现 =====
const INTRO_STATIC_PATH := "res://assets/intro/intro.png"
const INTRO_GIF_DIR := "res://assets/intro/gif/intro_"
const INTRO_FPS := 15.0          # GIF 帧率 15fps
const INTRO_STATIC_HOLD := 1.0   # 进入主页时静态图 1.0 秒
const INTRO_LEVEL_HOLD := 0.5    # 开始关卡时静态图 0.5 秒
const INTRO_FADE := 0.12         # 淡入淡出 0.12 秒
var intro_tex: Texture2D = null
var intro_gif_frames: Array = []
## 开场状态：{ phase: "gif"/"static", t, frame }
var intro = null
## 开始关卡时的开场闪现剩余秒数
var level_flash := 0.0


## 加载静态图 + 探测 GIF 帧序列（没有帧就只播静态图）
func load_intro_assets() -> void:
	if ResourceLoader.exists(INTRO_STATIC_PATH):
		intro_tex = load(INTRO_STATIC_PATH)
	intro_gif_frames.clear()
	for i in 300:
		var path := "%s%03d.png" % [INTRO_GIF_DIR, i]
		if not ResourceLoader.exists(path):
			break
		intro_gif_frames.append(load(path))


## 仅在本次运行内记住（不持久化）：每次冷启动都会重新播放
var intro_seen_flag := false


func intro_seen_get() -> bool:
	return intro_seen_flag


func intro_seen_set(v: bool) -> void:
	intro_seen_flag = v


func start_intro() -> void:
	intro = {"phase": "gif" if not intro_gif_frames.is_empty() else "static",
			"t": 0.0, "frame": 0}


func maybe_start_intro() -> void:
	if selftest_mode:
		return
	if not intro_seen_get():
		start_intro()


func skip_intro() -> void:
	intro = null
	intro_seen_set(true)


func update_intro(dt: float) -> void:
	if intro == null:
		return
	var it: Dictionary = intro
	it["t"] = float(it["t"]) + dt
	if String(it["phase"]) == "gif" and not intro_gif_frames.is_empty():
		var total := float(intro_gif_frames.size()) / INTRO_FPS
		it["frame"] = mini(intro_gif_frames.size() - 1,
				int(floor(float(it["t"]) * INTRO_FPS)))
		if float(it["t"]) >= total:
			it["phase"] = "static"
			it["t"] = 0.0
		return
	if float(it["t"]) >= INTRO_STATIC_HOLD:
		intro = null
		intro_seen_set(true)


## 全屏 cover 绘制（保持比例、居中裁切，黑底）
func draw_intro_cover(tex: Texture2D, alpha: float) -> void:
	var aa := maxf(0.0, minf(1.0, alpha))
	draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, aa))
	if tex == null:
		return
	var scale := maxf(W / float(tex.get_width()), H / float(tex.get_height()))
	var dw := float(tex.get_width()) * scale
	var dh := float(tex.get_height()) * scale
	draw_texture_rect(tex, Rect2((W - dw) * 0.5, (H - dh) * 0.5, dw, dh), false,
			Color(1, 1, 1, aa))


func draw_intro() -> void:
	if intro == null:
		return
	var it: Dictionary = intro
	if String(it["phase"]) == "gif" and not intro_gif_frames.is_empty():
		var fi := mini(intro_gif_frames.size() - 1, int(it["frame"]))
		draw_intro_cover(intro_gif_frames[fi], 1.0)
	else:
		var a := minf(1.0, float(it["t"]) / INTRO_FADE)
		a = minf(a, maxf(0.0, (INTRO_STATIC_HOLD - float(it["t"])) / INTRO_FADE))
		draw_intro_cover(intro_tex, maxf(0.001, a))
	# 右下角提示
	rrect(Rect2(W - 176.0, H - 42.0, 156.0, 28.0), Color(0, 0, 0, 0.55), 8)
	text("点击任意处跳过", Vector2(W - 172.0, H - 28.0), 13, Color(1, 1, 1, 0.92),
			HORIZONTAL_ALIGNMENT_RIGHT, 148.0)


## 开始关卡时的开场闪现（0.2 秒，淡入淡出各 0.12s）
func draw_level_flash() -> void:
	if mode != "play" and cli_flash_alpha < 0.0:
		return
	if cli_flash_alpha >= 0.0:
		draw_intro_cover(intro_tex, cli_flash_alpha)
		return
	if level_flash <= 0.0:
		return
	var t := INTRO_LEVEL_HOLD - level_flash
	var a := minf(1.0, t / INTRO_FADE)
	a = minf(a, level_flash / INTRO_FADE)
	draw_intro_cover(intro_tex, maxf(0.001, a))


## 当前关卡：1 = 第一关，2 = 第二关（僵王博士）
var level := 1
## Boss 状态（字典）或 null
var boss = null
## 第四关我方 Boss 状态
var ally = null
## 特效列表
var vfx: Array = []
## 砸地震屏强度
var boss_shake := 0.0
## 第五关无尽模式状态 {wave, next_t, best}
var endless = null
## 第六关塔防状态
var td = null
## 塔防路径累计长度
var td_path_len := 0.0
var td_path_cum: Array = []
## 塔防贴图
var td_carrot_tex: Texture2D = null
var td_hurt_tex: Texture2D = null
var td_plat_tex: Texture2D = null
## 地图：grass / water
var map_type := "grass"
## 蹦极僵尸列表
var bungees: Array = []
## 蹦极僵尸计时（水塘地图）
var bungee_t := 12.0
## 撑杆跳僵尸混入计时（水塘地图）
var pole_t := 0.0
## 伤害飘字列表
var dmg_texts: Array = []
## Boss 贴图
var boss_tex: Texture2D = null
## 草坪贴图
var lawn_tex: Texture2D = null
## 夜晚草坪贴图
var lawn_night_tex: Texture2D = null
## 小推车车身 / 轮子
var mower_body_tex: Texture2D = null
var mower_wheel_tex: Texture2D = null
## 地图贴图（水塘）
var pool_day_tex: Texture2D = null
var pool_night_tex: Texture2D = null
## 水塘特殊僵尸贴图
var bungee_tex: Texture2D = null
var pole_tex: Texture2D = null
## 第四关素材：我方 Boss 立绘 / 头像 / 技能特效
## 我方 Boss 五套形象立绘 / 头像（key: a..e）
var ally_texs: Dictionary = {}
var ally_faces: Dictionary = {}
## 当前选中的形象（s = 原来的粉色小樱，默认）
var ally_skin := "s"
## 第四关敌方 Boss 形象（zomboss 或我方形象 key）
var enemy_skin := ENEMY_SKIN_ZOMBOSS
## 菜单形象选择器页签：ally 我方 / enemy 敌方
var ally_skin_tab := "ally"
## 僵尸博士头像（菜单选择器第一项）
var boss_head_tex: Texture2D = null
const ALLY_SKIN_ORDER := ["s", "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l"]
const ALLY_NAMES := {
	"s": "小樱",
	"a": "蓝发·苍",
	"b": "金发·茜",
	"c": "银蓝·霜",
	"d": "蝶瞳·梦",
	"e": "紫发·夜",
	"f": "粉樱·夏",
	"g": "蓝羽·翼",
	"h": "蓝羽·澜",
	"i": "蓝羽·沫",
	"j": "粉樱·柔",
	"k": "粉桃·甜",
	"l": "金穗·晴",
}
const ALLY_SKIN_SAVE := "user://ally_skin.cfg"
## 第四关敌方 Boss：默认僵尸博士，可选我方 13 套贴图
const ENEMY_SKIN_ZOMBOSS := "zomboss"
const ENEMY_SKIN_SAVE := "user://enemy_skin.cfg"
var vfx_tex: Dictionary = {}
## 音效：name -> AudioStream
var sfx_streams: Dictionary = {}
## 音效播放器池
var sfx_players: Array = []
## 角色设定面板
var profile_open := false
var profile_sel := "deepseek"
## 角色设定页签：pvp 草坪 / td 塔防
var profile_tab := "pvp"
var wave_index := 0
## 已生成僵尸数
var spawned_total := 0
## 已击杀僵尸数
var killed_total := 0
## 本关僵尸总数
var total_zombies := 0

## 当前选中的卡片 key，空字符串表示未选
var selected_card := ""
## 是否处于铲子模式
var shovel := false
## 卡片冷却：key -> 剩余秒数
var cooldowns: Dictionary = {}
## 天降阳光计时
var sky_sun_timer := 3.0
## 横幅文字，空字符串表示不显示
var banner_text := ""
## 横幅剩余时间
var banner_time := 0.0
## ===== 一键好感满级（密码彩蛋）=====
const AFF_BOOST_PASSWORD := "fpd9ayd4"
const AFF_BOOST_SAVE := "user://aff_boost.cfg"
const AFF_BOOST_MODE_SAVE := "user://aff_boost_mode.cfg"
const AFF_BOOST_EXTRA := 99999.0
var aff_boost_mode := false
var aff_boost_pwd_open := false
var aff_boost_edit: LineEdit = null
var aff_boost_ok_btn: Button = null
## 满级彩蛋对话：phase = "" / "before" / "wrong"；与剧情阅读器完全独立
var boost_dialog_phase := ""
var boost_dialog_idx := 0
var boost_dialog_t := 0.0
var boost_dialog_texs: Dictionary = {}

## 默认字体（用引擎内置字体，避免额外资源）
var font: Font

## 自截图输出路径（命令行 --shot=<path> 指定，空表示不截图）
var shot_path := ""
## 第几帧后截图
var shot_frames := 120
## 演示脚本开关（命令行 --demo=1）
var demo_mode := false
## --play=1：直接进入游戏画面（不布置任何东西，用于截图）
var autoplay_mode := false
## --skill=N：演示时直接释放第 N 套技能（0-7，截图用）
var cli_skill := -1
## 演示：立刻触发敌方 Boss 的铁桶海 / 火雨（截图用）
var cli_bossbucket := false
var cli_bossrain := false
## 演示：打开小剧情卡片（截图用）
var cli_story := false
var cli_storypage := 3
var cli_storyidx := 1
## 截图用：指定小剧情角色
var cli_storychar := ""
## 演示：指定僵尸立绘（截图用）
var cli_zskin := ""
## 演示：强制播放开场 / 直接停在静态图（截图用）
var cli_intro := false
var cli_intro_static := false
## 截图用：固定关卡闪现透明度（<0 关闭）
var cli_flash_alpha := -1.0
## 截图用：不播开场
var cli_nointro := false
## 截图用：打开角色详情 / 触发某个详情按钮
var cli_detail := false
var cli_detailact := ""
var cli_detailtab := ""
## 截图用：打开第一章阅读器 / 定位到某一行 / 直接到「完」
var cli_reader := false
## 截图用：阅读章节（1 / 2）
var cli_readerchap := 1
## 截图用：打开角色故事列表
var cli_storylist := false
## 截图/调试：直接开启「好感满级」
var cli_boost := false
## 截图用：演示每局好感上限
var cli_capdemo := false
## 调试：关闭配音
var cli_voiceoff := false
## 截图用：设置累计胜利局数
var cli_wins := -1
## 截图/调试用：指定角色详情
var cli_char := ""
## 截图用：设置好感点数
var cli_pts := -1
## 截图用：阅读器直接把当前句打完
var cli_readerfull := false
## 截图用：满级彩蛋对话（before / wrong）
var cli_boostdialog := ""
var cli_boostidx := -1
var cli_readeridx := -1
var cli_readerdone := false
## 帧计数器
var frame_count := 0
## 是否已完成截图
var shot_taken := false
## 演示是否已布置
var demo_done := false
## 是否运行无界面自检
var selftest_mode := false
## 背景音乐（大厅循环 / 对战中暂停）
var bgm_player: AudioStreamPlayer
## 演示结束时强制进入的结算界面（win / lose，空表示不强制）
var end_mode := ""


# ============================================================
# 七、初始化
# ============================================================

## 载入原版僵尸帧动画
## 预加载本地生成的 WAV 音效
func _load_sfx() -> void:
	for sname in ["plant", "shoot", "ice", "sun", "boom", "eat",
			"click", "shovel", "boss", "wave", "win", "lose"]:
		var path := "res://assets/sfx/%s.wav" % sname
		if ResourceLoader.exists(path):
			sfx_streams[sname] = load(path)
	for i in 8:
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		sfx_players.append(pl)


func _load_zombie_frames() -> void:
	for kind in ZOMBIE_FRAMES.keys():
		zombie_tex[kind] = {"walk": [], "attack": []}
		for anim in ["walk", "attack"]:
			var n: int = int(ZOMBIE_FRAMES[kind][anim])
			for i in n:
				var path := "res://assets/zombies/%s/%s/%02d.png" % [kind, anim, i]
				if ResourceLoader.exists(path):
					zombie_tex[kind][anim].append(load(path))


func _center_stage() -> void:
	position = (get_viewport_rect().size - Vector2(W,H)) * 0.5

func _ready() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_center_stage)
	_center_stage()
	randomize()
	get_tree().set_quit_on_go_back(false)
	get_tree().set_auto_accept_quit(false)
	font = ThemeDB.fallback_font
	detail_state = DetailState.new(self)
	detail_ui = DetailUI.new(self, detail_state)
	harbor = preload("res://scripts/Harbor.gd").new(self)
	# 解析自定义命令行参数（位于 -- 之后）
	var cli_skin := ""
	var cli_aff := -1
	var cli_tokens := -1
	var cli_sendheart := false
	var cli_exportsave := false
	var cli_nobonus := false
	var cli_enemyskin := ""
	var cli_skintab_enemy := false
	var cli_mute := false
	var cli_outfit := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			shot_path = arg.substr(7)
		elif arg.begins_with("--shot-frames="):
			shot_frames = int(arg.substr(14))
		elif arg == "--demo=1":
			demo_mode = true
		elif arg == "--play=1":
			autoplay_mode = true
		elif arg == "--selftest=1":
			selftest_mode = true
		elif arg == "--gm=1":
			gm_mode = true
		elif arg.begins_with("--style="):
			art_style = arg.substr(8)
		elif arg.begins_with("--level="):
			level = int(arg.substr(8))
		elif arg == "--profile=1":
			profile_open = true
		elif arg.begins_with("--profiletab="):
			profile_tab = arg.substr(13)
		elif arg.begins_with("--aff="):
			cli_aff = int(arg.substr(6))
		elif arg.begins_with("--tokens="):
			cli_tokens = int(arg.substr(9))
		elif arg == "--sendheart=1":
			cli_sendheart = true
		elif arg == "--exportsave=1":
			cli_exportsave = true
		elif arg == "--nobonus=1":
			cli_nobonus = true
		elif arg.begins_with("--enemyskin="):
			cli_enemyskin = arg.substr(12)
		elif arg == "--skintab=enemy":
			cli_skintab_enemy = true
		elif arg.begins_with("--skill="):
			cli_skill = int(arg.substr(8))
		elif arg == "--bossbucket=1":
			cli_bossbucket = true
		elif arg == "--bossrain=1":
			cli_bossrain = true
		elif arg == "--story=1":
			cli_story = true
		elif arg.begins_with("--storypage="):
			cli_storypage = int(arg.substr(12))
		elif arg.begins_with("--storyidx="):
			cli_storyidx = int(arg.substr(11))
		elif arg.begins_with("--storychar="):
			cli_storychar = arg.substr(12)
		elif arg.begins_with("--zskin="):
			cli_zskin = arg.substr(8)
		elif arg == "--intro=1":
			cli_intro = true
		elif arg == "--introstatic=1":
			cli_intro_static = true
		elif arg.begins_with("--flash="):
			cli_flash_alpha = float(arg.substr(8))
		elif arg == "--nointro=1":
			cli_nointro = true
		elif arg == "--detail=1":
			cli_detail = true
		elif arg.begins_with("--detailact="):
			cli_detailact = arg.substr(12)
		elif arg.begins_with("--detailtab="):
			cli_detailtab = arg.substr(12)
		elif arg == "--reader=1":
			cli_reader = true
		elif arg == "--reader=2":
			cli_reader = true
			cli_readerchap = 2
		elif arg == "--reader=3":
			cli_reader = true
			cli_readerchap = 3
		elif arg == "--storylist=1":
			cli_storylist = true
		elif arg == "--boost=1":
			cli_boost = true
		elif arg == "--capdemo=1":
			cli_capdemo = true
		elif arg == "--voiceoff=1":
			cli_voiceoff = true
		elif arg == "--mute":
			cli_mute = true
		elif arg.begins_with("--outfit="):
			cli_outfit = arg.substr(9)
		elif arg.begins_with("--char="):
			cli_char = arg.substr(7)
		elif arg.begins_with("--wins="):
			cli_wins = int(arg.substr(7))
		elif arg == "--reader=4":
			cli_reader = true
			cli_readerchap = 4
		elif arg == "--reader=5":
			cli_reader = true
			cli_readerchap = 5
		elif arg.begins_with("--reader="):
			cli_reader = true
			cli_readerchap = int(arg.substr(9))
		elif arg.begins_with("--pts="):
			cli_pts = int(arg.substr(6))
		elif arg == "--readerfull=1":
			cli_readerfull = true
		elif arg.begins_with("--boostdialog="):
			cli_boostdialog = arg.substr(14)
		elif arg.begins_with("--boostidx="):
			cli_boostidx = int(arg.substr(11))
		elif arg.begins_with("--readeridx="):
			cli_readeridx = int(arg.substr(12))
		elif arg == "--readerdone=1":
			cli_readerdone = true
		elif arg.begins_with("--end="):
			end_mode = arg.substr(6)
		elif arg.begins_with("--skin="):
			cli_skin = arg.substr(7)
		elif arg.begins_with("--map="):
			map_type = arg.substr(6)
	# 统计本关僵尸总数
	for w in WAVES:
		for item in w["list"]:
			total_zombies += int(item[1])
	# 预载角色贴图
	for key in PLANTS.keys():
		var path := "res://assets/cut/%s.png" % key
		if ResourceLoader.exists(path):
			tex[key] = load(path)
		var p_tall := "res://assets/posters/%s-tall.png" % key
		if ResourceLoader.exists(p_tall):
			poster_tall[key] = load(p_tall)
		var p_face := "res://assets/posters/%s-face.png" % key
		if ResourceLoader.exists(p_face):
			poster_face[key] = load(p_face)
		var p_fine := "res://assets/fine/%s.png" % key
		if ResourceLoader.exists(p_fine):
			fine_tex[key] = load(p_fine)
	_load_zombie_frames()
	_load_sfx()
	load_affection()
	load_wins()
	init_aff_boost()
	load_ally_skin()
	load_map_type()
	load_aff_bonus()
	load_enemy_skin()
	load_zombie_skin()
	if cli_storychar != "" and PLANTS.has(cli_storychar):
		profile_sel = cli_storychar
	if cli_char != "":
		profile_sel = cli_char
	if cli_story:
		story_card = {"key": profile_sel, "idx": cli_storyidx, "page": cli_storypage}
	if cli_nobonus:
		aff_bonus = false
	if cli_enemyskin != "":
		enemy_skin = cli_enemyskin
	if cli_zskin != "":
		zombie_skin = migrate_zombie_skin_value(cli_zskin)
	if cli_skintab_enemy:
		ally_skin_tab = "enemy"
	if cli_tokens >= 0:
		affection["tokens"] = clampi(cli_tokens, 0, 999)
	if cli_aff >= 0:
		for k in PLANT_ORDER:
			affection["pts"][k] = float(cli_aff)
	if cli_voiceoff:
		voice_on = false
		if detail_state != null:
			detail_state.cli_voiceoff_session = true
	if cli_mute and detail_state != null:
		detail_state.cli_mute_session = true
	if cli_wins >= 0:
		stats_wins = cli_wins
	if cli_char != "":
		profile_sel = cli_char
	if cli_pts >= 0:
		affection["pts"][profile_sel] = float(cli_pts)
	if cli_boost:
		apply_aff_boost(true)
	if cli_boostdialog != "":
		start_boost_dialog(cli_boostdialog)
		if cli_boostidx >= 0:
			boost_dialog_idx = clampi(cli_boostidx, 0, boost_dialog_total() - 1)
			voice_play_boost_line()
		boost_dialog_complete_typing()
		if cli_readerfull:
			boost_dialog_complete_typing()
	if ResourceLoader.exists("res://assets/scene/pool_day.png"):
		pool_day_tex = load("res://assets/scene/pool_day.png")
	if ResourceLoader.exists("res://assets/scene/pool_night.png"):
		pool_night_tex = load("res://assets/scene/pool_night.png")
	if ResourceLoader.exists("res://assets/zombies/special/bungee.png"):
		bungee_tex = load("res://assets/zombies/special/bungee.png")
	if ResourceLoader.exists("res://assets/zombies/special/pole.png"):
		pole_tex = load("res://assets/zombies/special/pole.png")
	load_intro_assets()
	# 角色详情素材（素材缺失时用矢量占位图标）
	for dkey in CHAR_DETAIL.keys():
		var ddata: Dictionary = CHAR_DETAIL[dkey]
		var dap := String(ddata.get("art", ""))
		if dap != "" and ResourceLoader.exists(dap):
			detail_texs["char_art"] = load(dap)
		var dfp := String(ddata.get("face", ""))
		if dfp != "" and ResourceLoader.exists(dfp):
			detail_texs["char_face"] = load(dfp)
	for dk2 in ["gem", "art", "dress", "orb", "story_0", "story_1", "bg_deepseek"]:
		var dsp := "res://assets/detail/%s.png" % dk2
		if ResourceLoader.exists(dsp):
			detail_texs[dk2] = load(dsp)
	# 详情整屏底图（参考图等比铺满 1000×640）
	if ResourceLoader.exists("res://assets/detail/bg_deepseek.png"):
		detail_texs["bg"] = load("res://assets/detail/bg_deepseek.png")
	# 剧情卡缩略图（精美立绘上半部分）
	for sck in ["story_0", "story_1", "story_2", "story_3", "story_4"]:
		var scp := "res://assets/detail/%s.jpg" % sck
		if ResourceLoader.exists(scp):
			detail_texs[sck] = load(scp)
	# 章节分镜面板（ch1 / ch2 / ch3）
	load_story_assets()
	# 满级彩蛋对话素材（boost/1~3）
	load_boost_dialog_assets()
	# 僵尸立绘（原版 + 2 套模板）
	for zset in ["set1", "set2"]:
		for zsk in zombie_set_keys(zset):
			var zsp := "res://assets/zombies/custom/%s.png" % zsk
			if ResourceLoader.exists(zsp):
				zombie_skin_texs[zsk] = load(zsp)
			var zfp := "res://assets/zombies/custom/%s_face.png" % zsk
			if ResourceLoader.exists(zfp):
				zombie_skin_faces[zsk] = load(zfp)
	if ResourceLoader.exists("res://assets/td/carrot.png"):
		td_carrot_tex = load("res://assets/td/carrot.png")
	if ResourceLoader.exists("res://assets/td/carrot_hurt.png"):
		td_hurt_tex = load("res://assets/td/carrot_hurt.png")
	if ResourceLoader.exists("res://assets/td/platform.png"):
		td_plat_tex = load("res://assets/td/platform.png")
	if ALLY_NAMES.has(cli_skin):
		ally_skin = cli_skin
	if ResourceLoader.exists("res://assets/boss/boss.png"):
		boss_tex = load("res://assets/boss/boss.png")
	if ResourceLoader.exists("res://assets/boss/boss-head.png"):
		boss_head_tex = load("res://assets/boss/boss-head.png")
	if ResourceLoader.exists("res://assets/scene/lawn.png"):
		lawn_tex = load("res://assets/scene/lawn.png")
	if ResourceLoader.exists("res://assets/scene/lawn_night.png"):
		lawn_night_tex = load("res://assets/scene/lawn_night.png")
	if ResourceLoader.exists("res://assets/scene/mower_body.png"):
		mower_body_tex = load("res://assets/scene/mower_body.png")
	if ResourceLoader.exists("res://assets/scene/mower_wheel.png"):
		mower_wheel_tex = load("res://assets/scene/mower_wheel.png")
	# 第四关：我方 Boss + 特效贴图
	# 第四关：五套我方 Boss 形象（立绘 + 头像）
	for sk in ALLY_SKIN_ORDER:
		var ap := "res://assets/boss/ally_%s.png" % sk
		if ResourceLoader.exists(ap):
			ally_texs[sk] = load(ap)
		var afp := "res://assets/boss/ally_%s_face.png" % sk
		if ResourceLoader.exists(afp):
			ally_faces[sk] = load(afp)
	for vk in ["flare", "spikes", "star", "star8", "glow", "spot", "petal", "magic", "beam", "shockwave"]:
		var vp := "res://assets/vfx/%s.png" % vk
		if ResourceLoader.exists(vp):
			vfx_tex[vk] = load(vp)
	# 背景音乐：非战斗循环播放，对战中 stream_paused（不 stop，避免回到开头）
	# 用 mp3：ogg 版被部分解码器解析成 98.31s，会提前 5.5 秒循环（切掉尾巴）
	bgm_player = AudioStreamPlayer.new()
	var bgm_stream: AudioStream = null
	if ResourceLoader.exists("res://assets/bgm/main_bgm.mp3"):
		bgm_stream = load("res://assets/bgm/main_bgm.mp3")
	elif ResourceLoader.exists("res://assets/bgm/main_bgm.ogg"):
		bgm_stream = load("res://assets/bgm/main_bgm.ogg")
	if bgm_stream is AudioStreamMP3:
		bgm_stream.loop = true
	elif bgm_stream is AudioStreamOggVorbis:
		bgm_stream.loop = true
	bgm_player.stream = bgm_stream
	bgm_player.volume_db = -9.0
	add_child(bgm_player)
	# 配音播放器（人声比 BGM 明显）
	voice_player = AudioStreamPlayer.new()
	voice_player.volume_db = -2.0
	add_child(voice_player)
	if detail_state != null:
		detail_state.apply_audio_settings()
	if bgm_stream != null:
		# Dummy 无头音频驱动无混音线程，跨帧后无法退役 AudioStreamPlaybackMP3；仅真实声卡驱动或自检同帧启停时启动播放
		if AudioServer.get_driver_name() != "Dummy" or selftest_mode:
			bgm_player.play()
		print("[BGM] stream=%s length=%.2fs loop=%s volume_db=%s" % [
			bgm_stream.resource_path, bgm_stream.get_length(),
			str(bgm_stream.loop), str(bgm_player.volume_db)])
	reset_game()
	mode = "menu"
	if autoplay_mode:
		reset_game()
	# 截图用：演示每局好感上限（必须在 mode = "menu" 之后应用）
	if cli_capdemo:
		level = 1
		reset_game()
		mode = "play"
		level_flash = 0.0
		sun = 4000
		affection["pts"]["qwen"] = 0.0
		# 连续种 12 株（种植本身不限，只是好感到上限后不再增加）
		for i5 in 12:
			cooldowns = {}
			sun = 4000
			try_plant("qwen", i5 / 4, i5 % 4)
		banner_text = "本局好感上限：qwen 种 12 株只 +10（上限 10）"
		banner_time = 8.0
		print("[capdemo] mode=%s plants=%d qwen_pts=%.1f" % [mode, plants.size(), affection_pts("qwen")])
	if cli_intro or cli_intro_static:
		start_intro()
	if cli_intro_static:
		intro = {"phase": "static", "t": 0.1, "frame": 0}
	else:
		maybe_start_intro()
	if cli_nointro or cli_flash_alpha >= 0.0:
		intro = null
		intro_seen_set(true)
	if cli_detail or cli_detailact != "":
		profile_sel = cli_char if cli_char != "" else "deepseek"
		profile_open = true
		open_detail()
	if cli_detailtab != "":
		detail_action(cli_detailtab)
	if cli_outfit != "" and detail_ui != null:
		detail_ui.dress_preview_id = cli_outfit
	if cli_detailact != "":
		detail_action(cli_detailact)
	if cli_storylist:
		profile_sel = cli_char if cli_char != "" else "deepseek"
		profile_open = true
		detail_open = true
		detail_tab = "story"
		story_list_open = true
	if cli_reader or cli_readeridx >= 0 or cli_readerdone:
		profile_sel = cli_char if cli_char != "" else "deepseek"
		profile_open = true
		detail_open = true
		var chap_ids := ["ch1", "ch2", "ch3", "ch4", "ch5", "ch6", "ch7", "ch8", "ch9"]
		reader_open(chap_ids[clampi(cli_readerchap - 1, 0, chap_ids.size() - 1)])
		if cli_readeridx >= 0:
			story_reader_idx = clampi(cli_readeridx, 0, reader_total() - 1)
			voice_play_reader_line()
		if cli_readerdone:
			reader_skip_to_end()
		if cli_readerfull:
			reader_complete_typing()
	# 截图/调试用：送心意、导出存档（要放在 reset_game 之后，否则横幅会被清掉）
	if cli_sendheart:
		send_heart(profile_sel)
	if cli_exportsave:
		var txt_sv := export_save()
		var fh2 := FileAccess.open(SAVE_EXPORT, FileAccess.WRITE)
		if fh2 != null:
			fh2.store_string(txt_sv)
			fh2.close()
		DisplayServer.clipboard_set(txt_sv)
		banner_text = "存档已复制到剪贴板（也存到 user://save_export.json）"
		banner_time = 2.6
	print("[启动] 角色贴图 %d 张，本关僵尸 %d 只，模式=%s" % [tex.size(), total_zombies, mode])
	if selftest_mode:
		run_selftest()


## 读取无尽模式最佳成绩
func load_endless_best() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(ENDLESS_BEST_SAVE) == OK:
		return {"time": float(cf.get_value("best", "time", 0.0)),
				"wave": int(cf.get_value("best", "wave", 0))}
	return {"time": 0.0, "wave": 0}


## 保存无尽模式最佳成绩
func save_endless_best(rec: Dictionary) -> void:
	var cf := ConfigFile.new()
	cf.set_value("best", "time", float(rec["time"]))
	cf.set_value("best", "wave", int(rec["wave"]))
	cf.save(ENDLESS_BEST_SAVE)


## 读取上次选的形象
func load_ally_skin() -> void:
	var cf := ConfigFile.new()
	if cf.load(ALLY_SKIN_SAVE) == OK:
		var sk := String(cf.get_value("skin", "skin", "s"))
		ally_skin = sk if ALLY_NAMES.has(sk) else "s"


## 记住选的形象
func save_ally_skin() -> void:
	var cf := ConfigFile.new()
	cf.set_value("skin", "skin", ally_skin)
	cf.save(ALLY_SKIN_SAVE)


## 创建一只僵尸（供自检使用）
func spawn_test_zombie(ztype: String, row: int, x: float) -> Dictionary:
	var def: Dictionary = ZOMBIES[ztype]
	var z := {
		"type": ztype, "def": def, "row": row, "x": x,
		"skin_key": zombie_skin_pick_key(),
		"hp": float(def["hp"]), "max_hp": float(def["hp"]),
		"slow_t": 0.0, "flash": 0.0, "walk": 0.0, "chomp": 0.0,
		"speed_mul": float(NIGHT_CFG["speed_mul"]) if is_night() else 1.0,
		"vaulted": false, "vault_t": 0.0, "vault_start": 0.0, "vault_end": 0.0,
		"eating": false, "dead": false, "death_t": 0.0,
	}
	zombies.append(z)
	return z


## 无界面自检：验证种植、射击、啃食、小推车、失败与胜利判定
func run_selftest() -> void:
	var results: Array = []
	# 自检里会触发真实胜利（add_win 写盘）→ 记录初始值，结束后还原，避免污染玩家存档
	var wins_initial := stats_wins

	# 1. 种植、扣费、冷却、占位
	reset_game()
	mode = "play"
	sun = 1000
	cooldowns = {}
	var ok_plant := try_plant("deepseek", 0, 0)
	results.append(["种植成功", ok_plant and plants.size() == 1])
	results.append(["阳光扣除正确", sun == 950])
	results.append(["冷却已开始", float(cooldowns.get("deepseek", 0.0)) > 0.0])
	results.append(["同格拒绝重复种植", not try_plant("deepseek", 0, 0)])

	# 2. 射手能击杀僵尸
	reset_game()
	mode = "play"
	sun = 2000
	cooldowns = {}
	try_plant("kimi", 2, 0)
	var z0 := spawn_test_zombie("normal", 2, LAWN_X + 500.0)
	for i in 1200:
		update_game(1.0 / 60.0)
		if bool(z0["dead"]):
			break
	results.append(["射击击杀僵尸", bool(z0["dead"])])

	# 3. 僵尸啃食植物
	reset_game()
	mode = "play"
	sun = 2000
	cooldowns = {}
	try_plant("chatgpt", 2, 4)
	var wall: Dictionary = grid[2][4]
	var wall_hp0 := float(wall["hp"])
	spawn_test_zombie("normal", 2, cell_cx(4) + 20.0)
	for i in 180:
		update_game(1.0 / 60.0)
	results.append(["僵尸啃食植物", float(wall["hp"]) < wall_hp0])

	# 4. 小推车触发
	reset_game()
	mode = "play"
	spawn_test_zombie("normal", 3, LAWN_X + 10.0)
	for i in 40:
		update_game(1.0 / 60.0)
	results.append(["小推车启动", bool(mowers[3]["run"]) or bool(mowers[3]["used"])])

	# 5. 突破后判负
	reset_game()
	mode = "play"
	mowers[1]["used"] = true
	spawn_test_zombie("normal", 1, LAWN_X + 2.0)
	for i in 10:
		update_game(1.0 / 60.0)
	results.append(["突破后判负", mode == "lose"])

	# 6. 开挂模式：阳光无限 + 无冷却
	gm_mode = true
	reset_game()
	mode = "play"
	var sun_before := sun
	var gm_a := try_plant("gemini", 0, 0)
	var gm_b := try_plant("gemini", 1, 0)
	results.append(["开挂模式连续种植", gm_a and gm_b])
	results.append(["开挂模式不扣阳光", sun == sun_before])
	var gm_cd_ok := true
	for k in cooldowns.keys():
		if float(cooldowns[k]) > 0.0:
			gm_cd_ok = false
	results.append(["开挂模式无冷却", gm_cd_ok])
	gm_mode = false

	# 7. 清场后判胜
	reset_game()
	mode = "play"
	wave_index = WAVES.size()
	zombies.clear()
	spawned_total = total_zombies
	update_game(1.0 / 60.0)
	results.append(["清场后判胜", mode == "win"])

	# 连续种植：选中一次卡片，连点两格都能种上（开挂模式无冷却），且选中状态保留
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	gm_mode = true
	selected_card = "deepseek"
	handle_click(Vector2(cell_cx(0), cell_cy(0)))
	handle_click(Vector2(cell_cx(1), cell_cy(1)))
	results.append(["选中后可连续种植", plants.size() == 2])
	results.append(["种植后保留选中", selected_card == "deepseek"])
	gm_mode = false

	# 普通模式冷却未好时种不下，但选中状态不应被清掉
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	selected_card = "chatgpt"
	handle_click(Vector2(cell_cx(0), cell_cy(0)))
	handle_click(Vector2(cell_cx(1), cell_cy(1)))
	results.append(["冷却中保留选中", selected_card == "chatgpt" and plants.size() == 1])
	selected_card = ""

	# 铲子：删掉一棵后仍保持铲子模式，可以连续删
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	gm_mode = true
	try_plant("deepseek", 0, 0)
	try_plant("chatgpt", 1, 0)
	gm_mode = false
	shovel = true
	handle_click(Vector2(cell_cx(0), cell_cy(0)))
	var after_first := plants.size()
	handle_click(Vector2(cell_cx(0), cell_cy(1)))
	results.append(["铲子可连续删除", after_first == 1 and plants.size() == 0])
	results.append(["删除后仍保持铲子", shovel])

	# 第二关：Boss 生成 / 受击 / 砸地 / 击败判胜
	level = 2
	reset_game()
	mode = "play"
	results.append(["第二关生成 BOSS", boss != null and float(boss["hp"]) > 0.0])
	var hp0 := float(boss["hp"])
	projectiles.append({"x": float(boss["x"]) - 80.0, "y": LAWN_Y + CELL_H * 0.5, "row": 0,
			"speed": 300.0, "dmg": 500.0, "freeze": false, "fire": false})
	update_game(0.05)
	results.append(["子弹可伤害 BOSS", float(boss["hp"]) <= hp0 - 499.0])
	# 砸地：清空一整行植物（每行都种一棵，确保随机砸中的行有植物）
	sun = 5000
	cooldowns = {}
	gm_mode = true
	for r in ROWS:
		try_plant("deepseek", r, 0)
	gm_mode = false
	var before_stomp := plants.size()
	boss["stomp_t"] = 0.0
	update_game(0.02)
	results.append(["BOSS 砸地清空一行", plants.size() < before_stomp])
	# 击败判胜
	boss["hp"] = 1.0
	projectiles.append({"x": float(boss["x"]) - 80.0, "y": LAWN_Y + CELL_H * 0.5, "row": 0,
			"speed": 300.0, "dmg": 999.0, "freeze": false, "fire": false})
	update_game(0.05)
	update_game(2.0)
	results.append(["击败 BOSS 判胜", bool(boss["dead"]) and mode == "win"])
	level = 1

	# 新功能：音效 / 角色设定 / 放置动作 / 数值平衡
	results.append(["音效已加载", sfx_streams.size() >= 12])
	var lore_ok := true
	for k in PLANT_ORDER:
		var d: Dictionary = PLANTS[k]
		if not d.has("lore") or not d.has("quote") or not d.has("persona"):
			lore_ok = false
	results.append(["角色设定完整", lore_ok])
	level = 1
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	gm_mode = true
	var planted_anim: bool = try_plant("qwen", 0, 0)
	gm_mode = false
	var pp: Dictionary = grid[0][0]
	results.append(["放置动作字段", planted_anim and float(pp.get("drop", -1.0)) == 1.0])
	results.append(["数值平衡生效", int(PLANTS["qwen"]["dmg"]) == 22 and int(ZOMBIES["normal"]["hp"]) == 170])

	# 好感度系统
	affection["pts"]["claude"] = 0.0
	var lv_before := affection_lv("claude")
	affection_gain("claude", 200.0)
	results.append(["好感度可升级", lv_before == 1 and affection_lv("claude") == 3])
	results.append(["好感度加成生效", affection_stat_mul("claude") > 1.0 and affection_cd_mul("claude") < 1.0])
	results.append(["好感度存档", FileAccess.file_exists(AFFECTION_SAVE)])

	# 伤害数字
	level = 1
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	dmg_texts = []
	var zz := spawn_test_zombie("normal", 0, LAWN_X + 600.0)
	damage_zombie(zz, 22.0, "qwen")
	results.append(["僵尸伤害飘字", dmg_texts.size() >= 1 and String(dmg_texts[0]["text"]) == "-22"])
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	gm_mode = true
	try_plant("chatgpt", 1, 0)
	gm_mode = false
	dmg_texts = []
	spawn_test_zombie("normal", 1, cell_cx(0) + 18.0)
	for i in 30:
		update_game(1.0 / 60.0)
	results.append(["植物伤害飘字", dmg_texts.size() >= 1])

	# 第三关·夜晚
	level = 3
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	results.append(["第三关为夜晚", is_night() and lawn_night_tex != null])
	suns = []
	zombies.clear()
	wave_index = WAVES.size()          # 关掉波次，只看阳光
	spawned_total = total_zombies
	for i in 600:                        # 10 秒
		update_game(1.0 / 60.0)
	results.append(["夜晚无天降阳光", suns.is_empty()])
	var nz := spawn_test_zombie("normal", 0, LAWN_X + 600.0)
	results.append(["夜晚僵尸加速", absf(float(nz.get("speed_mul", 0.0)) - 1.35) < 0.01])

	# 触摸坐标换算（安卓屏幕尺寸 -> 1000x640 逻辑坐标）
	results.append(["坐标换算 1000x640",
			screen_to_game(Vector2(500, 320), Vector2(1000, 640)).distance_to(Vector2(500, 320)) < 0.5])
	results.append(["坐标换算 2400x1080",
			screen_to_game(Vector2(1200, 540), Vector2(2400, 1080)).distance_to(Vector2(500, 320)) < 1.0])
	# 顶栏卡片区域：屏幕左上角对应的逻辑坐标必须落在 seedbar 内
	var card_pt := screen_to_game(Vector2(2400.0 * 0.2, 1080.0 * 0.05), Vector2(2400, 1080))
	results.append(["触摸能点到顶栏卡牌", card_pt.y >= 0.0 and card_pt.y < SEEDBAR_H and card_pt.x < W])

	# 走一遍真实输入管线：模拟鼠标点击顶栏第 2 张卡
	level = 1
	reset_game()
	mode = "play"
	sun = 5000
	cooldowns = {}
	selected_card = ""
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = position + Vector2(CARD_START + (CARD_W + CARD_GAP) + CARD_W * 0.5, SEEDBAR_H * 0.5)
	_input(ev)
	results.append(["点击能选中顶栏卡牌", selected_card == PLANT_ORDER[1]])
	var ev2 := InputEventScreenTouch.new()
	ev2.pressed = true
	ev2.position = position + Vector2(CARD_START + 2 * (CARD_W + CARD_GAP) + CARD_W * 0.5, SEEDBAR_H * 0.5)
	_input(ev2)
	results.append(["触摸能选中顶栏卡牌", selected_card == PLANT_ORDER[2]])
	level = 1

	# 第四关 · Boss 互殴
	level = 4
	reset_game()
	mode = "play"
	results.append(["第四关为互殴关", is_duel() and ally != null and boss != null])
	results.append(["互殴素材已加载", ally_texs.size() >= 1 and vfx_tex.size() >= 8])
	results.append(["13 套形象已加载", ally_texs.size() == 13 and ally_faces.size() == 13
			and ally_texs.has("s") and String(ALLY_NAMES.get("s", "")) == "小樱"])
	results.append(["新形象名称正确", String(ALLY_NAMES.get("k", "")) == "粉桃·甜"
			and String(ALLY_NAMES.get("j", "")) == "粉樱·柔"
			and String(ALLY_NAMES.get("l", "")) == "金穗·晴"])
	var skin_bak := ally_skin
	ally_skin = "c"
	results.append(["形象可切换", ally_skin == "c" and ally_cur_tex() != null
			and ally_native_h() > 100.0 and ally_head_y() > LAWN_Y])
	ally_skin = skin_bak
	level = 4
	mode = "menu"
	var sk_y2 := H * 0.86 + 58.0
	ally_skin_tab = "ally"
	var sk_n2 := ALLY_SKIN_ORDER.size()
	var sk_x0_2 := W * 0.5 - (32.0 * float(sk_n2) + 6.0 * float(sk_n2 - 1)) * 0.5 + 40.0
	var cev := InputEventMouseButton.new()
	cev.button_index = MOUSE_BUTTON_LEFT
	cev.pressed = true
	cev.position = position + Vector2(sk_x0_2 + 3.0 * 38.0 + 16.0, sk_y2)
	_input(cev)
	results.append(["点击可切换形象", ally_skin == "c" and FileAccess.file_exists(ALLY_SKIN_SAVE)])
	# 自检不能污染玩家存档：还原成测试前的形象
	ally_skin = skin_bak
	save_ally_skin()
	mode = "play"
	results.append(["初始血量（我 26000 / 博士 30000）",
			ally != null and int(ally["hp"]) == 26000 and int(boss["hp"]) == 30000])

	# 轮次强化：第 5 轮僵尸血量明显高于第 1 轮
	game_time = 0.0
	zombies.clear()
	spawn_zombie("normal", 0.0)
	var hp_r1 := float(zombies[zombies.size() - 1]["hp"])
	game_time = float(DUEL_CFG["ramp_every"]) * 4.0 + 1.0
	zombies.clear()
	spawn_zombie("normal", 0.0)
	var hp_r5 := float(zombies[zombies.size() - 1]["hp"])
	results.append(["轮次强化僵尸血量", hp_r5 > hp_r1 * 1.3])

	# 僵尸突破 -> 扣营地血量
	level = 4
	reset_game()
	mode = "play"
	zombies.clear()
	for m in mowers:
		m["used"] = true
		m["run"] = false
	var ally_hp0 := float(ally["hp"])
	spawn_test_zombie("normal", 0, LAWN_X + 2.0)
	for i in 8:
		update_game(1.0 / 60.0)
	results.append(["僵尸突破扣营地血量", float(ally["hp"]) < ally_hp0])

	# 技能能打到僵王
	level = 4
	reset_game()
	mode = "play"
	var boss_hp0 := float(boss["hp"])
	ally["skill_cd"] = 0.0
	ally["skill_idx"] = 0
	cast_ally_skill()
	results.append(["技能能打到僵王", float(boss["hp"]) < boss_hp0])

	# 普攻能打到僵尸
	level = 4
	reset_game()
	mode = "play"
	zombies.clear()
	ally["atk_cd"] = 0.0
	var zw := spawn_test_zombie("normal", 0, LAWN_X + 400.0)
	var zw_hp0 := float(zw["hp"])
	for i in 8:
		update_game(1.0 / 60.0)
	results.append(["普攻能打到僵尸", float(zw["hp"]) < zw_hp0])

	# 护盾能挡伤害
	level = 4
	reset_game()
	mode = "play"
	ally["shield_t"] = 3.0
	var ally_hp1 := float(ally["hp"])
	damage_ally(600.0, "测试")
	results.append(["护盾格挡伤害", absf(float(ally["hp"]) - ally_hp1) < 0.5])

	# 三个技能轮转：樱花风暴 + 星光审判 打 BOSS，守护结界 加护盾
	level = 4
	reset_game()
	mode = "play"
	ally["skill_idx"] = 0
	var bhp_a := float(boss["hp"])
	cast_ally_skill()
	cast_ally_skill()
	var dmg_two := bhp_a - float(boss["hp"])
	var has_beam := false
	for v in vfx:
		if String(v["kind"]) == "beam":
			has_beam = true
	for i in 6:
		cast_ally_skill()
	results.append(["八技能轮转（风暴→…→结界）",
			dmg_two >= 900.0 and has_beam and float(ally["shield_t"]) > 2.5
			and int(ally["skill_idx"]) == 8])
	level = 1


	# ---------- 第五关 · 无尽模式 ----------
	level = 5
	reset_game()
	mode = "play"
	results.append(["第五关为无尽模式", is_endless() and endless != null
			and int(endless["wave"]) == 0])

	# 到点会刷一波
	zombies.clear()
	endless["next_t"] = 0.02
	for i in 6:
		update_game(1.0 / 60.0)
	results.append(["无尽会刷波", int(endless["wave"]) >= 1 and zombies.size() >= 1])

	# 僵尸随时间变强：2 分钟后血量明显更高
	level = 5
	reset_game()
	mode = "play"
	game_time = 0.0
	zombies.clear()
	spawn_zombie("normal", 0.0)
	var e_hp1 := float(zombies[zombies.size() - 1]["hp"])
	zombies.clear()
	game_time = 120.0
	spawn_zombie("normal", 0.0)
	var e_hp3 := float(zombies[zombies.size() - 1]["hp"])
	results.append(["无尽僵尸成长", e_hp3 > e_hp1 * 1.6])

	# AI 角色也成长：2 分钟后血量更高
	level = 5
	reset_game()
	mode = "play"
	gm_mode = true
	sun = 9999
	cooldowns = {}
	game_time = 0.0
	try_plant("chatgpt", 0, 0)
	var p_hp1 := float(plants[plants.size() - 1]["hp"])
	for r in ROWS:
		for c in COLS:
			grid[r][c] = null
	plants = []
	game_time = 120.0
	try_plant("chatgpt", 0, 0)
	var p_hp3 := float(plants[plants.size() - 1]["hp"])
	results.append(["无尽 AI 成长", p_hp3 > p_hp1 * 1.15])
	gm_mode = false

	# 无尽没有胜利
	level = 5
	reset_game()
	mode = "play"
	zombies.clear()
	for i in 120:
		update_game(1.0 / 60.0)
	results.append(["无尽不会判胜", mode == "play"])

	# ---------- 地图 / 水塘特殊僵尸 ----------
	map_type = "water"
	results.append(["地图可切到水塘", is_water_map() and pool_day_tex != null])
	results.append(["水塘特殊素材已加载", bungee_tex != null and pole_tex != null])

	# 蹦极僵尸拐走一株植物
	level = 1
	reset_game()
	mode = "play"
	gm_mode = true
	sun = 9999
	cooldowns = {}
	try_plant("qwen", 2, 3)
	var bp0 := plants.size()
	spawn_bungee()
	var bb: Dictionary = bungees[bungees.size() - 1]
	bb["row"] = 2
	bb["col"] = 3
	bb["x"] = cell_cx(3)
	bb["target_y"] = cell_cy(2) - 30.0
	bb["y"] = cell_cy(2) - 31.0
	for i in 30:
		update_bungees(1.0 / 60.0)
	results.append(["蹦极僵尸拐走植物", plants.size() < bp0])
	bungees = []
	gm_mode = false

	# 撑杆跳僵尸越过第一株植物
	map_type = "grass"
	level = 1
	reset_game()
	mode = "play"
	gm_mode = true
	sun = 9999
	cooldowns = {}
	try_plant("qwen", 2, 4)
	gm_mode = false
	var pz := spawn_test_zombie("pole", 2, cell_cx(4) + 40.0)
	var pz_x0 := float(pz["x"])
	for i in 60:
		update_game(1.0 / 60.0)
	results.append(["撑杆跳越过植物", bool(pz["vaulted"]) and float(pz["x"]) < pz_x0 - CELL_W])

	# 返回主页按钮：对局内点击直接回菜单
	level = 1
	reset_game()
	mode = "play"
	var hb := home_btn_rect()
	var hb_center := hb.position + hb.size * 0.5
	handle_click(hb_center)
	results.append(["返回主页按钮可用", mode == "menu"])
	mode = "play"
	map_type = "grass"
	level = 1


	# ---------- 第六关 · 塔防 ----------
	level = 6
	reset_game()
	mode = "play"
	results.append(["第六关为塔防", is_td() and td != null
			and int(td["coins"]) == 300 and int(td["base_hp"]) == 100])

	var td_s0: Dictionary = td["slots"][0]
	td["sel_key"] = "deepseek"
	handle_td_click(Vector2(float(td_s0["x"]), float(td_s0["y"])))
	results.append(["塔位建造成功", not td_s0["towers"].is_empty()
			and String(td_s0["towers"][0]["key"]) == "deepseek"])
	results.append(["建造扣算力正确", int(td["coins"]) == 240])

	# 波次会刷怪
	td["wave_t"] = 0.01
	update_td(1.0 / 60.0)
	results.append(["塔防波次刷怪", int(td["wave"]) == 1 and not td["spawn_q"].is_empty()])
	for i in 120:
		update_td(1.0 / 60.0)
	results.append(["塔防会出敌人", td["enemies"].size() >= 1])

	# 敌人到终点扣萝卜血
	level = 6
	reset_game()
	mode = "play"
	td["enemies"].append({"type": "normal", "prog": td_path_len - 1.0, "off": 0.0,
			"slow_t": 0.0, "flash": 0.0, "walk": 0.0,
			"hp": 120.0, "max_hp": 120.0, "speed": 34.0, "dmg": 8.0,
			"reward": 10, "dead": false, "death_t": 0.0})
	for i in 10:
		update_td(1.0 / 60.0)
	results.append(["敌人到终点扣萝卜血", int(td["base_hp"]) == 92])

	# 升级生效 / 满级限制
	level = 6
	reset_game()
	mode = "play"
	td["coins"] = 9999.0
	var td_su: Dictionary = td["slots"][0]
	td["sel_key"] = "deepseek"
	handle_td_click(Vector2(float(td_su["x"]), float(td_su["y"])))
	var td_cb0 := float(td["coins"])
	td_upgrade(td_su)
	results.append(["塔升级生效", int(td_su["towers"][0]["level"]) == 2
			and float(td["coins"]) < td_cb0])
	td["coins"] = 9999.0
	td_upgrade(td_su)
	td_upgrade(td_su)
	results.append(["塔满级限制", int(td_su["towers"][0]["level"]) == 3])

	# 塔能打到敌人
	level = 6
	reset_game()
	mode = "play"
	td["coins"] = 9999.0
	var td_st: Dictionary = td["slots"][3]
	td["sel_key"] = "qwen"
	handle_td_click(Vector2(float(td_st["x"]), float(td_st["y"])))
	var td_ehp := 500.0
	td["enemies"].append({"type": "bucket", "prog": float(td_path_cum[1]) + 160.0, "off": 0.0,
			"slow_t": 0.0, "flash": 0.0, "walk": 0.0,
			"hp": td_ehp, "max_hp": td_ehp, "speed": 0.0, "dmg": 0.0,
			"reward": 24, "dead": false, "death_t": 0.0})
	for i in 40:
		update_td(1.0 / 60.0)
	results.append(["塔能打到敌人", float(td["enemies"][0]["hp"]) < td_ehp])
	level = 1


	# ---------- 强化塔位（双塔） ----------
	level = 6
	reset_game()
	mode = "play"
	td["coins"] = 9999.0
	var bslot: Dictionary = td["slots"][3]
	results.append(["强化塔位标记正确", bool(bslot["boost"]) and td_slot_cap(bslot) == 2
			and td_slot_cap(td["slots"][0]) == 1])
	td["sel_key"] = "qwen"
	handle_td_click(Vector2(float(bslot["x"]), float(bslot["y"])))
	td["sel_key"] = "kimi"
	handle_td_click(Vector2(float(bslot["x"]), float(bslot["y"])))
	results.append(["强化塔位可放两座", bslot["towers"].size() == 2])
	td["sel_key"] = "claude"
	handle_td_click(Vector2(float(bslot["x"]), float(bslot["y"])))
	results.append(["强化位放不下第三座", bslot["towers"].size() == 2])

	# 普通塔位只能一座
	level = 6
	reset_game()
	mode = "play"
	td["coins"] = 9999.0
	var nslot: Dictionary = td["slots"][0]
	td["sel_key"] = "qwen"
	handle_td_click(Vector2(float(nslot["x"]), float(nslot["y"])))
	td["sel_key"] = "kimi"
	handle_td_click(Vector2(float(nslot["x"]), float(nslot["y"])))
	results.append(["普通塔位只能放一座", nslot["towers"].size() == 1])

	# 强化位伤害 +10%
	level = 6
	reset_game()
	mode = "play"
	var tw_cmp := {"key": "qwen", "level": 1, "cd": 0.0}
	var st_norm := td_tower_stats(tw_cmp, td["slots"][0])
	var st_boost := td_tower_stats(tw_cmp, td["slots"][3])
	results.append(["强化位伤害 +10%%",
			absf(float(st_boost["dmg"]) - float(st_norm["dmg"]) * 1.10) < 0.01])

	# 升级升的是最弱那座
	level = 6
	reset_game()
	mode = "play"
	td["coins"] = 9999.0
	var wslot: Dictionary = td["slots"][3]
	wslot["towers"] = [{"key": "qwen", "level": 1, "cd": 0.0},
			{"key": "kimi", "level": 2, "cd": 0.0}]
	td_upgrade(wslot)
	results.append(["升级升的是最弱那座", int(wslot["towers"][0]["level"]) == 2
			and int(wslot["towers"][1]["level"]) == 2])

	# 角色设定面板页签
	level = 6
	mode = "menu"
	profile_open = true
	profile_tab = "pvp"
	var px0p := (W - 860.0) * 0.5
	var py0p := (H - 520.0) * 0.5
	handle_click(Vector2(px0p + 860.0 - 366.0 + 62.0 + 96.0, py0p + 32.0))
	results.append(["面板页签可切到塔防", profile_tab == "td"])
	profile_open = false
	mode = "play"
	level = 1


	# ---------- 塔防僵尸 8 种 / 数量 ×3 ----------
	level = 6
	reset_game()
	mode = "play"
	results.append(["第 1 波 15 只", td_wave_list(1).size() == 15])
	results.append(["第 12 波 49 只", td_wave_list(12).size() == 49])
	var seen_types := {}
	for wv in range(1, 13):
		for zt in td_wave_list(wv):
			seen_types[String(zt)] = true
	results.append(["8 种僵尸都会出现", seen_types.size() == 8])
	var w6_types := td_wave_list(6)
	var w6_has_pole := false
	for zt6 in w6_types:
		if String(zt6) == "pole":
			w6_has_pole = true
	var w10_types := td_wave_list(10)
	var w10_has_brute := false
	for zt10 in w10_types:
		if String(zt10) == "brute":
			w10_has_brute = true
	results.append(["新类型按波次登场", w6_has_pole and w10_has_brute])
	level = 1


	# ---------- 好感度 P1（9 级曲线 / 解锁 / 每日 / 弹窗 / 塔防加成）----------
	results.append(["9 级曲线", AFFECTION_STEPS.size() == 9 and AFFECTION_MAX_LV == 9])
	affection["pts"]["qwen"] = 3000.0
	results.append(["3000 点 = Lv9", affection_lv("qwen") == 9])
	results.append(["满级加成 +16%% / -12%%",
			absf(affection_stat_mul("qwen") - 1.16) < 0.001
			and absf(affection_cd_mul("qwen") - 0.88) < 0.001])
	# 旧档迁移：写一份旧格式档，再读
	var mig := ConfigFile.new()
	mig.set_value("pts", "claude", 150.0)
	mig.set_value("meta", "total_gain", 150.0)
	mig.save(AFFECTION_SAVE)
	affection["pts"] = {}
	load_affection()
	results.append(["旧档迁移不丢点数", affection_pts("claude") == 150
			and affection_lv("claude") == 2])
	# 每日首用只给一次
	affection["daily"] = {"date": "", "used": {}}
	var d_bonus1 := affection_daily_bonus("glm")
	var d_bonus2 := affection_daily_bonus("glm")
	results.append(["每日首用只给一次", d_bonus1 == 8 and d_bonus2 == 0])
	# 本局统计
	affection_session_reset()
	affection_gain("kimi", 5.0)
	results.append(["本局好感会累加", float(affection["session_gain"].get("kimi", 0.0)) >= 5.0])
	# 升级生成弹窗
	affection["pts"]["grok"] = 0.0
	aff_up = null
	affection_gain("grok", 80.0)
	results.append(["升级会生成弹窗", aff_up != null and int(aff_up["level"]) == 2])
	# 塔防好感加成（Lv9 = +12%）
	level = 6
	reset_game()
	mode = "play"
	affection["pts"]["glm"] = 3000.0
	var tw_aff := {"key": "glm", "level": 1, "cd": 0.0}
	var st_aff := td_tower_stats(tw_aff, td["slots"][0])
	var base_aff := float(TD_TOWERS["glm"]["dmg"]) * 1.2
	results.append(["塔防好感加成生效", absf(float(st_aff["dmg"]) - base_aff * 1.12) < 0.01])
	# 下一解锁
	affection["pts"]["gemini"] = 0.0
	var nu := affection_next_unlock("gemini")
	results.append(["下一解锁查询正确", int(nu.get("level", 0)) == 2
			and String(nu.get("name", "")) == "专属台词"])
	level = 1


	# ---------- 好感度 P2（溢出徽章 / 代币 / 加成开关 / 存档）----------
	affection["pts"]["chatgpt"] = 3000.0
	var of0 := affection_overflow("chatgpt")
	affection["pts"]["chatgpt"] = 3500.0
	var of500 := affection_overflow("chatgpt")
	affection["pts"]["chatgpt"] = 4000.0
	var of1000 := affection_overflow("chatgpt")
	results.append(["溢出计算正确", of0 == 0 and of500 == 500 and of1000 == 1000])
	affection["pts"]["chatgpt"] = 4666.0
	results.append(["徽章数与称号", affection_badges("chatgpt") == 2
			and affection_badge_title("chatgpt") == "知己"])
	var nb2 := affection_next_badge("chatgpt")
	results.append(["下一徽章还差多少", int(nb2.get("need", 0)) == 334
			and String(nb2.get("name", "")) == "心有灵犀"])
	# 通关给代币（含上限）
	affection["tokens"] = 0
	award_heart_token()
	var tok1 := int(affection["tokens"])
	affection["tokens"] = 999
	award_heart_token()
	results.append(["通关给代币 + 上限", tok1 == 1 and int(affection["tokens"]) == 999])
	# 送心意：代币 -1 / 好感 +25 / 无代币失败
	affection["tokens"] = 1
	affection["pts"]["gemini"] = 100.0
	var gem_before := affection_pts("gemini")
	var sent_ok := send_heart("gemini")
	var gem_after := affection_pts("gemini")
	var sent_fail := send_heart("gemini")
	results.append(["送心意生效", sent_ok and int(affection["tokens"]) == 0
			and gem_after - gem_before == 25 and not sent_fail])
	# 好感加成开关
	aff_bonus = false
	results.append(["标准模式下好感加成归零", absf(affection_stat_mul("chatgpt") - 1.0) < 0.001
			and absf(affection_cd_mul("chatgpt") - 1.0) < 0.001
			and absf(affection_td_mul("chatgpt") - 1.0) < 0.001])
	aff_bonus = true
	# 导出 / 导入
	affection["pts"]["kimi"] = 1234.0
	var save_txt := export_save()
	var save_ok := save_txt.contains("dafeiyu-save") and save_txt.contains("affection")
	affection["pts"]["kimi"] = 0.0
	var imp_r := import_save(save_txt)
	results.append(["导出 JSON 完整", save_ok and save_txt.contains("\"ver\":4") and save_txt.contains("\"detail\"")])
	results.append(["导入后点数恢复", imp_r == "ok" and affection_pts("kimi") == 1234])


	# ---------- 9 级问候语 ----------
	var greet_ok := AFFECTION_GREETS.size() == 8
	for gk in AFFECTION_GREETS.keys():
		if AFFECTION_GREETS[gk].size() != 9:
			greet_ok = false
	results.append(["问候语表 8 × 9", greet_ok])
	affection["pts"]["claude"] = 0.0
	var g1 := affection_greet_line("claude")
	affection["pts"]["claude"] = 400.0
	var g5 := affection_greet_line("claude")
	affection["pts"]["claude"] = 3000.0
	var g9 := affection_greet_line("claude")
	results.append(["对话随等级变化", g1 != g5 and g5 != g9 and g1 != g9])
	results.append(["Lv1 用最生疏那句", g1 == String(AFFECTION_GREETS["claude"][0])])
	var sk_n := ALLY_SKIN_ORDER.size()
	var sk_x0_t := W * 0.5 - (32.0 * float(sk_n) + 6.0 * float(sk_n - 1)) * 0.5 + 20.0
	var last_cx := sk_x0_t + float(sk_n - 1) * 38.0 + 16.0
	results.append(["形象选择器按 13 个排版", sk_n == 13 and last_cx <= W - 8.0 and sk_x0_t >= 8.0])


	# ---------- 第四关：敌方 Boss 形象 ----------
	enemy_skin = ENEMY_SKIN_ZOMBOSS
	save_enemy_skin()
	load_enemy_skin()
	results.append(["默认敌方形象是僵尸博士", enemy_skin == ENEMY_SKIN_ZOMBOSS
			and enemy_skin_name(enemy_skin) == "僵王博士"])
	var esk_list := enemy_skin_list()
	results.append(["敌方形象列表 14 项", esk_list.size() == 14
			and String(esk_list[0]) == ENEMY_SKIN_ZOMBOSS])
	results.append(["敌方形象名称", enemy_skin_name("k") == "粉桃·甜"
			and enemy_skin_name("zomboss") == "僵王博士"])
	level = 4
	enemy_skin = "l"
	var duel_name := enemy_boss_name()
	level = 1
	var normal_name := enemy_boss_name()
	results.append(["互殴用所选名字", duel_name == "金穗·晴" and normal_name == "僵王博士"])
	# 菜单页签切换
	level = 4
	mode = "menu"
	ally_skin_tab = "ally"
	var sk_list_n := ally_skin_list_for_tab().size()
	var sk_x0_e := W * 0.5 - (32.0 * float(sk_list_n) + 6.0 * float(sk_list_n - 1)) * 0.5 + 40.0
	handle_click(Vector2(sk_x0_e - 152.0 + 72.0 + 33.0, H * 0.86 + 58.0))
	results.append(["菜单页签可切换", ally_skin_tab == "enemy"
			and ally_skin_list_for_tab().size() == 14
			and String(ally_skin_list_for_tab()[0]) == ENEMY_SKIN_ZOMBOSS])
	ally_skin_tab = "ally"
	enemy_skin = ENEMY_SKIN_ZOMBOSS
	level = 1
	mode = "play"


	# ---------- 我方 Boss 8 套技能 ----------
	results.append(["8 套技能表", ALLY_SKILLS.size() == 8
			and String(ALLY_SKILLS[2]["id"]) == "frost"
			and String(ALLY_SKILLS[5]["id"]) == "meteor"
			and String(ALLY_SKILLS[7]["id"]) == "guard"])
	# 寒冰：冻结 Boss
	level = 4
	reset_game()
	mode = "play"
	ally["skill_idx"] = 2
	var fhp0 := float(boss["hp"])
	cast_ally_skill()
	results.append(["寒冰冻结 Boss", float(boss.get("freeze_t", 0.0)) > 0.0
			and float(boss["hp"]) < fhp0])
	# 雷霆：最靠前 3 只僵尸各掉血
	level = 4
	reset_game()
	mode = "play"
	var zth: Array = []
	for i in 5:
		zth.append(spawn_test_zombie("normal", i % ROWS, LAWN_X + 420.0 - float(i) * 60.0))
	var hp_before: Array = []
	for z in zth:
		hp_before.append(float(z["hp"]))
	ally["skill_idx"] = 3
	cast_ally_skill()
	var hit_cnt := 0
	for i in 5:
		if float(zth[i]["hp"]) < float(hp_before[i]) - 1.0:
			hit_cnt += 1
	results.append(["雷霆打 3 只僵尸", hit_cnt == 3])
	# 熔岩：挂灼烧
	level = 4
	reset_game()
	mode = "play"
	var zl: Dictionary = spawn_test_zombie("bucket", 2, LAWN_X + 300.0)
	ally["skill_idx"] = 4
	cast_ally_skill()
	results.append(["熔岩给僵尸挂灼烧", float(zl.get("burn_t", 0.0)) > 0.0
			and float(zl.get("burn_dps", 0.0)) > 0.0])
	# 圣光：自身回血 + Boss 减速
	level = 4
	reset_game()
	mode = "play"
	ally["hp"] = 10000.0
	ally["skill_idx"] = 6
	cast_ally_skill()
	results.append(["圣光回血 + 减速 Boss", float(ally["hp"]) > 10000.0
			and float(boss.get("slow_t", 0.0)) > 0.0])
	# 陨石：Boss 掉约 980
	level = 4
	reset_game()
	mode = "play"
	var mhp0 := float(boss["hp"])
	ally["skill_idx"] = 5
	cast_ally_skill()
	var mdmg := mhp0 - float(boss["hp"])
	results.append(["陨石对 Boss 约 980 伤害", absf(mdmg - 980.0) < 2.0])
	level = 1
	reset_game()
	mode = "play"


	# ---------- 敌方 Boss 3 技能 + 我方增强 ----------
	results.append(["我方血量 26000 / 技能 9 秒", float(ALLY_CFG["hp"]) == 26000.0
			and absf(float(ALLY_CFG["skill_every"]) - 9.0) < 0.001])
	# 铁桶海
	level = 4
	reset_game()
	mode = "play"
	boss["bucket_t"] = 0.01
	for i in 60:
		update_boss(1.0 / 60.0)
	var bucket_n := 0
	for z in zombies:
		if String(z["type"]) == "bucket":
			bucket_n += 1
	results.append(["铁桶海会刷铁桶僵尸", bucket_n >= 4])
	# 全屏火雨摧毁植物
	level = 4
	reset_game()
	mode = "play"
	gm_mode = true
	for r in ROWS:
		for c in COLS:
			try_plant(String(PLANT_ORDER[c % PLANT_ORDER.size()]), r, c)
	gm_mode = false
	var plants_before := plants.size()
	boss["rain_t"] = 0.01
	update_boss(1.0 / 60.0)
	for i in 90:
		update_boss(1.0 / 60.0)
	results.append(["火雨摧毁植物", plants.size() < plants_before])
	# 狂暴触发
	level = 4
	reset_game()
	mode = "play"
	boss["hp"] = float(boss["max_hp"]) * 0.35
	update_boss(1.0 / 60.0)
	results.append(["血量低于 40% 触发狂暴", bool(boss["rage"])])
	# 狂暴后计时更快
	level = 4
	reset_game()
	mode = "play"
	boss["summon_t"] = 5.0
	update_boss(0.2)
	var dec_normal := 5.0 - float(boss["summon_t"])
	level = 4
	reset_game()
	mode = "play"
	boss["rage"] = true
	boss["summon_t"] = 5.0
	update_boss(0.2)
	var dec_rage := 5.0 - float(boss["summon_t"])
	results.append(["狂暴后计时更快", dec_rage < dec_normal * 0.75])
	level = 1


	# ---------- 小剧情（Lv6 / Lv7） ----------
	var story_ok := AFFECTION_STORIES.size() == 8
	for sk3 in AFFECTION_STORIES.keys():
		var entry: Dictionary = AFFECTION_STORIES[sk3]
		if not entry.has(6) or not entry.has(9):
			story_ok = false
		elif affection_story(String(sk3), 1).size() != 3 or affection_story(String(sk3), 2).size() != 3:
			story_ok = false
	results.append(["剧情表 8 角色 × 2 段", story_ok])
	affection["pts"]["kimi"] = 700.0
	var st5 := affection_story_unlocked("kimi")
	affection["pts"]["kimi"] = 1100.0
	var st6 := affection_story_unlocked("kimi")
	affection["pts"]["kimi"] = 1600.0
	var st7 := affection_story_unlocked("kimi")
	affection["pts"]["kimi"] = 2200.0
	var st8 := affection_story_unlocked("kimi")
	affection["pts"]["kimi"] = 3000.0
	var st9 := affection_story_unlocked("kimi")
	results.append(["Lv5 未解锁小剧情", st5 == 0])
	results.append(["Lv6 只解锁小剧情 I", st6 == 1 and affection_story("kimi", 1).size() == 3])
	results.append(["Lv7 仍只解锁小剧情 I", st7 == 1])
	results.append(["Lv8 未解锁小剧情 II", st8 == 1])
	results.append(["Lv9 解锁小剧情 I+II", st9 == 2 and affection_story("kimi", 2).size() == 3])
	var img_ok := 0
	var img_jpg := 0
	for sk4 in AFFECTION_STORIES.keys():
		for seg in [1, 2]:
			var ip := affection_story_img(String(sk4), seg)
			if ip != "" and story_texture(ip) != null and affection_story(String(sk4), seg).size() == 3:
				img_ok += 1
			if ip.ends_with(".jpg"):
				img_jpg += 1
	results.append(["8 角色 16 段都有配图", img_ok == 16])
	results.append(["配图都是可加载的 jpg", img_jpg == 16])



	# ---------- 僵尸立绘（原版 + 2 套模板） ----------
	results.append(["ZOMBIE_SETS 三个键", ZOMBIE_SETS.size() == 3
			and ZOMBIE_SETS.has("orig") and ZOMBIE_SETS.has("set1") and ZOMBIE_SETS.has("set2")])
	results.append(["两套各 8 张", zombie_set_keys("set1").size() == 8
			and zombie_set_keys("set2").size() == 8
			and zombie_set_keys("orig").is_empty()])
	zombie_skin = "orig"
	save_zombie_skin()
	load_zombie_skin()
	results.append(["默认原版僵尸", zombie_skin == "orig" and not zombie_skin_active()])
	# 切到 set2：新僵尸贴图来自 z9~z16
	zombie_skin = "set2"
	var set2_zs_hits := 0
	for i in 8:
		var zz16 := spawn_test_zombie("normal", 0, LAWN_X + 200.0)
		var sk16 := String(zz16.get("skin_key", ""))
		if zombie_set_keys("set2").has(sk16) and zombie_tex_for_key(sk16) != null:
			set2_zs_hits += 1
	results.append(["set2 僵尸贴图来自 z9~z16", set2_zs_hits == 8])
	# 旧值迁移：写 z10 → 读到 set2
	var mig_cfg2 := ConfigFile.new()
	mig_cfg2.set_value("zombie", "skin", "z10")
	mig_cfg2.save(ZOMBIE_SKIN_SAVE)
	zombie_skin = "orig"
	load_zombie_skin()
	results.append(["旧单图值 z10 → set2", zombie_skin == "set2"])
	zombie_skin = "orig"
	save_zombie_skin()
	zombie_skin = "orig"


	# ---------- 开场动画 + 关卡闪现 ----------
	results.append(["开场时长 1.0 / 0.5 / 15fps", absf(INTRO_STATIC_HOLD - 1.0) < 0.001
			and absf(INTRO_LEVEL_HOLD - 0.5) < 0.001 and absf(INTRO_FPS - 15.0) < 0.001
			and intro_tex != null])
	intro_seen_set(true)
	var seen_mem := intro_seen_get()
	results.append(["seen 仅内存、不写存档文件", seen_mem
			and not FileAccess.file_exists("user://intro_seen.cfg")])
	# 模拟重启：内存标记回到初始值（false）→ 仍会播放
	intro_seen_flag = false
	start_intro()
	results.append(["冷启动后仍会播放开场", intro != null and not intro_seen_get()])
	# 清除内存标记后可重播 + GIF 缺失降级
	skip_intro()
	var seen_after := intro_seen_get()
	intro_seen_set(false)
	start_intro()
	# GIF 帧有则播 gif、没有则降级为 static
	var gif_ok: bool = (intro_gif_frames.is_empty() and String(intro["phase"]) == "static") or (
			not intro_gif_frames.is_empty() and String(intro["phase"]) == "gif")
	results.append(["清除标记可重播 / GIF 帧自动生效", seen_after and intro != null and gif_ok])
	intro = null
	intro_seen_set(true)


	# ---------- 角色详情（贴图版） ----------
	var bg_tex: Texture2D = detail_texs.get("bg", null)
	results.append(["详情底图 1000×640", bg_tex != null
			and bg_tex.get_width() == 1000 and bg_tex.get_height() == 640])
	# 热区：back1 + tabs5 + gift1 + 奖励4 + 互动4 + 剧情卡2 + 对白继续1 = 18
	var hits := detail_hit_rects()
	var hit_ok := hits.size() == 18
	for h in hits:
		var hr := _rect_of(h[1] as Array)
		if hr.size.x <= 0.0 or hr.size.y <= 0.0:
			hit_ok = false
	var kinds_seen: Array = []
	for h in hits:
		kinds_seen.append(String(h[0]))
	hit_ok = hit_ok and kinds_seen.has("back") and kinds_seen.has("chat")
	hit_ok = hit_ok and kinds_seen.has("bubble_next") and kinds_seen.has("reward_3")
	results.append(["详情热区 18 个", hit_ok])
	# 点击「和她聊天」仍产生 toast
	var save_sel2 := profile_sel
	profile_sel = "deepseek"
	detail_open = true
	var chat_rect := _rect_of(DETAIL_LAYOUT["interactions"][0] as Array)
	handle_detail_click(chat_rect.get_center())
	var chat_ok := (detail_ui != null and detail_ui.chat_stage == "choosing") if DetailContent.has_role(profile_sel) \
			else (detail_toast_t > 0.0 and detail_toast == "功能暂未开放")
	# 页签切换 + 高亮状态
	var voice_rect := _rect_of(DETAIL_LAYOUT["tabs"]["voice"] as Array)
	detail_tab = "interact"
	handle_detail_click(voice_rect.get_center())
	results.append(["点击互动按钮/切页签", chat_ok and detail_tab == "voice"])
	# 大肥鱼入口可开/可关
	detail_open = false
	open_detail()
	var det_opened := detail_open and detail_tab == "interact"
	handle_detail_click(_rect_of(DETAIL_LAYOUT["back"] as Array).get_center())
	results.append(["大肥鱼入口可开/可关（返回键）", det_opened and not detail_open])
	# 未知角色入口禁用（7 个角色现在都已开放）
	profile_sel = "unknown_role"
	open_detail()
	results.append(["未知角色入口禁用", not detail_open and not detail_available()])
	# 好感度进度换算
	profile_sel = "deepseek"
	affection["pts"]["deepseek"] = 460.0
	var pr2 := detail_aff_progress()
	var cur_step: int = int(AFFECTION_STEPS[maxi(0, int(pr2["lv"]) - 1)])
	var manual_pct := clampf(float(int(pr2["pts"]) - cur_step)
			/ float(maxi(1, int(pr2["next"]) - cur_step)), 0.0, 1.0)
	results.append(["好感度进度换算正确", int(pr2["lv"]) == 4
			and int(pr2["next"]) == int(AFFECTION_STEPS[4])
			and absf(float(pr2["pct"]) - manual_pct) < 0.001
			and absf(float(pr2["pct"]) - 0.2) < 0.001])
	profile_sel = save_sel2
	detail_open = false
	detail_toast_t = 0.0
	detail_toast = ""

	# ---------- 第一章剧情 VN 阅读器 ----------
	var ch1_lines: Array = DETAIL_STORY_CH1["lines"]
	var ch1_ok := ch1_lines.size() == 15 and DETAIL_STORY_CH1["panels"].size() == 4
	for ln in ch1_lines:
		if int(ln.get("p", -1)) < 0 or int(ln.get("p", -1)) > 3 \
				or String(ln.get("text", "")) == "" or String(ln.get("who", "")) == "":
			ch1_ok = false
	results.append(["第一章剧情表 15 行 / 4 面板", ch1_ok])
	# Lv2 锁定 / Lv3 解锁可开
	var save_sel3 := profile_sel
	profile_sel = "deepseek"
	affection["pts"]["deepseek"] = 0.0
	var card_locked: bool = not story_card_unlocked("deepseek", 0)
	affection["pts"]["deepseek"] = 200.0
	affection["pts"]["deepseek"] = 80.0
	var card_open: bool = story_card_unlocked("deepseek", 0) and story_card_lv(0) == 2
	results.append(["剧情卡 Lv1 锁 / Lv2 解锁", card_locked and card_open])
	# 打开阅读器：idx==0 且首句是大肥鱼
	detail_open = true
	reader_open("ch1")
	var first_line := reader_current_line()
	results.append(["打开阅读器 idx=0 / 首句大肥鱼", story_reader_open and story_reader_idx == 0
			and String(first_line.get("who", "")) == "大肥鱼"])
	# 点 3 次后切到面板 1（第 4 行 p=1）
	for i in 3:
		reader_advance()
	results.append(["点 3 次切到面板 1", story_reader_idx == 3
			and reader_panel_index() == 1 and String(reader_current_line().get("who", "")) == "旁白"])
	# 跳到末尾 → 「完」
	reader_skip_to_end()
	results.append(["跳到末尾状态为「完」", story_reader_done
			and story_reader_idx == ch1_lines.size() - 1 and reader_panel_index() == 3])
	# 关闭阅读器回详情
	reader_close()
	results.append(["关闭阅读器回详情", not story_reader_open and detail_open])
	profile_sel = save_sel3
	detail_open = false
	detail_toast_t = 0.0
	detail_toast = ""

	# ---------- 第二章 + 多章阅读器 ----------
	var ch2_lines: Array = DETAIL_STORY_CH2["lines"]
	var ch2_ok := ch2_lines.size() == 14 and DETAIL_STORY_CH2["panels"].size() == 4
	var baked_n := 0
	for lnc in ch2_lines:
		if int(lnc.get("p", -1)) < 0 or int(lnc.get("p", -1)) > 3 \
				or String(lnc.get("text", "")) == "":
			ch2_ok = false
		if bool(lnc.get("baked", false)):
			baked_n += 1
	results.append(["第二章数据 14 行 / 4 面板", ch2_ok and baked_n >= 1])
	affection["pts"]["deepseek"] = 80.0
	var card2_lv2: bool = not story_card_unlocked("deepseek", 1)
	affection["pts"]["deepseek"] = 200.0
	var card2_lv3: bool = story_card_unlocked("deepseek", 1) and story_card_lv(1) == 3
	results.append(["剧情卡2 Lv2 锁 / Lv3 解锁", card2_lv2 and card2_lv3])
	profile_sel = cli_char if cli_char != "" else "deepseek"
	detail_open = true
	reader_open("ch2")
	var ch2_first := reader_current_line()
	results.append(["打开 ch2：idx=0 / 标题正确", story_reader_story == "ch2"
			and story_reader_idx == 0
			and String(DETAIL_STORY_CH2["title"]).contains("今天的泡泡是蓝色的")
			and String(ch2_first.get("who", "")) == "大肥鱼"
			and reader_total() == 14])
	reader_skip_to_end()
	var last_line := reader_current_line()
	results.append(["baked 行不画正文", story_reader_done and bool(last_line.get("baked", false))
			and String(last_line.get("text", "")).begins_with("嘿嘿")])
	reader_open("ch1")
	var ch1_still: bool = reader_total() == 15 and reader_short_title() == "第一章"
	reader_open("ch2")
	var ch2_still: bool = reader_total() == 14 and reader_short_title() == "第二章"
	results.append(["两章互不干扰", ch1_still and ch2_still])
	reader_close()

	# ---------- 第三章 + 角色故事列表 ----------
	var ch3_lines: Array = DETAIL_STORY_CH3["lines"]
	var ch3_ok := ch3_lines.size() == 14 and DETAIL_STORY_CH3["panels"].size() == 4
	var ch3_baked := 0
	for ln3 in ch3_lines:
		if int(ln3.get("p", -1)) < 0 or int(ln3.get("p", -1)) > 3 \
				or String(ln3.get("text", "")) == "":
			ch3_ok = false
		if bool(ln3.get("baked", false)):
			ch3_baked += 1
	results.append(["第三章数据 14 行 / 4 面板 / 末句非 baked", ch3_ok and ch3_baked == 0
			and String(DETAIL_STORY_CH3["title"]).contains("草坪上的小太阳")])
	# Lv3 锁 / Lv4 解锁
	affection["pts"]["deepseek"] = 200.0
	var ch3_lv3: bool = affection_lv("deepseek") < 4
	affection["pts"]["deepseek"] = 400.0
	var ch3_lv4: bool = affection_lv("deepseek") >= 4
	results.append(["第三章 Lv3 锁 / Lv4 解锁", ch3_lv3 and ch3_lv4])
	# STORY_LIST 9 项：一级一章（ch1 Lv2 … ch8 Lv9，ch9 好感溢出 4000）
	var sl_ok := STORY_LIST.size() == 9
	for si3 in mini(8, STORY_LIST.size()):
		if int(STORY_LIST[si3]["unlockLv"]) != si3 + 2:
			sl_ok = false
	results.append(["STORY_LIST 9 项 / ch1~ch8 Lv2~Lv9", sl_ok])
	var mask_ok := true
	for pair3 in [[0.0, 0], [80.0, 1], [200.0, 3], [400.0, 7], [700.0, 15], [3000.0, 255]]:
		affection["pts"]["deepseek"] = float(pair3[0])
		var mask3 := 0
		for si5 in mini(8, STORY_LIST.size()):
			if story_list_item_unlocked(STORY_LIST[si5]):
				mask3 |= 1 << si5
		if mask3 != int(pair3[1]):
			mask_ok = false
	results.append(["剧情解锁边界 Lv1 全锁 / Lv2 ch1 / Lv9 前八章", mask_ok])
	# 打开列表
	profile_sel = "deepseek"
	detail_open = true
	detail_tab = "interact"
	story_list_open = false
	detail_action("story")
	results.append(["story 页签打开列表", story_list_open and detail_tab == "story"])
	# 点未解锁项不打开阅读器
	affection["pts"]["deepseek"] = 200.0
	story_reader_open = false
	open_story_from_list(2)
	var blocked_ok: bool = not story_reader_open and story_list_open
	# 点已解锁项打开对应章
	affection["pts"]["deepseek"] = 3000.0
	open_story_from_list(2)
	results.append(["列表：未解锁拦截 / 已解锁开章", blocked_ok
			and story_reader_open and story_reader_story == "ch3" and reader_total() == 14])
	reader_close()
	story_list_open = true
	detail_action("storylist_close")
	results.append(["列表关闭 / 阅读器互不干扰", not story_list_open
			and not story_reader_open and story_reader_story == "ch3"])
	story_list_open = false

	# ---------- 背景音乐 BGM ----------
	if bgm_player != null and bgm_player.stream != null and not bgm_player.playing:
		bgm_player.play()
	var bgm_ok: bool = bgm_player != null and bgm_player.stream != null and bgm_player.playing
	results.append(["BGM 节点/流已加载", bgm_ok])
	mode = "menu"
	update_bgm()
	results.append(["menu 时 BGM 播放", bgm_player != null and not bgm_player.stream_paused])
	mode = "play"
	update_bgm()
	var pos_before: float = bgm_player.get_playback_position() if bgm_player != null else 0.0
	# 注：Godot 的 AudioStreamPlayer.playing 在 stream_paused 后会返回 false，
	# 因此这里以「stream_paused == true 且播放位置 > 0（未被清零/stop）」来断言
	var paused_ok: bool = bgm_player != null and bgm_player.stream_paused \
			and pos_before > 0.0
	results.append(["play 时 BGM 暂停（位置保留）", paused_ok])
	mode = "menu"
	update_bgm()
	var pos_after: float = bgm_player.get_playback_position() if bgm_player != null else 0.0
	results.append(["切回 menu 续播不重置", bgm_player != null and not bgm_player.stream_paused
			and pos_after >= pos_before - 0.001 and pos_after > 0.0])

	# ---------- 角色故事列表：关闭热区 / Esc ----------
	var close_rect: Array = []
	for ith in story_list_hit_rects():
		if String(ith[0]) == "storylist_close":
			close_rect = ith[1] as Array
	var close_size_ok: bool = close_rect.size() == 4 \
			and float(close_rect[2]) >= 128.0 and float(close_rect[3]) >= 56.0
	results.append(["列表关闭热区放大", close_size_ok])
	story_list_open = true
	handle_detail_click(Vector2(880.0, 120.0))
	var close_click_ok: bool = not story_list_open
	story_list_open = true
	handle_detail_click(Vector2(30.0, 620.0))
	var outside_click_ok: bool = not story_list_open
	story_list_open = true
	story_list_esc()
	var esc_ok: bool = not story_list_open
	results.append(["列表关闭：按钮 / 面板外 / Esc", close_click_ok and outside_click_ok and esc_ok])

	# ---------- 阅读器打字机 ----------
	profile_sel = cli_char if cli_char != "" else "deepseek"
	detail_open = true
	reader_open("ch2")
	story_reader_idx = 5
	reader_type_t = 0.0
	var typing0: bool = reader_typing() and reader_visible_chars() == 0
	reader_type_t = 1.0
	var chars30: int = reader_visible_chars()
	var typing1: bool = reader_typing()
	var full_len: int = String(reader_current_line()["text"]).length()
	reader_click()
	var completed: bool = not reader_typing() and reader_visible_chars() == full_len
	var idx_before_click: int = story_reader_idx
	reader_click()
	var advanced: bool = story_reader_idx == idx_before_click + 1 and reader_type_t == 0.0
	results.append(["打字机：初始与 1 秒 30 字", typing0 and chars30 == 30 and typing1])
	results.append(["打字机：点击补全 / 再点翻页", completed and advanced])
	# baked 行不做打字效果
	story_reader_idx = 13
	reader_type_t = 0.0
	var baked_no_typing: bool = not reader_typing()
	results.append(["baked 行不打字", baked_no_typing])
	reader_close()

	# ---------- 一键好感满级（密码彩蛋） ----------
	aff_boost_mode = false
	affection["pts"]["deepseek"] = 333.0
	affection["pts"]["qwen"] = 444.0
	var wrong_ok: bool = not aff_boost_try_password("wrong-pwd")
	var wrong_no_change: bool = not aff_boost_mode and affection["pts"]["deepseek"] == 333.0
	var right_ok: bool = aff_boost_try_password(AFF_BOOST_PASSWORD)
	var all_full: bool = aff_boost_mode
	for kb in PLANT_ORDER:
		if float(affection["pts"][kb]) != aff_boost_full_value():
			all_full = false
	results.append(["密码错误不生效 / 正确开启满级", wrong_ok and wrong_no_change and right_ok and all_full])
	# 关闭后恢复快照
	var off_ok: bool = aff_boost_try_password(AFF_BOOST_PASSWORD)
	var restored: bool = not aff_boost_mode \
			and affection["pts"]["deepseek"] == 333.0 and affection["pts"]["qwen"] == 444.0
	results.append(["再次输入密码关闭并恢复快照", off_ok and restored])
	# 重启后模式保持：开启 → 模拟内存重置 → 重新读开关并应用
	aff_boost_try_password(AFF_BOOST_PASSWORD)
	for kb in PLANT_ORDER:
		affection["pts"][kb] = 0.0
	aff_boost_mode = false
	load_aff_boost_mode()
	reapply_aff_boost_if_on()
	var persisted: bool = aff_boost_mode and affection["pts"]["deepseek"] == aff_boost_full_value()
	results.append(["重启后模式保持", persisted])
	# 收尾：关闭并删除存档，避免污染后续运行
	apply_aff_boost(false)
	for fpath in [AFF_BOOST_SAVE, AFF_BOOST_MODE_SAVE]:
		if FileAccess.file_exists(fpath):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(fpath))
	aff_boost_mode = false
	affection["pts"]["deepseek"] = 0.0
	affection["pts"]["qwen"] = 0.0

	# ---------- 满级彩蛋：制止对话 → 密码 → 难过对话 ----------
	boost_dialog_phase = ""
	aff_boost_mode = false
	affection["pts"]["deepseek"] = 111.0
	start_boost_dialog("before")
	var bd_first := boost_dialog_current()
	var bd_texs: Array = boost_dialog_texs.get("before", [])
	results.append(["彩蛋对话：进入 before（4 句）", boost_dialog_phase == "before"
			and boost_dialog_total() == 4 and boost_dialog_idx == 0
			and String(bd_first.get("who", "")) == "大肥鱼"
			and bd_texs.size() == 2 and bd_texs[0] != null])
	# 打字机：0.5 秒 = 15 字；打字中点击→补全，再点→下一句；末句播完 → 弹密码
	boost_dialog_t = 0.5
	var bd_typing_chars: int = boost_dialog_visible_chars()
	handle_boost_dialog_click()  # 打字中 → 补全（idx 不变）
	var bd_completed: bool = not boost_dialog_typing() and boost_dialog_idx == 0
	for i4 in 3:
		boost_dialog_complete_typing()
		handle_boost_dialog_click()  # 依次推进到末句（idx 0→3）
	var bd_last_idx: int = boost_dialog_idx
	boost_dialog_complete_typing()
	handle_boost_dialog_click()  # 末句点一下 → 播完
	results.append(["彩蛋对话：打字/推进 → 进入密码输入", bd_typing_chars == 15
			and bd_completed and bd_last_idx == 3
			and boost_dialog_phase == "" and aff_boost_pwd_open])
	close_aff_boost_prompt()
	# 密码正确：直接生效，不播难过对话
	var ok_pwd: bool = submit_aff_boost_password(AFF_BOOST_PASSWORD)
	var no_wrong: bool = boost_dialog_phase == "" and aff_boost_mode \
			and affection["pts"]["deepseek"] == aff_boost_full_value()
	results.append(["密码正确：生效且不播难过对话", ok_pwd and no_wrong])
	# 密码错误：进入 wrong 对话（3 句），数据不变
	aff_boost_try_password(AFF_BOOST_PASSWORD)  # 先关掉满级
	affection["pts"]["deepseek"] = 222.0
	var bad_pwd: bool = not submit_aff_boost_password("wrong-pwd")
	var wrong_phase: bool = boost_dialog_phase == "wrong" and boost_dialog_total() == 3
	var wrong_tex_ok: bool = (boost_dialog_texs.get("wrong", []) as Array).size() == 1
	results.append(["密码错误：进入难过对话（3 句）", bad_pwd and wrong_phase and wrong_tex_ok])
	# wrong 播完回菜单且数据未变（每句先补全再点）
	for i5 in 3:
		boost_dialog_complete_typing()
		handle_boost_dialog_click()
	results.append(["难过对话播完回菜单 / 数据未变", boost_dialog_phase == ""
			and not aff_boost_pwd_open and affection["pts"]["deepseek"] == 222.0
			and not aff_boost_mode])
	# 收尾清理
	affection["pts"]["deepseek"] = 0.0
	for fpath in [AFF_BOOST_SAVE, AFF_BOOST_MODE_SAVE]:
		if FileAccess.file_exists(fpath):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(fpath))
	aff_boost_mode = false

	# ---------- 每局每角色好感双上限 ----------
	aff_match_reset()
	affection["pts"]["qwen"] = 0.0
	reset_game()
	mode = "play"
	sun = 99999
	for iq in 12:
		cooldowns = {}
		try_plant("qwen", iq / 4, iq % 4)
	results.append(["放置上限：种 12 株（场上 12）/ 好感只 +10",
			plants.size() == 12 and affection_pts("qwen") == 10.0])
	aff_match_reset()
	affection["pts"]["deepseek"] = 0.0
	for idq in 22:
		affection_gain_capped("deepseek", 1.0, "plant")
	var ds_ok: bool = affection_pts("deepseek") == 20.0
	var ds_kill_ret: bool = not affection_gain_capped("deepseek", 3.0, "kill")
	results.append(["deepseek 放置 +20 / 击杀 0",
			ds_ok and ds_kill_ret and affection_pts("deepseek") == 20.0])
	aff_match_reset()
	affection["pts"]["chatgpt"] = 0.0
	affection_gain_capped("chatgpt", 5.0, "kill")
	results.append(["chatgpt 击杀不涨", affection_pts("chatgpt") == 0.0])
	aff_match_reset()
	affection["pts"]["qwen"] = 0.0
	for ik in 5:
		affection_gain_capped("qwen", 4.0, "kill")
	results.append(["击杀上限：qwen 累计 20 → 只 +10", affection_pts("qwen") == 10.0])
	aff_match_reset()
	affection["pts"]["qwen"] = 0.0
	for ib in 12:
		affection_gain_capped("qwen", 1.0, "plant")
	for ib2 in 12:
		affection_gain_capped("qwen", 1.0, "kill")
	var both_ok: bool = affection_pts("qwen") == 20.0
	reset_game()
	affection["pts"]["qwen"] = 0.0
	for ib3 in 12:
		affection_gain_capped("qwen", 1.0, "plant")
	results.append(["双上限互不挤占 / 新一局归零",
			both_ok and affection_pts("qwen") == 10.0])

	# ---------- 全角色统一配音映射 ----------
	voice_on = true
	var voice_total := 0
	var voice_ok := true
	var voice_entries: Dictionary = DIALOGUE_VOICES.get("lines", {})
	for voice_key in voice_entries:
		var voice_entry: Dictionary = voice_entries[voice_key]
		if voice_entry.get("audio") != null:
			voice_total += 1
			if voice_stream_for_key(voice_key) == null:
				voice_ok = false
	results.append(["全角色配音映射及有效切片可解码", voice_entries.size() == 473 and voice_total > 0 and voice_ok])

	# 第一章第 1 句 → deepseek/ch1/0.wav 且自动播放
	profile_sel = cli_char if cli_char != "" else "deepseek"
	detail_open = true
	reader_open("ch1")
	var vkey1 := voice_key_for_line("ch1", 0)
	var vstream1 := voice_stream_for_key(vkey1)
	var vplay1: bool = voice_player != null and voice_player.stream != null \
			and String(voice_player.stream.resource_path).ends_with("deepseek/ch1/0.wav")
	results.append(["第一章第1句 → 统一 WAV 并自动播放", vkey1 == "deepseek/ch1/0"
			and vstream1 is AudioStreamWAV and vplay1])

	# 非大肥鱼行（指挥官）取不到配音；换到该行时上一句停止
	var ch1_lines2: Array = DETAIL_STORY_CH1["lines"]
	var commander_idx := -1
	for i3 in ch1_lines2.size():
		if String(ch1_lines2[i3].get("who", "")) == "指挥官":
			commander_idx = i3
			break
	reader_open("ch1")
	reader_advance()
	var voice_stopped: bool = voice_player != null and not voice_player.playing
	results.append(["非大肥鱼行无配音且上一句停止", commander_idx >= 0
			and voice_key_for_line("ch1", commander_idx) == ""
			and voice_stream_for_key("") == null and voice_stopped])

	# 第 3 句：可靠配音播放，待补片段则保持静音并正常推进
	reader_advance()
	var vkey3 := voice_key_for_line("ch1", 2)
	var entry3: Dictionary = voice_entries.get("deepseek/ch1/2", {})
	var expected3: String = "deepseek/ch1/2" if entry3.get("audio") != null else ""
	var vplay3: bool = voice_player != null and (voice_player.playing if expected3 != "" else not voice_player.playing)
	results.append(["大肥鱼第3句按映射播放或静音且可推进", vkey3 == expected3 and story_reader_idx == 2 and vplay3])

	reader_close()

	# ---------- 第四章 / 第五章 ----------
	var wins_snapshot := stats_wins
	var ch4_lines: Array = DETAIL_STORY_CH4["lines"]
	var ch4_big := 0
	for ln4 in ch4_lines:
		if String(ln4.get("who", "")) == "大肥鱼":
			ch4_big += 1
	results.append(["第四章数据 24 行 / 4 面板 / 14 句大肥鱼", ch4_lines.size() == 24
			and DETAIL_STORY_CH4["panels"].size() == 4 and ch4_big == 14
			and bool(DETAIL_STORY_CH4.get("drawNameBanner", false))])
	var ch5_lines: Array = DETAIL_STORY_CH5["lines"]
	var ch5_big := 0
	for ln5 in ch5_lines:
		if String(ln5.get("who", "")) == "大肥鱼":
			ch5_big += 1
	results.append(["第五章数据 25 行 / 4 面板 / 14 句大肥鱼", ch5_lines.size() == 25
			and DETAIL_STORY_CH5["panels"].size() == 4 and ch5_big == 14
			and bool(DETAIL_STORY_CH5.get("drawNameBanner", false))])
	profile_sel = "deepseek"
	var ch4_item: Dictionary = STORY_LIST[3]
	var ch5_item: Dictionary = STORY_LIST[4]
	affection["pts"]["deepseek"] = 400.0
	var ch4_locked := not story_list_item_unlocked(ch4_item)
	affection["pts"]["deepseek"] = 700.0
	var ch4_unlocked := story_list_item_unlocked(ch4_item)
	results.append(["第四章：Lv4 锁 / Lv5 解锁", ch4_locked and ch4_unlocked])
	affection["pts"]["deepseek"] = 700.0
	var ch5_locked := not story_list_item_unlocked(ch5_item)
	affection["pts"]["deepseek"] = 1100.0
	var ch5_unlocked := story_list_item_unlocked(ch5_item)
	results.append(["第五章：Lv5 锁 / Lv6 解锁", ch5_locked and ch5_unlocked])
	# 第六~八章：Lv7/8/9 依次解锁；第九章好感溢出 4000
	affection["pts"]["deepseek"] = 1100.0
	var ch6_locked := not story_list_item_unlocked(STORY_LIST[5])
	affection["pts"]["deepseek"] = 1600.0
	var ch6_open := story_list_item_unlocked(STORY_LIST[5])
	affection["pts"]["deepseek"] = 1600.0
	var ch7_locked := not story_list_item_unlocked(STORY_LIST[6])
	affection["pts"]["deepseek"] = 2200.0
	var ch7_open := story_list_item_unlocked(STORY_LIST[6])
	results.append(["第六/七章按 Lv7/Lv8 解锁", ch6_locked and ch6_open and ch7_locked and ch7_open])
	affection["pts"]["deepseek"] = 2200.0
	var ch8_locked := not story_list_item_unlocked(STORY_LIST[7])
	affection["pts"]["deepseek"] = 3000.0
	var ch8_open := story_list_item_unlocked(STORY_LIST[7])
	results.append(["第八章 Lv8 锁 / Lv9 解锁", ch8_locked and ch8_open])
	# 第九章：pts 3999 锁 / 4000 解锁
	affection["pts"]["deepseek"] = 3999.0
	var ch9_locked := not story_list_item_unlocked(STORY_LIST[8])
	affection["pts"]["deepseek"] = 4000.0
	var ch9_open := story_list_item_unlocked(STORY_LIST[8])
	results.append(["第九章：好感 3999 锁 / 4000 解锁", ch9_locked and ch9_open
			and String(story_list_badge_text(STORY_LIST[8])) == "好感溢出 1000 解锁"
			and affection_label("deepseek") == "Lv.9（溢出 1000）"])
	# 四章数据行数 / 大肥鱼句数
	var ch69_ok := (DETAIL_STORY_CH6["lines"] as Array).size() == 21
	ch69_ok = ch69_ok and (DETAIL_STORY_CH7["lines"] as Array).size() == 20
	ch69_ok = ch69_ok and (DETAIL_STORY_CH8["lines"] as Array).size() == 20
	ch69_ok = ch69_ok and (DETAIL_STORY_CH9["lines"] as Array).size() == 18
	var ch69_big := [0, 0, 0, 0]
	var chi := 0
	for dd6 in [DETAIL_STORY_CH6, DETAIL_STORY_CH7, DETAIL_STORY_CH8, DETAIL_STORY_CH9]:
		for ln6 in dd6["lines"]:
			if String(ln6.get("who", "")) == "大肥鱼":
				ch69_big[chi] += 1
		chi += 1
	ch69_ok = ch69_ok and ch69_big == [10, 11, 10, 9]
	results.append(["第六~九章 21/20/20/18 行 + 大肥鱼 10/11/10/9", ch69_ok])
	# 九章列表 + 每章 4 面板
	var panels_ok := true
	for st69 in ["ch6", "ch7", "ch8", "ch9"]:
		if (story_data(st69).get("panels", []) as Array).size() != 4:
			panels_ok = false
	results.append(["第六~九章各 4 面板 / 可打开", panels_ok
			and String(STORY_LIST[8]["story"]) == "ch9"])
	var vk4 := voice_key_for_line("ch4", 1)
	var vk5 := voice_key_for_line("ch5", 1)
	results.append(["ch4/ch5 首句配音编号", vk4 == mapped_dialogue_voice("deepseek/ch4/1", ch4_lines[1]) and vk5 == mapped_dialogue_voice("deepseek/ch5/1", DETAIL_STORY_CH5["lines"][1])])
	var wins_before := wins_snapshot
	stats_wins = 0
	add_win()
	var win_inc: bool = stats_wins == 1
	save_wins()
	stats_wins = 99
	load_wins()
	var win_persist: bool = stats_wins == 1
	stats_wins = wins_before
	save_wins()
	results.append(["通关胜利 wins+1 且持久化", win_inc and win_persist])

	# ---------- 第四/五章 每张分镜的对话框矩形 ----------
	var pb_ok := true
	var pb_all: Array = []
	for st_pb in ["ch4", "ch5"]:
		var boxes6: Array = story_data(st_pb).get("panelBox", [])
		pb_all.append(boxes6)
		if boxes6.size() != 4:
			pb_ok = false
		for b6 in boxes6:
			if (b6 as Array).size() != 4:
				pb_ok = false
				continue
			var bx6 := float(b6[0])
			var by6 := float(b6[1])
			var bw6 := float(b6[2])
			var bh6 := float(b6[3])
			if bx6 < 0.0 or by6 < 400.0 or bx6 + bw6 > 1000.5 or by6 + bh6 > 640.5:
				pb_ok = false
			if bw6 < 300.0 or bh6 < 60.0:
				pb_ok = false
	results.append(["ch4/ch5 panelBox 各 4 项且在画布内", pb_ok])
	var pb1: Array = pb_all[0][0]
	var text_x6 := float(pb1[0]) + 26.0
	var text_right6 := text_x6 + (float(pb1[2]) - 52.0)
	var banner_ok := true
	for boxes7 in pb_all:
		for b7 in boxes7:
			var bnx := float(b7[0]) + 6.0
			var bny := float(b7[1]) - 62.0
			if bnx < 0.0 or bny + 80.0 > 640.0 or bnx + 300.0 > 1000.5:
				banner_ok = false
	results.append(["正文/横幅 x 落在 panelBox 内", text_x6 > float(pb1[0])
			and text_right6 < float(pb1[0]) + float(pb1[2])
			and text_right6 <= 1000.0 and banner_ok])

	# ---------- 7 个角色详情 ----------
	var role_ids := ["grok", "glm", "gemini", "claude", "qwen", "kimi", "chatgpt"]
	var role_ok := true
	for rid in role_ids:
		if not CHAR_DETAIL.has(rid):
			role_ok = false
			continue
		var rd: Dictionary = CHAR_DETAIL[rid]
		if String(rd.get("name", "")) == "" or String(rd.get("bg", "")) == "":
			role_ok = false
		if not ResourceLoader.exists(String(rd.get("bg", ""))):
			role_ok = false
		if not ResourceLoader.exists(String(rd.get("art", ""))):
			role_ok = false
		if (rd.get("dialog", []) as Array).size() != 3:
			role_ok = false
		if (rd.get("interactions", []) as Array).size() != 4:
			role_ok = false
	results.append(["7 个角色 CHAR_DETAIL 齐全（含 bg/art/台词）", role_ok])
	# 任意角色详情可打开
	profile_sel = "grok"
	detail_open = false
	open_detail()
	var grok_open: bool = detail_open and detail_available() and detail_tab == "interact"
	var gpr := detail_aff_progress()
	results.append(["非 deepseek 角色详情可打开", grok_open and int(gpr["lv"]) >= 1])
	# 非 deepseek 角色名字/台词正确
	var name_ok := true
	var expect_names := {"grok": "Grok", "glm": "智谱GLM", "gemini": "Gemini",
			"claude": "Claude", "qwen": "通义千问", "kimi": "Kimi", "chatgpt": "ChatGPT"}
	for rid2 in role_ids:
		if String(CHAR_DETAIL[rid2].get("name", "")) != String(expect_names[rid2]):
			name_ok = false
	var qwen_dialog: Array = CHAR_DETAIL["qwen"].get("dialog", [])
	var claude_dialog: Array = CHAR_DETAIL["claude"].get("dialog", [])
	results.append(["角色名/台词正确", name_ok
			and String(qwen_dialog[0]) == "指挥官，今天的阵型我推演过三遍了。"
			and String(claude_dialog[1]) == "你想先听结论，还是先听过程？"])
	profile_sel = "deepseek"
	detail_open = false

	# ---------- 各角色九章 / 快捷剧情卡 / 首章锁定 ----------
	var all_chapters_ok := true
	for role in CHARACTER_STORIES:
		profile_sel = role
		var chapters := story_list_for_role()
		all_chapters_ok = all_chapters_ok and chapters.size() == 9
		for chapter in chapters:
			all_chapters_ok = all_chapters_ok and chapter["panels"].size() == 4
			for panel in chapter["panels"]:
				all_chapters_ok = all_chapters_ok and ResourceLoader.exists(String(panel))
	results.append(["七位角色的九章剧情资源", all_chapters_ok])
	profile_sel = "grok"
	detail_open = true
	story_list_open = false
	affection["pts"]["grok"] = 0.0
	detail_action("story")
	var grok_list_ok := story_list_open and detail_tab == "story"
	open_story_from_list(0)
	var grok_lock_ok := not story_reader_open and detail_toast.contains("Lv.2")
	affection["pts"]["grok"] = 80.0
	open_story_from_list(0)
	var grok_reader_ok := story_reader_open and story_reader_story == "grok/ch1" and reader_typing()
	reader_click()
	grok_reader_ok = grok_reader_ok and not reader_typing()
	reader_close()
	results.append(["Grok 剧情列表解锁、阅读和打字机", grok_list_ok and grok_lock_ok and grok_reader_ok])
	profile_sel = "deepseek"
	detail_open = true
	detail_tab = "interact"
	story_list_open = false
	detail_action("story")
	var ds_story_ok: bool = story_list_open and detail_tab == "story"
	story_list_open = false
	affection["pts"]["deepseek"] = 3000.0
	reader_close()
	detail_action("storycard_0")
	var ds_card_ok: bool = story_reader_open and story_reader_story == "ch1"
	reader_close()
	results.append(["大肥鱼剧情仍可正常打开", ds_story_ok and ds_card_ok
			and (CHAR_DETAIL["deepseek"].get("storyCards", []) as Array).size() == 2])
	detail_open = false

	# ---------- 第 51 项：详情关闭按钮 / Esc ----------
	profile_sel = "grok"
	detail_open = true
	detail_tab = "interact"
	story_list_open = false
	var cr2 := detail_close_rect()
	var no_overlap: bool = cr2.end.x <= 938.0 and cr2.position.x > 700.0 \
			and cr2.position.y >= 12.0 and cr2.end.y <= 114.0
	handle_detail_click(cr2.get_center())
	var close_ok: bool = (not detail_open) and no_overlap
	# 列表打开时关闭按钮仍最优先
	profile_sel = "deepseek"
	detail_open = true
	detail_tab = "story"
	story_list_open = true
	handle_detail_click(detail_close_rect().get_center())
	close_ok = close_ok and (not detail_open) and (not story_list_open)
	results.append(["详情关闭按钮热区存在且能关闭", close_ok])
	profile_sel = "claude"
	detail_open = true
	story_list_open = false
	story_reader_open = false
	handle_escape()
	results.append(["Esc 能关闭详情", not detail_open])

	# ---------- 阶段 1：Kimi 详情完整自检（精确记账 / 记忆回访 / 奖励 / 语音 / 换装 / 设置 / 体验模式 / 存档）----------
	var k_val_errs := DetailContent.validate_role("kimi")
	results.append(["Kimi 内容配置一致性校验", k_val_errs.is_empty()])

	# 隔离初始化 Kimi 状态：0 点、2 枚代币、固定日期 2026-12-17
	aff_boost_mode = false
	detail_state.date_override = "2026-12-17"
	detail_state.meta = {"ver": DetailState.DETAIL_DATA_VER, "last_settle_date": ""}
	detail_state.roles.clear()
	detail_state.trial_roles.clear()
	detail_state.prefs = DetailState.default_prefs()
	affection["pts"]["kimi"] = 0.0
	affection["tokens"] = 2
	affection["session_gain"] = {}
	affection["daily"] = {"date": "2026-12-17", "used": {}}
	save_affection()

	profile_sel = "kimi"
	open_detail()
	# 聊天取消不加分
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][0] as Array).get_center())
	var k_chat_opened: bool = detail_ui.chat_stage == "choosing" and String(detail_ui.chat_topic.get("id", "")) == "kimi_topic_ticket"
	handle_detail_click(detail_ui._chat_cancel_rect().get_center())
	var k_chat_cancel_ok: bool = affection_pts("kimi") == 0 and detail_ui.chat_stage == ""
	# 聊天选择 A（车票）→ +20，且不污染战斗 session_gain / daily.used
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][0] as Array).get_center())
	handle_detail_click((detail_ui._chat_option_rects()[0] as Rect2).get_center())
	var k_after_chat: int = affection_pts("kimi")
	var k_no_battle_pollute: bool = float(affection["session_gain"].get("kimi", 0.0)) == 0.0 and not (affection["daily"]["used"] as Dictionary).has("kimi")
	results.append(["Kimi 聊天取消不加分且选车票得20", k_chat_opened and k_chat_cancel_ok and k_after_chat == 20 and k_no_battle_pollute])

	# 详情首次送礼：扣 1 枚代币得 +40（总 60，余 1 枚）
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][1] as Array).get_center())
	var k_gift_modal_open: bool = detail_ui.modal == "present"
	handle_detail_click(Vector2(620.0, 260.0)) # 选专属礼物「旧车票」
	handle_detail_click(Vector2(600.0, 488.0)) # 确认送出
	var k_after_gift1: int = affection_pts("kimi")
	var k_tok_after_gift1: int = int(affection["tokens"])
	results.append(["Kimi 详情首赠扣1币+40（总60余1币）", k_gift_modal_open and k_after_gift1 == 60 and k_tok_after_gift1 == 1])

	# 轻抚：点空白取消不加分；点头部椭圆热区 +30（总 90）
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][2] as Array).get_center())
	var k_pat_on: bool = detail_ui.pat_active
	handle_detail_click(Vector2(50.0, 580.0)) # 空白取消
	var k_pat_cancel_ok: bool = (not detail_ui.pat_active) and affection_pts("kimi") == 60
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][2] as Array).get_center())
	var k_head_c: Vector2 = detail_ui._current_head_ellipse_screen("kimi")["center"]
	handle_detail_click(k_head_c)
	var k_after_pat: int = affection_pts("kimi")
	results.append(["Kimi 轻抚取消与头部热区+30（总90）", k_pat_on and k_pat_cancel_ok and k_after_pat == 90])

	# 一起看风景：中途返回不扣次数；完整走完「末班车」→ +50（总 140）且按车票记忆开场
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][3] as Array).get_center())
	var k_sc_intro_ok: bool = detail_ui.scenic_active and detail_ui.scenic_intro_text == "票背面还空着。"
	handle_detail_click(Vector2(50.0, 35.0)) # 中途返回
	var k_sc_abort_ok: bool = (not detail_ui.scenic_active) and affection_pts("kimi") == 90 and not detail_state.has_daily_done("kimi", "view")
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][3] as Array).get_center())
	detail_ui._dlg_complete_typing()
	handle_detail_click(Vector2(500.0, 540.0)) # 进提问
	handle_detail_click((detail_ui._scenic_choice_rects()[0] as Rect2).get_center()) # 选「末班车」
	detail_ui._dlg_complete_typing()
	handle_detail_click(Vector2(500.0, 540.0)) # 进纪念卡结算
	var k_after_view: int = affection_pts("kimi")
	var k_card_saved: bool = (detail_state.get_real_role_state("kimi")["scenic_endings"] as Dictionary).has("last_train")
	handle_detail_click(Vector2(500.0, 520.0)) # 收下纪念卡
	results.append(["Kimi 窗台风景记忆分支与+50（总140）", k_sc_intro_ok and k_sc_abort_ok and k_after_view == 140 and k_card_saved and not detail_ui.scenic_active])

	# 同日重玩免费三项不重复加分；二次送礼 +25（总 165，余 0）；0 币送礼拦截
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][0] as Array).get_center())
	var k_second_topic_diff: bool = String(detail_ui.chat_topic.get("id", "")) != "kimi_topic_ticket"
	handle_detail_click((detail_ui._chat_option_rects()[1] as Rect2).get_center())
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][2] as Array).get_center())
	handle_detail_click(k_head_c)
	var k_free_replay_same: bool = affection_pts("kimi") == 140
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][1] as Array).get_center())
	handle_detail_click(Vector2(600.0, 488.0)) # 再次送礼 +25
	var k_after_gift2: int = affection_pts("kimi")
	var k_tok_zero: int = int(affection["tokens"]) == 0
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][1] as Array).get_center())
	handle_detail_click(Vector2(600.0, 488.0)) # 余额 0
	var k_zero_blocked: bool = affection_pts("kimi") == 165 and detail_toast.contains("通关可获得心意代币")
	detail_ui.modal = ""
	results.append(["Kimi 重玩不加分/二赠+25/0币拦截", k_second_topic_diff and k_free_replay_same and k_after_gift2 == 165 and k_tok_zero and k_zero_blocked])

	# 时钟回拨不可重刷首奖；次日重启触发风景回访→再进触发聊天回访；次日免费三项再得 100
	detail_state.date_override = "2026-12-16"
	var k_rollback_blocked: bool = detail_state.has_daily_done("kimi", "chat")
	detail_state.date_override = "2026-12-18"
	close_detail()
	load_affection()
	open_detail()
	var k_scenic_revisit_ok: bool = detail_ui._current_dlg_text() == "昨天那轮月亮，我把它写成《末班车》了。"
	close_detail()
	open_detail()
	var k_chat_revisit_ok: bool = detail_ui._current_dlg_text() != "" and detail_ui._current_dlg_text() != "我在。"
	# 次日再玩免费三项 +100 (165 -> 265)
	var k_d2_chat := detail_state.settle_interaction("kimi", "chat", "d2_chat", {"topic_id": "kimi_topic_nightwatch", "option_id": "watch_wind"})
	var k_d2_pat := detail_state.settle_interaction("kimi", "pat", "d2_pat")
	var k_d2_view := detail_state.settle_interaction("kimi", "view", "d2_view", {"ending_id": "unturned_night"})
	var k_d2_total_ok: bool = int(k_d2_chat.get("aff_delta", 0)) == 20 and int(k_d2_pat.get("aff_delta", 0)) == 30 \
			and int(k_d2_view.get("aff_delta", 0)) == 50 and affection_pts("kimi") == 265 \
			and (detail_state.get_real_role_state("kimi")["scenic_endings"] as Dictionary).size() == 2
	results.append(["Kimi 跨日回访/防回拨/次日+100与双结局", k_rollback_blocked and k_scenic_revisit_ok and k_chat_revisit_ok and k_d2_total_ok])

	# 四档奖励与换装：Lv.2 领取日常装、重复领不重发、穿戴后重启保留、Lv.9 短笺引用车票记忆
	var k_cl1 := detail_state.claim_rewards("kimi", ["lv2_daily"])
	var k_cl_dup := detail_state.claim_rewards("kimi", ["lv2_daily"])
	var k_eq_daily := detail_state.equip_outfit("kimi", "daily")
	var k_eq_locked := detail_state.equip_outfit("kimi", "formal")
	load_affection()
	var k_outfit_persist: bool = detail_state.get_equipped_outfit("kimi") == "daily" and not bool(k_eq_locked.get("ok", false))
	var k_note_ticket: bool = detail_state.get_shift_end_note_text("kimi").contains("车票")
	results.append(["Kimi 奖励领取/换装持久化/短笺记忆", bool(k_cl1.get("ok", false)) and not bool(k_cl_dup.get("ok", false)) \
			and bool(k_eq_daily.get("ok", false)) and k_outfit_persist and k_note_ticket])

	# 语音鉴赏：53 条正篇整数排序、全 53 条可加载、未解锁锁住、第9章 3999 锁 / 4000 开、LRU 缓存受控
	var k_voices := detail_state.get_voice_catalog("kimi")
	var k_v_sorted := k_voices.size() == 53
	for vi in range(1, k_voices.size()):
		var prev_v: Dictionary = k_voices[vi - 1]
		var cur_v: Dictionary = k_voices[vi]
		if int(prev_v["chapter"]) > int(cur_v["chapter"]) or (int(prev_v["chapter"]) == int(cur_v["chapter"]) and int(prev_v["line_idx"]) >= int(cur_v["line_idx"])):
			k_v_sorted = false
	var k_all_loadable := true
	for vi2 in k_voices.size():
		if detail_state.load_voice_stream_bounded(String(k_voices[vi2]["key"])) == null:
			k_all_loadable = false
			break
	var k_lru_bounded: bool = voice_cache.size() <= DetailState.VOICE_CACHE_LIMIT
	affection["pts"]["kimi"] = 140.0 # Lv.2: 仅第 1 章解锁
	var k_v_lock_ok: bool = detail_state.is_chapter_unlocked_for_role("kimi", 1) and not detail_state.is_chapter_unlocked_for_role("kimi", 2)
	affection["pts"]["kimi"] = 3999.0
	var k_ch9_lock3999: bool = not detail_state.is_chapter_unlocked_for_role("kimi", 9)
	affection["pts"]["kimi"] = 4000.0
	var k_ch9_open4000: bool = detail_state.is_chapter_unlocked_for_role("kimi", 9)
	results.append(["Kimi 53条语音排序/全可解码/权限与LRU", k_v_sorted and k_all_loadable and k_lru_bounded and k_v_lock_ok and k_ch9_lock3999 and k_ch9_open4000])

	# 设置与恢复默认：调 BGM 不重置位置、恢复默认不清除好感/服装/回忆
	detail_state.set_pref("typing_speed", "fast", true)
	detail_state.set_pref("vol_bgm", 0.5, true)
	var k_pref_applied: bool = absf(detail_state.get_typing_cps() - 60.0) < 0.1
	detail_state.reset_prefs_to_default()
	var k_pref_reset_ok: bool = absf(detail_state.get_typing_cps() - 30.0) < 0.1 \
			and detail_state.get_equipped_outfit("kimi") == "daily" and affection_pts("kimi") == 4000
	results.append(["Kimi 设置生效与恢复默认不删进度", k_pref_applied and k_pref_reset_ok])

	# 满级彩蛋体验模式隔离 + 导出不含临时满级 + 退出恢复真实进度
	affection["pts"]["kimi"] = 265.0
	affection["tokens"] = 2
	save_affection()
	apply_aff_boost(true)
	var k_exp_on: bool = detail_state.is_experience_mode() and detail_state.is_outfit_unlocked("kimi", "formal")
	detail_state.equip_outfit("kimi", "formal")
	detail_state.settle_interaction("kimi", "present", "exp_gift", {"gift_id": "old_ticket"})
	var k_exp_export := export_save()
	var k_exp_parsed: Dictionary = JSON.parse_string(k_exp_export)
	var k_exp_export_clean: bool = float(k_exp_parsed["affection"]["pts"]["kimi"]) == 265.0
	apply_aff_boost(false)
	var k_exp_restored: bool = (not detail_state.is_experience_mode()) and affection_pts("kimi") == 265 \
			and int(affection["tokens"]) == 2 and detail_state.get_equipped_outfit("kimi") == "daily"
	for fpath2 in [AFF_BOOST_SAVE, AFF_BOOST_MODE_SAVE]:
		if FileAccess.file_exists(fpath2):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(fpath2))
	results.append(["Kimi 满级彩蛋体验隔离与无污染恢复", k_exp_on and k_exp_export_clean and k_exp_restored])

	# 存档 v4 往返 / v3 旧档导入 / 损坏档拦截 / 写入失败回滚
	var k_v4_str := export_save()
	detail_state.roles.clear()
	affection["pts"]["kimi"] = 0.0
	var k_imp_v4 := import_save(k_v4_str)
	var k_v4_rt_ok: bool = k_imp_v4 == "ok" and affection_pts("kimi") == 265 and detail_state.get_equipped_outfit("kimi") == "daily" \
			and (detail_state.get_real_role_state("kimi")["scenic_endings"] as Dictionary).size() == 2
	var k_imp_bad := import_save("{not-json!!!")
	var k_bad_safe: bool = k_imp_bad != "ok" and affection_pts("kimi") == 265
	var k_v3_legacy := JSON.stringify({"kind": "dafeiyu-save", "ver": 3, "affection": {"pts": {"kimi": 500.0}, "total_gain": 500.0, "tokens": 3}})
	var k_imp_v3 := import_save(k_v3_legacy)
	var k_v3_clean: bool = k_imp_v3 == "ok" and affection_pts("kimi") == 500 and detail_state.get_equipped_outfit("kimi") == "default"
	detail_state.force_save_fail = true
	var k_fail_res := detail_state.settle_heart_token("kimi", true, "fail_op_1", "old_ticket")
	detail_state.force_save_fail = false
	var k_rollback_ok: bool = (not bool(k_fail_res.get("ok", false))) and int(affection["tokens"]) == 3 and affection_pts("kimi") == 500
	detail_state.date_override = ""
	close_detail()
	results.append(["Kimi 存档v4往返/v3迁移/坏档拦截/失败回滚", k_v4_rt_ok and k_bad_safe and k_v3_clean and k_rollback_ok])

	# ---------- 审查修复专项回归（严格导入校验 / 原子替换恢复 / 体验模式禁导入 / 真实触摸分发）----------
	# 1) 缺核心数据/错类型/错版本 JSON 均拒绝，且不改动原好感与代币
	affection["pts"]["kimi"] = 555.0
	affection["tokens"] = 4
	save_affection()
	var r_empty_aff := import_save(JSON.stringify({"kind": "dafeiyu-save", "ver": 3, "affection": {}}))
	var r_no_ver := import_save(JSON.stringify({"kind": "dafeiyu-save", "affection": {"pts": {"kimi": 1}, "tokens": 0, "total_gain": 1}}))
	var r_bad_ver := import_save(JSON.stringify({"kind": "dafeiyu-save", "ver": 99, "affection": {"pts": {"kimi": 1}, "tokens": 0, "total_gain": 1}}))
	var r_bad_type := import_save(JSON.stringify({"kind": "dafeiyu-save", "ver": 3, "affection": {"pts": {"kimi": "oops"}, "tokens": 1, "total_gain": 1}}))
	var r_no_tok := import_save(JSON.stringify({"kind": "dafeiyu-save", "ver": 3, "affection": {"pts": {"kimi": 1}, "total_gain": 1}}))
	var r_v4_nodet := import_save(JSON.stringify({"kind": "dafeiyu-save", "ver": 4, "affection": {"pts": {"kimi": 1}, "tokens": 1, "total_gain": 1}}))
	var imp_guard_ok: bool = r_empty_aff != "ok" and r_no_ver != "ok" and r_bad_ver != "ok" \
			and r_bad_type != "ok" and r_no_tok != "ok" and r_v4_nodet != "ok" \
			and affection_pts("kimi") == 555 and int(affection["tokens"]) == 4
	results.append(["修复1：import_save严格校验不清空原档", imp_guard_ok])

	# 2) save_affection_atomic 写失败时 import_save 回滚内存并返回错误；主档损坏时自动从 .bak 恢复
	detail_state.force_save_fail = true
	var r_imp_fail := import_save(JSON.stringify({"kind": "dafeiyu-save", "ver": 3, "affection": {"pts": {"kimi": 999.0}, "tokens": 9, "total_gain": 999.0}}))
	detail_state.force_save_fail = false
	var imp_rb_ok: bool = r_imp_fail != "ok" and affection_pts("kimi") == 555 and int(affection["tokens"]) == 4
	# 模拟主档损坏后从 .bak 恢复
	save_affection() # 确保 .bak 存在
	affection["pts"]["kimi"] = 555.0
	save_affection()
	var f_corrupt := FileAccess.open(AFFECTION_SAVE, FileAccess.WRITE)
	if f_corrupt != null:
		f_corrupt.store_string("CORRUPTED_NOT_INI_DATA!!!")
		f_corrupt.close()
	affection["pts"]["kimi"] = 0.0
	load_affection()
	var bak_recover_ok: bool = affection_pts("kimi") == 555
	results.append(["修复2：原子落盘失败回滚与损坏档自动恢复", imp_rb_ok and bak_recover_ok])

	# 3) 满级彩蛋体验模式下禁止导入存档，关闭彩蛋后原真实进度完整保留
	affection["pts"]["kimi"] = 555.0
	affection["tokens"] = 4
	save_affection()
	apply_aff_boost(true)
	var r_boost_imp := import_save(JSON.stringify({"kind": "dafeiyu-save", "ver": 3, "affection": {"pts": {"kimi": 123.0}, "tokens": 1, "total_gain": 123.0}}))
	apply_aff_boost(false)
	var boost_imp_ok: bool = r_boost_imp != "ok" and affection_pts("kimi") == 555 and int(affection["tokens"]) == 4
	for fpath3 in [AFF_BOOST_SAVE, AFF_BOOST_MODE_SAVE]:
		if FileAccess.file_exists(fpath3):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(fpath3))
	results.append(["修复3：体验模式禁止导入且关闭后保留原档", boost_imp_ok])

	# 4) 真实 InputEventScreenTouch 分发测试：纪念卡预览弹窗优先于纪念册滚动，关闭按钮有效且不误触下层；滚动上限钳位；轻抚拖动只结算一次
	var _send_touch := func(gpos: Vector2, is_pressed: bool) -> void:
		var tev := InputEventScreenTouch.new()
		var tvs := Vector2(get_viewport().get_visible_rect().size)
		var tsc := minf(tvs.x / W, tvs.y / H)
		var toff := (tvs - Vector2(W, H) * tsc) * 0.5
		tev.position = gpos * tsc + toff if tsc > 0.001 else gpos
		tev.pressed = is_pressed
		_input(tev)
	var _send_drag := func(gpos: Vector2) -> void:
		var tdrag := InputEventScreenDrag.new()
		var tvs2 := Vector2(get_viewport().get_visible_rect().size)
		var tsc2 := minf(tvs2.x / W, tvs2.y / H)
		var toff2 := (tvs2 - Vector2(W, H) * tsc2) * 0.5
		tdrag.position = gpos * tsc2 + toff2 if tsc2 > 0.001 else gpos
		_input(tdrag)

	profile_sel = "kimi"
	detail_state.get_real_role_state("kimi")["scenic_endings"] = {"last_train": "2026-12-17", "unturned_night": "2026-12-18"}
	open_detail()
	# 触摸打开顶部礼盒 → 切到纪念册 → 触摸第一张纪念卡打开预览 → 触摸「关闭预览」按钮
	_send_touch.call(_rect_of(DETAIL_LAYOUT["gift"] as Array).get_center(), true)
	_send_touch.call(_rect_of(DETAIL_LAYOUT["gift"] as Array).get_center(), false)
	_send_touch.call(Vector2(350.0, 98.0), true) # 纪念册分页
	_send_touch.call(Vector2(350.0, 98.0), false)
	# 在纪念册里大幅向上拖，验证 album_scroll 被钳位不超过 _album_max_scroll()
	_send_touch.call(Vector2(400.0, 420.0), true)
	_send_drag.call(Vector2(400.0, 80.0))
	_send_touch.call(Vector2(400.0, 80.0), false)
	var album_clamp_ok: bool = detail_ui.album_scroll >= 0.0 and detail_ui.album_scroll <= detail_ui._album_max_scroll()
	# 轻点第一张纪念卡打开预览
	_send_touch.call(Vector2(300.0, 240.0), true)
	_send_touch.call(Vector2(300.0, 240.0), false)
	var preview_opened: bool = detail_ui.preview_card_ending == "last_train"
	# 真实触摸「关闭预览」按钮 (500, 486)：必须关闭预览且不误触下层纪念册卡片
	_send_touch.call(Vector2(500.0, 486.0), true)
	_send_touch.call(Vector2(500.0, 486.0), false)
	var preview_closed_ok: bool = detail_ui.preview_card_ending == "" and detail_ui.modal == "giftbox"
	# 关闭礼盒，测试轻抚单次按压滑动过头部只结算一次
	_send_touch.call(Vector2(825.0, 96.0), true)
	_send_touch.call(Vector2(825.0, 96.0), false)
	detail_state.date_override = "2026-12-20"
	affection["pts"]["kimi"] = 555.0
	_send_touch.call(_rect_of(DETAIL_LAYOUT["interactions"][2] as Array).get_center(), true)
	_send_touch.call(_rect_of(DETAIL_LAYOUT["interactions"][2] as Array).get_center(), false)
	var hc2: Vector2 = detail_ui._current_head_ellipse_screen("kimi")["center"]
	_send_touch.call(hc2 - Vector2(80.0, 0.0), true)
	_send_drag.call(hc2)
	_send_drag.call(hc2 + Vector2(18.0, 4.0))
	_send_drag.call(hc2 + Vector2(36.0, -4.0))
	_send_touch.call(hc2 + Vector2(36.0, -4.0), false)
	var pat_drag_once_ok: bool = affection_pts("kimi") == 585 and not detail_ui.pat_active
	detail_state.date_override = ""
	close_detail()
	results.append(["修复4&5：真实触摸预览关闭/滚动钳位/滑摸单次结算", album_clamp_ok and preview_opened and preview_closed_ok and pat_drag_once_ok])

	# ---------- 阶段 2：大肥鱼兼容自检（90条语音去重 / 干净风景兜底 / 高好感旧档补领 / 体验模式隔离）----------
	var ds_val_errs := DetailContent.validate_role("deepseek")
	var ds_voices := detail_state.get_voice_catalog("deepseek")
	var ds_v_ok := ds_voices.size() == 90
	for dvi in ds_voices.size():
		var dvk := String(ds_voices[dvi]["key"])
		if dvk.begins_with("boost_") or detail_state.load_voice_stream_bounded(dvk) == null:
			ds_v_ok = false
			break
	# 大肥鱼看风景时自动切干净立绘（避免旧 bg_deepseek.png 烘焙界面残留）
	profile_sel = "deepseek"
	affection["pts"]["deepseek"] = 4000.0
	detail_state.get_real_role_state("deepseek")["outfit"] = "default"
	detail_state.get_real_role_state("deepseek")["claimed_rewards"] = {}
	open_detail()
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][3] as Array).get_center())
	var ds_scenic_clean: bool = detail_ui.scenic_active and detail_ui._effective_stage_outfit_id("deepseek") == "formal"
	detail_ui.scenic_active = false
	# 真实 4000 点旧档一键补领四档，重复一键不重发
	var ds_cl_all := detail_state.claim_all_rewards("deepseek")
	var ds_cl_dup := detail_state.claim_all_rewards("deepseek")
	var ds_reclaim_ok: bool = bool(ds_cl_all.get("ok", false)) and (ds_cl_all["claimed"] as Array).size() == 4 \
			and not bool(ds_cl_dup.get("ok", false))
	close_detail()
	results.append(["阶段2：大肥鱼90条语音去重/干净风景/4000点补领", ds_val_errs.is_empty() and ds_v_ok and ds_scenic_clean and ds_reclaim_ok])

	# ---------- 阶段 3 & 4：全员八角色内容总量 / 466条全音频 / 72章节边界 / 跨人共享代币 / 24头部热区 / 16:9&20:9触控 / 音频防串音 ----------
	var expect_voice_cnt := {
		"deepseek": 90, "chatgpt": 50, "claude": 50, "gemini": 55,
		"grok": 67, "kimi": 53, "glm": 46, "qwen": 55,
	}
	var sum_topics := 0
	var sum_branches := 0
	var sum_gifts := 0
	var sum_pats := 0
	var sum_cards := 0
	var sum_outfits := 0
	var all8_valid := true
	var sum_voices := 0
	var all466_ok := true
	var all72_ch_ok := true
	var all24_head_ok := true
	for rid8 in PLANT_ORDER:
		var r8 := String(rid8)
		if not DetailContent.validate_role(r8).is_empty():
			all8_valid = false
		var rc8 := DetailContent.get_role(r8)
		var t8: Array = rc8.get("chat_topics", [])
		sum_topics += t8.size()
		for tp in t8:
			sum_branches += (tp.get("options", []) as Array).size()
		sum_gifts += (rc8.get("gift_reactions", {}) as Dictionary).size()
		sum_pats += (rc8.get("pat_reactions", []) as Array).size()
		sum_cards += ((rc8.get("scenic", {}) as Dictionary).get("choices", []) as Array).size()
		var o8: Array = rc8.get("outfits", [])
		sum_outfits += o8.size()
		# 验证全部正篇语音计数、整数排序与可加载
		var vc8 := detail_state.get_voice_catalog(r8)
		if vc8.size() != int(expect_voice_cnt[r8]):
			all466_ok = false
		sum_voices += vc8.size()
		for vi8 in vc8.size():
			if vi8 > 0:
				var pv: Dictionary = vc8[vi8 - 1]
				var cv: Dictionary = vc8[vi8]
				if int(pv["chapter"]) > int(cv["chapter"]) or (int(pv["chapter"]) == int(cv["chapter"]) and int(pv["line_idx"]) >= int(cv["line_idx"])):
					all466_ok = false
			if detail_state.load_voice_stream_bounded(String(vc8[vi8]["key"])) == null:
				all466_ok = false
		# 核对 9 章边界（Lv2..Lv9 + ch9 3999锁/4000开）
		affection["pts"][r8] = 79.0
		if detail_state.is_chapter_unlocked_for_role(r8, 1):
			all72_ch_ok = false
		affection["pts"][r8] = 80.0
		if not detail_state.is_chapter_unlocked_for_role(r8, 1) or detail_state.is_chapter_unlocked_for_role(r8, 2):
			all72_ch_ok = false
		affection["pts"][r8] = 399.0
		if detail_state.is_chapter_unlocked_for_role(r8, 3):
			all72_ch_ok = false
		affection["pts"][r8] = 400.0
		if not detail_state.is_chapter_unlocked_for_role(r8, 3):
			all72_ch_ok = false
		affection["pts"][r8] = 1099.0
		if detail_state.is_chapter_unlocked_for_role(r8, 5):
			all72_ch_ok = false
		affection["pts"][r8] = 1100.0
		if not detail_state.is_chapter_unlocked_for_role(r8, 5):
			all72_ch_ok = false
		affection["pts"][r8] = 2999.0
		if detail_state.is_chapter_unlocked_for_role(r8, 8):
			all72_ch_ok = false
		affection["pts"][r8] = 3000.0
		if not detail_state.is_chapter_unlocked_for_role(r8, 8):
			all72_ch_ok = false
		affection["pts"][r8] = 3999.0
		if detail_state.is_chapter_unlocked_for_role(r8, 9):
			all72_ch_ok = false
		affection["pts"][r8] = 4000.0
		if not detail_state.is_chapter_unlocked_for_role(r8, 9):
			all72_ch_ok = false
		# 核对 3 套外观（共 24 个头部热区）落位与命中/空白区分
		profile_sel = r8
		detail_tab = "dress"
		for oo in o8:
			detail_ui.dress_preview_id = String(oo["id"])
			var hel := detail_ui._current_head_ellipse_screen(r8)
			var hc8: Vector2 = hel["center"]
			if hc8.x < 190.0 or hc8.x > 700.0 or hc8.y < 15.0 or hc8.y > 440.0 \
					or not detail_ui._point_in_head(r8, hc8) \
					or detail_ui._point_in_head(r8, Vector2(20.0, 620.0)):
				all24_head_ok = false
	detail_ui.dress_preview_id = ""
	detail_tab = "interact"
	var vol_ok: bool = all8_valid and sum_topics == 24 and sum_branches == 48 and sum_gifts == 16 \
			and sum_pats == 24 and sum_cards == 16 and sum_outfits == 24
	results.append(["阶段3：八人内容总量(24话题/48分支/16礼/24摸/16卡/24装)", vol_ok])
	results.append(["阶段3：全员466条正篇语音排序与全解码+LRU受控", all466_ok and sum_voices == 466 and voice_cache.size() <= DetailState.VOICE_CACHE_LIMIT])
	results.append(["阶段3：八人九章共72入口及3999/4000边界校验", all72_ch_ok])
	results.append(["阶段3：24个角色外观头部热区落位与边界校验", all24_head_ok])

	# 跨人同日独立首奖 + 共享代币 + 跨午夜停在选择界面只结算一次
	detail_state.date_override = "2026-12-21"
	detail_state.meta["last_settle_date"] = ""
	detail_state.roles.clear()
	affection["pts"]["kimi"] = 0.0
	affection["pts"]["grok"] = 0.0
	affection["tokens"] = 2
	save_affection()
	detail_state.settle_interaction("kimi", "chat", "x_k_chat", {"topic_id": "kimi_topic_ticket", "option_id": "ticket"})
	detail_state.settle_interaction("kimi", "present", "x_k_gift", {"gift_id": "old_ticket"})
	var g_chat := detail_state.settle_interaction("grok", "chat", "x_g_chat", {"topic_id": "grok_topic_oven", "option_id": "two_slices"})
	var g_gift := detail_state.settle_interaction("grok", "present", "x_g_gift", {"gift_id": "heat_tongs"})
	var cross_role_ok: bool = int(g_chat.get("aff_delta", 0)) == 20 and int(g_gift.get("aff_delta", 0)) == 40 and int(affection["tokens"]) == 0
	# 跨午夜停在选择界面，完成一次只结算一次
	profile_sel = "grok"
	open_detail()
	handle_detail_click(_rect_of(DETAIL_LAYOUT["interactions"][0] as Array).get_center())
	detail_state.date_override = "2026-12-22" # 跨午夜
	var g_pts_before_mid := affection_pts("grok")
	handle_detail_click((detail_ui._chat_option_rects()[0] as Rect2).get_center())
	var g_pts_after_mid := affection_pts("grok")
	detail_ui._settle_chat_now("grok") # 重复触发必须幂等忽略
	var midnight_once_ok: bool = (g_pts_after_mid - g_pts_before_mid) == 20 and affection_pts("grok") == g_pts_after_mid
	# 快速连点 3 次语音 + 退后台停音 + 16:9 / 20:9 黑边点击映射
	affection["pts"]["grok"] = 4000.0
	handle_detail_click(_rect_of(DETAIL_LAYOUT["tabs"]["voice"] as Array).get_center())
	detail_ui.voice_autoplay = true
	var g_vc := detail_state.get_voice_catalog("grok")
	detail_ui.play_voice_entry("grok", g_vc[0], true)
	detail_ui.play_voice_entry("grok", g_vc[1], true)
	detail_ui.play_voice_entry("grok", g_vc[2], true)
	var rapid3_ok: bool = detail_ui.voice_playing_key == String(g_vc[2]["key"])
	_notification(NOTIFICATION_APPLICATION_PAUSED)
	var bg_stop_ok: bool = detail_ui.voice_playing_key == "" and not detail_ui.voice_autoplay
	var p169 := screen_to_game(Vector2(1920.0 * 0.5, 1080.0 * 0.5), Vector2(1920.0, 1080.0))
	var p209_bar := screen_to_game(Vector2(10.0, 540.0), Vector2(2400.0, 1080.0))
	var aspect_ok: bool = absf(p169.x - 500.0) < 1.0 and absf(p169.y - 320.0) < 1.0 and p209_bar.x < 0.0
	detail_state.date_override = ""
	close_detail()
	results.append(["阶段4：跨人首奖/共享代币/跨午夜幂等/快点防串音/退后台停音/宽屏映射", cross_role_ok and midnight_once_ok and rapid3_ok and bg_stop_ok and aspect_ok])

	# ---------- 阶段 5：最终稳定性专项回归 ----------
	# 5-1) v4 缺角色点数 / detail 为空或残缺均拒绝且不清空现有进度；旧版 v1~v3 走独立兼容迁移
	for r5 in PLANT_ORDER:
		affection["pts"][r5] = 320.0
	affection["pts"]["deepseek"] = 1280.0
	affection["pts"]["kimi"] = 640.0
	affection["tokens"] = 7
	affection["total_gain"] = 3840.0
	var k_rs5 := detail_state.get_real_role_state("kimi")
	k_rs5["claimed_rewards"] = {"lv2_daily": true}
	k_rs5["outfit"] = "daily"
	k_rs5["scenic_endings"] = {"last_train": "2026-12-17"}
	save_affection()
	var base_v4_dict: Dictionary = JSON.parse_string(export_save())
	var bad_v4_1 := base_v4_dict.duplicate(true)
	(bad_v4_1["affection"]["pts"] as Dictionary).erase("deepseek")
	var bad_v4_2 := base_v4_dict.duplicate(true)
	(bad_v4_2["affection"]["pts"] as Dictionary)["unknown_role"] = 10.0
	var bad_v4_3 := base_v4_dict.duplicate(true)
	bad_v4_3["detail"] = {}
	var bad_v4_4 := base_v4_dict.duplicate(true)
	(bad_v4_4["detail"] as Dictionary).erase("prefs")
	var bad_v4_5 := base_v4_dict.duplicate(true)
	(bad_v4_5["detail"] as Dictionary)["prefs"] = {}
	var bad_v4_6 := base_v4_dict.duplicate(true)
	(bad_v4_6["detail"] as Dictionary).erase("roles")
	var bad_v4_7 := base_v4_dict.duplicate(true)
	(bad_v4_7["detail"]["roles"] as Dictionary)["kimi"] = {}
	var p5_rej_ok: bool = import_save(JSON.stringify(bad_v4_1)) != "ok" \
			and import_save(JSON.stringify(bad_v4_2)) != "ok" \
			and import_save(JSON.stringify(bad_v4_3)) != "ok" \
			and import_save(JSON.stringify(bad_v4_4)) != "ok" \
			and import_save(JSON.stringify(bad_v4_5)) != "ok" \
			and import_save(JSON.stringify(bad_v4_6)) != "ok" \
			and import_save(JSON.stringify(bad_v4_7)) != "ok"
	var p5_keep_ok: bool = affection_pts("deepseek") == 1280 and affection_pts("kimi") == 640 \
			and affection_pts("grok") == 320 and int(affection["tokens"]) == 7 \
			and detail_state.get_equipped_outfit("kimi") == "daily" \
			and (detail_state.get_real_role_state("kimi")["scenic_endings"] as Dictionary).size() == 1
	var p5_v2_mig := import_save(JSON.stringify({
		"kind": "dafeiyu-save", "ver": 2,
		"affection": {"pts": {"claude": 420.0}, "tokens": 5, "total_gain": 420.0}
	}))
	var p5_mig_ok: bool = p5_v2_mig == "ok" and affection_pts("claude") == 420 \
			and affection_pts("deepseek") == 0 and int(affection["tokens"]) == 5 \
			and detail_state.get_equipped_outfit("kimi") == "default"
	results.append(["阶段5-1：v4缺角色/空detail拦截且旧版独立迁移", p5_rej_ok and p5_keep_ok and p5_mig_ok])

	# 5-2) 主档截断仍可解析时不覆盖有效备份；正式档与备份档均校验完整性；连续两次主档损坏均可恢复
	affection["pts"]["kimi"] = 1350.0
	affection["pts"]["deepseek"] = 2200.0
	affection["tokens"] = 6
	affection["total_gain"] = 3550.0
	var k_rs52 := detail_state.get_real_role_state("kimi")
	k_rs52["claimed_rewards"] = {"lv2_daily": true, "lv6_frame": true}
	k_rs52["outfit"] = "daily"
	k_rs52["frame_enabled"] = true
	k_rs52["scenic_endings"] = {"last_train": "2026-12-17"}
	save_affection()
	save_affection() # 确保正式档与 .bak 均同步为最新有效档
	# 构造「截断但 ConfigFile.load() 仍返回 OK」的半写主档 + 同样残缺的 .old 档（检验备份完整性校验会跳过坏 .old 并启用好 .bak）
	var f_trunc_main := FileAccess.open(AFFECTION_SAVE, FileAccess.WRITE)
	if f_trunc_main != null:
		f_trunc_main.store_string("[meta]\nver=3\ntotal_gain=10.0\n[pts]\nkimi=10.0\n")
		f_trunc_main.close()
	var f_trunc_old := FileAccess.open(DetailState.AFFECTION_OLD, FileAccess.WRITE)
	if f_trunc_old != null:
		f_trunc_old.store_string("[pts]\nkimi=1.0\n")
		f_trunc_old.close()
	var trunc_parseable := ConfigFile.new().load(AFFECTION_SAVE) == OK
	affection["pts"]["kimi"] = 0.0
	affection["pts"]["deepseek"] = 0.0
	detail_state.roles.clear()
	load_affection()
	if FileAccess.file_exists(DetailState.AFFECTION_OLD):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DetailState.AFFECTION_OLD))
	var trunc_rec_ok: bool = trunc_parseable and affection_pts("kimi") == 1350 and affection_pts("deepseek") == 2200 \
			and int(affection["tokens"]) == 6 and detail_state.get_equipped_outfit("kimi") == "daily" \
			and _load_verified_affection_cfg(DetailState.AFFECTION_BAK, false) != null
	# 连续两次主档损坏恢复测试（中间不执行任何额外业务存档，验证首次恢复未把坏主档轮转进 .bak）
	var f_corrupt_1 := FileAccess.open(AFFECTION_SAVE, FileAccess.WRITE)
	if f_corrupt_1 != null:
		f_corrupt_1.store_string("CORRUPT_ROUND_1_NOT_INI!!!")
		f_corrupt_1.close()
	affection["pts"]["kimi"] = 0.0
	detail_state.roles.clear()
	load_affection()
	var round1_ok: bool = affection_pts("kimi") == 1350 and detail_state.get_equipped_outfit("kimi") == "daily"
	var f_corrupt_2 := FileAccess.open(AFFECTION_SAVE, FileAccess.WRITE)
	if f_corrupt_2 != null:
		f_corrupt_2.store_string("[pts]\ndeepseek=5.0\n")
		f_corrupt_2.close()
	affection["pts"]["kimi"] = 0.0
	affection["pts"]["deepseek"] = 0.0
	detail_state.roles.clear()
	load_affection()
	var round2_ok: bool = affection_pts("kimi") == 1350 and affection_pts("deepseek") == 2200 \
			and int(affection["tokens"]) == 6 and detail_state.get_equipped_outfit("kimi") == "daily" \
			and bool(detail_state.get_real_role_state("kimi").get("frame_enabled", false)) \
			and _load_verified_affection_cfg(AFFECTION_SAVE, false) != null \
			and _load_verified_affection_cfg(DetailState.AFFECTION_BAK, false) != null
	results.append(["阶段5-2：截断档保护与连续两次主档损坏恢复", trunc_rec_ok and round1_ok and round2_ok])

	# 5-3) Android NOTIFICATION_WM_GO_BACK_REQUEST 逐层退回不直接退出，且保留电脑 Esc 键行为
	var go_back_cfg_ok: bool = not bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true))
	mode = "menu"
	profile_sel = "kimi"
	profile_open = true
	story_card = {"key": "kimi", "idx": 1, "page": 0}
	open_detail()
	detail_ui.modal = "giftbox"
	detail_ui.giftbox_tab = "album"
	detail_ui.preview_card_ending = "last_train"
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST) # 1: 关闭纪念卡预览
	var gb_step1: bool = detail_ui.preview_card_ending == "" and detail_ui.modal == "giftbox" and detail_open
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST) # 2: 关闭礼盒弹窗
	var gb_step2: bool = detail_ui.modal == "" and detail_open
	detail_tab = "voice"
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST) # 3: 子页签退回互动页
	var gb_step3: bool = detail_tab == "interact" and detail_open
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST) # 4: 关闭详情页回到角色面板
	var gb_step4: bool = (not detail_open) and profile_open and story_card != null
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST) # 5: 关闭角色小剧情卡
	var gb_step5: bool = story_card == null and profile_open
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST) # 6: 关闭角色面板回到主菜单
	var gb_step6: bool = (not profile_open) and mode == "menu"
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST) # 7: 主菜单根层级不直接退出
	var gb_step7: bool = mode == "menu"
	# 验证电脑 Esc 按键输入依然逐层退回
	open_detail()
	detail_ui.modal = "giftbox"
	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.pressed = true
	esc_ev.echo = false
	_input(esc_ev)
	var pc_esc_step1: bool = detail_ui.modal == "" and detail_open
	_input(esc_ev)
	var pc_esc_step2: bool = not detail_open
	results.append(["阶段5-3：Android返回通知栈与电脑Esc共存", go_back_cfg_ok and gb_step1 and gb_step2 and gb_step3 and gb_step4 and gb_step5 and gb_step6 and gb_step7 and pc_esc_step1 and pc_esc_step2])

	# 5-4) BGM AudioStreamMP3 加载与退出清理链路就绪
	var bgm_clean_ready: bool = bgm_player != null and bgm_player.stream is AudioStreamMP3 \
			and has_method("_cleanup_audio_and_refs") and has_method("_exit_tree")
	results.append(["阶段5-4：BGM流加载与退出释放链路就绪", bgm_clean_ready])

	# 5-5) 全员 8 角色相框文案动态读取 theme.frame_title，彻底消除硬编码「夜景相框」
	var frame_title_all_ok := true
	for r55 in PLANT_ORDER:
		var rid55 := String(r55)
		var exp_ft := String((DetailContent.get_role(rid55).get("theme", {}) as Dictionary).get("frame_title", ""))
		if exp_ft == "" or exp_ft == "夜景相框" or detail_ui._role_frame_title(rid55) != exp_ft:
			frame_title_all_ok = false
			break
		profile_sel = rid55
		var rs55 := detail_state.get_real_role_state(rid55)
		rs55["claimed_rewards"] = {}
		rs55["frame_enabled"] = false
		open_detail()
		detail_ui.modal = "giftbox"
		detail_ui.giftbox_tab = "album"
		detail_toast = ""
		handle_detail_click(Vector2(689.0, 99.0)) # 未解锁点击相框按钮
		if not detail_toast.contains(exp_ft) or detail_toast.contains("夜景相框"):
			frame_title_all_ok = false
			break
		rs55["claimed_rewards"] = {"lv6_frame": true}
		detail_toast = ""
		handle_detail_click(Vector2(689.0, 99.0)) # 开启相框
		if detail_toast != ("%s已开启" % exp_ft) or detail_toast.contains("夜景相框"):
			frame_title_all_ok = false
			break
		detail_toast = ""
		handle_detail_click(Vector2(689.0, 99.0)) # 关闭相框
		if detail_toast != ("%s已关闭" % exp_ft) or detail_toast.contains("夜景相框"):
			frame_title_all_ok = false
			break
		close_detail()
	results.append(["阶段5-5：八角色相框文案读取theme.frame_title", frame_title_all_ok])

	# ---------- 阶段 6：全面优化改造专项回归 ----------
	# 6-1) 向日葵 pulse 只在产出阳光时触发；灼烧击杀僵尸当帧不继续行走
	level = 1
	reset_game()
	mode = "play"
	sun = 1000
	cooldowns = {}
	var plant_ok6 := try_plant("deepseek", 2, 2)
	var ds_p6: Dictionary = grid[2][2]
	ds_p6["pulse"] = 0.0
	ds_p6["t"] = 0.0
	update_game(0.1)
	var sun_no_idle_pulse: bool = plant_ok6 and float(ds_p6["pulse"]) <= 0.0
	# 灼烧击杀测试
	spawn_zombie("normal", 0.0)
	var bz6: Dictionary = zombies[zombies.size() - 1]
	var bz_x0 := float(bz6["x"])
	bz6["hp"] = 1.0
	bz6["burn_t"] = 1.0
	bz6["burn_dps"] = 100.0
	update_game(0.1)
	var burn_stop_ok: bool = bool(bz6["dead"]) and absf(float(bz6["x"]) - bz_x0) < 0.01
	results.append(["阶段6-1：向日葵脉冲修正与灼烧死亡停步", sun_no_idle_pulse and burn_stop_ok])

	# 6-2) 战斗内暂停/恢复、拦截种植、Android 返回键开关暂停菜单
	paused = false
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var p6_paused: bool = paused and mode == "play"
	cooldowns = {}
	sun = 1000
	var p6_block_plant: bool = not try_plant("qwen", 3, 3)
	_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	var p6_resumed: bool = (not paused) and mode == "play"
	toggle_pause()
	var p6_btn_resume := handle_pause_click(Vector2(W * 0.5, (H - 292.0) * 0.5 + 108.0))
	var p6_pause_ok: bool = p6_paused and p6_block_plant and p6_resumed and p6_btn_resume and not paused
	# 6-3) 阳光收集触发飞行弧线特效
	suns = [{"x": 300.0, "y": 300.0, "ty": 300.0, "value": 25, "life": 0.0}]
	sun_fly_fx.clear()
	handle_click(Vector2(300.0, 300.0))
	var p6_sun_fly_ok: bool = sun_fly_fx.size() == 1 and suns.is_empty()
	update_game(0.6)
	p6_sun_fly_ok = p6_sun_fly_ok and sun_fly_fx.is_empty()
	results.append(["阶段6-2：战斗暂停菜单/返回键切换/阳光飞收弧线", p6_pause_ok and p6_sun_fly_ok])

	# 6-4) 塔防倍速切换、短名全覆盖、拆除返还 70% 算力
	level = 6
	reset_game()
	mode = "play"
	game_speed = 1
	var tspd_r := td_speed_btn_rect()
	handle_td_click(tspd_r.get_center())
	var td_spd2: bool = game_speed == 2
	handle_td_click(tspd_r.get_center())
	var td_spd3: bool = game_speed == 3
	handle_td_click(tspd_r.get_center())
	var td_spd1: bool = game_speed == 1
	var td_names_ok: bool = TD_SHORT_NAMES.size() == TD_KEYS.size()
	var slot0: Dictionary = td["slots"][0]
	slot0["towers"] = [{"key": "qwen", "level": 1, "cd": 0.0}]
	td["coins"] = 100.0
	td["sel_slot"] = 0
	var refund_exp := td_sell_cost(slot0["towers"][0])
	# 计算拆除按钮位置（1 座普通塔）
	var s_pw := 230.0
	var s_px := W - s_pw - 12.0
	var s_ph := 56.0 + 19.0
	var s_py := H - s_ph - 62.0
	handle_td_click(Vector2(s_px + 142.0 + 39.0, s_py + s_ph - 40.0 + 16.0))
	var td_sell_ok: bool = (slot0["towers"] as Array).is_empty() and int(td["coins"]) == 100 + refund_exp and int(td["sel_slot"]) == -1
	results.append(["阶段6-3：塔防倍速/短名/拆除返还70%", td_spd2 and td_spd3 and td_spd1 and td_names_ok and refund_exp == 70 and td_sell_ok])

	# 6-5) StyleBoxFlat 缓存与发光贴图缓存就绪且可正常清空
	var gtex6 := _get_glow_tex()
	var cache_ok: bool = gtex6 != null and gtex6.get_width() == 128 and gtex6.get_height() == 128 \
			and td_path_poly.size() == TD_PATH.size() + 1
	results.append(["阶段6-4：光晕贴图缓存与TD路径折线缓存就绪", cache_ok])
	level = 1
	paused = false
	mode = "menu"

	# 还原累计胜利局数
	stats_wins = wins_initial
	save_wins()

	var passed := 0
	for r in results:
		var ok := bool(r[1])
		if ok:
			passed += 1
		print("[自检] %-12s %s" % [r[0], "PASS" if ok else "FAIL"])
	print("[自检] 通过 %d / %d" % [passed, results.size()])
	_quit_cleanly(0 if passed == results.size() else 1)


func reset_game() -> void:
	# 每局重新计数（退出/重开都算新的一局）
	aff_match_reset()
	sun = start_sun
	game_time = 0.0
	paused = false
	grid = []
	for r in ROWS:
		var row_arr: Array = []
		for c in COLS:
			row_arr.append(null)
		grid.append(row_arr)
	plants = []
	zombies = []
	projectiles = []
	suns = []
	particles = []
	mowers = []
	for r in ROWS:
		mowers.append({"row": r, "x": HOUSE_X, "run": false, "used": false})
	boss = null
	boss_shake = 0.0
	screen_shake = 0.0
	sun_fly_fx = []
	dmg_texts = []
	ally = null
	vfx = []
	endless = null
	bungees = []
	bungee_t = 12.0
	pole_t = 0.0
	td = null
	td_path_init()
	if is_td():
		var td_slots: Array = []
		for i in TD_SLOTS.size():
			td_slots.append({"i": i, "x": TD_SLOTS[i].x, "y": TD_SLOTS[i].y,
					"boost": TD_BOOST_SLOTS.has(i), "towers": []})
		td = {
			"coins": float(TD_CFG["start_coins"]), "base_hp": float(TD_CFG["base_hp"]),
			"base_max_hp": float(TD_CFG["base_hp"]),
			"wave": 0, "wave_t": float(TD_CFG["prepar_time"]),
			"spawn_q": [], "spawn_t": 0.0,
			"slots": td_slots, "enemies": [], "shots": [], "fx": [],
			"sel_slot": -1, "sel_key": "", "finished": false,
			"base_shake": 0.0, "hurt_t": 0.0, "kills": 0,
		}
	if is_endless():
		endless = {"wave": 0, "next_t": float(ENDLESS_CFG["first_wave"]), "best": load_endless_best()}
	if is_duel():
		boss = {
			"hp": float(DUEL_CFG["boss_hp"]), "max_hp": float(DUEL_CFG["boss_hp"]),
			"x": LAWN_X + LAWN_W + 24.0,
			"y": LAWN_Y + LAWN_H * 0.5,
			"t": 0.0, "flash": 0.0,
			"summon_t": 4.0, "stomp_t": 11.0, "fire_t": 13.0,
			"freeze_t": 0.0, "slow_t": 0.0,
			"bucket_t": 20.0, "rain_t": 15.0, "rage": false,
			"rain_pending": [], "spawn_q": [],
			"dead": false, "death_t": 0.0,
		}
		ally = {
			"hp": float(ALLY_CFG["hp"]), "max_hp": float(ALLY_CFG["hp"]),
			"t": 0.0, "anim": 0.0, "flash": 0.0, "dead": false, "death_t": 0.0,
			"atk_cd": 0.6, "skill_cd": 3.0, "skill_idx": 0,
			"shield_t": 0.0, "heal_t": 0.0, "cast_t": 0.0, "cast_kind": "",
		}
		banner_text = enemy_boss_name() + "：来吧，让我看看你的算力！"
		banner_time = 3.4
		sfx("boss")
	elif level == 2:
		boss = {
			"hp": float(BOSS_CFG["hp"]), "max_hp": float(BOSS_CFG["hp"]),
			"x": LAWN_X + LAWN_W + 24.0,
			"y": LAWN_Y + LAWN_H * 0.5,
			"t": 0.0, "flash": 0.0,
			"summon_t": 5.0, "stomp_t": 9.0, "fire_t": 12.0,
			"dead": false, "death_t": 0.0,
		}
		banner_text = "僵王博士来袭！"
		banner_time = 3.0
	wave_index = 0
	spawned_total = 0
	killed_total = 0
	sky_sun_timer = 3.0
	selected_card = ""
	shovel = false
	cooldowns = {}
	banner_text = ""
	banner_time = 0.0
	affection_session_reset()
	level_flash = INTRO_LEVEL_HOLD
	aff_up = null
	aff_bubble = null
	if is_endless():
		banner_text = "无尽模式：撑住！"
		banner_time = 2.6
	if is_td():
		banner_text = "塔防模式：用 8 位 AI 娘守住萝卜！"
		banner_time = 3.2
	mode = "play"
	harbor.battle.reset()


## 计算格子中心 X
func cell_cx(col: int) -> float:
	return LAWN_X + col * CELL_W + CELL_W * 0.5


## 计算格子中心 Y
func cell_cy(row: int) -> float:
	return LAWN_Y + row * CELL_H + CELL_H * 0.5


# ============================================================
# 八、种植
# ============================================================

func can_afford(key: String) -> bool:
	if key == harbor.battle.blocked: return false
	# 开挂模式下任何角色都买得起
	if gm_mode:
		return true
	return sun >= int(PLANTS[key]["cost"])


func is_ready(key: String) -> bool:
	# 开挂模式下没有冷却
	if gm_mode:
		return true
	return float(cooldowns.get(key, 0.0)) <= 0.0


## 尝试在指定格种植；成功返回 true
func try_plant(key: String, row: int, col: int) -> bool:
	if mode != "play" or paused:
		return false
	if not PLANTS.has(key):
		return false
	if grid[row][col] != null:
		return false
	if not can_afford(key) or not is_ready(key):
		return false

	var def: Dictionary = PLANTS[key]
	# 开挂模式不扣阳光、不进入冷却
	if not gm_mode:
		sun -= int(def["cost"])
		cooldowns[key] = float(def["cd"]) * affection_cd_mul(key) * pow(0.82,harbor.battle.buffs[2])

	var p := {
		"key": key,
		"def": def,
		"row": row,
		"col": col,
		"x": cell_cx(col),
		"y": cell_cy(row),
		"hp": round(float(def["hp"]) * affection_stat_mul(key) * endless_plant_hp_mul()),
		"max_hp": round(float(def["hp"]) * affection_stat_mul(key) * endless_plant_hp_mul()),
		"t": 0.0,
		"cd": 0.0,
		"state": "idle",
		"chew_t": 0.0,
		"fuse": float(def.get("fuse", 1.0)),
		"flash": 0.0,
		"born": 0.0,
		"drop": 1.0,     # 落下动作
		"kick": 0.0,     # 出手后坐
		"pulse": 0.0,    # 产出脉冲
		"lunge": 0.0,    # 吞噬前扑
	}
	grid[row][col] = p
	affection_gain_capped(key, 1.0, "plant")
	var daily_bonus := affection_daily_bonus(key)
	if daily_bonus > 0:
		affection_gain(key, float(daily_bonus))
		add_floating_text(float(p["x"]), _text_y(float(p["y"]) - 110.0),
				"今日首用 +%d" % daily_bonus, Color("ff9ec4"))
	affection_greet(key, float(p["x"]), float(p["y"]) - 80.0)
	plants.append(p)
	sfx("plant")
	return true


func remove_plant(p: Dictionary) -> void:
	grid[int(p["row"])][int(p["col"])] = null
	plants.erase(p)


func add_sun(x: float, y: float, ty: float, value: int) -> void:
	suns.append({"x": x, "y": y, "ty": ty, "value": value, "life": 0.0})


# ============================================================
# 九、音效（Godot 内置音频流合成，无外部文件）
# ============================================================

var _sfx_player: AudioStreamPlayer


## 播放一个简单的合成音效；[param type] 为音效类型
func sfx(type: String) -> void:
	var stream: AudioStream = sfx_streams.get(type, null)
	if stream == null:
		return
	var vol_lin: float = {
		"plant": 0.55, "shoot": 0.22, "ice": 0.30, "sun": 0.45, "boom": 0.55,
		"eat": 0.30, "click": 0.30, "shovel": 0.45, "boss": 0.55, "wave": 0.45,
		"win": 0.50, "lose": 0.50,
	}.get(type, 0.4)
	if detail_state != null:
		vol_lin *= detail_state.effective_sfx_vol()
		if vol_lin <= 0.001:
			return
	var db := linear_to_db(maxf(vol_lin, 0.001))
	# 找一个空闲播放器，都忙就复用第一个
	var target: AudioStreamPlayer = null
	for pl in sfx_players:
		if not pl.playing:
			target = pl
			break
	if target == null:
		if sfx_players.is_empty():
			var np := AudioStreamPlayer.new()
			add_child(np)
			sfx_players.append(np)
		target = sfx_players[0]
	target.stream = stream
	target.volume_db = db
	target.play()


# ============================================================
# 十、更新逻辑
# ============================================================

## 每帧同步 BGM 暂停状态（play 模式暂停，其余继续；不重置位置）
func update_bgm() -> void:
	if bgm_player == null:
		return
	bgm_player.stream_paused = (mode == "play")


func _process(delta: float) -> void:
	harbor.tick(delta)
	frame_count += 1
	update_bgm()
	if boost_dialog_phase != "":
		boost_dialog_tick(delta)
	if story_reader_open:
		reader_tick(delta)
	if detail_open and detail_ui != null:
		detail_ui.tick(delta)
	if story_list_open and Input.is_action_just_pressed("ui_cancel"):
		story_list_esc()
	if aff_boost_pwd_open and Input.is_action_just_pressed("ui_cancel"):
		close_aff_boost_prompt()
	menu_ambient_t += delta
	if demo_mode and not demo_done and frame_count >= 3:
		run_demo()
	update_intro(delta)
	if detail_toast_t > 0.0:
		detail_toast_t = maxf(0.0, detail_toast_t - delta)
	if level_flash > 0.0:
		level_flash = maxf(0.0, level_flash - delta)
	var dt := delta * float(game_speed)
	if not harbor.battle.blocking():
		update_game(dt)
	if not selftest_mode and mode in ["win","lose"] and not harbor.battle.ended: harbor.battle.finish()
	queue_redraw()
	if shot_path != "" and not shot_taken and frame_count >= shot_frames:
		shot_taken = true
		capture_and_quit()


## 演示布置：直接开一局并种下一排角色，用于截图/自检
func run_demo() -> void:
	demo_done = true
	reset_game()
	sun = 4000
	# 每项为 [卡片序号, 列, 行]
	var plan := [
		[0, 0, 0], [0, 1, 1], [0, 2, 2],
		[1, 3, 0], [1, 4, 2],
		[2, 3, 1],
		[3, 7, 2],
		[4, 5, 0],
		[5, 6, 4],
		[7, 2, 4],
	]
	for item in plan:
		cooldowns = {}
		try_plant(PLANT_ORDER[int(item[0])], int(item[2]), int(item[1]))
	game_time = 26.0
	# 第六关塔防：演示时先造好几座塔，并让第一波快点来
	if is_td() and td != null:
		var demo_builds := [[0, "qwen"], [1, "deepseek"], [4, "kimi"],
				[5, "claude"], [7, "chatgpt"], [8, "gemini"], [11, "grok"], [12, "glm"]]
		for bi in demo_builds.size():
			var bslot: Dictionary = td["slots"][int(demo_builds[bi][0])]
			bslot["towers"] = [{"key": String(demo_builds[bi][1]), "level": 1 + bi % 2, "cd": 0.0}]
		# 强化塔位（3/5/8）再叠第二座，截图能看到双塔 + 双行升级面板
		var boost_extra := [[3, "qwen"], [5, "kimi"], [8, "claude"]]
		for be in boost_extra.size():
			var bslot2: Dictionary = td["slots"][int(boost_extra[be][0])]
			bslot2["towers"].append({"key": String(boost_extra[be][1]), "level": 1, "cd": 0.0})
		td["sel_slot"] = 5
		td["coins"] = 760.0
		td["wave_t"] = 0.4
		# 演示：直接铺一大波 8 种僵尸，方便截图看清疾行/撑杆/巨力
		td["wave"] = 11
		var demo_types := ["normal", "flag", "cone", "bucket", "runner", "pole", "brute"]
		for zi in 34:
			var ztype2: String = demo_types[zi % demo_types.size()]
			var zdef: Dictionary = TD_ENEMY[ztype2]
			var hp_mul2 := 1.0 + 11.0 * 0.13
			td["enemies"].append({"type": ztype2,
					"skin_key": zombie_skin_pick_key(),
					"prog": 60.0 + float(zi) * 52.0, "off": (randf() - 0.5) * 18.0,
					"slow_t": 0.0, "flash": 0.0, "walk": randf() * 5.0,
					"hp": round(float(zdef["hp"]) * hp_mul2),
					"max_hp": round(float(zdef["hp"]) * hp_mul2),
					"speed": float(zdef["speed"]), "dmg": float(zdef["dmg"]),
					"reward": int(zdef["reward"]), "dead": false, "death_t": 0.0})
	# 好感度演示：制造一次升级弹窗 + 进度条（截图用；技能截图时跳过，免得挡住 Boss 血条）
	if not is_td() and cli_skill < 0 and not cli_bossbucket and not cli_bossrain:
		affection["pts"]["qwen"] = 79.0
		affection_gain("qwen", 2.0)
		affection["pts"]["deepseek"] = 420.0
		affection["pts"]["kimi"] = 1200.0
		affection_session_add("deepseek", 12.0)
		affection_session_add("kimi", 6.0)
	# 水塘地图：让蹦极僵尸早点出现（截图/演示用）
	if is_water_map():
		bungee_t = 0.3
	# 第四关：让互殴立刻进入战斗（普攻 + 技能都早一点触发，方便截图）
	if is_duel() and ally != null:
		ally["atk_cd"] = 0.15
		ally["skill_cd"] = 0.35
		ally["skill_idx"] = 0 if cli_skill < 0 else cli_skill
		banner_text = ""
		banner_time = 0.0
		if cli_bossbucket or cli_bossrain:
			ally["skill_cd"] = 99.0
		if cli_bossbucket:
			boss["bucket_t"] = 0.05
		if cli_bossrain:
			boss["rain_t"] = 0.05
			for rr in ROWS:
				for cc in COLS:
					var pk := String(PLANT_ORDER[(rr * COLS + cc) % PLANT_ORDER.size()])
					var pkind := String(PLANTS[pk]["kind"])
					if pkind == "bomb" or pkind == "rowbomb":
						pk = "qwen"
					try_plant(pk, rr, cc)
		# 技能截图：先摆几只僵尸，让雷霆/熔岩/寒冰有目标
		if cli_skill >= 0:
			for zi in 6:
				spawn_test_zombie("normal", zi % ROWS, LAWN_X + 560.0 - float(zi) * 70.0)
	# 需要截图结算界面时直接切过去
	if end_mode == "win":
		banner_text = ""
		banner_time = 0.0
		game_time = 196.3
		killed_total = total_zombies
		if is_td() and td != null:
			game_time = 208.4
			td["kills"] = 68
			td["wave"] = 12
		mode = "win"
	elif end_mode == "lose":
		banner_text = ""
		banner_time = 0.0
		game_time = 88.1
		killed_total = 14
		if is_td() and td != null:
			td["kills"] = 23
			td["wave"] = 7
			td["base_hp"] = 0.0
		mode = "lose"
	print("[演示] 已种下 %d 个角色，阳光 %d，模式=%s" % [plants.size(), sun, mode])


## 截取当前视口并退出
func capture_and_quit() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(shot_path)
	print("[截图] %s -> %s" % [shot_path, "OK" if err == OK else str(err)])
	_cleanup_audio_and_refs()
	await get_tree().process_frame
	_quit_cleanly(0)


func update_game(dt: float) -> void:
	if mode != "play" or paused:
		return

	game_time += dt
	# 第六关：塔防走独立更新逻辑
	if is_td():
		update_td(dt)
		return

	# 卡片冷却（开挂模式下恒为就绪）
	if not gm_mode:
		for k in cooldowns.keys():
			if float(cooldowns[k]) > 0.0:
				cooldowns[k] = maxf(0.0, float(cooldowns[k]) - dt)
	# 横幅
	if banner_time > 0.0:
		banner_time -= dt
		if banner_time <= 0.0:
			banner_text = ""
	if aff_up != null:
		aff_up["t"] = float(aff_up["t"]) - dt
		if float(aff_up["t"]) <= 0.0:
			aff_up = null
	if aff_bubble != null:
		aff_bubble["t"] = float(aff_bubble["t"]) - dt
		if float(aff_bubble["t"]) <= 0.0:
			aff_bubble = null

	# 天降阳光
	if not is_night():
		sky_sun_timer -= dt
	if not is_night() and sky_sun_timer <= 0.0:
		sky_sun_timer = SKY_SUN_INTERVAL + randf() * 2.0
		var x := LAWN_X + 60.0 + randf() * (LAWN_W - 120.0)
		add_sun(x, -20.0, LAWN_Y + 40.0 + randf() * (LAWN_H - 80.0), SUN_VALUE)

	if boss_shake > 0.0:
		boss_shake = maxf(0.0, boss_shake - dt * 2.0)
		screen_shake = maxf(screen_shake, boss_shake * 0.65)
	if boss != null:
		update_boss(dt)
	if is_duel():
		update_duel(dt)
	if is_endless():
		update_endless(dt)
	if is_water_map():
		bungee_t -= dt
		if bungee_t <= 0.0:
			spawn_bungee()
			bungee_t = 15.0 + randf() * 7.0
		update_bungees(dt)
		pole_t += dt
		if pole_t > 18.0 and zombies.size() < 40 and not (harbor.battle.kind=="daily" and int(endless.wave)>=10):
			pole_t = 0.0
			spawn_zombie("pole", 0.2)
	update_vfx(dt)

	# 波次调度
	while level == 1 and wave_index < WAVES.size() and game_time >= float(WAVES[wave_index]["at"]):
		var wave: Dictionary = WAVES[wave_index]
		var delay := 0.0
		for item in wave["list"]:
			var ztype: String = item[0]
			var count := int(item[1])
			for i in count:
				spawn_zombie(ztype, delay)
				delay += 0.55 + randf() * 0.5
		if wave_index == WAVES.size() - 1:
			banner_text = "最后一波僵尸来袭！"
			banner_time = 3.0
		elif wave_index == 5:
			banner_text = "一大波僵尸正在接近……"
			banner_time = 2.6
		wave_index += 1

	# 角色行为
	for p in plants.duplicate():
		if not plants.has(p):
			continue
		if float(p["born"]) < 1.0:
			p["born"] = minf(1.0, float(p["born"]) + dt * 4.0)
		if float(p.get("drop", 0.0)) > 0.0:
			p["drop"] = maxf(0.0, float(p["drop"]) - dt / 0.32)
		if float(p.get("kick", 0.0)) > 0.0:
			p["kick"] = maxf(0.0, float(p["kick"]) - dt)
		if float(p.get("pulse", 0.0)) > 0.0:
			p["pulse"] = maxf(0.0, float(p["pulse"]) - dt)
		if float(p.get("lunge", 0.0)) > 0.0:
			p["lunge"] = maxf(0.0, float(p["lunge"]) - dt)
		if float(p["flash"]) > 0.0:
			p["flash"] = float(p["flash"]) - dt
		var def: Dictionary = p["def"]
		var kind: String = def["kind"]

		if kind == "sun":
			p["t"] = float(p["t"]) + dt
			if float(p["t"]) >= float(def["sun_interval"]):
				p["t"] = 0.0
				add_sun(float(p["x"]) + (randf() - 0.5) * 18.0, float(p["y"]) - 18.0,
						float(p["y"]) + 16.0, int(round(float(def["sun_value"]) * affection_stat_mul(String(p["key"])))))
				affection_gain_capped(String(p["key"]), 0.4, "plant")
				p["flash"] = 0.25
				p["pulse"] = 0.35
		elif kind == "shooter":
			p["cd"] = float(p["cd"]) - dt
			var has_target := false
			for z in zombies:
				if not z["dead"] and int(z["row"]) == int(p["row"]) and float(z["x"]) > float(p["x"]) - 20.0:
					has_target = true
					break
			if harbor.battle.kind=="boss" and boss!=null and not boss.dead: has_target=true
			if has_target and float(p["cd"]) <= 0.0:
				p["cd"] = float(def["interval"])
				p["flash"] = 0.18
				p["kick"] = 0.12
				var shots := int(def["shots"]) * (2 if harbor.battle.twin > 0 else 1)
				for s in shots:
					projectiles.append({
						"x": float(p["x"]) + 22.0 + s * 14.0,
						"y": float(p["y"]) - 30.0,
						"row": int(p["row"]),
						"dmg": round(float(def["dmg"]) * affection_stat_mul(String(p["key"])) * endless_plant_dmg_mul()),
						"freeze": bool(def.get("freeze", false)),
						"speed": 430.0,
						"src": String(p["key"]),
					})
				sfx("shoot")
		elif kind == "bomb" or kind == "rowbomb":
			p["fuse"] = float(p["fuse"]) - dt
			if float(p["fuse"]) <= 0.0:
				explode(p)
		elif kind == "chomper":
			if String(p["state"]) == "chew":
				p["chew_t"] = float(p["chew_t"]) - dt
				if float(p["chew_t"]) <= 0.0:
					p["state"] = "idle"
			else:
				var target = null
				for z in zombies:
					if z["dead"] or int(z["row"]) != int(p["row"]):
						continue
					var d := float(z["x"]) - float(p["x"])
					if d > -20.0 and d < float(def["range"]) * CELL_W:
						if target == null or float(z["x"]) < float(target["x"]):
							target = z
				if target != null:
					harbor.battle.damage(p.key,target.hp,target.hp)
					killed_total += 1
					target["dead"] = true
					target["death_t"] = 0.0
					p["state"] = "chew"
					p["flash"] = 0.3
					p["lunge"] = 0.35
					p["kick"] = 0.2
					p["chew_t"] = float(def["chew"]) * affection_cd_mul(String(p["key"]))
					add_floating_text(float(p["x"]) + 30.0, _text_y(float(p["y"]) - 96.0),
							"吞噬！", Color("b6f36b"))
					affection_gain_capped(String(p["key"]), 3.0, "kill")
					sfx("eat")

	# 子弹
	for pr in projectiles.duplicate():
		pr["x"] = float(pr["x"]) + float(pr["speed"]) * dt
		if float(pr["x"]) > LAWN_X + LAWN_W + 40.0:
			projectiles.erase(pr)
			continue
		# Boss 火球：沿途烧毁植物，最多 3 棵
		if bool(pr.get("fire", false)):
			var burn = null
			for pl in plants:
				if int(pl["row"]) != int(pr["row"]):
					continue
				if float(pr["x"]) <= float(pl["x"]) + 30.0 and float(pr["x"]) >= float(pl["x"]) - 30.0:
					burn = pl
					break
			if burn != null:
				add_floating_text(float(burn["x"]), _text_y(float(burn["y"]) - 80.0),
						"烧毁", Color("ff7a3d"))
				remove_plant(burn)
				pr["hits"] = int(pr.get("hits", 0)) + 1
				burst(float(pr["x"]), float(pr["y"]), Color("ff9a3d"), 12, 1.6)
				if int(pr["hits"]) >= 3:
					projectiles.erase(pr)
					continue
			if float(pr["x"]) < LAWN_X - 40.0:
				if is_duel():
					damage_ally(float(DUEL_CFG["fire_dmg"]), "僵王火球")
					burst(LAWN_X + 8.0, float(pr["y"]), Color("ff9a3d"), 16, 1.6)
				projectiles.erase(pr)
				continue
			continue
		# 打到 Boss
		if boss != null and not bool(boss["dead"]) and float(pr["x"]) >= float(boss["x"]) - 70.0:
			pr.dmg = harbor.battle.damage(pr.get("src",""),pr.dmg,boss.hp)
			boss["hp"] = float(boss["hp"]) - float(pr["dmg"])
			add_damage_text(boss, float(pr["x"]), float(pr["y"]) - 26.0, float(pr["dmg"]), Color("ff9a3d"))
			if String(pr.get("src", "")) != "":
				affection_gain_capped(String(pr["src"]), float(pr["dmg"]) / 400.0, "kill")
			boss["flash"] = 0.12
			projectiles.erase(pr)
			burst(float(pr["x"]), float(pr["y"]),
					Color("8fd8ff") if bool(pr["freeze"]) else Color("b6e37a"), 4, 1.0)
			if float(boss["hp"]) <= 0.0:
				boss["hp"] = 0.0
				boss["dead"] = true
				boss["death_t"] = 0.0
				banner_text = "僵王博士倒下了！"
				banner_time = 3.0
			continue
		var hit_z = null
		for z in zombies:
			if z["dead"] or int(z["row"]) != int(pr["row"]):
				continue
			if float(pr["x"]) >= float(z["x"]) - 26.0 and float(pr["x"]) <= float(z["x"]) + 26.0:
				if hit_z == null or float(z["x"]) < float(hit_z["x"]):
					hit_z = z
		if hit_z != null:
			damage_zombie(hit_z, float(pr["dmg"]), String(pr.get("src", "")))
			if bool(pr["freeze"]):
				hit_z["slow_t"] = 4.0
			projectiles.erase(pr)
			burst(float(pr["x"]), float(pr["y"]),
					Color("8fd8ff") if bool(pr["freeze"]) else Color("b6e37a"), 4, 1.0)

	# 僵尸
	for z in zombies.duplicate():
		if z["dead"]:
			z["death_t"] = float(z["death_t"]) + dt
			if float(z["death_t"]) > 0.9:
				zombies.erase(z)
			continue

		if z.get("stop_t",0.0)>0:
			z.stop_t -= dt
			continue
		if float(z["slow_t"]) > 0.0:
			z["slow_t"] = float(z["slow_t"]) - dt
		if float(z["flash"]) > 0.0:
			z["flash"] = float(z["flash"]) - dt
		z["walk"] = float(z["walk"]) + dt
		# 灼烧（熔岩喷发）
		if float(z.get("burn_t", 0.0)) > 0.0:
			z["burn_t"] = float(z["burn_t"]) - dt
			z["hp"] = float(z["hp"]) - harbor.battle.damage("",float(z.get("burn_dps",0.0))*dt,z.hp)
			if randf() < dt * 10.0:
				burst(float(z["x"]), cell_cy(int(z["row"])) - 40.0, Color("ff8a2a"), 2, 1.0)
			if float(z["hp"]) <= 0.0 and not bool(z["dead"]):
				z["hp"] = 0.0
				z["dead"] = true
				z["death_t"] = 0.0
				killed_total += 1
				burst(float(z["x"]), cell_cy(int(z["row"])), Color("ff8a2a"), 8, 1.2)
				continue

		var front_x := float(z["x"]) - 22.0
		var col := int(floor((front_x - LAWN_X) / CELL_W))
		var target_plant = null
		if col >= 0 and col < COLS:
			target_plant = grid[int(z["row"])][col]

		# 撑杆跳僵尸：遇到第一株植物直接撑杆跳过去（不啃）
		if String(z["type"]) == "pole" and not bool(z.get("vaulted", false)) and target_plant != null:
			var dx0 := float(z["x"]) - cell_cx(col)
			if dx0 < CELL_W * 0.62:
				z["vaulted"] = true
				z["vault_t"] = 0.62
				z["vault_start"] = float(z["x"])
				z["vault_end"] = float(z["x"]) - CELL_W * 1.25
				z["eating"] = false
				banner_text = "撑杆跳僵尸越过了防线！"
				banner_time = 1.4
				sfx("wave")
				for i in 8:
					burst(float(z["x"]), cell_cy(int(z["row"])) - 20.0, Color("c8b48a"), 2, 1.0)
		if float(z.get("vault_t", 0.0)) > 0.0:
			z["vault_t"] = float(z["vault_t"]) - dt
			var vk := 1.0 - maxf(0.0, float(z["vault_t"])) / 0.62
			z["x"] = float(z["vault_start"]) + (float(z["vault_end"]) - float(z["vault_start"])) * vk
			z["walk"] = float(z["walk"]) + dt * 2.0
			continue

		var slow_factor := 0.45 if float(z["slow_t"]) > 0.0 else 1.0
		if target_plant != null:
			var dx := float(z["x"]) - cell_cx(col)
			if dx < CELL_W * 0.62:
				if harbor.battle.guard>0: continue
				z["eating"] = true
				target_plant["hp"] = float(target_plant["hp"]) - float(z["def"]["dps"]) * zombie_dmg_mul() * dt
				add_damage_text(target_plant, float(target_plant["x"]),
						_text_y(float(target_plant["y"]) - 84.0), float(z["def"]["dps"]) * zombie_dmg_mul() * dt, Color("ff7a6b"))
				z["chomp"] = float(z["chomp"]) + dt
				if randf() < dt * 2.0:
					sfx("eat")
				if float(target_plant["hp"]) <= 0.0:
					remove_plant(target_plant)
					z["eating"] = false
			else:
				z["eating"] = false
				z["x"] = float(z["x"]) - float(z["def"]["speed"]) * float(z.get("speed_mul", 1.0)) * slow_factor * dt
		else:
			z["eating"] = false
			z["x"] = float(z["x"]) - float(z["def"]["speed"]) * float(z.get("speed_mul", 1.0)) * slow_factor * dt

		# 突破草地 -> 触发小推车 / 失败
		if float(z["x"]) < LAWN_X + 6.0:
			var m = null
			for mm in mowers:
				if int(mm["row"]) == int(z["row"]):
					m = mm
					break
			if m != null:
				if not bool(m["used"]) and not bool(m["run"]):
					m["run"] = true
					screen_shake = maxf(screen_shake, 0.45)
				elif bool(m["used"]):
					if is_duel():
						damage_ally(float(DUEL_CFG["breach_dmg"]), "僵尸突破防线")
						z["dead"] = true
						z["death_t"] = 0.0
						burst(LAWN_X + 10.0, cell_cy(int(z["row"])), Color("ff7a6b"), 14, 1.4)
						screen_shake = maxf(screen_shake, 0.55)
					else:
						mode = "lose"
						if is_endless() and endless != null:
							var rec: Dictionary = endless["best"]
							if game_time > float(rec["time"]) or int(endless["wave"]) > int(rec["wave"]):
								endless["best"] = {
									"time": maxf(float(rec["time"]), round(game_time)),
									"wave": maxi(int(rec["wave"]), int(endless["wave"])),
								}
								if harbor.battle.kind=="": save_endless_best(endless["best"])

	# 小推车
	for m in mowers:
		if not bool(m["run"]):
			continue
		m["x"] = float(m["x"]) + 620.0 * dt
		for z in zombies:
			if not z["dead"] and int(z["row"]) == int(m["row"]) and absf(float(z["x"]) - float(m["x"])) < 42.0:
				damage_zombie(z, 9999.0)
		if float(m["x"]) > W + 60.0:
			m["run"] = false
			m["used"] = true

	# 震屏衰减 + 阳光收集飞行特效
	if screen_shake > 0.0:
		screen_shake = maxf(0.0, screen_shake - dt * 2.8)
	for sf in sun_fly_fx.duplicate():
		sf["t"] = float(sf["t"]) + dt
		if float(sf["t"]) >= float(sf["dur"]):
			sun_fly_fx.erase(sf)

	# 阳光
	for s in suns.duplicate():
		if float(s["y"]) < float(s["ty"]):
			s["y"] = minf(float(s["ty"]), float(s["y"]) + 46.0 * dt)
		else:
			s["life"] = float(s["life"]) + dt
			if float(s["life"]) > 12.0:
				suns.erase(s)

	# 伤害飘字
	for t in dmg_texts.duplicate():
		t["life"] = float(t["life"]) - dt
		t["x"] = float(t["x"]) + float(t["vx"]) * dt
		t["y"] = float(t["y"]) + float(t["vy"]) * dt
		t["vy"] = float(t["vy"]) + 70.0 * dt
		if float(t["life"]) <= 0.0:
			dmg_texts.erase(t)

	# 粒子
	for p in particles.duplicate():
		p["x"] = float(p["x"]) + float(p["vx"]) * dt
		p["y"] = float(p["y"]) + float(p["vy"]) * dt
		p["vy"] = float(p["vy"]) + 260.0 * dt
		p["life"] = float(p["life"]) - dt
		if float(p["life"]) <= 0.0:
			particles.erase(p)

	# 胜利判定（无尽模式没有胜利）
	if is_endless():
		pass
	elif level == 2 or is_duel():
		if boss != null and bool(boss["dead"]) and float(boss["death_t"]) > 1.8:
			mode = "win"
			award_heart_token()
			add_win()
	elif wave_index >= WAVES.size() and zombies.is_empty() and spawned_total >= total_zombies:
		mode = "win"
		award_heart_token()
		add_win()


## Boss 行为：召唤 / 砸地 / 火球
func update_boss(dt: float) -> void:
	var b: Dictionary = boss
	b["t"] = float(b["t"]) + dt
	if float(b["flash"]) > 0.0:
		b["flash"] = float(b["flash"]) - dt

	# 火雨延迟结算：约 0.5 秒后摧毁该格植物
	var rp: Array = b.get("rain_pending", [])
	for item in rp.duplicate():
		item["t"] = float(item["t"]) - dt
		if float(item["t"]) <= 0.0:
			var rrow := int(item["row"])
			var rcol := int(item["col"])
			if rrow >= 0 and rrow < ROWS and rcol >= 0 and rcol < COLS:
				var rpl = grid[rrow][rcol]
				if rpl != null and mode == "play":
					remove_plant(rpl)
					var rtx := cell_cx(rcol)
					var rty := cell_cy(rrow)
					burst(rtx, rty, Color("ff7a2a"), 16, 1.4)
					spawn_vfx("glowball", {"x": rtx, "y": rty - 20.0, "size": 150.0,
							"life": 0.5, "color": Color("ff7a2a")})
			rp.erase(item)

	# 铁桶军团延迟出怪（间隔 0.22 秒）
	var sq: Array = b.get("spawn_q", [])
	for item2 in sq.duplicate():
		item2["t"] = float(item2["t"]) - dt
		if float(item2["t"]) <= 0.0:
			spawn_zombie(String(item2["type"]), 0.0)
			sq.erase(item2)

	if bool(b["dead"]):
		b["death_t"] = float(b["death_t"]) + dt
		return

	# 冻结：直接不行动，头顶冒冰晶
	if float(b.get("freeze_t", 0.0)) > 0.0:
		b["freeze_t"] = float(b["freeze_t"]) - dt
		if randf() < dt * 4.0:
			burst(float(b["x"]) - 30.0 + randf() * 60.0,
					float(b["y"]) - 140.0 + randf() * 120.0, Color("9fe0ff"), 2, 1.0)
		return
	# 减速：行动节奏 ×0.45
	var act_mul := 0.45 if float(b.get("slow_t", 0.0)) > 0.0 else 1.0
	if float(b.get("slow_t", 0.0)) > 0.0:
		b["slow_t"] = float(b["slow_t"]) - dt

	# 狂暴：血量首次低于 40% 触发一次，之后行动加快
	if is_duel() and not bool(b.get("rage", false)) \
			and float(b["hp"]) / float(b["max_hp"]) < 0.4:
		b["rage"] = true
		b["summon_t"] = minf(float(b["summon_t"]), 1.5)
		b["fire_t"] = minf(float(b["fire_t"]), 2.0)
		banner_text = enemy_boss_name() + "狂暴了！攻击与召唤全面加快！"
		banner_time = 2.6
		boss_shake = 1.0
		spawn_vfx("glowball", {"x": float(b["x"]) - 90.0, "y": float(b["y"]) - 100.0,
				"size": 420.0, "life": 1.0, "color": Color("ff3b3b")})
		sfx("boss")
	var rage_mul := 0.6 if bool(b.get("rage", false)) else 1.0

	# 召唤僵尸
	b["summon_t"] = float(b["summon_t"]) - dt * act_mul * rage_mul
	if float(b["summon_t"]) <= 0.0:
		var summon_count := int(BOSS_CFG["summon_count"])
		if is_duel():
			var rd := duel_round()
			b["summon_t"] = maxf(float(DUEL_CFG["summon_min"]),
					float(DUEL_CFG["summon_base"]) - float(rd - 1) * float(DUEL_CFG["summon_per_round"]))
			summon_count = int(round(float(DUEL_CFG["count_base"]) +
					float(rd - 1) * float(DUEL_CFG["count_per_round"])))
		else:
			b["summon_t"] = float(BOSS_CFG["summon_every"])
		var pool := ["normal", "normal", "cone", "bucket", "flag"]
		for i in summon_count:
			spawn_zombie(pool[randi() % pool.size()], 0.0)
		if not is_duel() or duel_round() % 2 == 1:
			banner_text = enemy_boss_name() + "召唤了僵尸！"
			banner_time = 1.8

	# 砸地：清空一整行植物
	b["stomp_t"] = float(b["stomp_t"]) - dt * act_mul * rage_mul
	if float(b["stomp_t"]) <= 0.0:
		b["stomp_t"] = float(BOSS_CFG["stomp_every"])
		var row := randi_range(0, ROWS - 1)
		for pl in plants.duplicate():
			if int(pl["row"]) == row:
				remove_plant(pl)
		boss_shake = 0.6
		for i in 20:
			burst(LAWN_X + randf() * LAWN_W, LAWN_Y + row * CELL_H + CELL_H * 0.7,
					Color("c9a227"), 3, 1.4)
		banner_text = enemy_boss_name() + "砸平了第 %d 行！" % (row + 1)
		banner_time = 1.8

	# 全屏火雨：随机 6 格砸下火球，约 0.5 秒后摧毁该格植物
	if is_duel():
		b["rain_t"] = float(b.get("rain_t", 15.0)) - dt * act_mul * rage_mul
		if float(b["rain_t"]) <= 0.0:
			b["rain_t"] = 11.0 if bool(b.get("rage", false)) else 16.0
			banner_text = enemy_boss_name() + "降下全屏火雨！"
			banner_time = 1.8
			var rp_list: Array = b.get("rain_pending", [])
			for i2 in 6:
				var rrow2 := randi_range(0, ROWS - 1)
				var rcol2 := randi_range(0, COLS - 1)
				var rtx2 := cell_cx(rcol2)
				var rty2 := cell_cy(rrow2)
				spawn_vfx("meteor", {"x": rtx2, "y": rty2 + 20.0,
						"from_x": rtx2 + 260.0, "from_y": -160.0,
						"life": 0.55 + float(i2) * 0.06, "spawn_at": float(i2) * 0.05,
						"size": 120.0})
				rp_list.append({"row": rrow2, "col": rcol2, "t": 0.48 + float(i2) * 0.06})
			b["rain_pending"] = rp_list
			sfx("boss")

		# 铁桶海：一波铁桶僵尸
		b["bucket_t"] = float(b.get("bucket_t", 20.0)) - dt * act_mul * rage_mul
		if float(b["bucket_t"]) <= 0.0:
			b["bucket_t"] = 14.0 if bool(b.get("rage", false)) else 20.0
			var bucket_cnt := 6 if bool(b.get("rage", false)) else 4
			banner_text = enemy_boss_name() + "召唤了铁桶军团！"
			banner_time = 1.8
			var sq_list: Array = b.get("spawn_q", [])
			for i3 in bucket_cnt:
				sq_list.append({"type": "bucket", "t": float(i3) * 0.22})
			b["spawn_q"] = sq_list
			spawn_vfx("glowball", {"x": float(b["x"]) - 100.0, "y": float(b["y"]) - 80.0,
					"size": 320.0, "life": 0.8, "color": Color("9aa7b5")})
			sfx("boss")

	# 火球
	b["fire_t"] = float(b["fire_t"]) - dt * act_mul * rage_mul
	if float(b["fire_t"]) <= 0.0:
		b["fire_t"] = float(BOSS_CFG["fire_every"])
		var row2 := randi_range(0, ROWS - 1)
		projectiles.append({
			"x": float(b["x"]) - 90.0,
			"y": LAWN_Y + row2 * CELL_H + CELL_H * 0.5,
			"row": row2, "speed": -300.0, "dmg": 0.0,
			"freeze": false, "fire": true, "hits": 0,
		})
		banner_text = "小心僵王火球！"
		banner_time = 1.4


## 绘制僵王博士本体
func draw_boss() -> void:
	if boss == null:
		return
	var b: Dictionary = boss
	var bw: float = float(BOSS_CFG["width"])
	var bh := bw * 640.0 / 520.0
	var bob := sin(float(b["t"]) * 1.8) * 6.0
	var shake := 0.0
	if boss_shake > 0.0:
		shake = (randf() - 0.5) * 14.0 * boss_shake
	var alpha := 1.0
	var rot := 0.0
	if bool(b["dead"]):
		alpha = maxf(0.0, 1.0 - float(b["death_t"]) / 1.8)
		rot = minf(0.9, float(b["death_t"]) * 0.6)
	var sc := 1.04 if float(b["flash"]) > 0.0 else 1.0
	# 第四关自定义敌方 Boss：复用我方贴图，水平翻转面朝左
	if is_duel() and enemy_skin != ENEMY_SKIN_ZOMBOSS and ally_texs.has(enemy_skin):
		var sp: Texture2D = ally_texs[enemy_skin]
		var eh := bh
		var ew := eh * (float(sp.get_width()) / float(sp.get_height()))
		draw_set_transform(Vector2(float(b["x"]) - 72.0 + shake,
				float(b["y"]) + LAWN_H * 0.12 + bob), rot, Vector2(-sc, sc))
		draw_texture_rect(sp, Rect2(-ew * 0.5, -eh, ew, eh), false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	draw_set_transform(Vector2(float(b["x"]) + shake, float(b["y"]) + bob), rot, Vector2(sc, sc))
	if boss_tex != null:
		draw_texture_rect(boss_tex, Rect2(-bw * 0.5, -bh * 0.5, bw, bh), false, Color(1, 1, 1, alpha))
	else:
		draw_rect(Rect2(-bw * 0.5, -bh * 0.5, bw, bh), Color(0.36, 0.39, 0.42, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 绘制 Boss 血条（最上层）
func draw_boss_bar() -> void:
	if boss == null or bool(boss["dead"]) or mode != "play":
		return
	var bar_w := 340.0
	var bar_h := 18.0
	var bx := LAWN_X + LAWN_W * 0.5 - bar_w * 0.5
	var by := LAWN_Y + 10.0
	rrect(Rect2(bx - 3.0, by - 3.0, bar_w + 6.0, bar_h + 6.0), Color(0, 0, 0, 0.6), 9)
	rrect(Rect2(bx, by, bar_w, bar_h), Color(0.24, 0.04, 0.04, 0.9), 7)
	var ratio := maxf(0.0, float(boss["hp"]) / float(boss["max_hp"]))
	rrect(Rect2(bx + 1.0, by + 1.0, maxf(0.0, (bar_w - 2.0) * ratio), bar_h - 2.0), Color("f2622f"), 6)
	text("%s  %d / %d" % [enemy_boss_name(), int(ceil(float(boss["hp"]))),
			int(float(boss["max_hp"]))],
			Vector2(bx, by - 4.0), 13, Color("ffe9c9"), HORIZONTAL_ALIGNMENT_CENTER, bar_w)


func spawn_zombie(ztype: String, _delay: float) -> void:
	var def: Dictionary = ZOMBIES[ztype]
	var row: int = harbor.battle.layout_rng.randi_range(0, ROWS - 1) if harbor.battle.kind=="daily" else randi_range(0, ROWS - 1)
	var hp_mul := duel_hp_mul() * endless_zombie_hp_mul()
	var spd := float(NIGHT_CFG["speed_mul"]) if is_night() else 1.0
	if is_duel():
		spd *= 1.0 + float(duel_round() - 1) * float(DUEL_CFG["speed_per_round"])
	spd *= endless_zombie_spd_mul() * (0.88 if harbor.battle.weather==1 else 1.0)
	zombies.append({
		"speed_mul": spd,
		"type": ztype,
		"skin_key": zombie_skin_pick_key(),
		"def": def,
		"row": row,
		"x": LAWN_X + LAWN_W + 14.0 + randf() * 46.0,
		"hp": round(float(def["hp"]) * hp_mul),
		"max_hp": round(float(def["hp"]) * hp_mul),
		"slow_t": 0.0,
		"flash": 0.0,
		"walk": randf() * 6.0,
		"chomp": 0.0,
		"vaulted": false,
		"vault_t": 0.0,
		"vault_start": 0.0,
		"vault_end": 0.0,
		"eating": false,
		"dead": false,
		"death_t": 0.0,
	})
	spawned_total += 1


# ============================================================
# 第四关：Boss 互殴（我方营地守卫 vs 僵王博士）
# ============================================================

## 当前形象立绘
func ally_cur_tex() -> Texture2D:
	return ally_texs.get(ally_skin, null)


## 当前形象头像
func ally_cur_face() -> Texture2D:
	return ally_faces.get(ally_skin, null)


## 当前立绘原生高度
func ally_native_h() -> float:
	var tex := ally_cur_tex()
	return float(tex.get_height()) if tex != null else 160.0


## 水塘地图：蹦极僵尸从天上下来
func spawn_bungee() -> void:
	var row := randi_range(0, ROWS - 1)
	var col := 2 + randi_range(0, COLS - 4)
	bungees.append({
		"row": row, "col": col,
		"x": cell_cx(col), "y": -70.0,
		"target_y": cell_cy(row) - 30.0,
		"state": "down", "t": 0.0, "speed": 300.0,
	})
	banner_text = "蹦极僵尸从天上来了！"
	banner_time = 1.6
	sfx("wave")


## 蹦极僵尸行为：下降 -> 拐走植物 -> 上升离场
func update_bungees(dt: float) -> void:
	for b in bungees.duplicate():
		b["t"] = float(b["t"]) + dt
		var state := String(b["state"])
		if state == "down":
			b["y"] = float(b["y"]) + float(b["speed"]) * dt
			if float(b["y"]) >= float(b["target_y"]):
				b["y"] = float(b["target_y"])
				b["state"] = "grab"
				b["t"] = 0.0
		elif state == "grab":
			var r := int(b["row"])
			var c := int(b["col"])
			var plant = grid[r][c]
			if plant != null:
				add_floating_text(float(plant["x"]), _text_y(float(plant["y"]) - 90.0),
						"拐走！", Color("c8b48a"))
				burst(float(plant["x"]), float(plant["y"]) - 20.0, Color("c8b48a"), 14, 1.4)
				remove_plant(plant)
			if float(b["t"]) > 0.35:
				b["state"] = "up"
				b["t"] = 0.0
		else:
			b["y"] = float(b["y"]) - float(b["speed"]) * 1.2 * dt
			if float(b["y"]) < -90.0:
				bungees.erase(b)


## 绘制蹦极僵尸（绳子 + 贴图）
func draw_bungees() -> void:
	if bungees.is_empty():
		return
	for b in bungees:
		var bx := float(b["x"])
		var by := float(b["y"])
		draw_line(Vector2(bx, -10.0), Vector2(bx, by - 60.0),
				Color(0.92, 0.90, 0.84, 0.85), 2.5)
		if bungee_tex != null:
			var bh2 := 120.0
			var bw3 := bh2 * (float(bungee_tex.get_width()) / float(bungee_tex.get_height()))
			draw_texture_rect(bungee_tex, Rect2(bx - bw3 * 0.5, by - bh2 + 40.0, bw3, bh2), false)


## 第五关 HUD：波次 / 存活时间 / 最佳成绩
func draw_endless_hud() -> void:
	if endless == null:
		return
	var e: Dictionary = endless
	var best: Dictionary = e["best"]
	var mm := int(floor(game_time / 60.0))
	var ss := int(floor(fmod(game_time, 60.0)))
	var bmm := int(floor(float(best["time"]) / 60.0))
	var bss := int(floor(fmod(float(best["time"]), 60.0)))
	var px := 14.0
	var py := H - 118.0
	var pw := 236.0
	var ph := 74.0
	rrect(Rect2(px, py, pw, ph), Color(0.04, 0.063, 0.094, 0.78), 10)
	rrect_border(Rect2(px, py, pw, ph), Color(0.61, 0.88, 0.48, 0.5), 2, 10)
	text("第 %d 波" % int(e["wave"]), Vector2(px + 12.0, py + 24.0), 17, Color("9be07a"))
	text("存活 %d:%02d  ·  击杀 %d" % [mm, ss, killed_total],
			Vector2(px + 12.0, py + 44.0), 12, Color("dfe9f3"))
	text("最佳 %d:%02d（第 %d 波）" % [bmm, bss, int(best["wave"])],
			Vector2(px + 12.0, py + 62.0), 12, Color("ffd166"))


## 第五关：无尽刷怪
func update_endless(dt: float) -> void:
	if harbor.battle.kind=="daily" and endless!=null and int(endless.wave)>=10: return
	var e = endless
	if e == null or mode != "play":
		return
	e["next_t"] = float(e["next_t"]) - dt
	if float(e["next_t"]) > 0.0:
		return
	e["wave"] = int(e["wave"]) + 1
	var wave := int(e["wave"])
	var interval := maxf(float(ENDLESS_CFG["wave_min"]),
			9.0 - float(wave - 1) * float(ENDLESS_CFG["wave_decay"]))
	e["next_t"] = interval
	var count := int(round(float(ENDLESS_CFG["count_base"]) +
			float(wave - 1) * float(ENDLESS_CFG["count_per_wave"])))
	var pool := ["normal", "normal", "normal", "cone", "cone", "bucket", "flag"]
	var pool_size := 2 if wave < 3 else pool.size()
	for i in count:
		var ztype: String = pool[(harbor.battle.layout_rng.randi() if harbor.battle.kind=="daily" else randi()) % pool_size]
		spawn_zombie(ztype, float(i) * minf(0.45, 2.2 / float(maxi(1, count))))
	if wave == 1:
		banner_text = "僵尸来了！"
		banner_time = 1.6
	elif wave % 5 == 0:
		banner_text = "第 %d 波 · 越来越多了……" % wave
		banner_time = 2.0
		sfx("wave")


## 我方 Boss 头顶 Y（按当前立绘原生高度）
func ally_head_y() -> float:
	return LAWN_Y + LAWN_H * 0.72 + 8.0 - ally_native_h() * 0.82


## 我方 Boss 视觉中心 X（立绘右边缘固定在 138，只压住约 1/3 格）
func ally_cx() -> float:
	var tex := ally_cur_tex()
	var tw := float(tex.get_width()) if tex != null else 132.0
	return 138.0 - tw * 0.5


## 我方 Boss 受伤（护盾期间格挡）
func damage_ally(dmg: float, reason: String = "") -> void:
	var a = ally
	if a == null or bool(a["dead"]):
		return
	var ax := float(ALLY_CFG["x"]) + 70.0
	if float(a["shield_t"]) > 0.0:
		add_floating_text(ax, ally_head_y(), "格挡", Color("a8e6ff"))
		spawn_vfx("sparkle", {"x": ax, "y": ally_head_y(), "life": 0.5,
				"color": Color("a8e6ff"), "size": 70.0})
		return
	a["hp"] = maxf(0.0, float(a["hp"]) - dmg)
	a["flash"] = 0.22
	add_floating_text(ax, ally_head_y(), "-" + str(int(round(dmg))), Color("ff7a6b"))
	if float(a["hp"]) <= 0.0:
		a["hp"] = 0.0
		a["dead"] = true
		a["death_t"] = 0.0
		banner_text = "营地失守……" + reason
		banner_time = 3.2
		sfx("lose")


## 直接对僵王博士造成伤害（技能用）
func damage_boss_direct(dmg: float, color: Color = Color("ffe9a8")) -> void:
	var b = boss
	if b == null or bool(b["dead"]):
		return
	dmg = harbor.battle.damage(harbor.battle.cast_key,dmg,b.hp)
	b["hp"] = maxf(0.0, float(b["hp"]) - dmg)
	b["flash"] = 0.16
	add_damage_text(b, float(b["x"]) - 40.0, float(b["y"]) - 170.0, dmg, color)
	if float(b["hp"]) <= 0.0:
		b["hp"] = 0.0
		b["dead"] = true
		b["death_t"] = 0.0
		banner_text = enemy_boss_name() + "倒下了！营地胜利！"
		banner_time = 3.4
		sfx("win")


## 生成一个特效
func spawn_vfx(kind: String, props: Dictionary = {}) -> void:
	var v := {"kind": kind, "t": 0.0, "life": 0.8}
	for k in props.keys():
		v[k] = props[k]
	vfx.append(v)


## 释放技能（8 个技能按顺序轮转）
func cast_ally_skill() -> void:
	var a = ally
	if a == null:
		return
	var sk: Dictionary = ALLY_SKILLS[int(a["skill_idx"]) % ALLY_SKILLS.size()]
	a["skill_idx"] = int(a["skill_idx"]) + 1
	a["cast_t"] = 0.7
	a["cast_kind"] = String(sk["id"])
	var rd_mul := 1.0 + float(duel_round() - 1) * 0.06
	var ax := float(ALLY_CFG["x"]) + 70.0
	var ground_y := LAWN_Y + LAWN_H * 0.62
	var sk_id := String(sk["id"])
	var sk_col: Color = sk["color"]

	banner_text = "%s：『%s』！" % [ally_display_name(), String(sk["name"])]
	banner_time = 2.0

	if sk_id == "petal":
		for z in zombies:
			if not bool(z["dead"]):
				damage_zombie(z, round(float(sk["z_dmg"]) * rd_mul))
		damage_boss_direct(round(float(sk["boss_dmg"]) * rd_mul), sk_col)
		# 漫天花瓣
		for i in 46:
			spawn_vfx("petalFall", {
				"x": float(ALLY_CFG["x"]) + 40.0 + randf() * (LAWN_W + 120.0),
				"y": LAWN_Y - 20.0 + randf() * 40.0,
				"vx": -60.0 + randf() * 140.0,
				"vy": 90.0 + randf() * 120.0,
				"rot": randf() * 6.28,
				"rot_v": (randf() - 0.5) * 6.0,
				"size": 16.0 + randf() * 16.0,
				"life": 1.4 + randf() * 0.7,
			})
		spawn_vfx("ring", {"x": ax, "y": ground_y, "life": 0.9, "size": 420.0, "color": sk_col})
		spawn_vfx("burst", {"x": ax, "y": ally_head_y(), "life": 0.7, "size": 380.0,
				"color": Color("ffb3d9")})
		sfx("boom")
	elif sk_id == "star":
		for z in zombies:
			if not bool(z["dead"]):
				damage_zombie(z, round(float(sk["z_dmg"]) * rd_mul))
		damage_boss_direct(round(float(sk["boss_dmg"]) * rd_mul), sk_col)
		for i in 3:
			spawn_vfx("beam", {
				"x1": float(ALLY_CFG["x"]) + 80.0, "y1": ally_head_y() + 10.0,
				"x2": LAWN_X + LAWN_W + 40.0,
				"y2": LAWN_Y + 60.0 + float(i) * (LAWN_H - 120.0) / 2.0 + (randf() - 0.5) * 40.0,
				"life": 0.55, "width": 26.0 + float(i) * 8.0, "color": sk_col,
			})
		var bx := (float(boss["x"]) - 60.0) if boss != null else W - 120.0
		var by := (float(boss["y"]) - 140.0) if boss != null else LAWN_Y + 200.0
		spawn_vfx("burst", {"x": bx, "y": by, "life": 0.9, "size": 420.0,
				"color": Color("fff3c4")})
		spawn_vfx("ring", {"x": ax, "y": ground_y, "life": 0.8, "size": 380.0, "color": sk_col})
		sfx("boom")
	elif sk_id == "frost":
		for z in zombies:
			if not bool(z["dead"]):
				damage_zombie(z, round(float(sk["z_dmg"]) * rd_mul))
				z["slow_t"] = maxf(float(z.get("slow_t", 0.0)), 2.2)
		var fbx := (float(boss["x"]) - 96.0) if boss != null else W - 160.0
		var fby := (float(boss["y"]) - 40.0) if boss != null else LAWN_Y + LAWN_H * 0.5
		if boss != null and not bool(boss["dead"]):
			boss["freeze_t"] = maxf(float(boss.get("freeze_t", 0.0)), float(sk["freeze"]))
			damage_boss_direct(round(float(sk["boss_dmg"]) * rd_mul), sk_col)
		spawn_vfx("glowball", {"x": fbx, "y": fby - 40.0, "size": 260.0, "life": 0.85,
				"color": Color("7fd4ff")})
		spawn_vfx("ring", {"x": fbx, "y": fby - 40.0, "life": 0.9, "size": 520.0,
				"color": Color("bfeaff")})
		for i2 in 12:
			var ang := TAU * float(i2) / 12.0
			spawn_vfx("lightning", {
				"x1": fbx, "y1": fby - 40.0,
				"x2": fbx + cos(ang) * 150.0, "y2": fby - 40.0 + sin(ang) * 150.0,
				"life": 0.45, "width": 5.0, "color": Color("bfeaff"), "seed": float(i2 + 1),
			})
		for i3 in 22:
			burst(fbx + (randf() - 0.5) * 160.0, fby - 60.0 + (randf() - 0.5) * 120.0,
					Color("9fe0ff"), 2, 1.0)
		spawn_vfx("ring", {"x": ax, "y": ground_y, "life": 1.0, "size": 470.0, "color": sk_col})
		sfx("boom")
	elif sk_id == "thunder":
		var alive_z: Array = []
		for z in zombies:
			if not bool(z["dead"]):
				alive_z.append(z)
		alive_z.sort_custom(func(p1, p2): return float(p1["x"]) < float(p2["x"]))
		var chain_n := mini(int(sk["chain"]), alive_z.size())
		for i4 in chain_n:
			var zt: Dictionary = alive_z[i4]
			damage_zombie(zt, round(float(sk["z_dmg"]) * rd_mul))
			spawn_vfx("lightning", {
				"x1": float(zt["x"]) + 30.0, "y1": 0.0,
				"x2": float(zt["x"]), "y2": cell_cy(int(zt["row"])) + 20.0,
				"life": 0.42, "width": 10.0, "color": Color("9fd8ff"),
				"seed": float(zt["x"]) * 0.13,
			})
			spawn_vfx("glowball", {"x": float(zt["x"]), "y": cell_cy(int(zt["row"])) - 10.0,
					"size": 90.0, "life": 0.35, "color": Color("9fd8ff")})
		var tbx := (float(boss["x"]) - 100.0) if boss != null else W - 160.0
		var tby := float(boss["y"]) if boss != null else LAWN_Y + LAWN_H * 0.5
		spawn_vfx("lightning", {"x1": tbx + 50.0, "y1": 0.0, "x2": tbx, "y2": tby - 30.0,
				"life": 0.55, "width": 16.0, "color": Color("9fe3ff"), "seed": 3.0})
		spawn_vfx("glowball", {"x": tbx, "y": tby - 50.0, "size": 220.0, "life": 0.5,
				"color": Color("bfe3ff")})
		if boss != null and not bool(boss["dead"]):
			damage_boss_direct(round(float(sk["boss_dmg"]) * rd_mul), sk_col)
		sfx("boom")
	elif sk_id == "lava":
		for z in zombies:
			if bool(z["dead"]):
				continue
			damage_zombie(z, round(float(sk["z_dmg"]) * rd_mul))
			z["burn_t"] = float(sk["burn_time"])
			z["burn_dps"] = float(sk["burn_dps"])
		for i5 in 9:
			var fx := float(ALLY_CFG["x"]) + 40.0 + float(i5) * (LAWN_W / 9.0) + (randf() - 0.5) * 30.0
			var fy := LAWN_Y + 60.0 + randf() * (LAWN_H - 120.0)
			spawn_vfx("glowball", {"x": fx, "y": fy, "size": 130.0 + randf() * 70.0,
					"life": 0.65 + randf() * 0.4, "color": Color("ff8a2a")})
			spawn_vfx("pillar", {"x": fx, "y": fy, "h": 120.0 + randf() * 80.0,
					"size": 70.0, "life": 0.6 + randf() * 0.3, "color": Color("ffb14d")})
		spawn_vfx("shockwave", {"x": ax, "y": LAWN_Y + LAWN_H * 0.55, "life": 0.8,
				"size": 520.0, "color": sk_col})
		if boss != null and not bool(boss["dead"]):
			damage_boss_direct(round(float(sk["boss_dmg"]) * rd_mul), sk_col)
		sfx("boom")
	elif sk_id == "meteor":
		var mbx := (float(boss["x"]) - 96.0) if boss != null else W - 160.0
		var mby := (float(boss["y"]) - 30.0) if boss != null else LAWN_Y + LAWN_H * 0.5
		var impacts := int(sk.get("impacts", 3))
		for i6 in impacts:
			var ddx := float(i6 - 1) * 70.0
			spawn_vfx("meteor", {
				"x": mbx + ddx, "y": mby,
				"from_x": mbx + ddx - 420.0, "from_y": -140.0,
				"life": 0.65 + float(i6) * 0.18, "spawn_at": float(i6) * 0.16,
				"size": 150.0,
			})
		for i7 in 3:
			for z in zombies:
				if not bool(z["dead"]):
					damage_zombie(z, round(float(sk["z_dmg"]) * rd_mul / 3.0))
		if boss != null and not bool(boss["dead"]):
			damage_boss_direct(round(float(sk["boss_dmg"]) * rd_mul), sk_col)
		boss_shake = 0.8
		sfx("boss")
	elif sk_id == "holy":
		a["hp"] = minf(float(a["max_hp"]), float(a["hp"]) + float(sk["heal"]))
		a["heal_t"] = 1.2
		add_floating_text(ax, ally_head_y(), "+" + str(int(round(float(sk["heal"])))),
				Color("9be07a"))
		spawn_vfx("pillar", {"x": ax, "y": ground_y, "h": 460.0, "size": 150.0,
				"life": 1.2, "color": Color("ffd166")})
		spawn_vfx("glowball", {"x": ax, "y": ally_head_y() + 60.0, "size": 300.0,
				"life": 1.1, "color": Color("ffe9a8")})
		spawn_vfx("ring", {"x": ax, "y": ground_y, "life": 1.1, "size": 500.0,
				"color": Color("ffd166")})
		if boss != null and not bool(boss["dead"]):
			boss["slow_t"] = maxf(float(boss.get("slow_t", 0.0)), float(sk["slow"]))
			damage_boss_direct(round(float(sk["boss_dmg"]) * rd_mul), sk_col)
			spawn_vfx("glowball", {"x": float(boss["x"]) - 96.0, "y": float(boss["y"]) - 120.0,
					"size": 200.0, "life": 0.85, "color": Color("ffd166")})
		sfx("sun")
	else:
		a["hp"] = minf(float(a["max_hp"]), float(a["hp"]) + float(sk["heal"]))
		a["shield_t"] = float(sk["shield"])
		a["heal_t"] = 1.0
		add_floating_text(ax, ally_head_y(), "+" + str(int(round(float(sk["heal"])))),
				Color("9be07a"))
		spawn_vfx("ring", {"x": ax, "y": ground_y, "life": 1.0, "size": 460.0, "color": sk_col})
		spawn_vfx("shield", {"x": ax, "y": ally_head_y() + 60.0, "life": float(sk["shield"]),
				"size": 260.0})
		sfx("sun")


## 我方 Boss 每帧更新：普攻 / 技能轮转 / 护盾粒子 / 死亡判定
func update_duel(dt: float) -> void:
	var a = ally
	if a == null:
		return
	a["t"] = float(a["t"]) + dt
	a["anim"] = float(a["anim"]) + dt
	if float(a["flash"]) > 0.0:
		a["flash"] = float(a["flash"]) - dt
	if float(a["shield_t"]) > 0.0:
		a["shield_t"] = float(a["shield_t"]) - dt
	if float(a["cast_t"]) > 0.0:
		a["cast_t"] = float(a["cast_t"]) - dt
	if float(a["heal_t"]) > 0.0:
		a["heal_t"] = float(a["heal_t"]) - dt
	if bool(a["dead"]):
		a["death_t"] = float(a["death_t"]) + dt
		if float(a["death_t"]) > 1.5 and mode == "play":
			mode = "lose"
		return
	if mode != "play":
		return

	# 普通攻击：花瓣弹打最靠前的僵尸
	a["atk_cd"] = float(a["atk_cd"]) - dt
	if float(a["atk_cd"]) <= 0.0:
		var target = null
		for z in zombies:
			if bool(z["dead"]):
				continue
			if target == null or float(z["x"]) < float(target["x"]):
				target = z
		if target != null:
			a["atk_cd"] = float(ALLY_CFG["atk_every"])
			a["flash"] = 0.12
			spawn_vfx("petalShot", {
				"x": float(ALLY_CFG["x"]) + 78.0, "y": ally_head_y() + 20.0,
				"tx": float(target["x"]) - 10.0,
				"ty": cell_cy(int(target["row"])) - 40.0,
				"life": 0.38,
			})
			damage_zombie(target, round(float(ALLY_CFG["atk_dmg"]) *
					(1.0 + float(duel_round() - 1) * 0.05)))
			if randf() < 0.5:
				spawn_vfx("sparkle", {
					"x": float(target["x"]), "y": cell_cy(int(target["row"])) - 40.0,
					"life": 0.4, "color": Color("ffb3d9"), "size": 64.0,
				})
		else:
			a["atk_cd"] = 0.35

	# 技能轮转
	a["skill_cd"] = float(a["skill_cd"]) - dt
	if float(a["skill_cd"]) <= 0.0:
		a["skill_cd"] = float(ALLY_CFG["skill_every"])
		cast_ally_skill()

	# 护盾粒子
	if float(a["shield_t"]) > 0.0 and randf() < dt * 8.0:
		spawn_vfx("sparkle", {
			"x": float(ALLY_CFG["x"]) + 70.0 + (randf() - 0.5) * 120.0,
			"y": ally_head_y() + (randf() - 0.5) * 160.0,
			"life": 0.5, "color": Color("a8e6ff"), "size": 70.0,
		})


## 特效更新
func update_vfx(dt: float) -> void:
	for v in vfx.duplicate():
		v["t"] = float(v["t"]) + dt
		var kind := String(v["kind"])
		if kind == "petalFall":
			v["x"] = float(v["x"]) + float(v["vx"]) * dt
			v["y"] = float(v["y"]) + float(v["vy"]) * dt
			v["vy"] = float(v["vy"]) + 60.0 * dt
			v["rot"] = float(v["rot"]) + float(v["rot_v"]) * dt
			v["vx"] = float(v["vx"]) * 0.995
		elif kind == "petalShot":
			var kk := clampf(float(v["t"]) / float(v["life"]), 0.0, 1.0)
			v["cx"] = float(v["x"]) + (float(v["tx"]) - float(v["x"])) * kk
			v["cy"] = float(v["y"]) + (float(v["ty"]) - float(v["y"])) * kk - sin(kk * PI) * 30.0
		if float(v["t"]) >= float(v["life"]):
			vfx.erase(v)


## 居中绘制一张贴图（可旋转）
func _draw_tex_at(tex: Texture2D, pos: Vector2, size: float, rot: float, tint: Color) -> void:
	draw_set_transform(pos, rot, Vector2.ONE)
	draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 绘制特效（实色为主：环/爆星/光束用几何图形，花瓣用贴图，发光只做点缀）
func draw_vfx() -> void:
	if vfx.is_empty():
		return
	for v in vfx:
		var life := float(v["life"])
		var k := clampf(float(v["t"]) / life, 0.0, 1.0)
		var fade := 1.0 - k
		var kind := String(v["kind"])

		if kind == "petalFall" or kind == "petalShot":
			var petal: Texture2D = vfx_tex.get("petal", null)
			if petal == null:
				continue
			var is_shot := kind == "petalShot"
			var px := float(v["cx"]) if is_shot else float(v["x"])
			var py := float(v["cy"]) if is_shot else float(v["y"])
			var s := 30.0 if is_shot else float(v["size"])
			var rot := float(v["t"]) * 16.0 if is_shot else float(v["rot"])
			var alpha := 1.0 if is_shot else minf(1.0, fade * 2.2)
			_draw_tex_at(petal, Vector2(px, py), s, rot, Color(1, 1, 1, alpha))

		elif kind == "ring":
			var rsize := float(v["size"]) * (0.3 + k * 0.95)
			var rcol: Color = v.get("color", Color("ff9ecb"))
			draw_set_transform(Vector2(float(v["x"]), float(v["y"])), 0.0, Vector2(1.0, 0.4))
			var c1 := rcol
			c1.a = 0.9 * fade
			draw_arc(Vector2.ZERO, rsize * 0.5, 0.0, TAU, 72, c1, maxf(2.0, 14.0 * fade), true)
			var c2 := rcol
			c2.a = 0.35 * fade
			draw_arc(Vector2.ZERO, rsize * 0.5 + 12.0 * fade, 0.0, TAU, 72, c2,
					maxf(1.0, 4.0 * fade), true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		elif kind == "burst":
			var s2 := float(v["size"]) * (0.35 + k * 0.8)
			var bcol: Color = v.get("color", Color("ffd6e8"))
			bcol.a = 0.75 * fade
			var bx := float(v["x"])
			var by := float(v["y"])
			for i in 12:
				var ang := TAU * float(i) / 12.0 + k * 0.7
				var ln := s2 * 0.5 * (0.55 if i % 2 == 1 else 1.0)
				var wide := 0.12
				var pts := PackedVector2Array([
					Vector2(bx, by),
					Vector2(bx + cos(ang - wide) * ln * 0.5, by + sin(ang - wide) * ln * 0.5),
					Vector2(bx + cos(ang) * ln, by + sin(ang) * ln),
					Vector2(bx + cos(ang + wide) * ln * 0.5, by + sin(ang + wide) * ln * 0.5),
				])
				draw_colored_polygon(pts, bcol)

		elif kind == "glowball":
			# 实色光球：外圈技能色 → 中心白
			var gsz := float(v.get("size", 120.0)) * (0.4 + k * 1.3)
			var gcol: Color = v.get("color", Color("ffffff"))
			var gx := float(v["x"])
			var gy := float(v["y"])
			var aa2 := fade
			for i in 6:
				var f := float(i) / 5.0
				var rr := gsz * (1.0 - 0.15 * float(i))
				var cc := gcol.lerp(Color(1, 1, 1, 1), f * 0.8)
				cc.a = (0.22 + 0.30 * f) * aa2
				draw_circle(Vector2(gx, gy), maxf(1.0, rr), cc)

		elif kind == "lightning":
			# 程序化折线闪电（9 段随机抖动，seed 稳定）
			var lx1 := float(v["x1"])
			var ly1 := float(v["y1"])
			var lx2 := float(v["x2"])
			var ly2 := float(v["y2"])
			var ld := Vector2(lx2 - lx1, ly2 - ly1)
			var llen := ld.length()
			if llen < 0.001:
				continue
			var lnorm := Vector2(-ld.y, ld.x) / llen
			var lseed := float(v.get("seed", 1.0))
			var seg := 9
			var lpts := PackedVector2Array()
			for i in seg + 1:
				var tt := float(i) / float(seg)
				var wob := 0.0
				if i > 0 and i < seg:
					wob = sin(lseed * 12.9 + float(i) * 3.7
							+ floor(float(v["t"]) * 30.0) * 1.7) * (llen * 0.055)
				lpts.append(Vector2(lx1, ly1) + ld * tt + lnorm * wob)
			var lw := float(v.get("width", 9.0))
			var lcol: Color = v.get("color", Color("bfe3ff"))
			var glow_c := lcol
			glow_c.a = 0.95 * fade
			draw_polyline(lpts, glow_c, lw * 1.9, true)
			draw_polyline(lpts, Color(1, 1, 1, 0.95 * fade), maxf(1.6, lw * 0.55), true)

		elif kind == "pillar":
			# 竖直光柱：中间亮、上下淡出
			var ph := float(v.get("h", 320.0))
			var pw := float(v.get("size", 90.0)) * (0.5 + k * 0.8)
			var pcol: Color = v.get("color", Color("ffd166"))
			var px2 := float(v["x"])
			var py2 := float(v["y"])
			var bands := 14
			for i in bands:
				var t0 := float(i) / float(bands)
				var cc2 := pcol
				cc2.a = 0.85 * fade * sin(PI * clampf(t0 + 0.5 / float(bands), 0.0, 1.0))
				var band_y := py2 - ph + ph * t0
				draw_rect(Rect2(px2 - pw * 0.5, band_y, pw, ph / float(bands) + 1.0), cc2)
			for i in 3:
				var ww := pw * (1.0 - 0.24 * float(i))
				var cc3 := pcol
				cc3.a = (0.16 - 0.03 * float(i)) * fade
				draw_rect(Rect2(px2 - ww * 0.5, py2 - ph, ww, ph), cc3)
			draw_rect(Rect2(px2 - pw * 0.08, py2 - ph, pw * 0.16, ph),
					Color(1, 1, 1, 0.38 * fade))

		elif kind == "meteor":
			# 程序化陨石：火焰拖尾 + 火球 + 岩核 + 落地冲击椭圆
			var total := float(v["life"])
			var delay := float(v.get("spawn_at", 0.0))
			var tt2 := maxf(0.0, float(v["t"]) - delay)
			if tt2 <= 0.0:
				continue
			var prog := minf(1.0, tt2 / maxf(0.01, total - delay))
			var fx0 := float(v.get("from_x", 0.0))
			var fy0 := float(v.get("from_y", -140.0))
			var mx := fx0 + (float(v["x"]) - fx0) * prog
			var my := fy0 + (float(v["y"]) - fy0) * prog
			var msz := float(v.get("size", 150.0)) * (0.8 + prog * 0.35)

			var mdir := Vector2(mx - fx0, my - fy0)
			if mdir.length() > 0.01:
				mdir = mdir.normalized()
			else:
				mdir = Vector2(0.7, 0.7)
			var mtail := 120.0
			var tp := Vector2(mx, my) - mdir * mtail
			var tn := Vector2(-mdir.y, mdir.x) * 16.0
			draw_colored_polygon(PackedVector2Array([Vector2(mx, my), tp + tn, tp - tn]),
					Color(1.0, 0.55, 0.2, 0.5))
			for i in 6:
				var f3 := float(i) / 5.0
				var cc4 := Color(1.0, 0.42, 0.12).lerp(Color(1.0, 1.0, 0.8), f3)
				cc4.a = 0.30 + 0.30 * f3
				draw_circle(Vector2(mx, my), maxf(1.0, msz * 0.62 * (1.0 - 0.13 * float(i))), cc4)
			draw_circle(Vector2(mx, my), msz * 0.22, Color(1.0, 1.0, 0.86, 0.88))
			draw_circle(Vector2(mx, my), msz * 0.13, Color(0.25, 0.18, 0.15, 0.88))
			if prog > 0.55:
				var ik := (prog - 0.55) / 0.45
				draw_set_transform(Vector2(float(v["x"]), float(v["y"])), 0.0, Vector2(1.0, 0.42))
				draw_arc(Vector2.ZERO, 30.0 + ik * 110.0, 0.0, TAU, 64,
						Color(1.0, 0.6, 0.24, 0.75 * (1.0 - ik)),
						8.0 * (1.0 - ik) + 2.0, true)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		elif kind == "beam":
			var x1 := float(v["x1"])
			var y1 := float(v["y1"])
			var x2 := float(v["x2"])
			var y2 := float(v["y2"])
			var blen := Vector2(x2 - x1, y2 - y1).length()
			var bang := atan2(y2 - y1, x2 - x1)
			var bwid := float(v.get("width", 26.0)) * (0.35 + 0.65 * fade)
			var bcol2: Color = v.get("color", Color("fff3c4"))
			draw_set_transform(Vector2(x1, y1), bang, Vector2.ONE)
			var o1 := bcol2
			o1.a = 0.30 * fade
			draw_rect(Rect2(0.0, -bwid * 0.5, blen, bwid), o1)
			var o2 := bcol2
			o2.a = 0.65 * fade
			draw_rect(Rect2(0.0, -bwid * 0.28, blen, bwid * 0.56), o2)
			draw_rect(Rect2(0.0, -bwid * 0.10, blen, bwid * 0.20), Color(1, 1, 1, 0.85 * fade))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		elif kind == "sparkle":
			var spot: Texture2D = vfx_tex.get("spot", null)
			if spot == null:
				spot = vfx_tex.get("glow", null)
			if spot == null:
				continue
			var ss := float(v["size"]) * (0.6 + k * 1.1)
			var scol: Color = v.get("color", Color(1, 1, 1, 1))
			scol.a = 0.95 * fade
			draw_texture_rect(spot, Rect2(float(v["x"]) - ss * 0.5, float(v["y"]) - ss * 0.5, ss, ss),
					false, scol)

		elif kind == "shield":
			var glow: Texture2D = vfx_tex.get("glow", null)
			if glow == null:
				continue
			var gs := float(v["size"])
			var ga := 0.18 + 0.12 * sin(float(v["t"]) * 8.0)
			draw_set_transform(Vector2(float(v["x"]), float(v["y"])), 0.0, Vector2(1.0, 1.2))
			draw_texture_rect(glow, Rect2(-gs * 0.5, -gs * 0.5, gs, gs), false,
					Color(0.66, 0.90, 1.0, ga))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 绘制我方 Boss（营地守卫，按贴图原生尺寸，右边缘贴草坪左缘）
func draw_ally() -> void:
	var a = ally
	if a == null:
		return
	var tex := ally_cur_tex()
	var tw := float(tex.get_width()) if tex != null else 132.0
	var th := float(tex.get_height()) if tex != null else 160.0
	var cx := ally_cx()
	var ground_y := LAWN_Y + LAWN_H * 0.72
	var bob := sin(float(a["anim"]) * 1.7) * 5.0
	var plat_w := 120.0

	# 营地底座
	draw_set_transform(Vector2(cx, ground_y + 34.0), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, plat_w * 0.46, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	rrect(Rect2(cx - plat_w * 0.5, ground_y + 20.0, plat_w, 16.0), Color("3b2a22"), 6)
	rrect(Rect2(cx - plat_w * 0.5, ground_y + 16.0, plat_w, 8.0), Color("5a4032"), 4)

	# 魔法阵（压扁成椭圆，缓慢旋转）
	var magic: Texture2D = vfx_tex.get("magic", null)
	if magic != null:
		draw_set_transform(Vector2(cx, ground_y + 22.0), float(a["anim"]) * 0.6,
				Vector2(1.0, 0.34))
		var ma := 0.5 + 0.15 * sin(float(a["anim"]) * 3.0)
		draw_texture_rect(magic, Rect2(-70.0, -70.0, 140.0, 140.0), false,
				Color(1.0, 0.85, 0.95, ma))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 身周光晕（跟随立绘高度）
	var glow: Texture2D = vfx_tex.get("glow", null)
	if glow != null:
		var ga := 0.32 + 0.1 * sin(float(a["anim"]) * 2.4)
		draw_texture_rect(glow, Rect2(cx - 130.0, ground_y + 8.0 - th - 10.0, 260.0, th + 46.0),
				false, Color(1.0, 0.78, 0.90, ga))

	# 人物：原生像素尺寸，右边缘 = 138，底边 = groundY + 8
	if tex != null:
		var tint := Color(1, 1, 1, 1)
		if float(a["flash"]) > 0.0:
			tint = Color(1.0, 0.45, 0.45, 1.0)
		draw_texture_rect(tex, Rect2(138.0 - tw, ground_y + 8.0 - th + bob, tw, th),
				false, tint)
	else:
		draw_rect(Rect2(138.0 - tw, ground_y + 8.0 - th + bob, tw, th),
				Color(1.0, 0.6, 0.75, 0.85))

	# 施法光
	if float(a["cast_t"]) > 0.0:
		var flare: Texture2D = vfx_tex.get("flare", null)
		if flare != null:
			var fs := 260.0 + (0.7 - float(a["cast_t"])) * 220.0
			var fa := 0.5 * clampf(float(a["cast_t"]) / 0.7, 0.0, 1.0)
			draw_texture_rect(flare,
					Rect2(cx - fs * 0.5, ally_head_y() - fs * 0.5, fs, fs), false,
					Color(1, 1, 1, fa))


## 第四关 HUD：右下角我方 Boss 血条 + 轮次
## 对局内「返回主页」按钮
const HOME_BTN := {"w": 116.0, "h": 40.0}
func home_btn_rect() -> Rect2:
	return Rect2(W - HOME_BTN["w"] - 10.0, H - HOME_BTN["h"] - 10.0,
			HOME_BTN["w"], HOME_BTN["h"])
func back_to_menu() -> void:
	harbor.battle.leave()
	mode = "menu"
	paused = false
	selected_card = ""
	shovel = false
	banner_text = ""
	banner_time = 0.0
	sfx("click")


func draw_home_button() -> void:
	if mode != "play":
		return
	var pr := pause_btn_rect()
	rrect(pr, Color(0.10, 0.14, 0.20, 0.86) if not paused else Color("ffd166"), 10)
	rrect_border(pr, Color(1, 1, 1, 0.28) if not paused else Color("fff3b0"), 1, 10)
	text("继续" if paused else "暂停", Vector2(pr.position.x, pr.position.y + 26.0), 15,
			Color("1f1505") if paused else Color("dfe9f3"), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x)
	var r := home_btn_rect()
	rrect(r, Color(0.05, 0.07, 0.10, 0.84), 10)
	rrect_border(r, Color(1, 1, 1, 0.28), 1, 10)
	text("返回主页", Vector2(r.position.x, r.position.y + 26.0), 15,
			Color("dfe9f3"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)


func draw_pause_overlay() -> void:
	if mode != "play" or not paused:
		return
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.035, 0.06, 0.68))
	var bw := 320.0
	var bh := 292.0
	var bx := (W - bw) * 0.5
	var by := (H - bh) * 0.5
	rrect(Rect2(bx, by, bw, bh), Color(0.09, 0.125, 0.18, 0.96), 16)
	rrect_border(Rect2(bx, by, bw, bh), Color(0.62, 0.82, 1.0, 0.5), 2, 16)
	dtext("游戏已暂停", Vector2(bx, by + 22.0), 24, Color("ffd93d"), HORIZONTAL_ALIGNMENT_CENTER, bw)
	var sub_lv := "第 %d 关 · %s" % [level, String(level_cfg().get("sub", ""))]
	dtext(sub_lv, Vector2(bx, by + 56.0), 13, Color(0.75, 0.83, 0.92), HORIZONTAL_ALIGNMENT_CENTER, bw)
	draw_button(Vector2(W * 0.5, by + 108.0), 216.0, 42.0, "继续游戏", Color("7ed957"), Color("0e2208"), 16)
	draw_button(Vector2(W * 0.5, by + 160.0), 216.0, 40.0, "声音：%s" % ("静音" if is_global_muted() else "开启"),
			Color("3c4c5f"), Color("e6f0f8"), 15)
	draw_button(Vector2(W * 0.5, by + 210.0), 216.0, 40.0, "重新开始", Color("4aa3df"), Color("06202e"), 15)
	draw_button(Vector2(W * 0.5, by + 260.0), 216.0, 38.0, "返回主页", Color("d96262"), Color.WHITE, 15)


func handle_pause_click(pos: Vector2) -> bool:
	var by := (H - 292.0) * 0.5
	if hit_button(pos, Vector2(W * 0.5, by + 108.0), 216.0, 42.0):
		paused = false
		sfx("click")
		return true
	if hit_button(pos, Vector2(W * 0.5, by + 160.0), 216.0, 40.0):
		toggle_global_mute()
		return true
	if hit_button(pos, Vector2(W * 0.5, by + 210.0), 216.0, 40.0):
		reset_game()
		sfx("click")
		return true
	if hit_button(pos, Vector2(W * 0.5, by + 260.0), 216.0, 38.0):
		back_to_menu()
		return true
	return true


func draw_ally_hud() -> void:
	var a = ally
	if a == null:
		return
	var hw := 286.0
	var hh := 44.0
	var hx := W - hw - 12.0
	var hy := H - 102.0
	rrect(Rect2(hx, hy, hw, hh), Color(0.04, 0.063, 0.094, 0.84), 10)
	rrect_border(Rect2(hx, hy, hw, hh), Color(1.0, 0.62, 0.80, 0.55), 2, 10)

	# 头像（跟随当前形象）
	var face := ally_cur_face()
	if face != null:
		draw_texture_rect(face, Rect2(hx + 5.0, hy + 5.0, 34.0, 34.0), false)
		rrect_border(Rect2(hx + 5.0, hy + 5.0, 34.0, 34.0), Color(1.0, 0.72, 0.86, 0.5), 1, 8)
	# 名字
	text(String(ALLY_NAMES.get(ally_skin, "小樱")) + " · 营地守卫",
			Vector2(hx + 46.0, hy + 16.0), 13, Color("ffd6e8"))

	# 血条
	var bx := hx + 46.0
	var by := hy + 20.0
	var bw := hw - 58.0
	var bh := 12.0
	var ratio := clampf(float(a["hp"]) / float(a["max_hp"]), 0.0, 1.0)
	rrect(Rect2(bx, by, bw, bh), Color(1, 1, 1, 0.14), 6)
	if ratio > 0.0:
		rrect(Rect2(bx, by, bw * ratio, bh), Color("ff7fb8"), 6)
		rrect(Rect2(bx, by, bw * ratio, bh * 0.45), Color("ffd0e4"), 5)
	# 护盾条
	if float(a["shield_t"]) > 0.0:
		rrect(Rect2(bx, by, bw * clampf(float(a["shield_t"]) / 3.0, 0.0, 1.0), 4.0),
				Color(0.66, 0.90, 1.0, 0.85), 3)

	# 数值 + 轮次
	text("%d / %d" % [int(ceil(float(a["hp"]))), int(float(a["max_hp"]))],
			Vector2(bx, hy + 43.0), 11, Color("dfe9f3"))
	text("第 %d 轮 · 击杀 %d" % [duel_round(), killed_total],
			Vector2(hx + hw - 128.0, hy + 43.0), 11, Color("ffd166"),
			HORIZONTAL_ALIGNMENT_RIGHT, 120.0)


# ============================================================
# 第六关：塔防（保卫萝卜式）
# ============================================================

func is_td() -> bool:
	return bool(level_cfg().get("td", false))


## 路径累计长度与折线缓存（只算一次）
func td_path_init() -> void:
	if not td_path_cum.is_empty():
		return
	td_path_len = 0.0
	td_path_poly = PackedVector2Array()
	for i in TD_PATH.size():
		if i > 0:
			td_path_len += TD_PATH[i].distance_to(TD_PATH[i - 1])
		td_path_cum.append(td_path_len)
		td_path_poly.append(TD_PATH[i])
	td_path_poly.append(Vector2(float(TD_CARROT["x"]), float(TD_CARROT["y"])))


## 路径上第 progress 像素处的坐标
func td_path_point(progress: float) -> Vector2:
	var d := maxf(0.0, progress)
	for i in range(1, TD_PATH.size()):
		if d <= float(td_path_cum[i]) or i == TD_PATH.size() - 1:
			var seg_len := float(td_path_cum[i]) - float(td_path_cum[i - 1])
			var t := 0.0 if seg_len <= 0.0 else clampf((d - float(td_path_cum[i - 1])) / seg_len, 0.0, 1.0)
			return TD_PATH[i - 1].lerp(TD_PATH[i], t)
	return TD_PATH[0]


## 某一波的出怪列表（数量 ×3，8 种僵尸）
func td_wave_list(w: int) -> Array:
	var list: Array = []
	var n := int(round(3.0 * (4.0 + float(w))))
	for i in n:
		var t := "normal"
		if w >= 2 and i % 5 == 4:
			t = "flag"
		if w >= 3 and i % 4 == 3:
			t = "cone"
		if w >= 5 and i % 7 == 6:
			t = "runner"
		if w >= 6 and i % 6 == 5:
			t = "pole"
		if w >= 8 and i % 9 == 8:
			t = "bucket"
		if w >= 10 and i % 11 == 10:
			t = "brute"
		list.append(t)
	if w == int(TD_CFG["waves"]):
		list.append("boss")
	return list


## 塔的当前属性（含等级加成 + 强化塔位加成）
func td_tower_stats(tw: Dictionary, slot: Dictionary = {}) -> Dictionary:
	var def: Dictionary = TD_TOWERS[String(tw["key"])]
	var lv := maxi(1, int(tw.get("level", 1)))
	var boost_mul := float(TD_BOOST_DMG) if bool(slot.get("boost", false)) else 1.0
	var aff_mul := affection_td_mul(String(tw["key"]))
	return {
		"dmg": float(def["dmg"]) * 1.2 * boost_mul * aff_mul * (1.0 + float(lv - 1) * 0.35),
		"rate": float(def["rate"]) * (1.0 + float(lv - 1) * 0.12),
		"range": float(def["range"]) * (1.0 + float(lv - 1) * 0.06),
	}


## 该塔位最多能放几座塔
func td_slot_cap(slot: Dictionary) -> int:
	return 2 if bool(slot.get("boost", false)) else 1


## 该塔位里等级最低的一座塔（升级优先升它）
func td_weakest_tower(slot: Dictionary):
	var best = null
	for tw in slot["towers"]:
		if best == null or int(tw.get("level", 1)) < int(best.get("level", 1)):
			best = tw
	return best


func td_upgrade_cost(tw: Dictionary) -> int:
	return int(round(float(TD_TOWERS[String(tw["key"])]["cost"]) * 0.8 *
			float(maxi(1, int(tw.get("level", 1))))))


func td_upgrade_rect() -> Rect2:
	return Rect2(W - 196.0, H - 214.0, 176.0, 40.0)


## 底部 8 张塔卡片的位置
func td_card_layout() -> Array:
	var cards: Array = []
	var cw := 76.0
	var chh := 64.0
	var cgap := 6.0
	var cy := H - chh - 8.0
	for i in TD_KEYS.size():
		var x := 16.0 + float(i) * (cw + cgap)
		cards.append({"x": x, "y": cy, "w": cw, "h": chh,
				"cx": x + cw * 0.5, "cy": cy + chh * 0.5, "key": String(TD_KEYS[i])})
	return cards


## 塔防里对敌人造成伤害
func td_damage(en: Dictionary, dmg: float, src_key: String = "") -> void:
	if bool(en["dead"]):
		return
	if src_key != "":
		affection_gain_capped(src_key, dmg / 260.0, "kill")
	var T: Dictionary = td
	dmg = harbor.battle.damage(src_key,dmg,en.hp)
	en["hp"] = float(en["hp"]) - dmg
	en["flash"] = 0.14
	if float(en["hp"]) <= 0.0:
		en["dead"] = true
		en["death_t"] = 0.0
		T["coins"] = float(T["coins"]) + float(en["reward"])
		T["kills"] = int(T["kills"]) + 1
		var p := td_path_point(float(en["prog"]))
		T["fx"].append({"x": p.x, "y": p.y, "life": 0.45, "max": 0.45, "kind": "coin"})
		add_floating_text(p.x, _text_y(p.y - 50.0), "+" + str(int(en["reward"])), Color("ffe066"))
		sfx("click")


## 升级塔位里等级最低的塔
func td_upgrade(slot: Dictionary) -> void:
	var T: Dictionary = td
	var tw = td_weakest_tower(slot)
	if tw == null:
		return
	if int(tw.get("level", 1)) >= 3:
		banner_text = "已经是满级了"
		banner_time = 1.2
		return
	var cost := td_upgrade_cost(tw)
	if not gm_mode and float(T["coins"]) < float(cost):
		banner_text = "算力不够升级！"
		banner_time = 1.2
		return
	if not gm_mode:
		T["coins"] = float(T["coins"]) - float(cost)
	tw["level"] = int(tw.get("level", 1)) + 1
	T["fx"].append({"x": float(slot["x"]), "y": float(slot["y"]), "life": 0.5,
			"max": 0.5, "kind": "build"})
	add_floating_text(float(slot["x"]), float(slot["y"]) - 60.0,
			"Lv." + str(int(tw["level"])), Color("ffd166"))
	sfx("sun")


## 塔防每帧更新：波次 / 出怪 / 敌人 / 塔攻击 / 胜负
func update_td(dt: float) -> void:
	var T = td
	if T == null:
		return
	if banner_time > 0.0:
		banner_time -= dt
		if banner_time <= 0.0:
			banner_text = ""
	if aff_up != null:
		aff_up["t"] = float(aff_up["t"]) - dt
		if float(aff_up["t"]) <= 0.0:
			aff_up = null
	if aff_bubble != null:
		aff_bubble["t"] = float(aff_bubble["t"]) - dt
		if float(aff_bubble["t"]) <= 0.0:
			aff_bubble = null
	if float(T["base_shake"]) > 0.0:
		T["base_shake"] = maxf(0.0, float(T["base_shake"]) - dt * 2.0)
	if screen_shake > 0.0:
		screen_shake = maxf(0.0, screen_shake - dt * 2.8)
	if float(T["hurt_t"]) > 0.0:
		T["hurt_t"] = float(T["hurt_t"]) - dt

	# 波次调度
	if int(T["wave"]) < int(TD_CFG["waves"]):
		T["wave_t"] = float(T["wave_t"]) - dt
		if float(T["wave_t"]) <= 0.0:
			T["wave"] = int(T["wave"]) + 1
			T["spawn_q"] = td_wave_list(int(T["wave"]))
			T["spawn_t"] = 0.0
			var bonus := 30 + int(T["wave"]) * 8
			if not gm_mode:
				T["coins"] = float(T["coins"]) + float(bonus)
			add_floating_text(W * 0.5, 160.0, "+%d 算力" % bonus, Color("ffd166"))
			var is_boss := int(T["wave"]) == int(TD_CFG["waves"])
			banner_text = "最终波：僵王来了！" if is_boss else "第 %d 波僵尸来袭" % int(T["wave"])
			banner_time = 2.2
			if is_boss:
				sfx("boss")
			else:
				sfx("wave")
			T["wave_t"] = float(TD_CFG["wave_gap"]) + float(T["spawn_q"].size()) * float(TD_CFG["spawn_gap"]) * 0.55

	# 出怪
	if not T["spawn_q"].is_empty():
		T["spawn_t"] = float(T["spawn_t"]) - dt
		if float(T["spawn_t"]) <= 0.0:
			T["spawn_t"] = float(TD_CFG["spawn_gap"])
			var q: Array = T["spawn_q"]
			var ztype := String(q.pop_front())
			var def: Dictionary = TD_ENEMY.get(ztype, TD_ENEMY["normal"])
			var hp_mul := 1.0 + float(int(T["wave"]) - 1) * 0.13
			T["enemies"].append({
				"type": ztype, "prog": 0.0, "off": (randf() - 0.5) * 18.0,
				"skin_key": zombie_skin_pick_key(),
				"slow_t": 0.0, "flash": 0.0, "walk": randf() * 5.0,
				"hp": round(float(def["hp"]) * hp_mul),
				"max_hp": round(float(def["hp"]) * hp_mul),
				"speed": float(def["speed"]), "dmg": float(def["dmg"]),
				"reward": int(def["reward"]), "dead": false, "death_t": 0.0,
			})

	# 敌人移动
	for en in T["enemies"].duplicate():
		if bool(en["dead"]):
			en["death_t"] = float(en["death_t"]) + dt
			if float(en["death_t"]) > 0.8:
				T["enemies"].erase(en)
			continue
		if float(en["slow_t"]) > 0.0:
			en["slow_t"] = float(en["slow_t"]) - dt
		if float(en["flash"]) > 0.0:
			en["flash"] = float(en["flash"]) - dt
		en["walk"] = float(en["walk"]) + dt
		en["prog"] = float(en["prog"]) + float(en["speed"]) * (
			0.5 if float(en["slow_t"]) > 0.0 else 1.0) * dt
		if float(en["prog"]) >= td_path_len:
			T["base_hp"] = float(T["base_hp"]) - float(en["dmg"])
			T["base_shake"] = 1.0
			T["hurt_t"] = 0.7
			T["enemies"].erase(en)
			T["fx"].append({"x": TD_CARROT.x, "y": TD_CARROT.y, "life": 0.5,
					"max": 0.5, "kind": "hit"})
			sfx("eat")
			if float(T["base_hp"]) <= 0.0:
				T["base_hp"] = 0.0
				mode = "lose"
				banner_text = "萝卜被吃掉了……"
				banner_time = 3.0
				sfx("lose")
				return

	# 塔攻击（强化塔位两座塔各自独立开火）
	for slot in T["slots"]:
		var cap := td_slot_cap(slot)
		for tw in slot["towers"]:
			tw["cd"] = float(tw["cd"]) - dt
			if float(tw["cd"]) > 0.0:
				continue
			var def2: Dictionary = TD_TOWERS[String(tw["key"])]
			var stats := td_tower_stats(tw, slot)
			var best = null
			var best_prog := -1.0
			var slot_pos := Vector2(float(slot["x"]), float(slot["y"]))
			for en in T["enemies"]:
				if bool(en["dead"]):
					continue
				var pos := td_path_point(float(en["prog"]))
				if pos.distance_to(slot_pos) <= float(stats["range"]) and float(en["prog"]) > best_prog:
					best = en
					best_prog = float(en["prog"])
			if best == null:
				tw["cd"] = 0.15
				continue
			tw["cd"] = 1.0 / float(stats["rate"])
			var bpos := td_path_point(float(best["prog"]))
			T["shots"].append({"x": float(slot["x"]), "y": float(slot["y"]) - 26.0,
					"tx": bpos.x, "ty": bpos.y, "t": 0.0, "life": 0.15,
					"kind": String(def2["kind"])})
			var targets: Array = []
			if String(def2["kind"]) == "aoe":
				for en in T["enemies"]:
					if bool(en["dead"]):
						continue
					var p2 := td_path_point(float(en["prog"]))
					if p2.distance_to(bpos) <= float(def2.get("aoe_r", 50.0)):
						targets.append(en)
			else:
				targets = [best]
			for en in targets:
				var mul := 0.85 if String(def2["kind"]) == "aoe" else 1.0
				td_damage(en, float(stats["dmg"]) * mul, String(tw["key"]))
				if String(def2["kind"]) == "slow":
					en["slow_t"] = 1.6
			if String(def2["kind"]) == "aoe":
				T["fx"].append({"x": bpos.x, "y": bpos.y, "life": 0.35, "max": 0.35,
						"kind": "boom", "r": float(def2.get("aoe_r", 50.0))})
			if String(def2["kind"]) == "aoe":
				sfx("boom")
			else:
				sfx("shoot")
			if cap < 0:
				continue

	# 弹道 / 特效
	for sh in T["shots"].duplicate():
		sh["t"] = float(sh["t"]) + dt
		if float(sh["t"]) >= float(sh["life"]):
			T["shots"].erase(sh)
	for fx in T["fx"].duplicate():
		fx["life"] = float(fx["life"]) - dt
		if float(fx["life"]) <= 0.0:
			T["fx"].erase(fx)

	# 胜利
	if not bool(T["finished"]) and int(T["wave"]) >= int(TD_CFG["waves"]) and T["spawn_q"].is_empty():
		var alive := 0
		for e in T["enemies"]:
			if not bool(e["dead"]):
				alive += 1
		if alive == 0:
			T["finished"] = true
			mode = "win"
			award_heart_token()
			add_win()
			banner_text = "萝卜守住了！"
			banner_time = 3.0
			sfx("win")


## 画路径（复用缓存折线，三层：深棕外框 / 土黄主体 / 浅色中线）
func td_stroke_path(width: float, color: Color) -> void:
	if td_path_poly.is_empty():
		td_path_init()
	draw_polyline(td_path_poly, color, width, true)
	for p2 in td_path_poly:
		draw_circle(p2, width * 0.5, color)


## 绘制塔防场景
func draw_td() -> void:
	var T = td
	if T == null:
		return

	# ---- 无缝背景草地 ----
	_draw_vgrad_rect(Rect2(0, 0, W, H), Color("1f323d"), Color("223a29"))
	if lawn_tex != null:
		draw_texture_rect(lawn_tex, Rect2(0.0, 86.0, W, H - 106.0), true,
				Color(1, 1, 1, 0.88))
	else:
		draw_rect(Rect2(0.0, 86.0, W, H - 106.0), Color("57963f"))
	_draw_vgrad_rect(Rect2(0.0, 0.0, W, 94.0), Color("1a2834"), Color(0.10, 0.16, 0.20, 0.0))
	_draw_vgrad_rect(Rect2(0.0, H - 96.0, W, 96.0), Color(0.06, 0.10, 0.12, 0.0), Color(0.06, 0.10, 0.12, 0.72))

	# ---- 路径 ----
	td_stroke_path(float(TD_CFG["path_w"]) + 10.0, Color(0.27, 0.21, 0.13, 0.85))
	td_stroke_path(float(TD_CFG["path_w"]), Color("b08e60"))
	td_stroke_path(float(TD_CFG["path_w"]) * 0.45, Color(0.89, 0.78, 0.62, 0.5))

	# ---- 塔位 ----
	for slot in T["slots"]:
		var sx := float(slot["x"])
		var sy := float(slot["y"])
		if td_plat_tex != null:
			draw_texture_rect(td_plat_tex, Rect2(sx - 34.0, sy - 26.0, 68.0, 68.0), false)
		else:
			draw_set_transform(Vector2(sx, sy), 0.0, Vector2(1.0, 0.47))
			draw_circle(Vector2.ZERO, 30.0, Color("9e8058"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 强化塔位：金色光环
		if bool(slot.get("boost", false)):
			var ha := 0.55 + 0.2 * sin(game_time * 2.5 + float(slot["i"]))
			draw_set_transform(Vector2(sx, sy + 8.0), 0.0, Vector2(1.0, 0.53))
			draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 48, Color(1.0, 0.82, 0.4, ha), 2.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if int(T["sel_slot"]) == int(slot["i"]):
			draw_set_transform(Vector2(sx, sy), 0.0, Vector2(1.0, 0.53))
			draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 48, Color(1.0, 0.84, 0.47, 0.95), 3.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var towers_a: Array = slot["towers"]
		if towers_a.size() < td_slot_cap(slot):
			var a := 0.55 + 0.25 * sin(game_time * 3.0 + float(slot["i"]))
			var plus_txt := "++" if bool(slot.get("boost", false)) else "+"
			var plus_col := Color(1.0, 0.88, 0.54, a) if bool(slot.get("boost", false)) else Color(0.91, 0.86, 0.74, a)
			text(plus_txt, Vector2(sx - 16.0, sy + 6.0), 16, plus_col,
					HORIZONTAL_ALIGNMENT_CENTER, 32.0)

	# ---- 选中塔的射程圈（每座塔半透明填充 + 虚线框）----
	if int(T["sel_slot"]) >= 0:
		var slots: Array = T["slots"]
		var idx := int(T["sel_slot"])
		if idx < slots.size():
			var slot2: Dictionary = slots[idx]
			for tw_r in slot2["towers"]:
				var st := td_tower_stats(tw_r, slot2)
				var rr := float(st["range"])
				draw_circle(Vector2(float(slot2["x"]), float(slot2["y"])), rr, Color(1.0, 0.84, 0.47, 0.08))
				var seg := 24
				for si_r in seg:
					if si_r % 2 == 0:
						continue
					var a1 := TAU * float(si_r) / float(seg)
					var a2 := TAU * float(si_r + 1) / float(seg)
					draw_arc(Vector2(float(slot2["x"]), float(slot2["y"])), rr, a1, a2, 4,
							Color(1.0, 0.84, 0.47, 0.58), 2.0, true)

	# ---- 塔（强化位两座并排，各缩 0.84）----
	for slot in T["slots"]:
		var towers_b: Array = slot["towers"]
		if towers_b.is_empty():
			continue
		var two := towers_b.size() == 2
		for ti in towers_b.size():
			var tw = towers_b[ti]
			var tkey := String(tw["key"])
			var s_tex: Texture2D = tex.get(tkey, null)
			var dx := (-16.0 if ti == 0 else 16.0) if two else 0.0
			var tscale := 0.84 if two else 1.0
			var base_h := 74.0 + float(maxi(1, int(tw.get("level", 1))) - 1) * 6.0
			var th := base_h * tscale
			var sx2 := float(slot["x"]) + dx
			var sy2 := float(slot["y"])
			if s_tex != null:
				var tw2 := th * (float(s_tex.get_width()) / float(s_tex.get_height()))
				draw_texture_rect(s_tex, Rect2(sx2 - tw2 * 0.5, sy2 - th + 12.0, tw2, th), false)
			else:
				draw_rect(Rect2(sx2 - 14.0, sy2 - 40.0, 28.0, 46.0), Color("8e44ad"))
			# 等级点
			var dot_r := 2.6 if two else 3.4
			var dot_gap := 7.0 if two else 10.0
			var dot_x := sx2 - (6.0 if two else 10.0)
			for i in maxi(1, int(tw.get("level", 1))):
				draw_circle(Vector2(dot_x + float(i) * dot_gap, sy2 + 16.0), dot_r, Color("ffd166"))

	# ---- 敌人（8 种：种类光环 / 巨力放大 / 屏幕外跳过）----
	for en in T["enemies"]:
		var base := td_path_point(float(en["prog"]))
		var off := float(en["off"])
		var ahead := td_path_point(float(en["prog"]) + 6.0)
		var behind := td_path_point(maxf(0.0, float(en["prog"]) - 6.0))
		var nrm := Vector2(-(ahead.y - behind.y), ahead.x - behind.x)
		if nrm.length() <= 0.001:
			nrm = Vector2(0, 1)
		var pos := base + nrm.normalized() * off
		if pos.x < -60.0 or pos.x > W + 60.0:
			continue
		var etype := String(en["type"])
		var edef: Dictionary = TD_ENEMY.get(etype, TD_ENEMY["normal"])
		var big := float(edef.get("big", 1.0))
		var en_alpha := maxf(0.0, 1.0 - float(en["death_t"]) / 0.8) if bool(en["dead"]) else 1.0
		# 影子
		draw_set_transform(Vector2(pos.x, pos.y + 6.0), 0.0, Vector2(1.0, 0.31))
		draw_circle(Vector2.ZERO, 16.0, Color(0, 0, 0, 0.22 * en_alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 种类光环
		var aura_key := String(edef.get("aura", ""))
		if aura_key != "" and not bool(en["dead"]):
			var aa := 0.55 + 0.25 * sin(game_time * 6.0 + float(en["walk"]) * 2.0)
			draw_set_transform(Vector2(pos.x, pos.y + 4.0), 0.0, Vector2(1.0, 0.4))
			draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 40, Color(aura_key, aa), 2.5, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# ---- 自定义僵尸立绘（塔防；runner/pole/brute/boss 保持原样）----
		if ZOMBIE_SKIN_TYPES.has(etype):
			var ctex2 := zombie_tex_for_key(String(en.get("skin_key", "")))
			if ctex2 != null:
				var cch := 74.0
				var ccw := cch * (float(ctex2.get_width()) / float(ctex2.get_height()))
				var cphase := float(en["walk"]) * 9.0
				var cwob := 0.0 if bool(en["dead"]) else sin(cphase) * 1.6
				var crot := 0.0 if bool(en["dead"]) else sin(cphase + float(en["off"])) * 0.03
				draw_set_transform(pos + Vector2(0, 8.0 - cwob), crot, Vector2.ONE)
				if float(en["flash"]) > 0.0:
					draw_texture_rect(ctex2, Rect2(-ccw * 0.5, -cch, ccw, cch), false,
							Color(1, 1, 1, en_alpha * 0.55))
				if float(en["slow_t"]) > 0.0:
					draw_texture_rect(ctex2, Rect2(-ccw * 0.5, -cch, ccw, cch), false,
							Color(0.47, 0.78, 1.0, en_alpha * 0.5))
				draw_texture_rect(ctex2, Rect2(-ccw * 0.5, -cch, ccw, cch), false,
						Color(1, 1, 1, en_alpha))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var r_c := maxf(0.0, float(en["hp"]) / float(en["max_hp"]))
				if r_c < 1.0 and not bool(en["dead"]):
					draw_rect(Rect2(pos.x - 17.0, pos.y - 76.0, 34.0, 5.0), Color(0, 0, 0, 0.55))
					var hpc_c2: Color = Color("7ed957") if r_c > 0.5 else (
							Color("ffd166") if r_c > 0.25 else Color("ff6b6b"))
					draw_rect(Rect2(pos.x - 17.0, pos.y - 76.0, 34.0 * r_c, 5.0), hpc_c2)
				continue

		# 贴图：sprite 优先，其次 frames 指定帧组，最后用自身类型
		var e_tex: Texture2D = null
		var sprite_key := String(edef.get("sprite", ""))
		if sprite_key == "boss":
			e_tex = boss_tex
		elif sprite_key == "pole":
			e_tex = pole_tex
		else:
			var frames_kind := String(edef.get("frames", etype))
			var frames: Dictionary = zombie_tex.get(frames_kind, {})
			var walk: Array = frames.get("walk", [])
			if walk.size() > 0:
				e_tex = walk[int(floor(absf(float(en["walk"])) * 9.0)) % walk.size()]
		var eh: float = 150.0 if etype == "boss" else float(round(74.0 * big))
		if e_tex != null:
			var ew: float = eh * (float(e_tex.get_width()) / float(e_tex.get_height()))
			if float(en["flash"]) > 0.0:
				draw_texture_rect(e_tex, Rect2(pos.x - ew * 0.5, pos.y - eh + 8.0, ew, eh),
						false, Color(1, 1, 1, en_alpha * 0.55))
			if float(en["slow_t"]) > 0.0:
				draw_texture_rect(e_tex, Rect2(pos.x - ew * 0.5, pos.y - eh + 8.0, ew, eh),
						false, Color(0.47, 0.78, 1.0, en_alpha * 0.5))
				draw_circle(pos, 12.0, Color(0.47, 0.78, 1.0, 0.35))
			draw_texture_rect(e_tex, Rect2(pos.x - ew * 0.5, pos.y - eh + 8.0, ew, eh),
					false, Color(1, 1, 1, en_alpha))
		# 血条（位置跟放大系数走）
		var r := maxf(0.0, float(en["hp"]) / float(en["max_hp"]))
		if r < 1.0 and not bool(en["dead"]):
			var bw := 90.0 if etype == "boss" else 34.0
			var bar_y: float = pos.y - (150.0 if etype == "boss" else float(round(76.0 * big)))
			draw_rect(Rect2(pos.x - bw * 0.5, bar_y, bw, 5.0), Color(0, 0, 0, 0.55))
			var hpc: Color = Color("7ed957") if r > 0.5 else (Color("ffd166") if r > 0.25 else Color("ff6b6b"))
			draw_rect(Rect2(pos.x - bw * 0.5, bar_y, bw * r, 5.0), hpc)

	# ---- 弹道 ----
	for sh in T["shots"]:
		var k := clampf(float(sh["t"]) / float(sh["life"]), 0.0, 1.0)
		var px := float(sh["x"]) + (float(sh["tx"]) - float(sh["x"])) * k
		var py := float(sh["y"]) + (float(sh["ty"]) - float(sh["y"])) * k
		var kind := String(sh["kind"])
		var col := Color("8fd8ff") if kind == "slow" else (
				Color("ffb86b") if kind == "aoe" else Color("fff3b0"))
		draw_circle(Vector2(px, py), 5.0 if kind == "sniper" else 4.0, col)

	# ---- 特效 ----
	for fx in T["fx"]:
		var k2 := 1.0 - float(fx["life"]) / float(fx["max"])
		var kind2 := String(fx["kind"])
		var fx_pos := Vector2(float(fx["x"]), float(fx["y"]))
		if kind2 == "boom":
			draw_circle(fx_pos, float(fx.get("r", 50.0)) * (0.4 + k2 * 0.8),
					Color(1.0, 0.72, 0.42, 0.75 * (1.0 - k2)))
		elif kind2 == "coin":
			draw_circle(fx_pos - Vector2(0, k2 * 28.0), 5.0, Color(1.0, 0.88, 0.4, 1.0 - k2))
		elif kind2 == "hit":
			draw_arc(Vector2(float(TD_CARROT["x"]), float(TD_CARROT["y"])),
					30.0 + k2 * 40.0, 0.0, TAU, 40, Color(1.0, 0.42, 0.42, 0.8 * (1.0 - k2)), 4.0, true)
		elif kind2 == "build":
			draw_set_transform(fx_pos, 0.0, Vector2(1.0, 0.53))
			draw_arc(Vector2.ZERO, 30.0 + k2 * 26.0, 0.0, TAU, 40,
					Color(0.61, 0.88, 0.48, 0.8 * (1.0 - k2)), 3.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# ---- 萝卜 ----
	var shake := 0.0
	if float(T["base_shake"]) > 0.0:
		shake = (randf() - 0.5) * 10.0 * float(T["base_shake"])
	var cimg: Texture2D = td_hurt_tex if (float(T["hurt_t"]) > 0.0 and td_hurt_tex != null) else td_carrot_tex
	if cimg != null:
		var bob := sin(game_time * 2.2) * 3.0
		draw_texture_rect(cimg, Rect2(float(TD_CARROT["x"]) - 44.0 + shake,
				float(TD_CARROT["y"]) - 56.0 + bob, 88.0, 88.0), false)
	# 萝卜血条
	var hp_r := clampf(float(T["base_hp"]) / float(T["base_max_hp"]), 0.0, 1.0)
	var cx0 := float(TD_CARROT["x"])
	var cy0 := float(TD_CARROT["y"])
	rrect(Rect2(cx0 - 52.0, cy0 - 76.0, 104.0, 12.0), Color(0, 0, 0, 0.55), 6)
	var hpc2 := Color("7ed957") if hp_r > 0.5 else (Color("ffd166") if hp_r > 0.25 else Color("ff6b6b"))
	rrect(Rect2(cx0 - 50.0, cy0 - 74.0, 100.0 * hp_r, 8.0), hpc2, 4)
	text("萝卜 %d/%d" % [int(ceil(float(T["base_hp"]))), int(float(T["base_max_hp"]))],
			Vector2(cx0 - 60.0, cy0 - 82.0), 12, Color("dfe9f3"),
			HORIZONTAL_ALIGNMENT_CENTER, 120.0)

	# ---- HUD：算力 + 倍速 ----
	rrect(Rect2(W - 176.0, 96.0, 160.0, 34.0), Color(0.04, 0.063, 0.094, 0.86), 10)
	rrect_border(Rect2(W - 176.0, 96.0, 160.0, 34.0), Color(1.0, 0.82, 0.4, 0.4), 1, 10)
	text("算力 %d" % int(floor(float(T["coins"]))), Vector2(W - 176.0, 120.0), 18,
			Color("ffd166"), HORIZONTAL_ALIGNMENT_RIGHT, 148.0)
	var tspd := td_speed_btn_rect()
	rrect(tspd, Color(0.14, 0.22, 0.30, 0.88) if game_speed == 1 else Color("ffd166"), 9)
	rrect_border(tspd, Color(1, 0.9, 0.7, 0.45), 1, 9)
	text("%dx" % game_speed, Vector2(tspd.position.x, tspd.position.y + 20.0), 14,
			Color("2a1a05") if game_speed > 1 else Color("f6e7c8"), HORIZONTAL_ALIGNMENT_CENTER, tspd.size.x)
	# 波次
	rrect(Rect2(W * 0.5 - 120.0, 96.0, 240.0, 34.0), Color(0.04, 0.063, 0.094, 0.86), 10)
	rrect_border(Rect2(W * 0.5 - 120.0, 96.0, 240.0, 34.0), Color(0.55, 0.78, 1.0, 0.35), 1, 10)
	var wave_n := int(T["wave"])
	var label := ""
	if wave_n >= int(TD_CFG["waves"]):
		label = "第 %d 波 · 最后" % int(TD_CFG["waves"])
	else:
		label = "第 %d / %d 波" % [maxi(1, wave_n), int(TD_CFG["waves"])]
		if wave_n < int(TD_CFG["waves"]):
			label += "  (%ds)" % int(maxf(0.0, float(T["wave_t"])))
	text(label, Vector2(W * 0.5 - 120.0, 119.0), 15, Color("dfe9f3"),
			HORIZONTAL_ALIGNMENT_CENTER, 240.0)

	# ---- 卡片条 ----
	var cards := td_card_layout()
	var bar_x := float(cards[0]["x"]) - 8.0
	var bar_y := float(cards[0]["y"]) - 8.0
	rrect(Rect2(bar_x, bar_y, float(cards.size()) * 82.0 + 8.0, 80.0),
			Color(0.03, 0.047, 0.07, 0.68), 12)
	rrect_border(Rect2(bar_x, bar_y, float(cards.size()) * 82.0 + 8.0, 80.0),
			Color(1, 1, 1, 0.14), 1, 12)
	for c in cards:
		var def: Dictionary = TD_TOWERS[String(c["key"])]
		var c_on := String(T["sel_key"]) == String(c["key"])
		var afford := gm_mode or float(T["coins"]) >= float(def["cost"])
		rrect(Rect2(float(c["x"]), float(c["y"]), float(c["w"]), float(c["h"])),
				Color(1.0, 0.82, 0.4, 0.94) if c_on else Color(0.12, 0.16, 0.22, 0.92), 10)
		rrect_border(Rect2(float(c["x"]), float(c["y"]), float(c["w"]), float(c["h"])),
				Color("fff3b0") if c_on else Color(1, 1, 1, 0.16), 3 if c_on else 1, 10)
		var card_tex: Texture2D = tex.get(String(c["key"]), null)
		if card_tex != null:
			var ih := 32.0
			var iw := ih * (float(card_tex.get_width()) / float(card_tex.get_height()))
			draw_texture_rect(card_tex, Rect2(float(c["cx"]) - iw * 0.5, float(c["y"]) + 3.0, iw, ih),
					false, Color(1, 1, 1, 1.0 if afford else 0.45))
		var ccol := (Color("2a1e05") if c_on else Color("dfe9f3")) if afford else Color("7a8798")
		text(str(int(def["cost"])), Vector2(float(c["cx"]) - 38.0, float(c["y"]) + 47.0), 11, ccol,
				HORIZONTAL_ALIGNMENT_CENTER, 76.0)
		var pname := String(TD_SHORT_NAMES.get(String(c["key"]), String(c["key"])))
		text(pname, Vector2(float(c["cx"]) - 38.0, float(c["y"]) + 60.0), 11, ccol,
				HORIZONTAL_ALIGNMENT_CENTER, 76.0)

	# ---- 选中塔信息 + 升级 / 拆除按钮（贴在底部右侧，避开萝卜血条）----
	_td_sell_btn_rect = Rect2()
	if int(T["sel_slot"]) >= 0:
		var slots2: Array = T["slots"]
		var si := int(T["sel_slot"])
		if si < slots2.size():
			var slot3: Dictionary = slots2[si]
			var towers_c: Array = slot3["towers"]
			if not towers_c.is_empty():
				var up := td_upgrade_rect()
				var rows := towers_c.size() + (1 if bool(slot3.get("boost", false)) else 0)
				var panel_w := 230.0
				var panel_x := W - panel_w - 12.0
				var panel_h := 56.0 + float(rows) * 19.0
				var panel_y := H - panel_h - 62.0
				rrect(Rect2(panel_x, panel_y, panel_w, panel_h), Color(0.04, 0.063, 0.094, 0.92), 12)
				rrect_border(Rect2(panel_x, panel_y, panel_w, panel_h), Color(0.62, 0.85, 0.56, 0.45), 1, 12)
				var ty := panel_y + 18.0
				if bool(slot3.get("boost", false)):
					text("强化塔位 · 双塔 +10% 伤害",
							Vector2(panel_x + 12.0, ty), 11, Color("ffd166"))
					ty += 19.0
				for tw_r2 in towers_c:
					var st2 := td_tower_stats(tw_r2, slot3)
					var nm_r := String(TD_SHORT_NAMES.get(String(tw_r2["key"]), String(tw_r2["key"])))
					text(nm_r + " Lv." + str(int(tw_r2.get("level", 1))),
							Vector2(panel_x + 12.0, ty), 12, Color("dfe9f3"))
					text("伤害 %d · 射程 %d" % [int(round(float(st2["dmg"]))), int(round(float(st2["range"])))],
							Vector2(panel_x + 92.0, ty), 11, Color(0.67, 0.75, 0.82))
					ty += 19.0
				var target = td_weakest_tower(slot3)
				var maxed := target != null and int(target.get("level", 1)) >= 3
				var btn_y := panel_y + panel_h - 40.0
				var up_r := Rect2(panel_x + 10.0, btn_y, 124.0, 32.0)
				rrect(up_r, Color(0.24, 0.28, 0.34, 0.9) if maxed else Color(0.49, 0.85, 0.34, 0.94), 8)
				var ulabel := "已满级" if maxed else ("升级 (%s)" % str(td_upgrade_cost(target)))
				text(ulabel, Vector2(up_r.position.x, up_r.position.y + 21.0), 13,
						Color("9fb0c2") if maxed else Color("12220a"),
						HORIZONTAL_ALIGNMENT_CENTER, up_r.size.x)
				var sell_tw = towers_c[towers_c.size() - 1]
				var sell_val := td_sell_cost(sell_tw)
				_td_sell_btn_rect = Rect2(panel_x + 142.0, btn_y, 78.0, 32.0)
				rrect(_td_sell_btn_rect, Color(0.62, 0.22, 0.22, 0.92), 8)
				text("拆 +%d" % sell_val, Vector2(_td_sell_btn_rect.position.x, _td_sell_btn_rect.position.y + 21.0), 12,
						Color("ffe4e4"), HORIZONTAL_ALIGNMENT_CENTER, _td_sell_btn_rect.size.x)
				# 同步 up 热区提示兼容
				var _unused_up := up

	draw_home_button()
	draw_affection_bar()
	draw_banner()
	draw_aff_update()
	draw_aff_bubble()
	draw_pause_overlay()
	draw_overlays()


## 塔防点击：倍速 / 卡片 / 升级 / 拆除 / 塔位
func handle_td_click(p: Vector2) -> void:
	var T = td
	if T == null:
		return
	if td_speed_btn_rect().has_point(p):
		game_speed = 2 if game_speed == 1 else (3 if game_speed == 2 else 1)
		sfx("click")
		return
	# 卡片
	for c in td_card_layout():
		if Rect2(float(c["x"]), float(c["y"]), float(c["w"]), float(c["h"])).has_point(p):
			var ck := String(c["key"])
			T["sel_key"] = "" if String(T["sel_key"]) == ck else ck
			T["sel_slot"] = -1
			sfx("click")
			return
	# 升级 / 拆除按钮
	if int(T["sel_slot"]) >= 0:
		var slots_a: Array = T["slots"]
		var si2 := int(T["sel_slot"])
		if si2 < slots_a.size():
			var slot_u: Dictionary = slots_a[si2]
			var tw_list: Array = slot_u["towers"]
			if not tw_list.is_empty():
				var rows_u := tw_list.size() + (1 if bool(slot_u.get("boost", false)) else 0)
				var pw_u := 230.0
				var px_u := W - pw_u - 12.0
				var ph_u := 56.0 + float(rows_u) * 19.0
				var py_u := H - ph_u - 62.0
				var by_u := py_u + ph_u - 40.0
				var up_hit := Rect2(px_u + 10.0, by_u, 124.0, 32.0)
				var sell_hit := Rect2(px_u + 142.0, by_u, 78.0, 32.0)
				var tgt = td_weakest_tower(slot_u)
				if tgt != null and int(tgt.get("level", 1)) < 3 and (up_hit.has_point(p) or td_upgrade_rect().has_point(p)):
					td_upgrade(slot_u)
					return
				if sell_hit.has_point(p):
					var rem_tw: Dictionary = tw_list.pop_back()
					var refund := td_sell_cost(rem_tw)
					if not gm_mode:
						T["coins"] = float(T["coins"]) + float(refund)
					add_floating_text(float(slot_u["x"]), float(slot_u["y"]) - 42.0, "+%d 算力" % refund, Color("ffd166"))
					sfx("shovel")
					if tw_list.is_empty():
						T["sel_slot"] = -1
					return
	# 塔位
	for slot in T["slots"]:
		if p.distance_to(Vector2(float(slot["x"]), float(slot["y"]))) <= float(TD_CFG["slot_r"]) + 10.0:
			var sel_k := String(T["sel_key"])
			# 选了塔类型且该位未满 → 建塔 / 强化位再叠一座
			if sel_k != "" and slot["towers"].size() < td_slot_cap(slot):
				var cost := int(TD_TOWERS[sel_k]["cost"])
				if gm_mode or float(T["coins"]) >= float(cost):
					if not gm_mode:
						T["coins"] = float(T["coins"]) - float(cost)
					slot["towers"].append({"key": sel_k, "level": 1, "cd": 0.0})
					affection_gain_capped(sel_k, 1.0, "plant")
					var td_daily := affection_daily_bonus(sel_k)
					if td_daily > 0:
						affection_gain(sel_k, float(td_daily))
						add_floating_text(float(slot["x"]), float(slot["y"]) - 46.0,
								"今日首用 +%d" % td_daily, Color("ff9ec4"))
					affection_greet(sel_k, float(slot["x"]), float(slot["y"]) - 20.0)
					T["sel_slot"] = int(slot["i"])
					T["fx"].append({"x": float(slot["x"]), "y": float(slot["y"]),
							"life": 0.4, "max": 0.4, "kind": "build"})
					sfx("plant")
					if bool(slot.get("boost", false)) and slot["towers"].size() == 2:
						banner_text = "强化塔位已满：两座塔同时开火！"
						banner_time = 1.8
				else:
					banner_text = "算力不够！"
					banner_time = 1.2
				return
			if not slot["towers"].is_empty():
				T["sel_slot"] = int(slot["i"])
				T["sel_key"] = ""
				sfx("click")
				return
			T["sel_slot"] = -1
			return
	T["sel_slot"] = -1
	T["sel_key"] = ""


## 飘字 Y 下限（避免被顶栏遮住）
func _text_y(y: float) -> float:
	return maxf(LAWN_Y + 22.0, y)


## 伤害数字：同一目标短时间内累加
func add_damage_text(target, x: float, y: float, amount: float, color: Color) -> void:
	if amount <= 0.0:
		return
	if target != null and target.has("_dmg_text"):
		var prev: Dictionary = target["_dmg_text"]
		if float(prev["life"]) > 0.5 and game_time - float(prev["born"]) < 0.4:
			prev["amount"] = float(prev["amount"]) + amount
			prev["text"] = "-" + str(int(round(float(prev["amount"]))))
			prev["life"] = 0.95
			prev["x"] = x
			prev["y"] = y
			return
	var t := {
		"x": x, "y": y, "amount": amount,
		"text": "-" + str(int(round(amount))),
		"color": color, "life": 0.95, "max_life": 0.95, "born": game_time,
		"vy": -48.0, "vx": (randf() - 0.5) * 24.0,
	}
	dmg_texts.append(t)
	if target != null and target is Dictionary:
		target["_dmg_text"] = t


## 普通飘字（"吞噬！" 这类）
func add_floating_text(x: float, y: float, text: String, color: Color) -> void:
	dmg_texts.append({
		"x": x, "y": y, "amount": 0.0, "text": text, "color": color,
		"life": 1.0, "max_life": 1.0, "born": game_time,
		"vy": -44.0, "vx": (randf() - 0.5) * 20.0,
	})


func damage_zombie(z: Dictionary, dmg: float, src_key: String = "") -> void:
	if z["dead"]:
		return
	if src_key != "":
		affection_gain_capped(src_key, dmg / 260.0, "kill")
	dmg = harbor.battle.damage(src_key,dmg,z.hp)
	z["hp"] = float(z["hp"]) - dmg
	z["flash"] = 0.12
	var freeze_hit := src_key != "" and PLANTS.has(src_key) and bool(PLANTS[src_key].get("freeze", false))
	add_damage_text(z, float(z["x"]), _text_y(cell_cy(int(z["row"])) - 78.0),
			dmg, Color("9fe3ff") if freeze_hit else Color("ffe066"))
	if float(z["hp"]) <= 0.0:
		z["dead"] = true
		z["death_t"] = 0.0
		killed_total += 1
		burst(float(z["x"]), cell_cy(int(z["row"])), Color("c8d6b0"), 8, 1.0)


func explode(p: Dictionary) -> void:
	var def: Dictionary = p["def"]
	sfx("boom")
	if String(def["kind"]) == "rowbomb":
		screen_shake = maxf(screen_shake, 0.72)
		for z in zombies:
			if not z["dead"] and int(z["row"]) == int(p["row"]):
				damage_zombie(z, round(float(def["dmg"]) * endless_plant_dmg_mul()), String(p["key"]))
		for i in 26:
			burst(LAWN_X + randf() * LAWN_W,
					cell_cy(int(p["row"])) + (randf() - 0.5) * 70.0, Color("ff9a3c"), 1, 1.6)
		banner_text = "Grok 烧穿了这一行！"
		banner_time = 1.2
	else:
		screen_shake = maxf(screen_shake, 0.78)
		var r := float(def["radius"]) * CELL_W
		for z in zombies:
			if z["dead"]:
				continue
			var dy := absf(cell_cy(int(z["row"])) - float(p["y"]))
			var dx := absf(float(z["x"]) - float(p["x"]))
			if dy < CELL_H * 1.15 and dx < r:
				damage_zombie(z, round(float(def["dmg"]) * endless_plant_dmg_mul()), String(p["key"]))
		for i in 30:
			var a := randf() * TAU
			var d := randf() * r
			burst(float(p["x"]) + cos(a) * d, float(p["y"]) + sin(a) * d, Color("ffd166"), 1, 1.8)
	remove_plant(p)


func burst(x: float, y: float, color: Color, n: int, scale: float) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := (60.0 + randf() * 160.0) * scale
		particles.append({
			"x": x, "y": y,
			"vx": cos(a) * sp,
			"vy": sin(a) * sp - 40.0,
			"life": 0.4 + randf() * 0.4,
			"max_life": 0.8,
			"color": color,
			"size": (2.0 + randf() * 3.0) * scale,
		})


# ============================================================
# 十一、输入
# ============================================================

## 屏幕坐标 -> 游戏逻辑坐标（1000x640，等比居中）
## 安卓窗口是 2400x1080 这种尺寸，不做换算的话点哪都不对
func screen_to_game(p: Vector2, view_size: Vector2) -> Vector2:
	var sc := minf(view_size.x / W, view_size.y / H)
	if sc <= 0.001:
		return p
	var off := (view_size - Vector2(W, H) * sc) * 0.5
	return (p - off) / sc


func _screen_to_game(p: Vector2) -> Vector2:
	return screen_to_game(p, Vector2(get_viewport().get_visible_rect().size))


func _cleanup_audio_and_refs() -> void:
	if bgm_player != null and is_instance_valid(bgm_player):
		bgm_player.stream_paused = false
		bgm_player.stop()
		bgm_player.stream = null
		if bgm_player.get_parent() != null:
			bgm_player.get_parent().remove_child(bgm_player)
		bgm_player.free()
	bgm_player = null
	if voice_player != null and is_instance_valid(voice_player):
		voice_player.stop()
		voice_player.stream = null
		if voice_player.get_parent() != null:
			voice_player.get_parent().remove_child(voice_player)
		voice_player.free()
	voice_player = null
	for pl in sfx_players:
		if pl != null and is_instance_valid(pl):
			pl.stop()
			pl.stream = null
			if pl.get_parent() != null:
				pl.get_parent().remove_child(pl)
			pl.free()
	sfx_players.clear()
	voice_cache.clear()
	_sb_cache.clear()
	_glow_tex = null
	if detail_ui != null:
		detail_ui.state = null
		detail_ui.host = null
		detail_ui = null
	if detail_state != null:
		detail_state.voice_catalog_cache.clear()
		detail_state.voice_lru_order.clear()
		detail_state.host = null
		detail_state = null


## 先停播并解除流引用，等待音频线程退役 Playback，再释放节点（否则退出时 AudioStreamMP3 泄漏）
func _release_audio_streams() -> void:
	for pl in [bgm_player, voice_player] + sfx_players:
		if pl != null and is_instance_valid(pl):
			pl.stream_paused = false
			pl.stop()
			pl.stream = null


func _quit_cleanly(exit_code: int = 0) -> void:
	if harbor!=null and not selftest_mode: harbor.background(true)
	set_process(false)
	var tree := get_tree()
	_release_audio_streams()
	OS.delay_msec(60)
	await tree.process_frame
	_cleanup_audio_and_refs()
	tree.quit(exit_code)


func _exit_tree() -> void:
	_cleanup_audio_and_refs()


func _notification(what: int) -> void:
	if harbor != null and not selftest_mode:
		if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
			harbor.background(true)
		if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
			harbor.background(false)
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if detail_ui != null:
			detail_ui.on_app_background()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_escape()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_cleanly(0)


func _input(event: InputEvent) -> void:
	if harbor != null and not selftest_mode and harbor.input(event): return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed and not Rect2(0,0,W,H).has_point(_screen_to_game(event.position)): return
	if event is InputEventMouseMotion:
		hover_pos = _screen_to_game((event as InputEventMouseMotion).position)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			handle_escape()
			return
		if mode == "play" and (event.keycode == KEY_P or event.keycode == KEY_SPACE):
			toggle_pause()
			return
	if detail_open and detail_ui != null and detail_ui.handle_input_event(event):
		return
	var pos := Vector2.ZERO
	var pressed := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			pos = mb.position
			pressed = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			selected_card = ""
			shovel = false
			return
	elif event is InputEventScreenTouch:
		# 安卓真机走这里；坐标需要换算到逻辑分辨率
		var st := event as InputEventScreenTouch
		pos = st.position
		pressed = st.pressed
	else:
		return
	if not pressed:
		return
	# 只有按下才处理；抬起忽略（避免一次点击触发两次）
	if event is InputEventMouseButton:
		var mb2 := event as InputEventMouseButton
		if mb2.double_click:
			return
	handle_click(_screen_to_game(pos))


func handle_click(pos: Vector2) -> void:
	if boost_dialog_phase != "":
		handle_boost_dialog_click()
		return
	if aff_boost_pwd_open:
		return
	if story_reader_open:
		handle_reader_click(pos)
		return
	if detail_open:
		handle_detail_click(pos)
		return
	# 开场动画：任意点击跳过
	if intro != null:
		skip_intro()
		sfx("click")
		return
	# 对局内：暂停按钮 / 暂停弹窗 / 返回主页（优先级最高）
	if mode == "play":
		if paused:
			if pause_btn_rect().has_point(pos):
				paused = false
				sfx("click")
				return
			handle_pause_click(pos)
			return
		if pause_btn_rect().has_point(pos):
			toggle_pause()
			return
		var hr := home_btn_rect()
		if hit_button(pos, hr.position + hr.size * 0.5, hr.size.x + 8.0, hr.size.y + 8.0):
			back_to_menu()
			return
	# 菜单 / 结算界面
	if mode == "menu":
		# 角色设定面板
		if profile_open:
			var pw := 860.0
			var ph := 520.0
			var px0 := (W - pw) * 0.5
			var py0 := (H - ph) * 0.5
			# 小剧情卡片：点卡片翻页 / 最后一页关闭
			if story_card != null:
				var sc_has_img := story_texture(affection_story_img(
						String(story_card["key"]), int(story_card["idx"]))) != null
				var scw := 660.0 if sc_has_img else 520.0
				var sch := 500.0 if sc_has_img else 260.0
				var scx := (W - scw) * 0.5
				var scy := (H - sch) * 0.5
				var in_card: bool = pos.x >= scx and pos.x <= scx + scw \
						and pos.y >= scy and pos.y <= scy + sch
				if in_card and int(story_card["page"]) < 3:
					story_card["page"] = int(story_card["page"]) + 1
				else:
					story_card = null
				sfx("click")
				return
			var outside: bool = pos.x < px0 or pos.x > px0 + pw or pos.y < py0 or pos.y > py0 + ph
			if hit_button(pos, Vector2(px0 + pw - 38.0, py0 + 32.0), 44.0, 32.0) or outside:
				profile_open = false
				return
			# 底部按钮：送心意 / 导出 / 导入
			var btn_y2 := py0 + ph - 28.0
			if hit_button(pos, Vector2(px0 + 84.0, btn_y2), 120.0, 26.0):
				send_heart(profile_sel)
				return
			if hit_button(pos, Vector2(px0 + 220.0, btn_y2), 108.0, 26.0):
				var txt_exp := export_save()
				var fh := FileAccess.open(SAVE_EXPORT, FileAccess.WRITE)
				if fh != null:
					fh.store_string(txt_exp)
					fh.close()
				DisplayServer.clipboard_set(txt_exp)
				banner_text = "存档已复制到剪贴板（也存到 user://save_export.json）"
				banner_time = 2.6
				sfx("click")
				return
			if hit_button(pos, Vector2(px0 + 340.0, btn_y2), 108.0, 26.0):
				var txt_imp := ""
				if FileAccess.file_exists(SAVE_EXPORT):
					var fr := FileAccess.open(SAVE_EXPORT, FileAccess.READ)
					if fr != null:
						txt_imp = fr.get_as_text()
						fr.close()
				if txt_imp.strip_edges() == "":
					txt_imp = DisplayServer.clipboard_get()
				var r_imp := import_save(txt_imp)
				banner_text = "存档导入成功" if r_imp == "ok" else ("导入失败：" + r_imp)
				banner_time = 2.6
				sfx("click")
				return
			var st_un2 := affection_story_unlocked(profile_sel)
			if st_un2 >= 1 and hit_button(pos, Vector2(px0 + 458.0, btn_y2), 112.0, 26.0):
				story_card = {"key": profile_sel, "idx": 1, "page": 0}
				sfx("click")
				return
			if st_un2 >= 2 and hit_button(pos, Vector2(px0 + 576.0, btn_y2), 112.0, 26.0):
				story_card = {"key": profile_sel, "idx": 2, "page": 0}
				sfx("click")
				return
			if hit_button(pos, Vector2(px0 + 700.0, btn_y2), 112.0, 26.0):
				open_detail()
				sfx("click")
				return
			# 页签：草坪 / 塔防
			for ti2 in 2:
				if hit_button(pos, Vector2(px0 + pw - 366.0 + 62.0 + float(ti2) * 96.0, py0 + 32.0), 88.0, 30.0):
					profile_tab = "pvp" if ti2 == 0 else "td"
					sfx("click")
					return
			var cw := 150.0
			var chh := 96.0
			var gap := 12.0
			var gx := px0 + 24.0
			var gy := py0 + 66.0
			for i in PLANT_ORDER.size():
				var bx := gx + (i % 2) * (cw + gap)
				var by := gy + (i / 2) * (chh + gap)
				if hit_button(pos, Vector2(bx + cw * 0.5, by + chh * 0.5), cw, chh):
					profile_sel = PLANT_ORDER[i]
					if detail_ui != null:
						detail_ui.on_switch_role(profile_sel)
					sfx("click")
					return
			return
		# 角色设定按钮 / 全局静音 / 重看开场
		if hit_button(pos, Vector2(W - 92.0, H * 0.30), 132.0, 40.0):
			profile_open = true
			sfx("click")
			return
		if menu_mute_btn.has_point(pos):
			toggle_global_mute()
			return
		if hit_button(pos, Vector2(W - 92.0, H * 0.30 + 64.0), 132.0, 26.0):
			intro_seen_set(false)
			start_intro()
			sfx("click")
			return
		# 一键好感满级（密码彩蛋）：先播「制止对话」，播完才弹密码
		if aff_boost_button_rect().has_point(pos):
			start_boost_dialog("before")
			sfx("click")
			return
		# 关卡选择
		var lv_y := H * 0.628
		var lv_w := 126.0
		var lv_gap := 6.0
		var lv_start := W * 0.5 - (lv_w * LEVELS.size() + lv_gap * (LEVELS.size() - 1)) * 0.5 + lv_w * 0.5
		for li in LEVELS.size():
			if hit_button(pos, Vector2(lv_start + li * (lv_w + lv_gap), lv_y), lv_w, 36.0):
				level = li + 1
				return
		# 美术风格切换
		var style_y := H * 0.695
		var s_keys := ["cut", "poster", "fine"]
		var sbw2 := 112.0
		var sgap2 := 8.0
		var s_start := W * 0.5 - (sbw2 * 3.0 + sgap2 * 2.0) * 0.5 + sbw2 * 0.5 + 24.0
		# 地图选择
		var map_x2 := s_start + 2.0 * (sbw2 + sgap2) + sbw2 * 0.5 + 46.0
		for mi2 in MAP_OPTIONS.size():
			if hit_button(pos, Vector2(map_x2 + 42.0 + mi2 * 96.0, style_y), 88.0, 36.0):
				map_type = String(MAP_OPTIONS[mi2]["id"])
				save_map_type()
				sfx("click")
				return
		for si2 in s_keys.size():
			if hit_button(pos, Vector2(s_start + si2 * (sbw2 + sgap2), style_y), sbw2, 36.0):
				art_style = String(s_keys[si2])
				return
		# 开局阳光档位
		var sun_y := H * 0.775
		for i in SUN_OPTIONS.size():
			if hit_button(pos, Vector2(W * 0.5 - 40.0 + i * 108.0, sun_y), 96.0, 36.0):
				start_sun = SUN_OPTIONS[i]
				return
		if hit_button(pos, Vector2(W * 0.5 + 300.0, sun_y), 152.0, 36.0):
			aff_bonus = not aff_bonus
			save_aff_bonus()
			sfx("click")
			return
		# 僵尸立绘选择（原版 + 2 套模板，所有关卡）
		var zbw2 := 96.0
		var zbgap2 := 10.0
		var zbn2 := ZOMBIE_SET_ORDER.size()
		var zbtotal2 := zbw2 * float(zbn2) + zbgap2 * float(zbn2 - 1)
		var zbx02 := W * 0.5 - zbtotal2 * 0.5
		var zb_y2 := H * 0.86 + 26.0
		for zbi2 in zbn2:
			var zbx2 := zbx02 + float(zbi2) * (zbw2 + zbgap2)
			if Rect2(zbx2, zb_y2, zbw2, 30.0).has_point(pos):
				zombie_skin = String(ZOMBIE_SET_ORDER[zbi2])
				save_zombie_skin()
				sfx("click")
				return
		# 第四关：我方 Boss 形象选择（要在普通/开挂按钮判定之前）
		if level == 4:
			var sk_y := H * 0.86 + 58.0
			var sk_clk_list := ally_skin_list_for_tab()
			var sk_clk_n := sk_clk_list.size()
			var sk_x0 := W * 0.5 - (32.0 * float(sk_clk_n) + 6.0 * float(sk_clk_n - 1)) * 0.5 + 40.0
			# 页签
			for ti in 2:
				if hit_button(pos, Vector2(sk_x0 - 152.0 + float(ti) * 72.0 + 33.0, sk_y), 66.0, 28.0):
					ally_skin_tab = "ally" if ti == 0 else "enemy"
					sfx("click")
					return
			# 头像
			for si in sk_clk_n:
				var sk_rect := Rect2(sk_x0 + si * 38.0, sk_y - 16.0, 32.0, 32.0)
				if sk_rect.has_point(pos):
					var sk_val := String(sk_clk_list[si])
					if ally_skin_tab == "enemy":
						enemy_skin = sk_val
						save_enemy_skin()
					else:
						ally_skin = sk_val
						save_ally_skin()
					sfx("click")
					return
		# 普通模式
		if hit_button(pos, Vector2(W * 0.5 - 115.0, H * 0.86), 200.0, 52.0):
			gm_mode = false
			reset_game()
		# 开挂模式
		elif hit_button(pos, Vector2(W * 0.5 + 115.0, H * 0.86), 200.0, 52.0):
			gm_mode = true
			reset_game()
		return
	if mode == "win" or mode == "lose":
		if hit_button(pos, Vector2(W * 0.5, H * 0.58), 200.0, 50.0):
			reset_game()
			return
		if hit_button(pos, Vector2(W * 0.5, H * 0.58 + 64.0), 200.0, 44.0):
			back_to_menu()
			return
		return

	# 第六关：塔防点击
	if is_td() and mode == "play":
		handle_td_click(pos)
		return

	# 顶栏
	if pos.y < SEEDBAR_H:
		if SPEED_BTN.has_point(pos):
			game_speed = 2 if game_speed == 1 else (3 if game_speed == 2 else 1)
			return
		if Rect2(SHOVEL_X, (SEEDBAR_H - CARD_H) * 0.5, 62.0, CARD_H).has_point(pos):
			shovel = not shovel
			selected_card = ""
			banner_text = "铲子模式：点击角色删除 · 右键退出" if shovel else "已退出铲子模式"
			banner_time = 1.8
			return
		for i in PLANT_ORDER.size():
			var key: String = PLANT_ORDER[i]
			# 手机端把点击区域放大一点（卡牌只有 74x62 逻辑像素，屏幕上偏小）
			var pad_y := 10.0 if OS.has_feature("mobile") else 0.0
			var pad_x := 2.0 if OS.has_feature("mobile") else 0.0
			var r := Rect2(CARD_START + i * (CARD_W + CARD_GAP) - pad_x,
					(SEEDBAR_H - CARD_H) * 0.5 - pad_y, CARD_W + pad_x * 2.0, CARD_H + pad_y * 2.0)
			if r.has_point(pos):
				if selected_card == key:
					selected_card = ""
				elif can_afford(key) and is_ready(key):
					selected_card = key
					shovel = false
				return
		return

	# 收集阳光（触发飞向顶栏阳光计数的平滑弧线）
	for s in suns.duplicate():
		if Vector2(float(s["x"]), float(s["y"])).distance_to(pos) < 34.0:
			sun += int(s["value"])
			sun_fly_fx.append({
				"sx": float(s["x"]), "sy": float(s["y"]),
				"tx": 22.0, "ty": SEEDBAR_H * 0.5,
				"t": 0.0, "dur": 0.42,
			})
			suns.erase(s)
			sfx("sun")
			burst(float(s["x"]), float(s["y"]), Color("ffe066"), 8, 1.0)
			return

	# 草地
	if pos.x >= LAWN_X and pos.x < LAWN_X + LAWN_W and pos.y >= LAWN_Y and pos.y < LAWN_Y + LAWN_H:
		var col := int((pos.x - LAWN_X) / CELL_W)
		var row := int((pos.y - LAWN_Y) / CELL_H)
		if shovel:
			var plant = grid[row][col]
			# 连续删除：删完保持铲子模式，可以接着删下一棵
			if plant != null:
				remove_plant(plant)
				sfx("plant")
			return
		if selected_card != "":
			# 连续种植：种下后保留选中状态，可以继续点其他格子
			try_plant(selected_card, row, col)


func hit_button(pos: Vector2, center: Vector2, w: float, h: float) -> bool:
	return Rect2(center.x - w * 0.5, center.y - h * 0.5, w, h).has_point(pos)


# ============================================================
# 十二、绘制辅助
# ============================================================

## 绘制圆角矩形（实心，复用 StyleBoxFlat 缓存避免每帧大量堆分配）
func rrect(r: Rect2, color: Color, radius: float = 7.0) -> void:
	var ri := int(radius)
	var key := "f:%d:%d" % [color.to_rgba32(), ri]
	var sb: StyleBoxFlat = _sb_cache.get(key, null)
	if sb == null:
		if _sb_cache.size() > 512:
			_sb_cache.clear()
		sb = StyleBoxFlat.new()
		sb.bg_color = color
		sb.corner_radius_top_left = ri
		sb.corner_radius_top_right = ri
		sb.corner_radius_bottom_left = ri
		sb.corner_radius_bottom_right = ri
		_sb_cache[key] = sb
	draw_style_box(sb, r)


## 绘制圆角矩形（描边，复用 StyleBoxFlat 缓存）
func rrect_border(r: Rect2, color: Color, width: int, radius: float = 7.0) -> void:
	var ri := int(radius)
	var key := "b:%d:%d:%d" % [color.to_rgba32(), width, ri]
	var sb: StyleBoxFlat = _sb_cache.get(key, null)
	if sb == null:
		if _sb_cache.size() > 512:
			_sb_cache.clear()
		sb = StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = color
		sb.set_border_width_all(width)
		sb.corner_radius_top_left = ri
		sb.corner_radius_top_right = ri
		sb.corner_radius_bottom_left = ri
		sb.corner_radius_bottom_right = ri
		_sb_cache[key] = sb
	draw_style_box(sb, r)


## 绘制居中或左对齐文字
func text(s: String, pos: Vector2, size: int, color: Color,
		align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(font, pos, s, align, width, size, color)


func ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


# ============================================================
# 十三、绘制主流程
# ============================================================

func _draw() -> void:
	if harbor == null: return
	if position.length_squared()>0.1:
		var edge := Rect2(-position,get_viewport_rect().size)
		harbor.cover(harbor.room_bg(harbor.room),edge)
		draw_rect(edge,Color("101529aa"))
	if harbor.page == "" and harbor.preview == "":
		_draw_core()
	harbor.paint()

func _draw_core() -> void:
	# 开场动画：整屏接管
	if intro != null:
		draw_intro()
		return
	# 塔防只在「对局/结算」时接管画面；菜单里必须继续画菜单，
	# 否则选中第六关时会整屏只剩清屏色（手机上的“灰屏”）
	if is_td() and td != null and mode != "menu":
		var td_shaking := mode == "play" and screen_shake > 0.005
		if td_shaking:
			var tso := Vector2(sin(menu_ambient_t * 58.0), cos(menu_ambient_t * 47.0)) * (screen_shake * 6.0)
			draw_set_transform(tso, 0.0, Vector2.ONE)
		draw_td()
		if td_shaking:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_level_flash()
		return
	var shaking := mode == "play" and screen_shake > 0.005
	if shaking:
		var so := Vector2(sin(menu_ambient_t * 62.0), cos(menu_ambient_t * 51.0)) * (screen_shake * 7.0)
		draw_set_transform(so, 0.0, Vector2.ONE)
	draw_background()
	draw_lawn()
	draw_selection_hint()
	draw_mowers()
	if is_duel():
		draw_ally()
	draw_boss()
	draw_plants()
	draw_zombies()
	draw_bungees()
	draw_projectiles()
	draw_suns()
	draw_particles()
	draw_vfx()
	draw_damage_texts()
	if shaking:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if is_night():
		draw_night_tint()
	draw_boss_bar()
	if is_duel():
		draw_ally_hud()
	draw_home_button()
	if is_endless() and harbor.battle.kind=="":
		draw_endless_hud()
	draw_seedbar()
	draw_sun_fly_fx()
	draw_affection_bar()
	draw_banner()
	draw_aff_update()
	draw_aff_bubble()
	draw_pause_overlay()
	draw_overlays()
	draw_level_flash()
	draw_boost_dialog()
	draw_aff_boost_prompt()


func draw_sun_fly_fx() -> void:
	if sun_fly_fx.is_empty():
		return
	var gt := _get_glow_tex()
	for sf in sun_fly_fx:
		var t := clampf(float(sf["t"]) / maxf(0.01, float(sf["dur"])), 0.0, 1.0)
		var e := ease_out(t)
		var p0 := Vector2(float(sf["sx"]), float(sf["sy"]))
		var p1 := Vector2(float(sf["tx"]), float(sf["ty"]))
		var pos := p0.lerp(p1, e) + Vector2(0.0, -sin(t * PI) * 48.0)
		var sz := lerpf(38.0, 22.0, t)
		draw_texture_rect(gt, Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, Color(1.0, 0.85, 0.25, 0.92))
		draw_circle(pos, lerpf(8.0, 4.5, t), Color("fff8c9"))


func draw_background() -> void:
	# 单次顶点色渐变天空（取代 24 条重复矩形）
	var c_top := Color("1f2c46") if is_night() else Color("2a4262")
	var c_bot := Color("172030") if is_night() else Color("1d3042")
	_draw_vgrad_rect(Rect2(0, 0, W, H), c_top, c_bot)
	# 左侧小屋檐口与木栅栏轮廓
	_draw_hgrad_rect(Rect2(0, LAWN_Y - 34.0, HOUSE_X + 34.0, H - LAWN_Y + 34.0), Color("364659"), Color("283645"))
	draw_rect(Rect2(4, LAWN_Y - 26.0, HOUSE_X + 12.0, 18.0), Color("51677e"))
	draw_rect(Rect2(4, LAWN_Y - 8.0, HOUSE_X + 12.0, 3.0), Color(0, 0, 0, 0.28))
	for pi in 5:
		var wy := LAWN_Y + float(pi) * CELL_H + 18.0
		rrect(Rect2(12.0, wy, 36.0, 26.0), Color(0.95, 0.82, 0.48, 0.22 if is_night() else 0.10), 4)
		rrect_border(Rect2(12.0, wy, 36.0, 26.0), Color(0.65, 0.76, 0.86, 0.22), 1, 4)
	# 右侧柔和夜色渐隐
	_draw_hgrad_rect(Rect2(LAWN_X + LAWN_W - 60.0, LAWN_Y, 64.0, LAWN_H),
			Color(0.04, 0.055, 0.086, 0.0), Color(0.04, 0.055, 0.086, 0.38))


func draw_lawn() -> void:
	var use_lawn: Texture2D
	if is_water_map():
		use_lawn = pool_night_tex if is_night() else pool_day_tex
		if use_lawn == null:
			use_lawn = lawn_night_tex if is_night() else lawn_tex
	else:
		use_lawn = lawn_night_tex if is_night() else lawn_tex
	if use_lawn == null:
		use_lawn = lawn_tex
	if use_lawn != null:
		# 真实草坪贴图（自带 9x5 明暗格）
		draw_texture_rect(use_lawn, Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H), false)
		# 上下压暗，和背景融合
		draw_rect(Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H * 0.12), Color(0, 0, 0, 0.10))
		draw_rect(Rect2(LAWN_X, LAWN_Y + LAWN_H * 0.88, LAWN_W, LAWN_H * 0.12), Color(0, 0, 0, 0.10))
	else:
		for r in ROWS:
			for c in COLS:
				var x := LAWN_X + c * CELL_W
				var y := LAWN_Y + r * CELL_H
				var dark := (r + c) % 2 == 0
				var col := Color("57963f") if dark else Color("64a648")
				draw_rect(Rect2(x, y, CELL_W, CELL_H), col)
	rrect_border(Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H), Color(0.08, 0.16, 0.08, 0.55), 3, 0)


func draw_selection_hint() -> void:
	if mode != "play" or paused:
		return
	if selected_card == "" and not shovel:
		return
	var hcol := -1
	var hrow := -1
	if hover_pos.x >= LAWN_X and hover_pos.x < LAWN_X + LAWN_W and hover_pos.y >= LAWN_Y and hover_pos.y < LAWN_Y + LAWN_H:
		hcol = int((hover_pos.x - LAWN_X) / CELL_W)
		hrow = int((hover_pos.y - LAWN_Y) / CELL_H)
	for r in ROWS:
		for c in COLS:
			var cr := Rect2(LAWN_X + c * CELL_W + 3.0, LAWN_Y + r * CELL_H + 3.0, CELL_W - 6.0, CELL_H - 6.0)
			if shovel:
				if r == hrow and c == hcol and grid[r][c] != null:
					rrect(cr, Color(1.0, 0.35, 0.35, 0.28), 6)
					rrect_border(cr, Color(1.0, 0.45, 0.45, 0.78), 2, 6)
			elif grid[r][c] == null:
				draw_rect(cr, Color(1, 1, 1, 0.055 if (r != hrow or c != hcol) else 0.16))
				if r == hrow and c == hcol:
					rrect_border(cr, Color(1.0, 0.90, 0.48, 0.75), 2, 6)
	# 选中卡牌在空格悬停时绘制半透明幽灵预览
	if selected_card != "" and hrow >= 0 and hcol >= 0 and grid[hrow][hcol] == null and PLANTS.has(selected_card):
		var gdef: Dictionary = PLANTS[selected_card]
		var gh := float(gdef["h"])
		var gtex: Texture2D = fine_tex.get(selected_card, null) if art_style == "fine" else (
				poster_tall.get(selected_card, null) if art_style == "poster" else tex.get(selected_card, null))
		if gtex == null:
			gtex = tex.get(selected_card, null)
		if gtex != null:
			if art_style == "fine":
				gh *= 1.06
			var gw := gh * (float(gtex.get_width()) / float(gtex.get_height()))
			var gpx := cell_cx(hcol)
			var gpy := cell_cy(hrow) + CELL_H * (0.42 if art_style == "fine" else 0.32)
			draw_texture_rect(gtex, Rect2(gpx - gw * 0.5, gpy - gh, gw, gh), false, Color(1.0, 1.0, 0.92, 0.48))


func draw_mowers() -> void:
	for m in mowers:
		if bool(m["used"]):
			continue
		var y := cell_cy(int(m["row"])) + 22.0
		var mx := float(m["x"])

		# ---- 贴图版小推车 ----
		if mower_body_tex != null:
			var sc := 0.52
			var bw := float(mower_body_tex.get_width()) * sc
			var bh := float(mower_body_tex.get_height()) * sc
			var running: bool = bool(m["run"])
			var shake := sin(game_time * 40.0) * 1.6 if running else 0.0
			var ox := mx + shake
			# 影子
			draw_set_transform(Vector2(ox, y + 2.0), 0.0, Vector2(1.0, 0.32))
			draw_circle(Vector2.ZERO, bw * 0.42, Color(0, 0, 0, 0.22))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 轮子（跑动时滚动）
			if mower_wheel_tex != null:
				var wr := 13.0 * sc * 1.9
				var ang := mx * 0.12 if running else 0.0
				for wx in [-14.0, 12.0]:
					draw_set_transform(Vector2(ox + wx, y - 2.0), ang, Vector2.ONE)
					draw_texture_rect(mower_wheel_tex,
							Rect2(-wr * 0.5, -wr * 0.5, wr, wr), false)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 车身
			draw_texture_rect(mower_body_tex, Rect2(ox - bw * 0.5, y - bh - 2.0, bw, bh), false)
			continue

		rrect(Rect2(mx - 20.0, y - 14.0, 40.0, 22.0), Color("c0392b"), 5)
		draw_rect(Rect2(mx - 20.0, y - 20.0, 26.0, 8.0), Color("e74c3c"))
		draw_circle(Vector2(mx - 12.0, y + 10.0), 7.0, Color("2c3e50"))
		draw_circle(Vector2(mx + 12.0, y + 10.0), 7.0, Color("2c3e50"))
		draw_arc(Vector2(mx, y - 6.0), 9.0, 0.0, TAU, 20, Color("bdc3c7"), 2.0)


func draw_plants() -> void:
	var sorted := _row_sorted_copy(plants)
	for p in sorted:
		var def: Dictionary = p["def"]
		var key: String = p["key"]
		var h := float(def["h"]) * (0.55 + 0.45 * ease_out(float(p["born"])))
		var w := h
		# 三种风格取图：海报风用海报，精美版用全身立绘，原版用抠图立绘
		var use_poster := art_style == "poster" and poster_tall.has(key)
		var use_fine := art_style == "fine" and fine_tex.has(key)
		var t: Texture2D = poster_tall.get(key, null) if use_poster else (
				fine_tex.get(key, null) if use_fine else tex.get(key, null))
		# 精美立绘是全身比例，画得更高
		if use_fine:
			h = float(def["h"]) * 1.06 * (0.55 + 0.45 * ease_out(float(p["born"])))
		if t != null:
			w = h * (float(t.get_width()) / float(t.get_height()))

		var bob := sin(game_time * 2.2 + int(p["col"]) * 0.7 + int(p["row"])) * 2.2
		var bob_y := 0.0 if String(def["kind"]) == "wall" else bob * 0.6
		var squash := 1.0 + float(p["flash"]) * 0.12
		var px := float(p["x"])
		var py := float(p["y"]) + CELL_H * (0.42 if art_style == "fine" else 0.32) + bob_y

		# 放置落下（从上方掉下）
		if float(p.get("drop", 0.0)) > 0.0:
			py -= pow(float(p["drop"]), 2.0) * 46.0
		var lean := 0.0
		# 出手后坐
		if float(p.get("kick", 0.0)) > 0.0:
			px -= float(p["kick"]) * 32.0
			lean = -float(p["kick"]) * 0.22
		# 大嘴花前扑
		if float(p.get("lunge", 0.0)) > 0.0:
			px += sin((1.0 - float(p["lunge"]) / 0.35) * PI) * 16.0
		# 产出阳光的脉冲
		if float(p.get("pulse", 0.0)) > 0.0:
			squash *= 1.0 + sin((1.0 - float(p["pulse"]) / 0.35) * PI) * 0.13

		# 影子（压扁的椭圆）
		draw_set_transform(Vector2(px, py + 2.0), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, w * 0.30, Color(0, 0, 0, 0.18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if t != null:
			draw_set_transform(Vector2(px, py), lean, Vector2(squash, 2.0 - squash))
			draw_texture_rect(t, Rect2(-w * 0.5, -h, w, h), false)
			if use_poster:
				# 海报相框：金色描边 + 底部压深
				draw_rect(Rect2(-w * 0.5, -h, w, h), Color(1.0, 0.84, 0.47, 0.9), false, 2.5)
				draw_rect(Rect2(-w * 0.5, -h * 0.22, w, h * 0.22), Color(0, 0, 0, 0.22))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_rect(Rect2(px - w * 0.5, py - h, w, h), Color("8e44ad"))

		# 受伤泛红
		var max_hp := float(p["max_hp"])
		if float(p["hp"]) < max_hp and max_hp < 9000.0:
			var ratio := float(p["hp"]) / max_hp
			if ratio < 0.66:
				draw_rect(Rect2(px - w * 0.5, py - h, w, h), Color(1, 0.18, 0.18, (1.0 - ratio) * 0.35))

		# 咀嚼进度
		if String(p["state"]) == "chew":
			var bx := px + w * 0.32
			var by := py - h * 0.75
			rrect(Rect2(bx, by, 26.0, 6.0), Color(0, 0, 0, 0.45), 3)
			var pr := 1.0 - float(p["chew_t"]) / float(def["chew"])
			rrect(Rect2(bx + 1.0, by + 1.0, 24.0 * pr, 4.0), Color("f1c40f"), 2)

		# 炸弹引信
		if String(def["kind"]) == "bomb" or String(def["kind"]) == "rowbomb":
			var a := 0.5 + 0.5 * sin(game_time * 22.0)
			draw_circle(Vector2(px, py - h * 0.4), CELL_W * 0.5, Color(1.0, 0.42, 0.24, a * 0.5))


func draw_zombies() -> void:
	var sorted := _row_sorted_copy(zombies)
	for z in sorted:
		var zx := float(z["x"])
		var base_y := cell_cy(int(z["row"])) + CELL_H * 0.42
		var zs := 0.78
		var dead: bool = z["dead"]
		var tt := minf(1.0, float(z["death_t"]) / 0.9) if dead else 0.0
		var rot := -tt * 1.2 if dead else 0.0
		var alpha := 1.0 - tt if dead else 1.0

		var eating: bool = z["eating"]

		# ---- 水塘特殊僵尸：撑杆跳（贴图，跳跃时抬升）----
		if String(z["type"]) == "pole" and pole_tex != null:
			var ph2 := 108.0
			var pw2 := ph2 * (float(pole_tex.get_width()) / float(pole_tex.get_height()))
			var v_t := float(z.get("vault_t", 0.0))
			var hop := sin((1.0 - v_t / 0.62) * PI) * 34.0 if v_t > 0.0 else 0.0
			draw_set_transform(Vector2(zx, base_y + 3.0), 0.0, Vector2(1.0, 0.32))
			draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, alpha * 0.20))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var fall_dy2 := -tt * 6.0 if dead else 0.0
			draw_set_transform(Vector2(zx, base_y - hop + fall_dy2), rot, Vector2.ONE)
			draw_texture_rect(pole_tex, Rect2(-pw2 * 0.5, -ph2, pw2, ph2), false,
					Color(1, 1, 1, alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if not dead and float(z["hp"]) < float(z["max_hp"]):
				var ratio2 := maxf(0.0, float(z["hp"]) / float(z["max_hp"]))
				var bw2 := 40.0
				rrect(Rect2(zx - bw2 * 0.5, base_y - 132.0, bw2, 6.0), Color(0, 0, 0, 0.55), 3)
				var hpc := Color("5ad84c") if ratio2 > 0.6 else (Color("f5c542") if ratio2 > 0.3 else Color("e8452f"))
				rrect(Rect2(zx - bw2 * 0.5 + 1.0, base_y - 131.0, (bw2 - 2.0) * ratio2, 4.0), hpc, 2)
			continue

		# ---- 自定义僵尸立绘（静态贴图，保留影子/死亡/闪白/冰冻/血条）----
		if ZOMBIE_SKIN_TYPES.has(String(z["type"])):
			var ctex := zombie_tex_for_key(String(z.get("skin_key", "")))
			if ctex != null:
				var ch := 122.0
				var cw := ch * (float(ctex.get_width()) / float(ctex.get_height()))
				var phase := float(z["walk"]) * 9.0
				var wob := 0.0 if dead else sin(phase) * 2.2
				var zrot := 0.06 if eating else sin(phase + float(z["row"])) * 0.03
				if eating and not dead:
					wob += sin(float(z["chomp"]) * 18.0) * 2.4
				# 影子
				draw_set_transform(Vector2(zx, base_y + 3.0), 0.0, Vector2(1.0, 0.32))
				draw_circle(Vector2.ZERO, 21.0, Color(0, 0, 0, alpha * 0.20))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var fall_rot2 := -tt * 1.15 if dead else 0.0
				var fall_dy2 := -tt * 6.0 if dead else 0.0
				var c_draw_rot := fall_rot2 if dead else zrot
				draw_set_transform(Vector2(zx, base_y - wob + fall_dy2), c_draw_rot, Vector2.ONE)
				if float(z["flash"]) > 0.0:
					draw_texture_rect(ctex, Rect2(-cw * 0.5, -ch, cw, ch), false,
							Color(1, 1, 1, alpha * 0.5))
				if float(z["slow_t"]) > 0.0:
					draw_texture_rect(ctex, Rect2(-cw * 0.5, -ch, cw, ch), false,
							Color(0.47, 0.78, 1.0, alpha * 0.5))
				draw_texture_rect(ctex, Rect2(-cw * 0.5, -ch, cw, ch), false,
						Color(1, 1, 1, alpha))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				if float(z["slow_t"]) > 0.0:
					draw_set_transform(Vector2(zx, base_y - wob + fall_dy2), c_draw_rot, Vector2.ONE)
					draw_circle(Vector2(0, -ch * 0.5), maxf(cw, ch) * 0.42,
							Color(0.47, 0.78, 1.0, 0.30 * alpha))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# 血条
				if not dead and float(z["hp"]) < float(z["max_hp"]):
					var ratio_c := maxf(0.0, float(z["hp"]) / float(z["max_hp"]))
					var bw_c := 40.0
					rrect(Rect2(zx - bw_c * 0.5, base_y - 132.0, bw_c, 6.0), Color(0, 0, 0, 0.55), 3)
					var hpc_c: Color = Color("5ad84c") if ratio_c > 0.6 else (
							Color("f5c542") if ratio_c > 0.3 else Color("e8452f"))
					rrect(Rect2(zx - bw_c * 0.5 + 1.0, base_y - 131.0, (bw_c - 2.0) * ratio_c, 4.0),
							hpc_c, 2)
				continue

		# ---- 原版帧动画渲染 ----
		var frames_kind: Dictionary = zombie_tex.get(String(z["type"]), {})
		if not frames_kind.is_empty():
			var walk_frames: Array = frames_kind.get("walk", [])
			var atk_frames: Array = frames_kind.get("attack", [])
			var use_atk := eating and atk_frames.size() > 0
			var frames: Array = atk_frames if use_atk else walk_frames
			if frames.size() > 0:
				var t_anim := float(z["chomp"]) if eating else float(z["walk"])
				var idx := int(absf(t_anim) * (11.0 if use_atk else 9.0)) % frames.size()
				var ztex: Texture2D = frames[idx]
				if ztex != null:
					var sprite_h := 122.0
					var sprite_w := sprite_h * (float(ztex.get_width()) / float(ztex.get_height()))
					# 影子
					draw_set_transform(Vector2(zx, base_y + 3.0), 0.0, Vector2(1.0, 0.32))
					draw_circle(Vector2.ZERO, 21.0, Color(0, 0, 0, alpha * 0.20))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					# 僵尸本体（死亡时向后倒）
					var fall_rot := -tt * 1.15 if dead else 0.0
					var fall_dy := -tt * 6.0 if dead else 0.0
					draw_set_transform(Vector2(zx, base_y + fall_dy), fall_rot, Vector2.ONE)
					draw_texture_rect(ztex, Rect2(-sprite_w * 0.5, -sprite_h, sprite_w, sprite_h), false)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					# 血条
					if not dead and float(z["hp"]) < float(z["max_hp"]):
						var ratio := maxf(0.0, float(z["hp"]) / float(z["max_hp"]))
						var bw := 40.0
						rrect(Rect2(zx - bw * 0.5, base_y - 132.0, bw, 6.0), Color(0, 0, 0, 0.55), 3)
						var hp_col := Color("5ad84c") if ratio > 0.6 else (Color("f5c542") if ratio > 0.3 else Color("e8452f"))
						rrect(Rect2(zx - bw * 0.5 + 1.0, base_y - 131.0, (bw - 2.0) * ratio, 4.0), hp_col, 2)
					continue

		var walk_phase := sin(float(z["chomp"]) * 14.0) if eating else sin(float(z["walk"]) * 4.2)
		var bob := 0.0 if dead else absf(walk_phase) * 2.5
		var flashing := float(z["flash"]) > 0.0

		# 原版配色：灰绿皮肤 + 深色旧西装 + 白衬衫红领带
		var skin := Color.WHITE if flashing else Color("a9bd90")
		var skin_dark := Color.WHITE if flashing else Color("8ba173")
		var suit := Color.WHITE if flashing else Color("453f37")
		var shirt := Color.WHITE if flashing else Color("e9e6da")
		var tie := Color.WHITE if flashing else Color("9e2f2f")
		var pants := Color.WHITE if flashing else Color("37332d")
		var ink := Color(0.10, 0.09, 0.07, alpha)

		# 影子
		draw_set_transform(Vector2(zx, base_y + 3.0), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 22.0 * zs, Color(0, 0, 0, alpha * 0.20))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 整体变换（死亡时倒地旋转）
		draw_set_transform(Vector2(zx, base_y - bob), rot, Vector2(zs, zs))

		var swing := walk_phase * 6.0
		# 腿
		draw_line(Vector2(-6, -40), Vector2(-9 + swing, -8), Color(pants, alpha), 8.0)
		draw_line(Vector2(6, -40), Vector2(9 - swing, -8), Color(pants, alpha), 8.0)
		# 鞋（在已缩放的局部坐标系里绘制）
		draw_circle(Vector2(-9 + swing, -4), 8.0, Color(0.10, 0.10, 0.09, alpha))
		draw_circle(Vector2(9 - swing, -4), 8.0, Color(0.10, 0.10, 0.09, alpha))

		# 后侧手臂（贴身下垂）
		draw_line(Vector2(12, -72), Vector2(19, -50), Color(suit, alpha), 8.0)
		draw_circle(Vector2(19, -49), 5.0, Color(skin, alpha))

		# 躯干：旧西装
		rrect(Rect2(-16, -80, 32, 44), Color(suit, alpha), 8)
		draw_rect(Rect2(-16, -80, 32, 44), ink, false, 2.2)
		# 白衬衫 V 领
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -80), Vector2(0, -58), Vector2(8, -80)]),
				Color(shirt, alpha))
		# 红领带
		draw_colored_polygon(PackedVector2Array([
			Vector2(-3.5, -76), Vector2(3.5, -76), Vector2(2.2, -58), Vector2(-2.2, -58),
		]), Color(tie, alpha))
		# 西装翻领
		draw_line(Vector2(-8, -80), Vector2(-5, -62), ink, 1.8)
		draw_line(Vector2(8, -80), Vector2(5, -62), ink, 1.8)
		# 破损处露出皮肤
		draw_colored_polygon(PackedVector2Array([
			Vector2(9, -54), Vector2(14, -56), Vector2(12, -47),
		]), Color(skin_dark, alpha))

		# 前伸手臂（原版经典僵尸姿势）
		var arm_dy := sin(float(z["chomp"]) * 16.0) * 3.0 if eating else 0.0
		draw_line(Vector2(-12, -72), Vector2(-36, -66 + arm_dy), Color(suit, alpha), 8.0)
		draw_line(Vector2(-36, -66 + arm_dy), Vector2(-46, -64 + arm_dy), Color(skin, alpha), 6.5)
		draw_circle(Vector2(-48, -63 + arm_dy), 5.4, Color(skin, alpha))

		# 脖子
		draw_rect(Rect2(-5, -88, 10, 9), Color(skin_dark, alpha))

		# 头
		var head := Vector2(0, -102)
		draw_circle(head, 20.0, Color(skin, alpha))
		draw_arc(head, 20.0, 0.0, TAU, 32, ink, 2.2)
		# 头顶阴影
		draw_arc(head + Vector2(0, -4), 15.0, PI * 1.12, PI * 1.88, 14, Color(skin_dark, alpha), 4.0)
		# 耳朵
		draw_circle(Vector2(17.5, -100), 4.2, Color(skin, alpha))
		draw_arc(Vector2(17.5, -100), 4.2, 0.0, TAU, 14, ink, 1.6)

		# 眼窝 + 眼球（朝左看）
		draw_circle(Vector2(-7.5, -104), 5.4, Color(0.28, 0.34, 0.24, alpha))
		draw_circle(Vector2(4.5, -104), 5.4, Color(0.28, 0.34, 0.24, alpha))
		draw_circle(Vector2(-7.5, -104), 3.4, Color(0.95, 0.92, 0.74, alpha))
		draw_circle(Vector2(4.5, -104), 3.4, Color(0.95, 0.92, 0.74, alpha))
		draw_circle(Vector2(-8.8, -104), 1.8, Color(0.07, 0.07, 0.06, alpha))
		draw_circle(Vector2(3.2, -104), 1.8, Color(0.07, 0.07, 0.06, alpha))

		# 嘴：张开 + 两颗牙
		var mouth_h := 5.0 + (absf(sin(float(z["chomp"]) * 16.0)) * 5.0 if eating else 0.0)
		rrect(Rect2(-7.5, -95, 15, mouth_h), Color(0.20, 0.10, 0.10, alpha), 2)
		draw_rect(Rect2(-5.0, -95, 3.0, 2.6), Color(0.97, 0.96, 0.90, alpha))
		draw_rect(Rect2(-0.5, -95, 3.0, 2.6), Color(0.97, 0.96, 0.90, alpha))

		# 头饰
		var ztype: String = z["type"]
		if ztype == "cone":
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -152), Vector2(-15, -118), Vector2(15, -118),
			]), Color(Color("e8862e"), alpha))
			draw_line(Vector2(0, -152), Vector2(-15, -118), ink, 2.2)
			draw_line(Vector2(-15, -118), Vector2(15, -118), ink, 2.2)
			draw_line(Vector2(15, -118), Vector2(0, -152), ink, 2.2)
			draw_line(Vector2(-6, -132), Vector2(6, -132), Color(1, 1, 1, 0.45 * alpha), 3.0)
		elif ztype == "bucket":
			rrect(Rect2(-17, -126, 34, 26), Color(Color("9aa8ac"), alpha), 4)
			draw_rect(Rect2(-17, -126, 34, 26), ink, false, 2.2)
			draw_rect(Rect2(-17, -126, 34, 4.5), Color(1, 1, 1, 0.35 * alpha))
			draw_line(Vector2(-8, -121), Vector2(-6, -101), Color(0, 0, 0, 0.20 * alpha), 1.5)
		elif ztype == "flag":
			draw_line(Vector2(19, -92), Vector2(19, -132), Color(0.42, 0.38, 0.34, alpha), 2.6)
			draw_colored_polygon(PackedVector2Array([
				Vector2(19, -132), Vector2(46, -124), Vector2(19, -116),
			]), Color(Color("c0392b"), alpha))

		# 冰冻覆盖
		if float(z["slow_t"]) > 0.0 and not dead:
			rrect(Rect2(-20, -126, 40, 130), Color(0.50, 0.82, 1.0, 0.28), 12)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 血条
		if not dead and float(z["hp"]) < float(z["max_hp"]):
			var ratio := maxf(0.0, float(z["hp"]) / float(z["max_hp"]))
			var bw := 38.0
			rrect(Rect2(zx - bw * 0.5, base_y - 124.0, bw, 6.0), Color(0, 0, 0, 0.55), 3)
			var hp_col := Color("7ed957") if ratio > 0.5 else (Color("f1c40f") if ratio > 0.25 else Color("e74c3c"))
			rrect(Rect2(zx - bw * 0.5 + 1.0, base_y - 123.0, (bw - 2.0) * ratio, 4.0), hp_col, 2)


func draw_projectiles() -> void:
	for p in projectiles:
		var is_fire := bool(p.get("fire", false))
		var is_frz := bool(p["freeze"])
		var pos := Vector2(float(p["x"]), float(p["y"]))
		var dir_x := -1.0 if float(p.get("speed", 430.0)) < 0.0 else 1.0
		var c := Color("ff7a2d") if is_fire else (Color("8fd8ff") if is_frz else Color("a8e063"))
		# 轻量动态拖尾
		draw_line(pos - Vector2(dir_x * 16.0, 0.0), pos, Color(c.r, c.g, c.b, 0.34), 8.0 if is_fire else 6.0)
		draw_circle(pos, 9.0 if is_fire else 7.0, c)
		draw_circle(pos + Vector2(-2.0, -2.2), 3.0 if is_fire else 2.4, Color(1, 1, 1, 0.78))


func draw_suns() -> void:
	if suns.is_empty():
		return
	var gt := _get_glow_tex()
	var rot := game_time * 1.2
	for s in suns:
		var pos := Vector2(float(s["x"]), float(s["y"]))
		var pulse := 1.0 + 0.08 * sin(game_time * 4.0 + pos.x * 0.05)
		var gsz := 52.0 * pulse
		draw_texture_rect(gt, Rect2(pos - Vector2(gsz, gsz) * 0.5, Vector2(gsz, gsz)), false, Color(1.0, 0.78, 0.18, 0.85))
		draw_circle(pos, 9.0 * pulse, Color("fff8c9"))
		for i in 8:
			var a := rot + float(i) / 8.0 * TAU
			var dir := Vector2(cos(a), sin(a))
			draw_line(pos + dir * 15.0, pos + dir * (20.0 * pulse), Color(1, 0.9, 0.47, 0.55), 2.0)


## 夜晚氛围：整体压暗 + 右上角单贴图柔光月晕（取代 12 层巨圆过度绘制）
func draw_night_tint() -> void:
	draw_rect(Rect2(0, 0, W, H), NIGHT_CFG["tint"])
	var gt := _get_glow_tex()
	var cx := W * 0.84
	var cy := 40.0
	var msz := 640.0
	draw_texture_rect(gt, Rect2(cx - msz * 0.5, cy - msz * 0.5, msz, msz), false, Color(0.67, 0.80, 1.0, 0.24))


func draw_damage_texts() -> void:
	for t in dmg_texts:
		var a := clampf(float(t["life"]) / 0.55, 0.0, 1.0)
		var age := float(t["max_life"]) - float(t["life"])
		var pop := 1.0 + (0.1 - age) * 4.0 if age < 0.1 else 1.0
		var base := 16.0
		if float(t["amount"]) > 0.0:
			base = minf(26.0, 13.0 + log(1.0 + float(t["amount"])) / log(2.0) * 2.1)
		var size := int(base * pop)
		var col: Color = t["color"]
		col.a = a
		var outline := Color(0, 0, 0, 0.6 * a)
		var pos := Vector2(float(t["x"]), float(t["y"]))
		var w := font.get_string_size(String(t["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		# 描边用 4 个偏移
		for off in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			draw_string(font, pos + off - Vector2(w * 0.5, 0), String(t["text"]),
					HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline)
		draw_string(font, pos - Vector2(w * 0.5, 0), String(t["text"]),
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func draw_particles() -> void:
	for p in particles:
		var c: Color = p["color"]
		c.a = maxf(0.0, float(p["life"]) / float(p["max_life"]))
		draw_circle(Vector2(float(p["x"]), float(p["y"])), float(p["size"]), c)


func draw_seedbar() -> void:
	# 顶栏底（单次顶点色渐变）
	_draw_vgrad_rect(Rect2(0, 0, W, SEEDBAR_H), Color("362717"), Color("5a4126"))
	draw_line(Vector2(0, SEEDBAR_H), Vector2(W, SEEDBAR_H), Color(1, 0.86, 0.59, 0.28), 2.0)

	# 阳光计数（缓存光晕贴图）
	var sun_pos := Vector2(22, SEEDBAR_H * 0.5)
	draw_texture_rect(_get_glow_tex(), Rect2(sun_pos - Vector2(22, 22), Vector2(44, 44)), false, Color(1.0, 0.78, 0.18, 0.88))
	draw_circle(sun_pos, 7.0, Color("fff8e0"))
	text("∞" if gm_mode else str(sun), Vector2(46, SEEDBAR_H * 0.5 + 7.0), 20, Color("fffbe6"))

	# 卡片
	for i in PLANT_ORDER.size():
		var key: String = PLANT_ORDER[i]
		var def: Dictionary = PLANTS[key]
		var x := CARD_START + i * (CARD_W + CARD_GAP)
		var y := (SEEDBAR_H - CARD_H) * 0.5
		var cd := float(cooldowns.get(key, 0.0))
		var affordable := sun >= int(def["cost"])
		var ready := cd <= 0.0
		var selected := selected_card == key

		rrect(Rect2(x, y, CARD_W, CARD_H), Color("ffe9a8") if selected else Color("d9c9a3"), 7)
		rrect_border(Rect2(x, y, CARD_W, CARD_H), Color("ffb700") if selected else Color(0.24, 0.16, 0.08, 0.6), 3 if selected else 2, 7)

		var t: Texture2D = poster_face.get(key, null) if art_style == "poster" else (
				fine_tex.get(key, null) if art_style == "fine" else tex.get(key, null))
		if t != null:
			if art_style == "poster":
				# cover 方式填满卡片区域
				var bw := CARD_W - 4.0
				var bh := CARD_H - 22.0
				var sc := maxf(bw / float(t.get_width()), bh / float(t.get_height()))
				var dw := float(t.get_width()) * sc
				var dh := float(t.get_height()) * sc
				draw_texture_rect(t, Rect2(x + 2.0 + (bw - dw) * 0.5, y + 2.0 + (bh - dh) * 0.5, dw, dh), false)
			else:
				var ih := CARD_H - (16.0 if art_style == "fine" else 20.0)
				var iw := ih * (float(t.get_width()) / float(t.get_height()))
				draw_texture_rect(t, Rect2(x + (CARD_W - iw) * 0.5, y + 1.0, iw, ih), false)
		else:
			draw_rect(Rect2(x + 6, y + 6, CARD_W - 12, CARD_H - 26), Color("8e44ad"))

		# 名称条
		rrect(Rect2(x + 1, y + CARD_H - 15.0, CARD_W - 2, 13.0), Color(0.11, 0.07, 0.03, 0.86), 0)
		var name_col := Color("ffe9b0") if (affordable and ready) else Color("c9bda4")
		text(String(def["name"]), Vector2(x + 4, y + CARD_H - 4.5), 10, name_col, HORIZONTAL_ALIGNMENT_CENTER, CARD_W - 8)

		# 费用
		rrect(Rect2(x + 3, y + 3, 24, 15), Color(0.11, 0.07, 0.03, 0.85), 7)
		text(str(def["cost"]), Vector2(x + 3, y + 14), 11,
				Color("ffd93d") if affordable else Color("9c9184"), HORIZONTAL_ALIGNMENT_CENTER, 24)

		# 冷却 / 阳光不足遮罩
		if not ready:
			var ratio := clampf(cd / float(def["cd"]), 0.0, 1.0)
			draw_rect(Rect2(x, y, CARD_W, CARD_H * ratio), Color(0.08, 0.08, 0.12, 0.62))
		elif not affordable:
			draw_rect(Rect2(x, y, CARD_W, CARD_H), Color(0.08, 0.08, 0.12, 0.45))

	# 铲子
	var sy := (SEEDBAR_H - CARD_H) * 0.5
	var sword_w := 62.0
	rrect(Rect2(SHOVEL_X, sy, sword_w, CARD_H), Color("ffe9a8") if shovel else Color("d9c9a3"), 7)
	rrect_border(Rect2(SHOVEL_X, sy, sword_w, CARD_H),
			Color("ffb700") if shovel else Color(0.24, 0.16, 0.08, 0.6), 3 if shovel else 2, 7)
	# 铲子图标：木柄 + 金属铲头
	var scx := SHOVEL_X + sword_w * 0.5
	var scy := SEEDBAR_H * 0.5 - 8.0
	draw_line(Vector2(scx + 7, scy - 12), Vector2(scx - 3, scy + 2), Color("7a5a34"), 5.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(scx - 12, scy - 1),
		Vector2(scx + 2, scy - 1),
		Vector2(scx + 2, scy + 7),
		Vector2(scx - 5, scy + 17),
		Vector2(scx - 12, scy + 7),
	]), Color("b9c2cc"))
	draw_polyline(PackedVector2Array([
		Vector2(scx - 12, scy - 1),
		Vector2(scx + 2, scy - 1),
		Vector2(scx + 2, scy + 7),
		Vector2(scx - 5, scy + 17),
		Vector2(scx - 12, scy + 7),
		Vector2(scx - 12, scy - 1),
	]), Color("5d6b78"), 2.0)
	text("铲子", Vector2(SHOVEL_X, SEEDBAR_H * 0.5 + 31.0), 11, Color("7a2e00") if shovel else Color("4a3418"),
			HORIZONTAL_ALIGNMENT_CENTER, sword_w)

	# 进度条
	var bar_x := SHOVEL_X + 66.0
	var bar_w := W - bar_x - 96.0
	var is_boss_level := (level == 2 or is_duel()) and boss != null
	var prog := clampf(float(boss["hp"]) / float(boss["max_hp"]), 0.0, 1.0) if is_boss_level else clampf(float(killed_total) / float(max(total_zombies, 1)), 0.0, 1.0)
	var sp_prog := clampf(float(spawned_total) / float(max(total_zombies, 1)), 0.0, 1.0)
	rrect(Rect2(bar_x, SEEDBAR_H * 0.5 + 6.0, bar_w, 12.0), Color(0, 0, 0, 0.45), 6)
	if not is_boss_level and sp_prog > prog:
		rrect(Rect2(bar_x + 1.0, SEEDBAR_H * 0.5 + 7.0, maxf(0.0, (bar_w - 2.0) * sp_prog), 10.0),
				Color(0.50, 0.85, 0.34, 0.28), 5)
	rrect(Rect2(bar_x + 1.0, SEEDBAR_H * 0.5 + 7.0, maxf(0.0, (bar_w - 2.0) * prog), 10.0),
			Color("f2622f") if is_boss_level else Color("7ed957"), 5)
	var bar_label := "僵尸进度"
	if is_boss_level:
		bar_label = "Boss 血量"
	text(bar_label, Vector2(bar_x, SEEDBAR_H * 0.5 - 4.0), 11,
			Color("ffb37a") if is_boss_level else Color("d9c9a3"))
	if is_boss_level:
		text("%d%%" % int(round(float(boss["hp"]) / float(boss["max_hp"]) * 100.0)),
				Vector2(bar_x, SEEDBAR_H * 0.5 - 4.0), 11, Color("ffb37a"), HORIZONTAL_ALIGNMENT_RIGHT, bar_w)
	else:
		if is_endless() and endless != null:
			text("第 %d 波" % int(endless["wave"]),
					Vector2(bar_x, SEEDBAR_H * 0.5 - 4.0), 11, Color("d9c9a3"),
					HORIZONTAL_ALIGNMENT_RIGHT, bar_w)
		else:
			text("%d / %d" % [killed_total, total_zombies],
					Vector2(bar_x, SEEDBAR_H * 0.5 - 4.0), 11, Color("d9c9a3"),
					HORIZONTAL_ALIGNMENT_RIGHT, bar_w)

	# 开挂模式角标
	if gm_mode:
		rrect(Rect2(LAWN_X, LAWN_Y + LAWN_H + 8.0, 268.0, 22.0), Color(0.72, 0.16, 0.16, 0.82), 11)
		text("开挂模式：阳光无限 · 种植无冷却", Vector2(LAWN_X + 10.0, LAWN_Y + LAWN_H + 23.0), 12,
				Color(1, 0.92, 0.92))

	# 倍速
	rrect(SPEED_BTN, Color(1, 1, 1, 0.14), 8)
	rrect_border(SPEED_BTN, Color(1, 0.9, 0.7, 0.45), 2, 8)
	text("%dx" % game_speed, Vector2(SPEED_BTN.position.x, SPEED_BTN.position.y + 22.0), 13,
			Color("f6e7c8"), HORIZONTAL_ALIGNMENT_CENTER, SPEED_BTN.size.x)


## 升级弹窗（P0）
func draw_aff_update() -> void:
	var u = aff_up
	if u == null:
		return
	var key := String(u["key"])
	if not PLANTS.has(key):
		return
	var def: Dictionary = PLANTS[key]
	var k := minf(1.0, (float(u["max"]) - float(u["t"])) / 0.25)
	var a := minf(1.0, float(u["t"]) / 0.5) * k
	var w := 384.0
	var hgt := 104.0
	var ux := (W - w) * 0.5
	var boss_bar_on := boss != null and not bool(boss["dead"]) and mode == "play"
	var uy := (H - hgt - 78.0 if boss_bar_on else SEEDBAR_H + 8.0) - (1.0 - k) * 24.0
	rrect(Rect2(ux, uy, w, hgt), Color(0.071, 0.047, 0.102, 0.94 * a), 14)
	rrect_border(Rect2(ux, uy, w, hgt), Color(1.0, 0.62, 0.77, 0.85 * a), 2, 14)
	# 头像
	var face: Texture2D = poster_face.get(key, tex.get(key, null))
	var fs := hgt - 20.0
	if face != null:
		rrect(Rect2(ux + 10.0, uy + 10.0, fs, fs), Color(0.16, 0.10, 0.20, a), 10)
		var ratio := float(face.get_width()) / float(face.get_height())
		var dw := fs
		var dh := fs
		if ratio >= 1.0:
			dw = fs
			dh = fs / ratio
		else:
			dh = fs
			dw = fs * ratio
		draw_texture_rect(face, Rect2(ux + 10.0 + (fs - dw) * 0.5,
				uy + 10.0 + (fs - dh) * 0.5, dw, dh), false, Color(1, 1, 1, a))
	# 文字
	var txx := ux + hgt + 4.0
	text("♥ 好感度提升", Vector2(txx, uy + 26.0), 14, Color(1.0, 0.62, 0.77, a))
	text("%s  Lv.%d" % [String(def["name"]), int(u["level"])],
			Vector2(txx, uy + 50.0), 20, Color(1, 1, 1, a))
	var unlock := affection_unlock_at(int(u["level"]))
	if not unlock.is_empty():
		text("解锁：%s · %s" % [String(unlock["name"]), String(unlock["desc"])],
				Vector2(txx, uy + 68.0), 12, Color(1.0, 0.82, 0.4, a))
	if String(u["text"]) != "":
		text("“%s”" % String(u["text"]), Vector2(txx, uy + 90.0), 12,
				Color(0.82, 0.88, 0.93, a))


## 结算界面：本局好感收益
func draw_session_affection_line(y: float) -> void:
	var sg: Dictionary = affection["session_gain"]
	var entries: Array = []
	for k in sg.keys():
		if float(sg[k]) >= 0.5:
			entries.append([String(k), float(sg[k])])
	if entries.is_empty():
		return
	entries.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	var line := "♥ 本局好感："
	for i in mini(3, entries.size()):
		var kk := String(entries[i][0])
		var def: Dictionary = PLANTS.get(kk, {})
		var nm := String(def.get("name", kk))
		if i > 0:
			line += " · "
		line += "%s +%d" % [nm, int(round(float(entries[i][1])))]
	text(line, Vector2(0, y), 13, Color("ff9ec4"), HORIZONTAL_ALIGNMENT_CENTER, W)


## 战斗内好感进度条（最多显示 3 个角色）
func draw_affection_bar() -> void:
	if mode != "play":
		return
	var keys: Array = []
	if is_td():
		if td == null:
			return
		for slot in td["slots"]:
			for tw in slot["towers"]:
				var kk2 := String(tw["key"])
				if not keys.has(kk2):
					keys.append(kk2)
	else:
		for p in plants:
			var kk3 := String(p["key"])
			if not keys.has(kk3):
				keys.append(kk3)
	if keys.is_empty():
		return
	while keys.size() > 3:
		keys.pop_back()
	var pill_w := 152.0
	var pill_h := 26.0
	var pgap := 6.0
	var by2 := 0.0
	if is_td():
		var cards := td_card_layout()
		by2 = float(cards[0]["y"]) - pill_h - 8.0
	elif is_endless():
		by2 = H - 158.0
	else:
		by2 = H - pill_h - 42.0
	for i in keys.size():
		var key := String(keys[i])
		var px2 := 12.0 + float(i) * (pill_w + pgap)
		var lv := affection_lv(key)
		var pts := affection_pts(key)
		var nxt := affection_next(key)
		var cur := int(AFFECTION_STEPS[lv - 1])
		var pct := 1.0
		if nxt >= 0:
			pct = clampf(float(pts - cur) / float(maxi(1, nxt - cur)), 0.0, 1.0)
		var def: Dictionary = PLANTS.get(key, {})
		rrect(Rect2(px2, by2, pill_w, pill_h), Color(0.047, 0.071, 0.102, 0.78), 12)
		rrect_border(Rect2(px2, by2, pill_w, pill_h),
				Color(1.0, 0.82, 0.4, 0.9) if lv >= 9 else Color(1.0, 0.62, 0.77, 0.45),
				2 if lv >= 9 else 1, 12)
		var face2: Texture2D = poster_face.get(key, tex.get(key, null))
		var fsz := pill_h - 8.0
		if face2 != null:
			var r2 := float(face2.get_width()) / float(face2.get_height())
			var fw := fsz
			var fh := fsz
			if r2 >= 1.0:
				fh = fsz / r2
			else:
				fw = fsz * r2
			draw_texture_rect(face2, Rect2(px2 + 4.0 + (fsz - fw) * 0.5,
					by2 + 4.0 + (fsz - fh) * 0.5, fw, fh), false)
		text("♥", Vector2(px2 + pill_h + 2.0, by2 + 12.0), 11, Color("ff9ec4"))
		var nm2 := String(def.get("name", key))
		if nm2.length() > 4:
			nm2 = nm2.substr(0, 4)
		text(nm2, Vector2(px2 + pill_h + 16.0, by2 + 12.0), 11, Color("dfe9f3"))
		var pill_badge := affection_badges(key)
		text("★%d" % pill_badge if pill_badge > 0 else "Lv.%d" % lv,
				Vector2(px2 + pill_w - 34.0, by2 + 12.0), 11, Color("ffd166"))
		rrect(Rect2(px2 + pill_h + 4.0, by2 + 17.0, pill_w - pill_h - 14.0, 5.0),
				Color(1, 1, 1, 0.14), 3)
		rrect(Rect2(px2 + pill_h + 4.0, by2 + 17.0, maxf(0.0, (pill_w - pill_h - 14.0) * pct), 5.0),
				Color("ffd166") if lv >= 9 else Color("ff7ea8"), 3)


## 角色台词气泡
func draw_aff_bubble() -> void:
	var b = aff_bubble
	if b == null:
		return
	var a := minf(1.0, float(b["t"]) / 0.6)
	var msg := String(b["text"])
	var tw := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
	var bx := clampf(float(b["x"]) - tw * 0.5, 8.0, W - tw - 8.0)
	var by := maxf(SEEDBAR_H + 6.0, float(b["y"]) - 26.0)
	rrect(Rect2(bx, by, tw, 24.0), Color(0.063, 0.086, 0.125, 0.9 * a), 10)
	rrect_border(Rect2(bx, by, tw, 24.0), Color(1.0, 0.62, 0.77, 0.6 * a), 1, 10)
	text(msg, Vector2(bx, by + 17.0), 12, Color(1.0, 0.84, 0.90, a),
			HORIZONTAL_ALIGNMENT_CENTER, tw)


func draw_banner() -> void:
	if banner_text == "":
		return
	var a := minf(1.0, banner_time * 2.0)
	var y := LAWN_Y + LAWN_H * 0.42
	draw_rect(Rect2(0, y - 34.0, W, 68.0), Color(0, 0, 0, 0.55 * a))
	text(banner_text, Vector2(0, y + 12.0), 34, Color(1, 0.85, 0.24, a),
			HORIZONTAL_ALIGNMENT_CENTER, W)


## 按当前美术风格取选角界面用的贴图
func _menu_tex(key: String) -> Texture2D:
	if art_style == "poster":
		return poster_tall.get(key, tex.get(key, null))
	if art_style == "fine":
		return fine_tex.get(key, tex.get(key, null))
	return tex.get(key, null)


## 按宽度折行
func _wrap_lines(src: String, max_w: float, size: int) -> Array:
	var lines: Array = []
	var cur := ""
	for ch in src:
		var test := cur + ch
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w and cur != "":
			lines.append(cur)
			cur = ch
		else:
			cur = test
	if cur != "":
		lines.append(cur)
	return lines


## 角色属性行
func _profile_stats(def: Dictionary) -> Array:
	var rows: Array = [["费用", "%d 阳光" % int(def["cost"])],
			["冷却", "%.1f 秒" % float(def["cd"])],
			["血量", "—" if float(def["hp"]) >= 9999.0 else str(int(def["hp"]))]]
	var kind := String(def["kind"])
	if kind == "sun":
		rows.append(["产出", "每 %.1f 秒 +%d" % [float(def["sun_interval"]), int(def["sun_value"])]])
	elif kind == "shooter":
		var extra := " · 减速" if bool(def.get("freeze", false)) else ""
		rows.append(["攻击", "%d × %d 发 / %.2f 秒%s" % [int(def["dmg"]), int(def.get("shots", 1)),
				float(def["interval"]), extra]])
	elif kind == "wall":
		rows.append(["作用", "纯肉盾 · 不攻击"])
	elif kind == "bomb":
		rows.append(["爆炸", "%d 伤害 / %.2f 格" % [int(def["dmg"]), float(def["radius"])]])
	elif kind == "rowbomb":
		rows.append(["爆炸", "%d 伤害 / 整行" % int(def["dmg"])])
	elif kind == "chomper":
		rows.append(["吞噬", "一口一只 · 咀嚼 %.0f 秒" % float(def["chew"])])
	return rows


## 塔防特性标签
const TD_KIND_LABEL := {
	"shot": "单发直射",
	"double": "双发齐射",
	"slow": "减速弹",
	"sniper": "超远狙击",
	"aoe": "范围爆炸",
}


## 塔防页签的属性行
func profile_td_stats(def: Dictionary) -> Array:
	var pkey := String(def.get("key", profile_sel))
	var tdef = TD_TOWERS.get(pkey, null)
	if tdef == null:
		return [["塔防", "该角色未参战"]]
	return [
		["造价", "%d 算力 · 射程 %d" % [int(tdef["cost"]), int(tdef["range"])]],
		["伤害", "%d / 发 · %.2f 次/秒" % [int(tdef["dmg"]), float(tdef["rate"])]],
		["特性", String(TD_KIND_LABEL.get(String(tdef["kind"]), "单发直射"))],
		["强化位", "双塔同置 · 伤害 +10%"],
		["好感加成", ("塔伤害 +%d%%（Lv.%d）" % [int(round((affection_td_mul(pkey) - 1.0) * 100.0)),
				affection_lv(pkey)]) if affection_lv(pkey) > 1 else "暂无（多使用她）"],
	]


## 小剧情卡片（无图 520×260；有图 660×500，点击翻页，第 4 页点关闭）
func draw_story_card() -> void:
	if story_card == null:
		return
	var sc: Dictionary = story_card
	var key := String(sc["key"])
	if not PLANTS.has(key):
		return
	var def: Dictionary = PLANTS[key]
	var img_tex := story_texture(affection_story_img(key, int(sc["idx"])))
	var has_img := img_tex != null
	var cw := 660.0 if has_img else 520.0
	var chh := 500.0 if has_img else 260.0
	var cx := (W - cw) * 0.5
	var cy := (H - chh) * 0.5
	var lines := affection_story(key, int(sc["idx"]))
	var page := int(sc["page"])
	draw_rect(Rect2(0, 0, W, H), Color(0.024, 0.039, 0.063, 0.55))
	rrect(Rect2(cx, cy, cw, chh), Color(0.102, 0.063, 0.141, 0.96), 16)
	rrect_border(Rect2(cx, cy, cw, chh), Color(1.0, 0.62, 0.77, 0.85), 2, 16)
	text("%s · %s" % [String(def["name"]), "小剧情 II" if int(sc["idx"]) == 2 else "小剧情 I"],
			Vector2(cx + 26.0, cy + 38.0), 16, Color("ff9ec4"))
	draw_rect(Rect2(cx + 26.0, cy + 52.0, cw - 52.0, 1.0), Color(1, 1, 1, 0.25))
	var text_y := cy + 100.0
	if has_img:
		var iw := cw - 40.0
		var ih: float = round(iw * 698.0 / 1240.0)
		var ir := Rect2(cx + 20.0, cy + 60.0, iw, ih)
		# 半透明底 + 圆角描边（Godot 无裁剪，用底色+描边近似圆角）
		rrect(ir, Color(0, 0, 0, 0.35), 10)
		draw_texture_rect(img_tex, ir.grow(-2.0), false)
		rrect_border(ir, Color(1.0, 0.62, 0.77, 0.45), 1, 10)
		text_y = cy + 60.0 + ih + 26.0
	var fnt := 16 if has_img else 15
	if page < 3:
		text(String(lines[page]) if page < lines.size() else "",
				Vector2(cx + 26.0, text_y), fnt, Color("e8f0f8"))
	else:
		# 有配图时卡片更矮，三句整体上移、关闭按钮放右上角，避免压住文案
		if has_img:
			for i in mini(3, lines.size()):
				text(String(lines[i]), Vector2(cx + 26.0, text_y - 16.0 + float(i) * 28.0), fnt,
						Color("e8f0f8"))
			draw_button(Vector2(cx + cw - 74.0, cy + 36.0), 104.0, 28.0, "关闭",
					Color("ff7ea8"), Color("2a0a16"), 14)
		else:
			for i in mini(3, lines.size()):
				text(String(lines[i]), Vector2(cx + 26.0, text_y - 8.0 + float(i) * 30.0), fnt,
						Color("e8f0f8"))
			draw_button(Vector2(cx + cw * 0.5, cy + chh - 44.0), 140.0, 34.0, "关闭",
					Color("ff7ea8"), Color("2a0a16"))
	text("点击继续  %d / 3" % (page + 1) if page < 3 else "点击卡片关闭",
			Vector2(cx, cy + chh - 22.0), 11, Color(0.63, 0.71, 0.78),
			HORIZONTAL_ALIGNMENT_RIGHT, cw - 22.0)


## 角色设定面板
func draw_profile_panel() -> void:
	var pw := 860.0
	var ph := 520.0
	var px0 := (W - pw) * 0.5
	var py0 := (H - ph) * 0.5
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.03, 0.05, 0.86))
	rrect(Rect2(px0, py0, pw, ph), Color("16222e"), 16)
	rrect_border(Rect2(px0, py0, pw, ph), Color(0.47, 0.78, 1.0, 0.5), 2, 16)

	text("角色设定", Vector2(px0 + 26.0, py0 + 38.0), 26, Color("8fd8ff"))
	text("8 位 AI 拟人 · 点击左侧切换", Vector2(px0 + 148.0, py0 + 36.0), 13, Color(0.63, 0.71, 0.78))
	# 页签：草坪 / 塔防（保留既有测试热区坐标）
	var tab_defs := [["pvp", "草坪模式"], ["td", "塔防模式"]]
	for ti in tab_defs.size():
		var t_on: bool = profile_tab == String(tab_defs[ti][0])
		draw_button(Vector2(px0 + pw - 366.0 + 62.0 + float(ti) * 96.0, py0 + 32.0), 88.0, 30.0,
				String(tab_defs[ti][1]), Color("4fb0ff") if t_on else Color("33404d"),
				Color("08131f") if t_on else Color("c8d6e2"), 13)
	draw_button(Vector2(px0 + pw - 38.0, py0 + 32.0), 44.0, 30.0, "×", Color("d95858"), Color.WHITE, 20)

	var cw := 150.0
	var chh := 96.0
	var gap := 12.0
	var gx := px0 + 24.0
	var gy := py0 + 66.0
	for i in PLANT_ORDER.size():
		var key: String = PLANT_ORDER[i]
		var def: Dictionary = PLANTS[key]
		var bx := gx + (i % 2) * (cw + gap)
		var by := gy + (i / 2) * (chh + gap)
		var on: bool = profile_sel == key
		rrect(Rect2(bx, by, cw, chh), Color(0.48, 0.82, 1.0, 0.22) if on else Color(1, 1, 1, 0.06), 10)
		var card_lv := affection_lv(key)
		rrect_border(Rect2(bx, by, cw, chh),
				Color("7ad0ff") if on else (Color(1.0, 0.82, 0.35, 0.95) if card_lv >= 9
				else Color(1, 1, 1, 0.12)),
				3 if on else (2 if card_lv >= 9 else 1), 10)
		# 左侧卡片缩略图：优先用干净透明立绘（避免海报自带裁断文字水印）
		var thumb_t: Texture2D = fine_tex.get(key, tex.get(key, null))
		if thumb_t != null:
			var box_w := 60.0
			var box_h := chh - 14.0
			rrect(Rect2(bx + 6.0, by + 7.0, box_w, box_h), Color(0.08, 0.12, 0.18, 0.65), 8)
			var ratio := float(thumb_t.get_width()) / float(thumb_t.get_height())
			var dw := box_w - 4.0
			var dh := dw / ratio
			if dh > box_h - 4.0:
				dh = box_h - 4.0
				dw = dh * ratio
			draw_texture_rect(thumb_t, Rect2(bx + 6.0 + (box_w - dw) * 0.5, by + 7.0 + (box_h - dh) * 0.5,
					dw, dh), false)
		text(String(def["name"]), Vector2(bx + 74.0, by + 28.0), 14,
				Color(0.94, 0.97, 1.0) if on else Color("c8d6e2"))
		text(String(def["title"]), Vector2(bx + 74.0, by + 49.0), 11, Color(0.62, 0.72, 0.82))
		if profile_tab == "td" and TD_TOWERS.has(key):
			text("%d 算力" % int(TD_TOWERS[key]["cost"]), Vector2(bx + 74.0, by + 70.0), 12,
					Color("ffd678"))
		else:
			text("%d ☀" % int(def["cost"]), Vector2(bx + 74.0, by + 70.0), 12, Color("ffd678"))
		if card_lv >= 5:
			var heart_col := Color(1.0, 0.82, 0.35) if card_lv >= 9 else Color("ff6b8a")
			draw_circle(Vector2(bx + cw - 14.0, by + 13.0), 9.0, Color(0.10, 0.06, 0.10, 0.78))
			var card_badge_n := affection_badges(key)
			text("★%d" % card_badge_n if card_badge_n > 0 else "♥",
					Vector2(bx + cw - 24.0, by + 18.0), 12, Color("ffd166") if card_badge_n > 0 else heart_col)

	var def2: Dictionary = PLANTS[profile_sel]
	var rx := px0 + 360.0
	var rw := pw - 360.0 - 24.0
	var portrait: Texture2D = fine_tex.get(profile_sel, null)
	if portrait != null:
		var ih := 150.0
		var iw := ih * (float(portrait.get_width()) / float(portrait.get_height()))
		rrect(Rect2(rx, py0 + 66.0, 96.0, ih), Color(0.08, 0.12, 0.18, 0.75), 10)
		draw_texture_rect(portrait, Rect2(rx + (96.0 - iw) * 0.5, py0 + 66.0, iw, ih), false)
		var p_aff_lv := affection_lv(profile_sel)
		rrect_border(Rect2(rx, py0 + 66.0, 96.0, ih),
				Color(1.0, 0.82, 0.35, 0.95) if p_aff_lv >= 9 else Color(1.0, 0.84, 0.47, 0.6),
				3 if p_aff_lv >= 9 else 2, 10)
	var tx := rx + 108.0
	text(String(def2["name"]), Vector2(tx, py0 + 88.0), 24, Color.WHITE)
	var name_w := font.get_string_size(String(def2["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	text(String(def2["title"]), Vector2(tx + name_w + 14.0, py0 + 87.0), 14, Color(0.66, 0.75, 0.84))
	if def2.has("persona"):
		var persona := String(def2["persona"])
		var tw := font.get_string_size(persona, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 20.0
		rrect(Rect2(tx, py0 + 100.0, tw, 24.0), Color(0.48, 0.82, 1.0, 0.18), 12)
		rrect_border(Rect2(tx, py0 + 100.0, tw, 24.0), Color(0.48, 0.82, 1.0, 0.6), 1, 12)
		dtext(persona, Vector2(tx, py0 + 104.0), 12, Color("9fdcff"), HORIZONTAL_ALIGNMENT_CENTER, tw)

	# 好感度爱心 + 进度（修正基线对齐）
	var aff_lv := affection_lv(profile_sel)
	var aff_pts := affection_pts(profile_sel)
	var aff_next := affection_next(profile_sel)
	var heart_y := py0 + 142.0
	for i in AFFECTION_MAX_LV:
		var filled: bool = i < aff_lv
		draw_circle(Vector2(tx + 7.0 + i * 20.0, heart_y), 6.5,
				Color("ff6b8a") if filled else Color(1, 1, 1, 0.16))
	dtext("好感度 Lv.%d" % aff_lv, Vector2(tx + AFFECTION_MAX_LV * 20.0 + 8.0, heart_y - 8.0),
			12, Color("ffb3c4"))
	var pb_x := tx
	var pb_y := heart_y + 14.0
	var pb_w := 190.0
	rrect(Rect2(pb_x, pb_y, pb_w, 7.0), Color(1, 1, 1, 0.12), 4)
	var pct := 1.0
	if aff_next >= 0:
		var cur_pts: int = int(AFFECTION_STEPS[aff_lv - 1])
		pct = clampf(float(aff_pts - cur_pts) / float(maxi(1, aff_next - cur_pts)), 0.0, 1.0)
	rrect(Rect2(pb_x, pb_y, maxf(0.0, pb_w * pct), 7.0), Color("ff6b8a"), 4)
	dtext("%d / %d" % [aff_pts, aff_next] if aff_next >= 0 else "%d（满级 · 溢出 %d）" % [aff_pts, maxi(0, aff_pts - int(AFFECTION_STEPS[AFFECTION_MAX_LV - 1]))],
			Vector2(pb_x + pb_w + 8.0, pb_y - 4.0), 11, Color(0.75, 0.83, 0.90))
	var bonus_pct := int(round((affection_stat_mul(profile_sel) - 1.0) * 100.0))
	var cd_pct := int(round((1.0 - affection_cd_mul(profile_sel)) * 100.0))
	dtext("加成：血量 / 伤害 / 产阳光 +%d%% · 冷却 -%d%%" % [bonus_pct, cd_pct] if bonus_pct > 0
			else "加成：暂无（多使用她来提升）",
			Vector2(tx, pb_y + 13.0), 11, Color(0.70, 0.78, 0.86))
	var p_over := affection_overflow(profile_sel)
	if p_over > 0:
		var p_badge_n := affection_badges(profile_sel)
		var p_stars := String(AFF_BADGE_STARS[maxi(0, p_badge_n - 1)])
		var p_title := String(AFF_BADGE_NAMES[maxi(0, p_badge_n - 1)])
		dtext("徽章 %s %s · 溢出 %d" % [p_stars, p_title, p_over],
				Vector2(tx, pb_y + 47.0), 12, Color("ffd166"))
		var p_nb := affection_next_badge(profile_sel)
		if not p_nb.is_empty():
			dtext("距「%s」还差 %d" % [String(p_nb["name"]), int(p_nb["need"])],
					Vector2(tx + 206.0, pb_y + 47.0), 11, Color(0.78, 0.84, 0.89))
	var nxt_unlock := affection_next_unlock(profile_sel)
	if not nxt_unlock.is_empty():
		dtext("下一解锁：Lv.%d %s（%s）" % [int(nxt_unlock["level"]),
				String(nxt_unlock["name"]), String(nxt_unlock["desc"])],
				Vector2(tx, pb_y + 30.0), 11, Color(1.0, 0.82, 0.4))

	var sy := py0 + 232.0
	var stats_rows := profile_td_stats(def2) if profile_tab == "td" else _profile_stats(def2)
	stats_rows.append(["好感", "Lv.%d/%d · 属性 +%d%% · 冷却 -%d%%" % [aff_lv, AFFECTION_MAX_LV,
			bonus_pct, cd_pct]])
	for row in stats_rows:
		text(String(row[0]), Vector2(rx, sy), 13, Color(0.59, 0.67, 0.75))
		text(String(row[1]), Vector2(rx + 70.0, sy), 13, Color(0.90, 0.95, 1.0))
		sy += 24.0

	# 底部按钮：送心意 / 导出存档 / 导入存档
	var btn_y := py0 + ph - 28.0
	var tok_n := int(affection["tokens"])
	draw_button(Vector2(px0 + 84.0, btn_y), 120.0, 26.0, "送心意 (%d)" % tok_n,
			Color("ff7ea8") if tok_n > 0 else Color("33404d"),
			Color("2a0a16") if tok_n > 0 else Color("8fa2b8"), 13)
	draw_button(Vector2(px0 + 220.0, btn_y), 108.0, 26.0, "导出存档",
			Color("33404d"), Color("c8d6e2"), 13)
	draw_button(Vector2(px0 + 340.0, btn_y), 108.0, 26.0, "导入存档",
			Color("33404d"), Color("c8d6e2"), 13)
	# 小剧情：Lv6 解锁 I、Lv7 解锁 II
	var st_unlock := affection_story_unlocked(profile_sel)
	draw_button(Vector2(px0 + 458.0, btn_y), 112.0, 26.0,
			"小剧情 I" if st_unlock >= 1 else "Lv6 解锁",
			Color("e3a6ff") if st_unlock >= 1 else Color("33404d"),
			Color("22092e") if st_unlock >= 1 else Color("8fa2b8"), 13)
	draw_button(Vector2(px0 + 576.0, btn_y), 112.0, 26.0,
			"小剧情 II" if st_unlock >= 2 else "Lv9 解锁",
			Color("e3a6ff") if st_unlock >= 2 else Color("33404d"),
			Color("22092e") if st_unlock >= 2 else Color("8fa2b8"), 13)
	# 角色详情（目前只对大肥鱼开放，其它角色灰色）
	var det_ok := detail_available()
	draw_button(Vector2(px0 + 700.0, btn_y), 112.0, 26.0, "角色详情",
			Color("7ad0ff") if det_ok else Color("33404d"),
			Color("06202e") if det_ok else Color("8fa2b8"), 13)

	# 当前好感等级下她会对你说的话
	text("现在这样对你说：", Vector2(rx, sy), 12, Color(1.0, 0.62, 0.77))
	text("“%s”" % affection_greet_line(profile_sel), Vector2(rx + 96.0, sy), 12,
			Color(0.91, 0.94, 0.97))
	sy += 22.0

	# 简介排版 + 底部金句（与底部按钮保持舒适留白）
	sy += 6.0
	text("塔防心得" if profile_tab == "td" else "角色设定", Vector2(rx, sy), 13, Color("8fd8ff"))
	sy += 19.0
	for line in _wrap_lines(String(def2.get("lore", "")), rw, 12):
		text(line, Vector2(rx, sy), 12, Color(0.86, 0.91, 0.95))
		sy += 18.0

	var quote_y := py0 + ph - 78.0
	text("“%s”" % String(def2.get("quote", "")), Vector2(rx, quote_y), 14, Color("ffd678"))
	text("— %s" % String(def2["name"]), Vector2(rx, quote_y + 20.0), 12, Color(0.55, 0.63, 0.71))

	draw_story_card()


func draw_overlays() -> void:
	if mode == "play":
		return
	if mode == "menu" and story_reader_open:
		draw_story_reader()
		return
	if mode == "menu" and detail_open:
		draw_detail_panel()
		return
	if mode == "menu" and profile_open:
		draw_profile_panel()
		return

	draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.047, 0.07, 0.82))

	if mode == "menu":
		# 精美主视觉底图（8 位角色全家福柔光暗化 + 轻盈光粒漂浮）
		if harbor.menu_bg():
			_draw_vgrad_rect(Rect2(0,0,W,H),Color("11132d55"),Color("11132ddd"))
		elif intro_tex != null:
			draw_intro_cover(intro_tex, 1.0)
			_draw_vgrad_rect(Rect2(0, 0, W, H), Color(0.03, 0.045, 0.09, 0.56), Color(0.025, 0.035, 0.075, 0.88))
		else:
			draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.047, 0.07, 0.82))
		var gt_m := _get_glow_tex()
		for mi_p in 10:
			var fx_m := fmod(float(mi_p) * 113.0 + menu_ambient_t * (8.0 + float(mi_p % 3) * 4.0), W + 80.0) - 40.0
			var fy_m := fmod(680.0 - float(mi_p) * 67.0 - menu_ambient_t * (12.0 + float(mi_p % 4) * 3.0) + 1280.0, H)
			var m_sz := 16.0 + float(mi_p % 3) * 10.0
			var m_col := Color(0.66, 0.84, 1.0, 0.16) if mi_p % 2 == 0 else Color(1.0, 0.78, 0.88, 0.14)
			draw_texture_rect(gt_m, Rect2(fx_m, fy_m, m_sz, m_sz), false, m_col)

		# 标题投影 + 渐变感金色标题
		text("大肥鱼大战僵尸", Vector2(2, H * 0.23 + 3.0), 54, Color(0, 0, 0, 0.55),
				HORIZONTAL_ALIGNMENT_CENTER, W)
		text("大肥鱼大战僵尸", Vector2(0, H * 0.23), 54, Color("ffe05d"),
				HORIZONTAL_ALIGNMENT_CENTER, W)
		text(harbor.greet(harbor.lead()) if harbor.state().has("lead") else "八位伙伴，与你一同守卫草坪", Vector2(0, H * 0.23 + 42.0), 15,
				Color("d4e2f2"), HORIZONTAL_ALIGNMENT_CENTER, W)

		# 展示全部 8 位角色（修复此前只显示 6 位遗漏 glm 与 qwen 的问题）
		var ih := 108.0
		var gap := 10.0
		var total_w := 0.0
		for k in PLANT_ORDER:
			var tk: Texture2D = _menu_tex(k)
			if tk != null:
				total_w += minf(104.0, ih * (float(tk.get_width()) / float(tk.get_height()))) + gap
		var x := W * 0.5 - total_w * 0.5 + gap * 0.5
		var base_y := H * 0.562
		for ki in PLANT_ORDER.size():
			var k: String = PLANT_ORDER[ki]
			var tk2: Texture2D = _menu_tex(k)
			if tk2 == null:
				continue
			var iw := minf(104.0, ih * (float(tk2.get_width()) / float(tk2.get_height())))
			var bob_m := sin(menu_ambient_t * 2.0 + float(ki) * 0.7) * 2.5
			rrect(Rect2(x - 2.0, base_y - ih + bob_m - 2.0, iw + 4.0, ih + 4.0), Color(0.05, 0.08, 0.14, 0.55), 8)
			draw_texture_rect(tk2, Rect2(x, base_y - ih + bob_m, iw, ih), false)
			rrect_border(Rect2(x - 2.0, base_y - ih + bob_m - 2.0, iw + 4.0, ih + 4.0), Color(1.0, 0.84, 0.47, 0.72), 1, 8)
			x += iw + gap

		# 右上快捷按钮（全局静音 + 角色设定 + 重看开场）
		rrect(menu_mute_btn, Color(0.14, 0.20, 0.29, 0.88), 10)
		rrect_border(menu_mute_btn, Color(0.65, 0.80, 1.0, 0.35), 1, 10)
		text("声音：%s" % ("静音" if is_global_muted() else "开启"),
				Vector2(menu_mute_btn.position.x, menu_mute_btn.position.y + 22.0), 13,
				Color("ffe2e2") if is_global_muted() else Color("d8ecff"),
				HORIZONTAL_ALIGNMENT_CENTER, menu_mute_btn.size.x)
		draw_button(Vector2(W - 92.0, H * 0.30), 132.0, 40.0, "角色设定",
				Color("4aa3df"), Color("06202e"))
		draw_button(Vector2(W - 92.0, H * 0.30 + 64.0), 132.0, 26.0, "重看开场",
				Color("33404d"), Color("c8d6e2"), 13)
		# 一键好感满级（密码彩蛋）
		var boost_on := aff_boost_mode
		draw_button(Vector2(68.0, H - 33.0), 96.0, 26.0,
				"好感满级·已开" if boost_on else "好感满级",
				Color("ff6f9c") if boost_on else Color("33404d"),
				Color("2a0f1c") if boost_on else Color("c8d6e2"), 12)
		text("♥ 累计好感 %d" % int(float(affection["total_gain"])),
				Vector2(W - 210.0, H * 0.30 + 28.0), 12, Color(1.0, 0.59, 0.68),
				HORIZONTAL_ALIGNMENT_RIGHT, 150.0)

		# 底部控制区毛玻璃托盘（层次更分明，完整包裹僵尸立绘行）
		rrect(Rect2(102.0, H * 0.585, W - 204.0, 238.0), Color(0.055, 0.082, 0.13, 0.66), 16)
		rrect_border(Rect2(102.0, H * 0.585, W - 204.0, 238.0), Color(0.65, 0.80, 1.0, 0.22), 1, 16)

		# 关卡选择
		var lv_y := H * 0.628
		var lv_w := 126.0
		var lv_gap := 6.0
		var lv_start := W * 0.5 - (lv_w * LEVELS.size() + lv_gap * (LEVELS.size() - 1)) * 0.5 + lv_w * 0.5
		for li in LEVELS.size():
			var lv: Dictionary = LEVELS[li]
			var lv_on: bool = level == li + 1
			var lv_bg := Color("2b394a")
			var lv_fg := Color("d0deec")
			if lv_on:
				if bool(lv.get("duel", false)):
					lv_bg = Color("ff9ecb")
				elif bool(lv.get("boss", false)):
					lv_bg = Color("ff8a5c")
				elif bool(lv.get("night", false)):
					lv_bg = Color("8fb4ff")
				else:
					lv_bg = Color("9be07a")
				lv_fg = Color("101a2a")
			draw_button(Vector2(lv_start + li * (lv_w + lv_gap), lv_y), lv_w, 36.0,
					"%d·%s" % [li + 1, String(lv["sub"])], lv_bg, lv_fg, 14)

		# 美术风格切换（修复标签与按钮重叠，同时保留既有热区）
		var style_y := H * 0.695
		var sbw := 112.0
		var sgap := 8.0
		var style_start := W * 0.5 - (sbw * 3.0 + sgap * 2.0) * 0.5 + sbw * 0.5 + 24.0
		var style_left := style_start - sbw * 0.5
		text("画风", Vector2(0, style_y + 5.0), 13, Color("cfe0f0"),
				HORIZONTAL_ALIGNMENT_RIGHT, style_left - 12.0)
		var style_opts := [["cut", "原版立绘", Color("7ad0ff"), Color("08222e")],
				["poster", "海报风", Color("ffb14d"), Color("2a1403")],
				["fine", "精美立绘", Color("e3a6ff"), Color("22092e")]]
		for si in style_opts.size():
			var opt: Array = style_opts[si]
			var on: bool = art_style == String(opt[0])
			draw_button(Vector2(style_start + si * (sbw + sgap), style_y), sbw, 34.0, String(opt[1]),
					opt[2] if on else Color("2b394a"),
					opt[3] if on else Color("d0deec"), 16)

		# 地图选择（美术风格右侧，增加呼吸间距）
		var map_x := style_start + 2.0 * (sbw + sgap) + sbw * 0.5 + 46.0
		text("地图", Vector2(map_x - 36.0, style_y + 5.0), 13, Color("cfe0f0"),
				HORIZONTAL_ALIGNMENT_RIGHT, 30.0)
		for mi in MAP_OPTIONS.size():
			var opt2: Dictionary = MAP_OPTIONS[mi]
			var m_on: bool = map_type == String(opt2["id"])
			draw_button(Vector2(map_x + 42.0 + mi * 96.0, style_y), 88.0, 34.0,
					String(opt2["label"]), Color("4fb0ff") if m_on else Color("2b394a"),
					Color("08131f") if m_on else Color("d0deec"), 16)

		# 开局阳光选择
		var sun_y := H * 0.775
		text("开局阳光", Vector2(0, sun_y + 5.0), 13, Color("cfe0f0"), HORIZONTAL_ALIGNMENT_RIGHT, W * 0.5 - 102.0)
		for i in SUN_OPTIONS.size():
			var v: int = SUN_OPTIONS[i]
			var on := start_sun == v
			draw_button(Vector2(W * 0.5 - 40.0 + i * 108.0, sun_y), 96.0, 34.0, str(v),
					Color("9be07a") if on else Color("2b394a"),
					Color("0d2a06") if on else Color("d0deec"), 16)
		draw_button(Vector2(W * 0.5 + 300.0, sun_y), 146.0, 34.0,
				"好感加成 开" if aff_bonus else "好感加成 关",
				Color("7ed957") if aff_bonus else Color("4a5664"),
				Color("12220a") if aff_bonus else Color("dfe9f3"), 14)

		draw_button(Vector2(W * 0.5 - 115.0, H * 0.86), 200.0, 48.0, "普通模式")
		draw_button(Vector2(W * 0.5 + 115.0, H * 0.86), 200.0, 48.0, "开挂模式",
				Color("ff6b6b"), Color("2a0d0d"))
		# 僵尸立绘选择（原版 + 2 套模板，所有关卡）
		var zbw := 96.0
		var zbgap := 10.0
		var zbn := ZOMBIE_SET_ORDER.size()
		var zbtotal := zbw * float(zbn) + zbgap * float(zbn - 1)
		var zbx0 := W * 0.5 - zbtotal * 0.5
		var zb_y := H * 0.86 + 26.0
		for zbi in zbn:
			var zset := String(ZOMBIE_SET_ORDER[zbi])
			var zbx := zbx0 + float(zbi) * (zbw + zbgap)
			var zb_on: bool = zombie_skin == zset
			rrect(Rect2(zbx, zb_y, zbw, 30.0),
					Color(1.0, 0.62, 0.77, 0.92) if zb_on else Color(0.15, 0.20, 0.25, 0.9), 8)
			rrect_border(Rect2(zbx, zb_y, zbw, 30.0),
					Color("ffd0e2") if zb_on else Color(1, 1, 1, 0.2), 2 if zb_on else 1, 8)
			var zthumb := zombie_set_thumb(zset)
			if zthumb != null:
				draw_texture_rect(zthumb, Rect2(zbx + 4.0, zb_y + 3.0, 24.0, 24.0), false)
			text(zombie_skin_name(zset), Vector2(zbx + 32.0, zb_y + 20.0), 12,
					Color("2a0a16") if zb_on else Color("c8d6e2"))
		if level == 4:
			# 第四关：我方 / 敌方 Boss 形象选择（保留既有测试热区坐标）
			var sk_y := H * 0.86 + 58.0
			var sk_size := 32.0
			var sk_gap := 6.0
			var sk_list := ally_skin_list_for_tab()
			var sk_n := sk_list.size()
			var sk_x0 := W * 0.5 - (sk_size * float(sk_n) + sk_gap * float(sk_n - 1)) * 0.5 + 40.0
			# 页签
			var tab_defs2 := [["ally", "我方"], ["enemy", "敌方"]]
			for ti in 2:
				var t_on: bool = ally_skin_tab == String(tab_defs2[ti][0])
				var tx0 := sk_x0 - 152.0 + float(ti) * 72.0
				rrect(Rect2(tx0, sk_y - 14.0, 66.0, 28.0),
						Color(1.0, 0.62, 0.77, 0.92) if t_on else Color(0.15, 0.20, 0.25, 0.9), 8)
				rrect_border(Rect2(tx0, sk_y - 14.0, 66.0, 28.0),
						Color("ffd0e2") if t_on else Color(1, 1, 1, 0.2), 2 if t_on else 1, 8)
				text(String(tab_defs2[ti][1]), Vector2(tx0, sk_y + 6.0), 13,
						Color("2a0a16") if t_on else Color("c8d6e2"),
						HORIZONTAL_ALIGNMENT_CENTER, 66.0)
			# 头像行
			for si in sk_n:
				var skey := String(sk_list[si])
				var srect := Rect2(sk_x0 + si * (sk_size + sk_gap), sk_y - sk_size * 0.5,
						sk_size, sk_size)
				rrect(srect, Color(0.10, 0.15, 0.20), 8)
				var sface: Texture2D = ally_faces.get(skey, null)
				if sface != null:
					draw_texture_rect(sface, srect, false)
				elif skey == ENEMY_SKIN_ZOMBOSS and boss_head_tex != null:
					var ir := float(boss_head_tex.get_width()) / float(boss_head_tex.get_height())
					var dw := sk_size
					var dh := sk_size
					if ir > 1.0:
						dh = sk_size / ir
					else:
						dw = sk_size * ir
					draw_texture_rect(boss_head_tex, Rect2(srect.position.x + (sk_size - dw) * 0.5,
							srect.position.y + (sk_size - dh) * 0.5, dw, dh), false)
				var is_on: bool = (skey == enemy_skin) if ally_skin_tab == "enemy" else (skey == ally_skin)
				if is_on:
					rrect_border(srect, Color("ff9ecb"), 3, 8)
					rrect(Rect2(srect.position.x + 13.0, srect.position.y + 15.0, 18.0, 15.0),
							Color(0.10, 0.05, 0.12, 0.88), 4)
					text("✓", Vector2(srect.position.x + 15.0, srect.position.y + 27.0), 12,
							Color("ffd6e8"))
				else:
					rrect_border(srect, Color(1, 1, 1, 0.20), 1, 8)
		else:
			text("开挂模式：阳光无限 · 种植无冷却", Vector2(0, H * 0.86 + 78.0), 14,
					Color(1, 0.55, 0.55), HORIZONTAL_ALIGNMENT_CENTER, W)
	elif mode == "win":
		if is_td():
			text("萝卜守住了！塔防通关！", Vector2(0, H * 0.34), 46, Color("7ed957"),
					HORIZONTAL_ALIGNMENT_CENTER, W)
		elif is_duel():
			text("营地大获全胜！%s被打爆了！" % enemy_boss_name(), Vector2(0, H * 0.34), 46,
					Color("7ed957"), HORIZONTAL_ALIGNMENT_CENTER, W)
		else:
			text("僵王博士被击败！" if level == 2 else ("夜晚的草坪也守住了！" if is_night() else "草坪守住了！"), Vector2(0, H * 0.34), 50, Color("7ed957"),
					HORIZONTAL_ALIGNMENT_CENTER, W)
		if is_td():
			var td_kills := int(td["kills"]) if td != null else 0
			text("用时 %.1f 秒 · 击杀 %d 只僵尸 · 第六关·塔防" % [game_time, td_kills],
					Vector2(0, H * 0.34 + 46.0), 18, Color("cddbe8"), HORIZONTAL_ALIGNMENT_CENTER, W)
		else:
			text("用时 %.1f 秒 · 击杀 %d 只僵尸" % [game_time, killed_total],
					Vector2(0, H * 0.34 + 46.0), 18, Color("cddbe8"), HORIZONTAL_ALIGNMENT_CENTER, W)
		draw_session_affection_line(H * 0.34 + 74.0)
		draw_button(Vector2(W * 0.5, H * 0.58), 200.0, 50.0, "再玩一次")
		draw_button(Vector2(W * 0.5, H * 0.58 + 64.0), 200.0, 44.0, "返回主页",
				Color("33404d"), Color("c8d6e2"))
	elif mode == "lose":
		if is_td():
			text("萝卜被吃掉了……", Vector2(0, H * 0.34), 46, Color("e74c3c"),
					HORIZONTAL_ALIGNMENT_CENTER, W)
		elif is_endless():
			var wave_n := int(endless["wave"]) if endless != null else 0
			text("无尽终结：你撑到了第 %d 波" % wave_n, Vector2(0, H * 0.34), 46,
					Color("e74c3c"), HORIZONTAL_ALIGNMENT_CENTER, W)
		else:
			text("僵尸吃掉了你的脑子", Vector2(0, H * 0.34), 50, Color("e74c3c"),
					HORIZONTAL_ALIGNMENT_CENTER, W)
		if is_td() and td != null:
			var mm3 := int(floor(game_time / 60.0))
			var ss3 := int(floor(fmod(game_time, 60.0)))
			text("坚持 %d:%02d · 守住到第 %d 波 · 击杀 %d 只" % [mm3, ss3,
					int(td["wave"]), int(td["kills"])],
					Vector2(0, H * 0.34 + 46.0), 18, Color("cddbe8"), HORIZONTAL_ALIGNMENT_CENTER, W)
		elif is_endless() and endless != null:
			var mm2 := int(floor(game_time / 60.0))
			var ss2 := int(floor(fmod(game_time, 60.0)))
			var best2: Dictionary = endless["best"]
			var bmm2 := int(floor(float(best2["time"]) / 60.0))
			var bss2 := int(floor(fmod(float(best2["time"]), 60.0)))
			text("存活 %d:%02d · 击杀 %d 只 · 最佳 %d:%02d" % [mm2, ss2, killed_total, bmm2, bss2],
					Vector2(0, H * 0.34 + 46.0), 18, Color("cddbe8"), HORIZONTAL_ALIGNMENT_CENTER, W)
		else:
			text("坚持了 %.1f 秒 · 击杀 %d 只" % [game_time, killed_total],
					Vector2(0, H * 0.34 + 46.0), 18, Color("cddbe8"), HORIZONTAL_ALIGNMENT_CENTER, W)
		draw_session_affection_line(H * 0.34 + 74.0)
		draw_button(Vector2(W * 0.5, H * 0.58), 200.0, 50.0, "重新开始")
		draw_button(Vector2(W * 0.5, H * 0.58 + 64.0), 200.0, 44.0, "返回主页",
				Color("33404d"), Color("c8d6e2"))


func draw_button(center: Vector2, bw: float, bh: float, label: String,
		bg: Color = Color("ffd93d"), fg: Color = Color("3a2a10"), fs: int = 20) -> void:
	rrect(Rect2(center.x - bw * 0.5, center.y - bh * 0.5, bw, bh), bg, 12)
	text(label, Vector2(center.x - bw * 0.5, center.y + float(fs) * 0.4), fs, fg,
			HORIZONTAL_ALIGNMENT_CENTER, bw)
