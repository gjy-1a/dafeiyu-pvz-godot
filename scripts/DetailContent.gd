extends RefCounted

## 通用礼物（全角色共享）
const UNIVERSAL_GIFT := {
	"id": "handwritten_note",
	"name": "手写便笺",
	"desc": "写着今日值班小事的折纸便笺",
	"icon": "✉",
}

## 四档好感奖励定义（取代原占位 gem/art/dress/orb）
const REWARD_TIERS := [
	{
		"id": "lv2_daily",
		"req_lv": 2,
		"req_pts": 80,
		"short": "日常装",
		"title": "日常装解锁",
		"desc": "解锁本角色「日常装」，可在换装中穿戴",
		"icon": "✿",
		"color": "79d0ff",
		"kind": "outfit",
		"target": "daily",
	},
	{
		"id": "lv4_formal",
		"req_lv": 4,
		"req_pts": 400,
		"short": "礼装",
		"title": "礼装解锁",
		"desc": "解锁本角色「礼装」，可在换装中穿戴",
		"icon": "✦",
		"color": "ff9ec4",
		"kind": "outfit",
		"target": "formal",
	},
	{
		"id": "lv6_frame",
		"req_lv": 6,
		"req_pts": 1100,
		"short": "相框",
		"title": "夜景相框",
		"desc": "解锁本角色专属夜景相框，可装饰已收集的纪念卡",
		"icon": "❖",
		"color": "9fb4ff",
		"kind": "frame",
		"target": "night_frame",
	},
	{
		"id": "lv9_note",
		"req_lv": 9,
		"req_pts": 3000,
		"short": "短笺",
		"title": "值班结束短笺",
		"desc": "解锁专属「值班结束」短笺与动态主页问候",
		"icon": "✉",
		"color": "c39bff",
		"kind": "note",
		"target": "shift_end_note",
	},
]

## 互动基础配置（遵循方案：+20 / +40(+25) / +30 / +50）
const INTERACTION_META := [
	{"id": "chat", "icon": "♥", "label": "和她聊天", "repeat_label": "再聊聊", "first_aff": 20},
	{"id": "present", "icon": "✦", "label": "赠送礼物", "repeat_label": "赠送礼物", "first_aff": 40, "repeat_aff": 25},
	{"id": "pat", "icon": "✋", "label": "轻抚她的头", "repeat_label": "再摸摸", "first_aff": 30},
	{"id": "view", "icon": "★", "label": "一起看风景", "repeat_label": "再去看看", "first_aff": 50},
]

## 各角色内容表（阶段 1 先完整配置 Kimi；后续阶段按同一结构扩展大肥鱼与其余六人）
const ROLES := {
	"kimi": {
		"name": "Kimi",
		"theme": {
			"bg_top": Color(0.08, 0.06, 0.19, 1.0),
			"bg_mid": Color(0.14, 0.10, 0.30, 1.0),
			"bg_bot": Color(0.07, 0.05, 0.15, 1.0),
			"accent": Color("b99aff"),
			"glow": Color(0.70, 0.56, 1.0, 0.28),
			"frame_outer": Color("9b7eff"),
			"frame_inner": Color("ffd8f0"),
			"frame_title": "月光窗棂相框",
		},
		"exclusive_gift": {
			"id": "old_ticket",
			"name": "旧车票",
			"desc": "边角微卷的旧车票，背面还留着空白",
			"icon": "🎫",
		},
		"gift_reactions": {
			"handwritten_note": [
				"你又用三折纸写便笺了。",
				"字很少，但我读得很慢。……我会夹在今晚的战报里。",
			],
			"old_ticket": [
				"这张车票的边角跟我那张很像。",
				"日期还看得清。既然给了我，我就先替你收在书页里了。",
			],
		},
		"pat_reactions": [
			"……手很暖。发饰别压歪了，不然耳机要滑下来。",
			"你每次都这么轻。……可以多停两秒，我不赶时间。",
			"头发乱了的话，等会儿换班前你得帮我理回去。",
		],
		## 3 个聊天话题（事件 ID 与台词解耦；第 1 条为方案指定的车票/页码话题）
		"chat_topics": [
			{
				"id": "kimi_topic_ticket",
				"opening": "这页要折个角吗？",
				"options": [
					{
						"id": "ticket",
						"label": "用我的车票夹着吧",
						"reply": [
							"好。日期朝外，免得下回找不到这一天。",
						],
						"revisit": "这张票，还要拿去坐车吗？",
					},
					{
						"id": "page",
						"label": "我记得页码",
						"reply": [
							"那我就不写了。下次找你。",
						],
						"revisit": "现在可以考你了吗？昨天那一页。",
					},
				],
			},
			{
				"id": "kimi_topic_catbowl",
				"opening": "战报边角画着一只小猫碗，是你补的吗？",
				"options": [
					{
						"id": "cat_keep",
						"label": "顺手添的，给小猫留口饭",
						"reply": [
							"难怪尾巴拖了三页才停。……那我也给它留一格空白。",
						],
						"revisit": "那只小猫碗还在页边，今天要添点别的吗？",
					},
					{
						"id": "cat_erase",
						"label": "是不是太乱了，我擦掉吧",
						"reply": [
							"不用擦。正经记录里夹一点私心，翻起来才不会犯困。",
						],
						"revisit": "还好昨天没擦掉，我刚翻档案一下就找到那页了。",
					},
				],
			},
			{
				"id": "kimi_topic_nightwatch",
				"opening": "夜岗还剩半小时，你想早点收工，还是再听一会儿风？",
				"options": [
					{
						"id": "watch_wind",
						"label": "再听一会儿风",
						"reply": [
							"嗯。我把耳机摘掉一边，这样风声和你说话都不会漏。",
						],
						"revisit": "昨晚的风声很轻，今天我也把左边耳机留空着。",
					},
					{
						"id": "watch_porridge",
						"label": "早点收工，去喝热粥",
						"reply": [
							"好。不过葱花还是另放。……你记住这件事，比战报还快。",
						],
						"revisit": "伙房今晚也留了灯，你要一起去看看锅盖底下吗？",
					},
				],
			},
		],
		## 双结局风景：月光下的窗台（完全遵循方案第 4 节 Kimi 验收样例）
		"scenic": {
			"id": "kimi_moon_window",
			"title": "月光下的窗台",
			"choice_hint": "请先为今晚的月亮选一个名字",
			"intro_by_memory": {
				"ticket": "票背面还空着。",
				"page": "今晚的页码，我替你记。",
				"default": "今天这页还没写。",
			},
			"question": "这一轮月亮，叫什么好？",
			"choices": [
				{
					"id": "last_train",
					"label": "末班车",
					"card_title": "《末班车》",
					"reply": "那就再坐一站。下一站，我叫你。",
					"card_body": "窗台的月光落在一张旧车票背面。Kimi 把今晚的月亮记作了《末班车》，说下一站再叫你。",
					"revisit": "昨天那轮月亮，我把它写成《末班车》了。",
				},
				{
					"id": "unturned_night",
					"label": "不翻页的夜晚",
					"card_title": "《不翻页的夜晚》",
					"reply": "好。我把手压在这儿，风就翻不动了。",
					"card_body": "夜风吹过窗棂，书页却停在原地。Kimi 轻轻按住页角，把今晚留成了《不翻页的夜晚》。",
					"revisit": "昨天那轮月亮，我把它写成《不翻页的夜晚》了。",
				},
			],
		},
		## Lv.9 满级「值班结束」短笺（40-70字，引用已发生互动，无记录时走通用版）
		"shift_end_note": {
			"title": "值班结束短笺 · Kimi",
			"by_memory": {
				"ticket": "今天交班时，他们问这张车票归在哪一天。我翻了半天，最后把它夹到了明天。你来的时候，我们再往后挪一页。",
				"page": "今天交班前我把整本战报合上了，没折角，也没夹书签。因为我知道，只要问起那一页的页码，你一定还记得。",
			},
			"default": "今天交班时，窗外的月光刚好落到桌角。我把原本要十分钟读完的记录放慢了一点，留了最后半页空白——等你下次来一起写完。",
		},
		## Lv.9 动态主页问候（可通过设置开关）
		"lv9_greetings": [
			["我在。今天的页码，已经替你留好了。", "不急，想聊什么、或者只是坐一会儿，都可以。"],
			["交班刚结束，月光正好落到窗台上。", "你来得刚刚好，我把耳机摘掉一边了。"],
		],
		## 三个外观槽（含清晰底图构图与按「角色×外观」独立标定的归一化头部热区椭圆）
		## head_norm: [cx, cy, rx, ry] 相对于所绘制角色贴图矩形的归一化坐标
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 月下观星",
				"short": "原画",
				"desc": "月光观测室窗畔的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"path": "res://assets/detail/bg_kimi_story.png",
				"thumb": "res://assets/detail/bg_kimi_story.png",
				"head_norm": [0.375, 0.165, 0.115, 0.115],
			},
			{
				"id": "daily",
				"name": "日常装 · 星月棱镜",
				"short": "日常装",
				"desc": "手持棱镜的 Q 版轻便日常装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "sprite",
				"path": "res://assets/cut/kimi.png",
				"thumb": "res://assets/cut/kimi.png",
				"cx": 430.0,
				"foot_y": 608.0,
				"height": 540.0,
				"head_norm": [0.475, 0.205, 0.175, 0.115],
			},
			{
				"id": "formal",
				"name": "礼装 · 紫夜星纱",
				"short": "礼装",
				"desc": "缀满星月花边的精细紫夜礼裙",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "sprite",
				"path": "res://assets/fine/kimi.png",
				"thumb": "res://assets/fine/kimi.png",
				"cx": 438.0,
				"foot_y": 620.0,
				"height": 592.0,
				"head_norm": [0.405, 0.095, 0.155, 0.085],
			},
		],
	},
}


static func has_role(role_id: String) -> bool:
	return ROLES.has(role_id)


static func get_role(role_id: String) -> Dictionary:
	return ROLES.get(role_id, {})


static func get_reward_tier(reward_id: String) -> Dictionary:
	for r in REWARD_TIERS:
		if String(r["id"]) == reward_id:
			return r
	return {}


static func get_outfit(role_id: String, outfit_id: String) -> Dictionary:
	var role := get_role(role_id)
	var list: Array = role.get("outfits", [])
	for o in list:
		if String(o["id"]) == outfit_id:
			return o
	return list[0] if not list.is_empty() else {}


static func get_topic(role_id: String, topic_id: String) -> Dictionary:
	var role := get_role(role_id)
	for t in role.get("chat_topics", []):
		if String(t["id"]) == topic_id:
			return t
	return {}


static func get_scenic_choice(role_id: String, ending_id: String) -> Dictionary:
	var sc: Dictionary = get_role(role_id).get("scenic", {})
	for c in sc.get("choices", []):
		if String(c["id"]) == ending_id:
			return c
	return {}


## 启动/自检内容一致性校验：检查 ID 唯一、选项落点、风景结局、外观热区与资源存在
static func validate_role(role_id: String) -> Array:
	var errs: Array = []
	if not ROLES.has(role_id):
		errs.append("missing role: " + role_id)
		return errs
	var r: Dictionary = ROLES[role_id]
	var topics: Array = r.get("chat_topics", [])
	if topics.is_empty():
		errs.append(role_id + ": no chat_topics")
	var seen_t := {}
	for t in topics:
		var tid := String(t.get("id", ""))
		if tid == "" or seen_t.has(tid):
			errs.append(role_id + ": duplicate/empty topic id " + tid)
		seen_t[tid] = true
		if String(t.get("opening", "")).strip_edges() == "":
			errs.append(role_id + ": empty opening in " + tid)
		var opts: Array = t.get("options", [])
		if opts.size() != 2:
			errs.append(role_id + ": topic " + tid + " must have 2 options")
		var seen_o := {}
		for o in opts:
			var oid := String(o.get("id", ""))
			if oid == "" or seen_o.has(oid):
				errs.append(role_id + ": duplicate/empty option id " + oid)
			seen_o[oid] = true
			if (o.get("reply", []) as Array).is_empty():
				errs.append(role_id + ": empty reply in " + tid + "/" + oid)
			if String(o.get("revisit", "")).strip_edges() == "":
				errs.append(role_id + ": empty revisit in " + tid + "/" + oid)
	var sc: Dictionary = r.get("scenic", {})
	var choices: Array = sc.get("choices", [])
	if choices.size() != 2:
		errs.append(role_id + ": scenic must have 2 choices")
	var seen_c := {}
	for c in choices:
		var cid := String(c.get("id", ""))
		if cid == "" or seen_c.has(cid):
			errs.append(role_id + ": duplicate scenic choice " + cid)
		seen_c[cid] = true
		for req_k in ["label", "card_title", "reply", "card_body", "revisit"]:
			if String(c.get(req_k, "")).strip_edges() == "":
				errs.append(role_id + ": scenic missing " + req_k + " in " + cid)
	var outfits: Array = r.get("outfits", [])
	if outfits.size() != 3:
		errs.append(role_id + ": must have 3 outfits")
	var seen_out := {}
	for o in outfits:
		var oid2 := String(o.get("id", ""))
		if oid2 == "" or seen_out.has(oid2):
			errs.append(role_id + ": duplicate outfit id " + oid2)
		seen_out[oid2] = true
		var pth := String(o.get("path", ""))
		if pth == "" or not ResourceLoader.exists(pth):
			errs.append(role_id + ": missing outfit asset " + pth)
		var hn: Array = o.get("head_norm", [])
		if hn.size() != 4 or float(hn[2]) <= 0.0 or float(hn[3]) <= 0.0:
			errs.append(role_id + ": invalid head_norm in " + oid2)
	return errs
