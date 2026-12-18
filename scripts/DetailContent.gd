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

## 各角色内容表（每角色统一结构，内容与逻辑解耦）
const ROLES := {
	"deepseek": {
		"name": "大肥鱼",
		"theme": {
			"backdrop_style": "sunny_meadow",
			"bg_top": Color(0.08, 0.14, 0.30, 1.0),
			"bg_mid": Color(0.14, 0.24, 0.44, 1.0),
			"bg_bot": Color(0.07, 0.12, 0.24, 1.0),
			"accent": Color("79d0ff"),
			"glow": Color(0.48, 0.82, 1.0, 0.28),
			"frame_outer": Color("68c6ff"),
			"frame_inner": Color("ffe9a8"),
			"frame_title": "晴空泡泡相框",
		},
		"exclusive_gift": {
			"id": "glass_bottle",
			"name": "玻璃小瓶",
			"desc": "透明圆润的玻璃小瓶，正好能装进一团金色阳光",
			"icon": "🫙",
		},
		"gift_reactions": {
			"handwritten_note": [
				"咦，是指挥官亲手写的便笺！",
				"我把它夹进「今天站哪」那本小本子里，绝对不会弄丢的！",
			],
			"glass_bottle": [
				"好亮的玻璃小瓶……连阳光照进去都会弯一下！",
				"指挥官，明天早上第一颗金色泡泡，我先存进这个瓶子里留给你！",
			],
		},
		"pat_reactions": [
			"嘿嘿……指挥官的手暖暖的，小鱼鳍都要跟着翘起来啦。",
			"诶，再多摸一下也没关系！我刚刚算阵型算得脑袋有点发晕……",
			"唔……头发揉乱的话，泡泡也会跟着飘歪的啦。不过是指挥官的话可以哦。",
		],
		"chat_topics": [
			{
				"id": "deepseek_topic_bubble",
				"opening": "泡泡只装得下一样东西了。",
				"options": [
					{
						"id": "sunlight",
						"label": "装阳光",
						"reply": [
							"那明天要是下雨，我就把它戳开。",
						],
						"revisit": "指挥官，昨天装进泡泡的那团阳光，现在还亮着呢！",
					},
					{
						"id": "shadow",
						"label": "装我们的影子",
						"reply": [
							"指挥官，靠近一点。你的袖子还在外边呢。",
						],
						"revisit": "我刚才又照着阳光看了看，我们的影子在泡泡里靠得好近。",
					},
				],
			},
			{
				"id": "deepseek_topic_notebook",
				"opening": "小本子第四版画好了，指挥官要先看第一排还是第二排？",
				"options": [
					{
						"id": "row_front",
						"label": "先看第一排泡泡位",
						"reply": [
							"就知道你会先看这里！这次我特意把阳光口让出来了，绝对不挡路。",
						],
						"revisit": "第一排的格线我又描深了一遍，下次开局可以直接照着放哦。",
					},
					{
						"id": "row_back",
						"label": "先看第二排防御塔",
						"reply": [
							"嗯嗯！你上次说左边稳一点，我就把高输出全画在你顺手的位置啦。",
						],
						"revisit": "指挥官，本子里的第二排我还留了两格空白，等你来定。",
					},
				],
			},
			{
				"id": "deepseek_topic_sunset",
				"opening": "刚才那片橘子色的晚霞，要不要也收集一点带回房间？",
				"options": [
					{
						"id": "sunset_keep",
						"label": "收集两团，一人一团",
						"reply": [
							"好呀！我那团放在窗台，你那团就放在每天回来一眼能看见的地方。",
						],
						"revisit": "那团橘子色的晚霞我放在架子最前面了，晚上会发光呢。",
					},
					{
						"id": "sunset_watch",
						"label": "不用装，我们坐着看完吧",
						"reply": [
							"……嗯！不装进泡泡里，好像反而记得更清楚一点。那我坐你旁边。",
						],
						"revisit": "昨天的晚霞好长呀，今天收工早的话，我们还去栅栏边坐着吧？",
					},
				],
			},
		],
		"scenic": {
			"id": "deepseek_sun_lawn",
			"title": "晒太阳的草坪",
			"choice_hint": "请先选出想和她一起留下的草坪记忆",
			"intro_by_memory": {
				"sunlight": "昨天装了阳光的泡泡，正浮在草尖上轻轻晃。",
				"shadow": "草坪上的影子被风吹得很长，正好连在一起。",
				"default": "战斗结束后的草坪静悄悄的，阳光晒得人发困。",
			},
			"question": "指挥官，今天的草坪这么安静，我们把这一刻叫什么好？",
			"choices": [
				{
					"id": "golden_nap",
					"label": "金色午后",
					"card_title": "《金色午后》",
					"reply": "嘿嘿，那就说好了！以后每次赢完仗，都要来补一个金色午后。",
					"card_body": "阳光铺满没有僵尸的草坪，彩色泡泡缓缓升起。大肥鱼靠在栅栏旁，把这一刻记作了《金色午后》。",
					"revisit": "昨天我们在草坪上留的《金色午后》，我画进小本子封底啦！",
				},
				{
					"id": "two_shadows",
					"label": "并排的影子",
					"card_title": "《并排的影子》",
					"reply": "嗯！不管草坪上风有多大，只要回头看见两个影子在一起，我就不怕啦。",
					"card_body": "微风拂过草叶，两道影子并排落在阳光里。大肥鱼轻轻拉住你的袖角，把这一天留成了《并排的影子》。",
					"revisit": "指挥官，昨天那张《并排的影子》，今天阳光出来时我又看了一遍。",
				},
			],
		},
		"shift_end_note": {
			"title": "值班结束短笺 · 大肥鱼",
			"by_memory": {
				"sunlight": "今天收队的时候有点起风，我把装满阳光的泡泡系在营地灯柱上了。明天不管是晴天还是下雨，只要指挥官推开门，第一眼就能看见亮晶晶的光。",
				"shadow": "我把小本子最后一页折了起来，上面画着两个并排站在草坪上的小人。指挥官，以后也不用一个人扛着啦，我一直都在你旁边。",
			},
			"default": "今天的阳光我分你一半，剩下的存进玻璃小瓶里留到明天。谢谢指挥官每次都会回到草坪上找我——明天也要一起晒太阳哦。",
		},
		"lv9_greetings": [
			["指挥官，今天的阳光我先替你攒了一半！", "不用着急出发，先在草坪上歇一会儿再说吧。"],
			["嘿嘿，我就知道你今天也会回来。", "泡泡已经吹好啦，随时听你安排！"],
		],
		"scenic_fallback_outfit": "formal",
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 晴空泡泡",
				"short": "原画",
				"desc": "阳光与泡泡环绕的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"has_baked_ui": true,
				"path": "res://assets/detail/bg_deepseek.png",
				"thumb": "res://assets/detail/bg_deepseek.png",
				"head_norm": [0.410, 0.215, 0.115, 0.120],
			},
			{
				"id": "daily",
				"name": "日常装 · 蓝鲸女仆",
				"short": "日常装",
				"desc": "捧着鲸纹茶杯的蓝鲸女仆装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/deepseek_daily.jpg",
				"thumb": "res://assets/costume/deepseek_daily.jpg",
				"head_norm": [0.42, 0.27, 0.13, 0.20],
			},
			{
				"id": "formal",
				"name": "礼装 · 碧波星纱",
				"short": "礼装",
				"desc": "水波光晕流转的碧波星纱礼裙",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/deepseek_formal.jpg",
				"thumb": "res://assets/costume/deepseek_formal.jpg",
				"head_norm": [0.43, 0.28, 0.13, 0.20],
			},
		],
	},
	"kimi": {
		"name": "Kimi",
		"theme": {
			"backdrop_style": "moon_window",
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
				"desc": "戴着耳麦、披软针织外套的星月日常装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/kimi_daily.jpg",
				"thumb": "res://assets/costume/kimi_daily.jpg",
				"head_norm": [0.41, 0.27, 0.13, 0.22],
			},
			{
				"id": "formal",
				"name": "礼装 · 紫夜星纱",
				"short": "礼装",
				"desc": "缀满星月花边的紫夜礼裙",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/kimi_formal.jpg",
				"thumb": "res://assets/costume/kimi_formal.jpg",
				"head_norm": [0.44, 0.28, 0.12, 0.22],
			},
		],
	},
	"chatgpt": {
		"name": "ChatGPT",
		"theme": {
			"backdrop_style": "warm_lamp",
			"bg_top": Color(0.11, 0.08, 0.22, 1.0),
			"bg_mid": Color(0.18, 0.13, 0.32, 1.0),
			"bg_bot": Color(0.08, 0.06, 0.16, 1.0),
			"accent": Color("d8b4ff"),
			"glow": Color(0.95, 0.80, 0.62, 0.26),
			"frame_outer": Color("c7a4ff"),
			"frame_inner": Color("ffe7c2"),
			"frame_title": "黄线暖灯相框",
		},
		"exclusive_gift": {
			"id": "soft_cushion",
			"name": "软靠垫",
			"desc": "靠上去就能松口气的米白色软靠垫，适合前排轮休",
			"icon": "🛋",
		},
		"gift_reactions": {
			"handwritten_note": [
				"上面还画了换岗时间表？……真不像随手写的。",
				"我会收好。下回轮到我守前排时，就照这张便笺的节奏来。",
			],
			"soft_cushion": [
				"好软……靠上去瞬间不想把盾牌举起来了。",
				"谢谢你。那今天值完班，我在黄线后面多靠五分钟，你别催我哦。",
			],
		},
		"pat_reactions": [
			"……嗯？角有点凉，小心别蹭到手。不过这样摸头发很舒服。",
			"平时都是我站在前面挡着，被你这样顺手安抚一下，感觉还挺新鲜的。",
			"好啦，别一直停在头顶——再揉下去，等会儿我可要靠着你偷懒了。",
		],
		"chat_topics": [
			{
				"id": "chatgpt_topic_lamp",
				"opening": "今天换岗，灯交给谁？",
				"options": [
					{
						"id": "give_me",
						"label": "交给我",
						"reply": [
							"好。那我先把胳膊从盾牌里拿出来。",
						],
						"revisit": "昨天那盏灯你提得挺稳的，今天换我帮你照着脚下吧。",
					},
					{
						"id": "hang_between",
						"label": "挂在我们中间",
						"reply": [
							"往你那边挪一点。这样我也看得见你。",
						],
						"revisit": "灯还挂在中间的老地方，影子刚好一半归你，一半归我。",
					},
				],
			},
			{
				"id": "chatgpt_topic_chalk",
				"opening": "盾壳边角那行粉笔字有点淡了，要补写一句新的吗？",
				"options": [
					{
						"id": "chalk_keep",
						"label": "照旧写「请站黄线后」",
						"reply": [
							"嗯，这条规矩不能省。不过线后半步的位置，一直留给你。",
						],
						"revisit": "我刚把黄线重新描清楚了，你站过来的时候肯定看得见。",
					},
					{
						"id": "chalk_new",
						"label": "改写「今晚早点换班」",
						"reply": [
							"……噗。好，那我写小一点，免得后面的队友看见都想提前收工。",
						],
						"revisit": "昨晚那句新粉笔字还真灵，今天前排安静了不少。",
					},
				],
			},
			{
				"id": "chatgpt_topic_post",
				"opening": "前排邮局的信箱刚清空，你猜我留了哪一封没寄出去？",
				"options": [
					{
						"id": "post_me",
						"label": "写给我的那一封？",
						"reply": [
							"被你猜中了。因为你就在眼前，没必要再绕邮局一圈嘛。",
						],
						"revisit": "那封没寄出去的信我还压在靠垫底下，你想听的话随时念给你。",
					},
					{
						"id": "post_tomorrow",
						"label": "写给明天的值班记录？",
						"reply": [
							"答对一半。写的是明天的值班表，末尾顺手多添了一句「记得带热茶」。",
						],
						"revisit": "今天的茶我提前沏好了，就放在黄线旁边的小桌上。",
					},
				],
			},
		],
		"scenic": {
			"id": "chatgpt_yellow_lamp",
			"title": "黄线旁的小灯",
			"choice_hint": "请先为黄线旁的小灯选一个留念标题",
			"intro_by_memory": {
				"give_me": "你提过的那盏小灯，正稳稳照着黄线内侧。",
				"hang_between": "小灯挂在我们中间，暖黄的光把盾牌边角都照软了。",
				"default": "夜色降下来，黄线旁的小灯亮起一圈安静的暖光。",
			},
			"question": "这盏陪我们换岗的小灯，今晚记成什么名字好？",
			"choices": [
				{
					"id": "frontline_warmth",
					"label": "前排暖灯",
					"card_title": "《前排暖灯》",
					"reply": "很好听。有这盏灯在，前面再黑我也不会退半步。",
					"card_body": "黄线旁的小灯在夜风里微微晃动。ChatGPT 卸下盾牌，把这一晚记成了《前排暖灯》。",
					"revisit": "昨天写下的《前排暖灯》，我擦亮灯罩时又想起来了。",
				},
				{
					"id": "half_step_away",
					"label": "半步之遥",
					"card_title": "《半步之遥》",
					"reply": "嗯，黄线归防线，线后这半步归我们俩。",
					"card_body": "暖光把两人的位置刚好圈在一起。ChatGPT 往你这边挪近了半步，把今晚留成了《半步之遥》。",
					"revisit": "昨天那张《半步之遥》，我一直夹在前排值班簿里。",
				},
			],
		},
		"shift_end_note": {
			"title": "值班结束短笺 · ChatGPT",
			"by_memory": {
				"give_me": "今天把灯交给你之后，我难得空出两只手认真看了看营地的夜色。原来有人替我提着灯，前排也没那么冷。明天换班前，我也把靠垫留给你。",
				"hang_between": "小灯还挂在我们中间的位置，高度刚好照见两个人的影子。谢谢你没有让我一个人守在黄线前——明天也一起换岗吧。",
			},
			"default": "今天的前排风很轻，盾壳上连一道新划痕都没有。我把小灯调暗了一格，留着照你回营地的路。明天见，指挥官。",
		},
		"lv9_greetings": [
			["有什么需要我先替你挡住的吗？没有的话，就在黄线旁坐一会儿吧。", "小灯刚点亮，靠垫也给你留好了。"],
			["换岗时间到了——不过今天不急，你先歇口气。", "这句话可不是客套哦。"],
		],
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 晶辉圣殿",
				"short": "原画",
				"desc": "紫晶殿堂与星灯映照下的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"path": "res://assets/detail/bg_chatgpt_story.png",
				"thumb": "res://assets/detail/bg_chatgpt_story.png",
				"head_norm": [0.395, 0.175, 0.110, 0.115],
			},
			{
				"id": "daily",
				"name": "日常装 · 素白龙翼",
				"short": "日常装",
				"desc": "白色连帽斗篷与针织衫的轻盈日常装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/chatgpt_daily.jpg",
				"thumb": "res://assets/costume/chatgpt_daily.jpg",
				"head_norm": [0.38, 0.27, 0.13, 0.20],
			},
			{
				"id": "formal",
				"name": "礼装 · 银羽紫纱",
				"short": "礼装",
				"desc": "银丝缀紫羽的水晶羽翼礼裙",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/chatgpt_formal.jpg",
				"thumb": "res://assets/costume/chatgpt_formal.jpg",
				"head_norm": [0.39, 0.27, 0.14, 0.21],
			},
		],
	},
	"claude": {
		"name": "Claude",
		"theme": {
			"backdrop_style": "breeze_bench",
			"bg_top": Color(0.16, 0.10, 0.12, 1.0),
			"bg_mid": Color(0.24, 0.15, 0.16, 1.0),
			"bg_bot": Color(0.10, 0.07, 0.10, 1.0),
			"accent": Color("ffad78"),
			"glow": Color(1.0, 0.72, 0.48, 0.26),
			"frame_outer": Color("ff9e66"),
			"frame_inner": Color("fff0d6"),
			"frame_title": "秋枫长椅相框",
		},
		"exclusive_gift": {
			"id": "small_xylophone",
			"name": "小木琴",
			"desc": "音色温润的便携小木琴，轻轻一敲就能定下节拍",
			"icon": "🎵",
		},
		"gift_reactions": {
			"handwritten_note": [
				"字迹比上次工整了许多……我先按时间顺序归档。",
				"放心，不会只听结论的——你写的每一行过程我都会细看。",
			],
			"small_xylophone": [
				"叮——音准比长椅那块松木板准多了。",
				"谢谢你。那我先试着敲一段慢半拍的调子，指挥官帮我听听看？",
			],
		},
		"pat_reactions": [
			"……嗯。你手落下来的时候，节奏比平时慢了半拍，倒是很舒服。",
			"发饰别碰松了——这朵金盏花我早上别了两遍才对称。",
			"如果这是给我的「整理辛苦奖」，那我就先不讲长篇总结，安静享受三秒。",
		],
		"chat_topics": [
			{
				"id": "claude_topic_bench",
				"opening": "这把椅子还响。你坐一下试试？",
				"options": [
					{
						"id": "fix_it",
						"label": "我来修",
						"reply": [
							"等一下。你刚才坐出来的那个音，很准。",
						],
						"revisit": "椅子我没舍得完全拧死，还留着你昨天坐出来的那个音呢。",
					},
					{
						"id": "just_listen",
						"label": "就这样听听",
						"reply": [
							"那我坐另一头。你起拍。",
						],
						"revisit": "长椅今天也响了一声，我数着拍子等你来接下一句。",
					},
				],
			},
			{
				"id": "claude_topic_watch",
				"opening": "送修回来的那块旧表还是慢了三分钟，要重新校准吗？",
				"options": [
					{
						"id": "watch_keep",
						"label": "留着慢三分钟挺好",
						"reply": [
							"我就猜你会这么说。这样每次散步结束，我们都能多赚三分钟。",
						],
						"revisit": "表还是比营地钟慢三分钟，正好够我们把话说完。",
					},
					{
						"id": "watch_sync",
						"label": "我帮你拨准吧",
						"reply": [
							"好，那按你的时间来。……不过讲故事时我还是想慢一点。",
						],
						"revisit": "拨准之后走得很稳，但和你坐长椅时总觉得过得太快。",
					},
				],
			},
			{
				"id": "claude_topic_summary",
				"opening": "今天的记录写了三页，你想先听十个字的结论，还是慢慢听过程？",
				"options": [
					{
						"id": "listen_process",
						"label": "慢慢听过程",
						"reply": [
							"那你坐好别打瞌睡。我挑最有意思的那几段讲给你听。",
						],
						"revisit": "昨晚没讲完的下半页过程，我折了张书签等你回来继续。",
					},
					{
						"id": "listen_conclusion",
						"label": "先听结论吧",
						"reply": [
							"结论只有一句：今天配合得很好，比昨天更默契了。……过程以后补。",
						],
						"revisit": "今天也有一句短结论：看见你来，比翻完十页笔记都开心。",
					},
				],
			},
		],
		"scenic": {
			"id": "claude_windy_bench",
			"title": "有风的长椅",
			"choice_hint": "请先为有风的长椅选一段纪念标题",
			"intro_by_memory": {
				"fix_it": "风吹过长椅，木条轻轻响了一声，还是昨天那个很准的音。",
				"just_listen": "长椅另一头空着，风声像替我们数好了前奏。",
				"default": "微风掠过长椅和书页，窗外飘来一点安静的凉意。",
			},
			"question": "风声和木椅刚好合上了拍子，给这首小曲起个名字吧？",
			"choices": [
				{
					"id": "slow_beat_song",
					"label": "慢半拍的歌",
					"card_title": "《慢半拍的歌》",
					"reply": "嗯，慢半拍才不容易错过风声。下次还由你起拍。",
					"card_body": "风穿过长椅扶手，书页轻响。Claude 轻点节拍，把这一段安静时光记成了《慢半拍的歌》。",
					"revisit": "昨天那首《慢半拍的歌》，我用小木琴试着敲了一遍。",
				},
				{
					"id": "three_extra_mins",
					"label": "多出的三分钟",
					"card_title": "《多出的三分钟》",
					"reply": "好。这三分钟不写进战报，只留在这把长椅上。",
					"card_body": "旧表慢了三分钟，长椅上的风也停了下来。Claude 合上书本，把今晚留作了《多出的三分钟》。",
					"revisit": "昨天留下的《多出的三分钟》，今天我也想再借一次。",
				},
			],
		},
		"shift_end_note": {
			"title": "值班结束短笺 · Claude",
			"by_memory": {
				"fix_it": "我把长椅松动的那颗钉子留了一点空隙，没有拧死。今天收工路过时轻轻一按，还是你昨天坐出来的那个音。下回再来，一起把整段旋律补完吧。",
				"just_listen": "今天的记录原本写了四页，最后我划掉了三页半，只留下一句：风起的时候，长椅另一头有人一起听拍子，过程再长也不觉得累。",
			},
			"default": "交班记录已整理完毕，结论很简单：今天很稳妥，过程也很让人安心。长椅那头我还留着空位，有空就过来坐三分钟吧。",
		},
		"lv9_greetings": [
			["上次的记录都整理好了——不过今天不急着汇报，先坐下吹吹风吧。", "这次我保证讲短一点。"],
			["表刚好慢了三分钟，算下来你一点也没迟到。", "想听结论，还是听我慢慢说？"],
		],
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 暖阁书窗",
				"short": "原画",
				"desc": "冬雪书窗前手捧典籍的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"path": "res://assets/detail/bg_claude_story.png",
				"thumb": "res://assets/detail/bg_claude_story.png",
				"head_norm": [0.395, 0.165, 0.115, 0.120],
			},
			{
				"id": "daily",
				"name": "日常装 · 琥珀书童",
				"short": "日常装",
				"desc": "翻阅金花典籍的米褐洋装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/claude_daily.jpg",
				"thumb": "res://assets/costume/claude_daily.jpg",
				"head_norm": [0.40, 0.25, 0.12, 0.20],
			},
			{
				"id": "formal",
				"name": "礼装 · 金盏长裙",
				"short": "礼装",
				"desc": "暖橘薄纱与金花裙摆的秋日礼裙",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/claude_formal.jpg",
				"thumb": "res://assets/costume/claude_formal.jpg",
				"head_norm": [0.40, 0.25, 0.12, 0.20],
			},
		],
	},
	"gemini": {
		"name": "Gemini",
		"theme": {
			"backdrop_style": "cloud_roof",
			"bg_top": Color(0.10, 0.07, 0.24, 1.0),
			"bg_mid": Color(0.18, 0.11, 0.36, 1.0),
			"bg_bot": Color(0.08, 0.05, 0.18, 1.0),
			"accent": Color("d69eff"),
			"glow": Color(0.84, 0.56, 1.0, 0.28),
			"frame_outer": Color("b87aff"),
			"frame_inner": Color("ffe28a"),
			"frame_title": "星云屋顶相框",
		},
		"exclusive_gift": {
			"id": "twin_cookie",
			"name": "双拼饼干",
			"desc": "香草与可可拼成一整块的星星饼干，刚好掰成两半",
			"icon": "🍪",
		},
		"gift_reactions": {
			"handwritten_note": [
				"哇，指挥官居然把新玩法点子写成便笺送我！",
				"三、二、一——采纳！下一局咱们就按这个试试，翻车了我兜底！",
			],
			"twin_cookie": [
				"是我最喜欢的双拼饼干！咔嚓——给你一半，我吃一半！",
				"刚才还在想看云时少点零食呢，指挥官果然和我同频啦！",
			],
		},
		"pat_reactions": [
			"诶嘿嘿！猫耳朵都竖起来啦——指挥官是不是特意挑软的地方摸的？",
			"哇，好舒服！尾巴差点甩到星图仪上，你快帮我按住一下！",
			"再摸两下我就真的要开演唱会啦，三、二、一……算了，先多蹭一会儿！",
		],
		"chat_topics": [
			{
				"id": "gemini_topic_cloud",
				"opening": "快看，那朵云像什么？",
				"options": [
					{
						"id": "half_cookie",
						"label": "半块饼",
						"reply": [
							"我就知道。给，另外半块在我兜里。",
						],
						"revisit": "昨天分掉的那块云朵饼干超好吃，今天兜里又备了新的哦！",
					},
					{
						"id": "whale",
						"label": "一条鲸鱼",
						"reply": [
							"等一下，我跑到你那边看看。……真的有尾巴！",
						],
						"revisit": "指挥官，我今天又去屋顶找那条云鲸鱼了，它好像游到东边去啦！",
					},
				],
			},
			{
				"id": "gemini_topic_countdown",
				"opening": "我准备了个新开场手势，倒数三二一的时候你接哪一句？",
				"options": [
					{
						"id": "count_go",
						"label": "接「零，出发！」",
						"reply": [
							"太默契啦！全场节拍一下就立住了，下回实战咱也这么开场！",
						],
						"revisit": "三、二、一——刚才差点又顺口喊出发了，还好先等你来了！",
					},
					{
						"id": "count_encore",
						"label": "接「再来一遍！」",
						"reply": [
							"哈哈哈，翻车也没关系——再来一遍嘛，反正你在旁边看着呢！",
						],
						"revisit": "昨天说好的再来一遍，我今天又悄悄练了三遍，绝不卡拍！",
					},
				],
			},
			{
				"id": "gemini_topic_star",
				"opening": "天黑以后屋顶最亮的是第二颗星，你猜我给它标了什么坐标？",
				"options": [
					{
						"id": "star_us",
						"label": "标了我们俩的缩写",
						"reply": [
							"Bingo！不愧是指挥官，连我偷偷加的星标都被你看穿啦。",
						],
						"revisit": "今晚第二颗星也亮得很准时，我们的星标还在老位置闪着呢！",
					},
					{
						"id": "star_stage",
						"label": "标了下一场演出的舞台",
						"reply": [
							"没错！云底下的节目永不散场，第一排 VIP 永远留给你！",
						],
						"revisit": "屋顶小舞台已经扫干净啦，今晚随时可以开演哦！",
					},
				],
			},
		],
		"scenic": {
			"id": "gemini_cloud_roof",
			"title": "屋顶看云",
			"choice_hint": "请先为今天的屋顶云景挑一个名字",
			"intro_by_memory": {
				"half_cookie": "云边被夕阳烤得金黄，真的像刚掰开的半块饼干。",
				"whale": "高空浮过一长条云影，晃着尾巴慢慢游过屋顶。",
				"default": "屋顶的风把云吹成各种奇怪的形状，星光也悄悄露了头。",
			},
			"question": "指挥官，今天屋顶这片云彩节目，给它起个片名吧！",
			"choices": [
				{
					"id": "cloud_whale_show",
					"label": "云端游鲸",
					"card_title": "《云端游鲸》",
					"reply": "超酷！三、二、一，记进星图册——以后每次上屋顶都要重播！",
					"card_body": "星光与浮云在屋顶交汇，仿佛一条闪亮的鲸鱼游过天际。Gemini 欢呼着把这一刻命名为《云端游鲸》。",
					"revisit": "昨天拍下来的《云端游鲸》，我画成简笔画贴在望远镜边啦！",
				},
				{
					"id": "star_cookie_time",
					"label": "星光饼干时间",
					"card_title": "《星光饼干时间》",
					"reply": "嘿嘿，这个名字一听就甜甜的！明天也要分你一半哦！",
					"card_body": "晚风吹过屋顶，双拼饼干的甜香混着星光。Gemini 晃着尾巴，把今晚记成了《星光饼干时间》。",
					"revisit": "指挥官，昨天的《星光饼干时间》意犹未尽，今天还上屋顶吗？",
				},
			],
		},
		"shift_end_note": {
			"title": "值班结束短笺 · Gemini",
			"by_memory": {
				"half_cookie": "值班结束！我把剩下那半块双拼饼干用星纸包好放在屋顶栏杆上了。不管今天有没有翻车，只要明天还能一起看云、数三二一，就全都是满分演出！",
				"whale": "收工前我又跑上屋顶看了一眼，那条云鲸鱼已经游进星海里啦。谢谢你陪我一起看这些奇奇怪怪的形状——下个节目，咱们继续双人合拍！",
			},
			"default": "三、二、一——今天的值班顺利落幕！谢谢指挥官一直站在我旁边看完全场。明天不管想试什么新玩法，我随时在线，咱们再来一次！",
		},
		"lv9_greetings": [
			["三、二、一！今天要不要试试新玩法？翻车也没关系，我兜底！", "屋顶的风刚好，双拼饼干也备好啦。"],
			["嘿嘿，我就站在旁边看着你呢！", "今天想先去屋顶看云，还是先来一局？"],
		],
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 星辉猫阁",
				"short": "原画",
				"desc": "星光穹顶下摇着紫尾的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"path": "res://assets/detail/bg_gemini_story.png",
				"thumb": "res://assets/detail/bg_gemini_story.png",
				"head_norm": [0.395, 0.185, 0.115, 0.115],
			},
			{
				"id": "daily",
				"name": "日常装 · 双星猫耳",
				"short": "日常装",
				"desc": "戴着耳机的星芒猫耳连帽日常装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/gemini_daily.jpg",
				"thumb": "res://assets/costume/gemini_daily.jpg",
				"head_norm": [0.36, 0.25, 0.12, 0.21],
			},
			{
				"id": "formal",
				"name": "礼装 · 幻星舞台",
				"short": "礼装",
				"desc": "舞台麦克风下的星芒猫耳演出礼装",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/gemini_formal.jpg",
				"thumb": "res://assets/costume/gemini_formal.jpg",
				"head_norm": [0.45, 0.26, 0.12, 0.21],
			},
		],
	},
	"grok": {
		"name": "Grok",
		"theme": {
			"backdrop_style": "hearth_glow",
			"bg_top": Color(0.18, 0.05, 0.08, 1.0),
			"bg_mid": Color(0.28, 0.09, 0.12, 1.0),
			"bg_bot": Color(0.11, 0.04, 0.06, 1.0),
			"accent": Color("ff7a7a"),
			"glow": Color(1.0, 0.42, 0.36, 0.28),
			"frame_outer": Color("ff6b6b"),
			"frame_inner": Color("ffd68a"),
			"frame_title": "余烬烤炉相框",
		},
		"exclusive_gift": {
			"id": "heat_tongs",
			"name": "隔热夹",
			"desc": "厚实耐烫的金属隔热夹，专门治某人徒手翻烤盘的坏习惯",
			"icon": "🔥",
		},
		"gift_reactions": {
			"handwritten_note": [
				"切，写这么正式干嘛，当给我下战书啊？",
				"……行吧，勉强收下。下次上场我替你多轰两排，扯平了。",
			],
			"heat_tongs": [
				"哈？你居然真买了副新隔热夹？……我手皮厚着呢，才没烫到。",
				"行行行，用就是了！下次烤出完美焦边，第一片分你。",
			],
		},
		"pat_reactions": [
			"喂！敢直接伸手摸我脑袋的，全营地也就你一个了……别把皇冠碰歪！",
			"哼，手法倒还行。……算了，看在你刚才没拆我台的份上，准你多停两秒。",
			"别顺着双马尾往下薅啊！……好啦，不凶你就是了。",
		],
		"chat_topics": [
			{
				"id": "grok_topic_oven",
				"opening": "猜猜这回烤焦了几片？",
				"options": [
					{
						"id": "two_slices",
						"label": "两片",
						"reply": [
							"错。一片。另一片我已经吃掉了。",
						],
						"revisit": "喂，昨天那片烤焦的我真消化完了，今天火力可控制得稳着呢。",
					},
					{
						"id": "check_hands",
						"label": "先把手给我看看",
						"reply": [
							"……夹子用上了。两只手都在，你数吧。",
						],
						"revisit": "别老盯着我手看啦，真没烫着——夹子我都挂在炉边最顺手的地方了。",
					},
				],
			},
			{
				"id": "grok_topic_sign",
				"opening": "门口那块被火燎黑的草坪木牌，要换新的还是我重新写一遍？",
				"options": [
					{
						"id": "grok_write",
						"label": "你来写，写霸气点",
						"reply": [
							"这还差不多！放心，这次离火苗远三步，字迹绝不熏黑。",
						],
						"revisit": "新木牌挂上去了，怎么样，是不是比原来那块精神多了？",
					},
					{
						"id": "grok_flip",
						"label": "直接翻面接着用",
						"reply": [
							"哈哈，省事又带点战损纪念味。……真合我胃口。",
						],
						"revisit": "翻面那块牌子看着越看越顺眼，背面还留着咱们赢那局的火痕呢。",
					},
				],
			},
			{
				"id": "grok_topic_fire",
				"opening": "今天怎么不回嘴？刚才我还以为你要吐槽我火力太猛呢。",
				"options": [
					{
						"id": "praise_fire",
						"label": "火力猛才靠谱",
						"reply": [
							"……咳。这种话冷不丁说出来，怪让人不好接的。下回继续罩你！",
						],
						"revisit": "别忘了你昨天夸我火力靠谱的话，今天有硬骨头还叫我上！",
					},
					{
						"id": "save_breath",
						"label": "省点力气等你请吃夜宵",
						"reply": [
							"行啊，胆子越来越大了！等着，烤炉余温还在，马上给你整份不糊的。",
						],
						"revisit": "夜宵炉子我已经预热好了，今天绝对零翻车。",
					},
				],
			},
		],
		"scenic": {
			"id": "grok_cool_oven",
			"title": "熄火后的烤炉",
			"choice_hint": "请先为熄火后的烤炉留下一句纪念标题",
			"intro_by_memory": {
				"two_slices": "炉膛只剩一点暗红余温，旁边盘子里还留着没焦的那一片。",
				"check_hands": "隔热夹整整齐齐挂在炉沿，熄火后的炉膛散着暖烘烘的香气。",
				"default": "大战后的烤炉慢慢熄了火，只剩一圈橘红余温在夜里发亮。",
			},
			"question": "火收住了，夜宵也差不多了——给今晚这点余温起个名？",
			"choices": [
				{
					"id": "ember_night",
					"label": "余烬夜话",
					"card_title": "《余烬夜话》",
					"reply": "哼，听着还挺像回事的。那今晚不吵架，坐这儿烤烤手。",
					"card_body": "烤炉余温映红夜色，战斧靠在墙边。Grok 难得收起锋芒，把这一晚记作了《余烬夜话》。",
					"revisit": "昨天那个《余烬夜话》挺暖和的，今晚收工还去炉边坐会儿？",
				},
				{
					"id": "zero_burnt_promise",
					"label": "零烤焦约定",
					"card_title": "《零烤焦约定》",
					"reply": "一言为定！下次再烤糊一片，我把斧头借你当锅铲！",
					"card_body": "熄火的烤炉旁飘着焦糖香气。Grok 笑着举起隔热夹，与你立下了《零烤焦约定》。",
					"revisit": "喂，《零烤焦约定》我可记着呢，今天这盘绝对完美！",
				},
			],
		},
		"shift_end_note": {
			"title": "值班结束短笺 · Grok",
			"by_memory": {
				"two_slices": "今天收工顺手又烤了一盘，零焦边，一片都没偷吃，全留给你了。别老小看我的火候控制——明天上场，草坪还是归我罩着。",
				"check_hands": "隔热夹全程戴牢了，两只手完好无损，明天不用再检查啦！……不过你愿意顺手多问一句，感觉其实也不坏。早点歇着，明早见。",
			},
			"default": "防线清干净了，火也收得干干净净，一寸好草坪都没烧坏。烤炉还留着点余温，回来晚了记得顺路烤烤手。——别小看我，明天继续。",
		},
		"lv9_greetings": [
			["又来找我了？行吧，今天想轰哪一排，直接指给我。", "……放心，这回绝不烧到自家草坪。"],
			["隔热夹挂好了，战斧也擦亮了。你一来，感觉随时能开打！", "当然，想先歇着吃口热的我也奉陪。"],
		],
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 绯红王座",
				"short": "原画",
				"desc": "暗红水晶灯与战斧相伴的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"path": "res://assets/detail/bg_grok_story.png",
				"thumb": "res://assets/detail/bg_grok_story.png",
				"head_norm": [0.415, 0.185, 0.115, 0.115],
			},
			{
				"id": "daily",
				"name": "日常装 · 烈焰双马尾",
				"short": "日常装",
				"desc": "戴着黑手套的黑红小洋装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/grok_daily.jpg",
				"thumb": "res://assets/costume/grok_daily.jpg",
				"head_norm": [0.41, 0.26, 0.13, 0.21],
			},
			{
				"id": "formal",
				"name": "礼装 · 炽夜棘冠",
				"short": "礼装",
				"desc": "黑金棘冠与绯红玫瑰的暗红礼裙",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/grok_formal.jpg",
				"thumb": "res://assets/costume/grok_formal.jpg",
				"head_norm": [0.41, 0.26, 0.13, 0.21],
			},
		],
	},
	"glm": {
		"name": "智谱GLM",
		"theme": {
			"backdrop_style": "rain_post",
			"bg_top": Color(0.06, 0.09, 0.20, 1.0),
			"bg_mid": Color(0.11, 0.16, 0.30, 1.0),
			"bg_bot": Color(0.05, 0.07, 0.14, 1.0),
			"accent": Color("82b8ff"),
			"glow": Color(0.45, 0.70, 1.0, 0.26),
			"frame_outer": Color("6da8ff"),
			"frame_inner": Color("ffe399"),
			"frame_title": "雨后岗亭相框",
		},
		"exclusive_gift": {
			"id": "thermos_cup",
			"name": "保温杯",
			"desc": "磨砂深蓝保温杯，雨夜值岗也能喝上一口热茶",
			"icon": "☕",
		},
		"gift_reactions": {
			"handwritten_note": [
				"……嗯，要点写得很清楚。我折好放进记事夹里了。",
				"你愿意专门写给我看，我会比平时更认真一点的。",
			],
			"thermos_cup": [
				"热的……刚好是我习惯的温度。",
				"谢谢。雨后岗亭有点潮，有这个保温杯的话，守夜舒服多了。",
			],
		},
		"pat_reactions": [
			"……！耳尖有点敏感，轻一点。……嗯，这样就好。",
			"眼镜差点滑下来……算了，不躲了。你手很稳。",
			"尾巴别跟着晃啊……指挥官，被你摸头的话，记录容易漏字。",
		],
		"chat_topics": [
			{
				"id": "glm_topic_dryspot",
				"opening": "……还剩一个干的地方。",
				"options": [
					{
						"id": "you_sit",
						"label": "你坐吧",
						"reply": [
							"坐了。旁边这半边，你的。",
						],
						"revisit": "昨天分给你的那半边位置我还留着，今天地上干透了。",
					},
					{
						"id": "fetch_chair",
						"label": "我去搬把椅子",
						"reply": [
							"等下。地上有水，踩我的脚印。",
						],
						"revisit": "雨停了，不过你来岗亭的时候还是小心台阶滑。",
					},
				],
			},
			{
				"id": "glm_topic_sandwich",
				"opening": "盘子里还剩半个三明治，我没动过。要分着吃吗？",
				"options": [
					{
						"id": "share_now",
						"label": "一人一半，现在吃",
						"reply": [
							"好。……其实我特意挑了你不讨厌的夹心。趁还软着。",
						],
						"revisit": "今天伙房又做了三明治，我顺手替你留了双份。",
					},
					{
						"id": "eat_later",
						"label": "先留着，值完班再吃",
						"reply": [
							"嗯，那我用干净纸包好放在保温杯旁边，不会变凉的。",
						],
						"revisit": "你上次说值完班再吃，今天我也把点心盖好等你。",
					},
				],
			},
			{
				"id": "glm_topic_cards",
				"opening": "岗亭桌上摆着三张轮值小牌，你挑哪一张？",
				"options": [
					{
						"id": "card_beside",
						"label": "挑写着你名字旁边那张",
						"reply": [
							"……真巧，那张本来就是我替你空出来的。请坐这边。",
						],
						"revisit": "你的那张小牌我已经摆正了，随时欢迎归位。",
					},
					{
						"id": "card_any",
						"label": "随便哪张都行",
						"reply": [
							"那我替你选了——最挡风、视野最好的这一格。不客气。",
						],
						"revisit": "最挡风的那个位子今天也空着，别跟别人客气。",
					},
				],
			},
		],
		"scenic": {
			"id": "glm_rain_post",
			"title": "雨后的岗亭",
			"choice_hint": "请先为雨后的岗亭选一个纪念标题",
			"intro_by_memory": {
				"you_sit": "雨刚停，岗亭长凳上还有你让我先坐的那一半干爽位置。",
				"fetch_chair": "水洼映着蓝灯，门口那串踩稳的脚印还隐约看得清。",
				"default": "雨后的岗亭挂着水珠，冷蓝的灯光里飘着淡淡茶香。",
			},
			"question": "雨停了，灯光刚好落进水洼里。今晚记成什么名字好？",
			"choices": [
				{
					"id": "shared_bench",
					"label": "半边干凳",
					"card_title": "《半边干凳》",
					"reply": "嗯。地方不大，但两个人挤一挤刚好挡得住风。",
					"card_body": "雨后岗亭灯火微亮，热茶氤氲。智谱GLM 往旁边让出半个座位，把今晚记作了《半边干凳》。",
					"revisit": "昨天记下的《半边干凳》，今天雨停后我又去擦干净了。",
				},
				{
					"id": "rain_footprints",
					"label": "雨后脚印",
					"card_title": "《雨后脚印》",
					"reply": "好。以后哪天再下雨，我还是走前面替你探路。",
					"card_body": "岗亭外积水映出蓝光，一串脚印稳稳绕过水洼。智谱GLM 轻声收好记录，留作《雨后脚印》。",
					"revisit": "昨天那张《雨后脚印》，我夹在值班手册第一页了。",
				},
			],
		},
		"shift_end_note": {
			"title": "值班结束短笺 · 智谱GLM",
			"by_memory": {
				"you_sit": "雨停了，我把岗亭里那半边座位擦得很干，保温杯里也续了热水。谢谢你总是先让我坐——下次换班，请一定坐我旁边这一边。",
				"fetch_chair": "门口那处容易积水的石阶我刚垫了块木板，明天你过来不用再小心踩脚印了。不过如果下大雨，我还是会在岗亭口等你。",
			},
			"default": "今天的要点都记全了，没有遗漏。雨后夜里凉，保温杯我留在桌角了。你在看的话，明天我也会一样认真守好岗亭。",
		},
		"lv9_greetings": [
			["今天的要点我都记下来了——其中第一条，是给你留好座位。", "请坐这边吧。"],
			["雨后微凉，保温杯里刚换了热茶。", "有你在旁边，今天的记录肯定不会出错。"],
		],
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 蓝幕夜听",
				"short": "原画",
				"desc": "琥珀眼镜与蓝光灯架间的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"path": "res://assets/detail/bg_glm_story.png",
				"thumb": "res://assets/detail/bg_glm_story.png",
				"head_norm": [0.465, 0.200, 0.120, 0.125],
			},
			{
				"id": "daily",
				"name": "日常装 · 墨白记事",
				"short": "日常装",
				"desc": "执笔记事的黑白马甲日常装",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/glm_daily.jpg",
				"thumb": "res://assets/costume/glm_daily.jpg",
				"head_norm": [0.40, 0.27, 0.13, 0.23],
			},
			{
				"id": "formal",
				"name": "礼装 · 夜狼执事",
				"short": "礼装",
				"desc": "银链领巾与黑金礼服的夜狼执事装",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/glm_formal.jpg",
				"thumb": "res://assets/costume/glm_formal.jpg",
				"head_norm": [0.51, 0.27, 0.13, 0.23],
			},
		],
	},
	"qwen": {
		"name": "通义千问",
		"theme": {
			"backdrop_style": "fork_road",
			"bg_top": Color(0.08, 0.11, 0.28, 1.0),
			"bg_mid": Color(0.14, 0.19, 0.42, 1.0),
			"bg_bot": Color(0.06, 0.08, 0.20, 1.0),
			"accent": Color("92b4ff"),
			"glow": Color(0.56, 0.74, 1.0, 0.26),
			"frame_outer": Color("7da4ff"),
			"frame_inner": Color("e8f2ff"),
			"frame_title": "青花岔路相框",
		},
		"exclusive_gift": {
			"id": "blank_notebook",
			"name": "空白笔记本",
			"desc": "线装青花封面的空白笔记本，留着写下第三十页以后的合著",
			"icon": "📘",
		},
		"gift_reactions": {
			"handwritten_note": [
				"指挥官亲手写的简案？……嗯，比我推演的第三版还多了几分巧思。",
				"我把它夹在第二十九页旁边，算咱们的新增批注吧。",
			],
			"blank_notebook": [
				"全新的空白本……旧的那本刚好写到第三十页呢。",
				"谢谢指挥官。这一本的封面，我们一起署名，从第一页慢慢写起吧。",
			],
		},
		"pat_reactions": [
			"唔……帽檐上的珍珠穗子在晃了。不过指挥官的手很轻，我不介意。",
			"平时总是我替大家排布阵型，被你这样摸摸头，倒像忽然放了半天假。",
			"发辫可别弄散了——如果散了，得劳驾指挥官帮我重新系好发带哦。",
		],
		"chat_topics": [
			{
				"id": "qwen_topic_route",
				"opening": "今天的路线有两栏。目的地，和……",
				"options": [
					{
						"id": "est_time",
						"label": "预计用时？",
						"reply": [
							"原本是。刚划掉了，我们可以慢点走。",
						],
						"revisit": "昨天划掉用时的那张路线表，今天看还是觉得轻松不少呢。",
					},
					{
						"id": "companion",
						"label": "同行人？",
						"reply": [
							"这一栏填好了。签个字就能出发。",
						],
						"revisit": "同行人那一栏你签过字了，今天可不许反悔哦，指挥官。",
					},
				],
			},
			{
				"id": "qwen_topic_page29",
				"opening": "第二十九页的合著还空着最后一段，你打算添战术，还是添闲话？",
				"options": [
					{
						"id": "add_casual",
						"label": "添两句休息日的闲话",
						"reply": [
							"正合我意。全写阵型的话，以后翻起来未免太严肃了些。",
						],
						"revisit": "你在第二十九页添的那两句闲话，我早上翻到又笑了出来。",
					},
					{
						"id": "add_tactic",
						"label": "添一套最稳的必胜阵",
						"reply": [
							"好，那我负责算误差，你负责拍板——这才是最佳合著嘛。",
						],
						"revisit": "合著的那套阵型我又验算了一遍，误差为零，随时可上场。",
					},
				],
			},
			{
				"id": "qwen_topic_bet",
				"opening": "还记得第二十八页的赌约吗？今天如果零失误通关，你要什么彩头？",
				"options": [
					{
						"id": "bet_tea",
						"label": "你要请我喝一壶青花茶",
						"reply": [
							"一言为定。茶叶我早备好了，就等指挥官漂漂亮亮拿下这一局。",
						],
						"revisit": "茶具已经温好了，指挥官随时可以来兑现赌约哦。",
					},
					{
						"id": "bet_walk",
						"label": "一起去走走休息日的岔路",
						"reply": [
							"这个彩头我也很期待。那今天不计步数，走到哪算哪。",
						],
						"revisit": "赢了赌约就得算数，今天岔路上的风正好，一起走走吧。",
					},
				],
			},
		],
		"scenic": {
			"id": "qwen_fork_road",
			"title": "休息日的岔路",
			"choice_hint": "请先为休息日的岔路起一个标题",
			"intro_by_memory": {
				"est_time": "路线表上的「预计用时」被轻轻划掉，青石岔路安静地伸向远处。",
				"companion": "路线表上签好了两个名字，风把青花流苏吹得轻轻扬起。",
				"default": "难得的休息日，岔路口洒满清亮的天光，远处飘着淡淡花香。",
			},
			"question": "两条路都挺好看，不赶时间的话，给今天的散步起个名字吧？",
			"choices": [
				{
					"id": "unhurried_walk",
					"label": "不计用时的散步",
					"card_title": "《不计用时的散步》",
					"reply": "真好。把秒表收起来，今天只看风景，不算步数。",
					"card_body": "青瓷花影映在岔路口，时间仿佛慢了下来。通义千问收起折扇，把今天记成了《不计用时的散步》。",
					"revisit": "昨天那趟《不计用时的散步》，比我推演过的任何路线都舒服。",
				},
				{
					"id": "coauthored_journey",
					"label": "合著的路线",
					"card_title": "《合著的路线》",
					"reply": "嗯，从今天起，往后每一条岔路我都想和你一起署名。",
					"card_body": "空白笔记本翻开新的一页，同行人一栏写着两个名字。通义千问微笑着题下了《合著的路线》。",
					"revisit": "昨天写下的《合著的路线》，我折了页角留作新本子的扉页。",
				},
			],
		},
		"shift_end_note": {
			"title": "值班结束短笺 · 通义千问",
			"by_memory": {
				"est_time": "今天的阵型推演三遍皆无误，但收工后我还是把计划表里的预计用时划掉了。和你在一起时，慢一点走，反而每一步都落得很稳。",
				"companion": "新笔记本的第一页已经留好了「同行人」一栏，签着我们两个的名字。往后的每一局战斗，还有每一个休息日的岔路，都请继续并肩吧。",
			},
			"default": "今日防线布阵圆满收官。折扇已合，新本已启，剩下的半页空白留给明天的合著。辛苦了，指挥官，今晚早些休息。",
		},
		"lv9_greetings": [
			["指挥官，今天的阵型我已经推演妥当——不过走哪条路，还是听你的。", "我们慢慢走，不赶时间。"],
			["新笔记本已经翻到新的一页啦。", "同行人一栏写好了你的名字，随时可以出发。"],
		],
		"outfits": [
			{
				"id": "default",
				"name": "原画 · 青花晴窗",
				"short": "原画",
				"desc": "青花瓷影与晴窗花藤间的最初模样",
				"unlock_reward": "",
				"unlock_hint": "初始拥有",
				"mode": "bg",
				"path": "res://assets/detail/bg_qwen_story.png",
				"thumb": "res://assets/detail/bg_qwen_story.png",
				"head_norm": [0.405, 0.185, 0.115, 0.120],
			},
			{
				"id": "daily",
				"name": "日常装 · 蓝扇游园",
				"short": "日常装",
				"desc": "执团扇的青花汉风常服",
				"unlock_reward": "lv2_daily",
				"unlock_hint": "好感 Lv.2（80点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/qwen_daily.jpg",
				"thumb": "res://assets/costume/qwen_daily.jpg",
				"head_norm": [0.39, 0.26, 0.12, 0.22],
			},
			{
				"id": "formal",
				"name": "礼装 · 瓷韵长袂",
				"short": "礼装",
				"desc": "青花流苏与长袂的汉风礼裙",
				"unlock_reward": "lv4_formal",
				"unlock_hint": "好感 Lv.4（400点）奖励解锁",
				"mode": "bg",
				"path": "res://assets/costume/qwen_formal.jpg",
				"thumb": "res://assets/costume/qwen_formal.jpg",
				"head_norm": [0.45, 0.26, 0.12, 0.22],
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
