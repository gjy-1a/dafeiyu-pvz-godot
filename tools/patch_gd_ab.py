"""Godot 版：角色设定 + 新音效 + 数值平衡 + 放置动作。"""

import io
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

P = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot\scripts\Main.gd"
s = io.open(P, encoding="utf-8").read()


def rep(old, new, tag):
    global s
    assert old in s, f"锚点未找到: {tag}"
    s = s.replace(old, new, 1)
    print("OK  " + tag)


# ============ A. 角色数据（数值 + 人设） ============
OLD_PLANTS = '''const PLANTS := {
	"deepseek": {
		"name": "大肥鱼", "title": "向日葵", "cost": 50, "cd": 7.5, "hp": 300,
		"kind": "sun", "sun_interval": 8.0, "sun_value": 25, "h": 116.0,
	},
	"qwen": {
		"name": "通义千问", "title": "豌豆射手", "cost": 100, "cd": 7.5, "hp": 300,
		"kind": "shooter", "interval": 1.45, "dmg": 20.0, "shots": 1, "h": 112.0,
	},
	"kimi": {
		"name": "Kimi", "title": "双发射手", "cost": 200, "cd": 7.5, "hp": 300,
		"kind": "shooter", "interval": 1.45, "dmg": 20.0, "shots": 2, "h": 112.0,
	},
	"chatgpt": {
		"name": "ChatGPT", "title": "坚果墙", "cost": 50, "cd": 20.0, "hp": 4000,
		"kind": "wall", "h": 122.0,
	},
	"claude": {
		"name": "Claude", "title": "寒冰射手", "cost": 175, "cd": 7.5, "hp": 300,
		"kind": "shooter", "interval": 1.45, "dmg": 20.0, "shots": 1, "freeze": true, "h": 112.0,
	},
	"gemini": {
		"name": "Gemini", "title": "樱桃炸弹", "cost": 150, "cd": 35.0, "hp": 9999,
		"kind": "bomb", "fuse": 1.1, "dmg": 1800.0, "radius": 1.15, "h": 112.0,
	},
	"grok": {
		"name": "Grok", "title": "火爆辣椒", "cost": 125, "cd": 35.0, "hp": 9999,
		"kind": "rowbomb", "fuse": 0.9, "dmg": 1800.0, "h": 112.0,
	},
	"glm": {
		"name": "智谱GLM", "title": "大嘴花", "cost": 150, "cd": 8.0, "hp": 300,
		"kind": "chomper", "range": 1.75, "chew": 20.0, "h": 118.0,
	},
}'''

NEW_PLANTS = '''const PLANTS := {
	"deepseek": {
		"name": "大肥鱼", "title": "向日葵", "cost": 50, "cd": 7.5, "hp": 300,
		"kind": "sun", "sun_interval": 7.5, "sun_value": 25, "h": 116.0,
		"persona": "元气 · 蓝鲸",
		"lore": "来自深海的蓝鲸娘，把阳光当成海面上的气泡收集。看似迷糊，其实是全队的钱袋子。",
		"quote": "今天也要努力吐泡泡～",
	},
	"qwen": {
		"name": "通义千问", "title": "豌豆射手", "cost": 100, "cd": 7.5, "hp": 300,
		"kind": "shooter", "interval": 1.45, "dmg": 22.0, "shots": 1, "h": 112.0,
		"persona": "稳重 · 全科生",
		"lore": "什么都会一点的优等生，射速不快但从不掉链子。被问到难题时会先推一下眼镜。",
		"quote": "这个问题，我分三步回答。",
	},
	"kimi": {
		"name": "Kimi", "title": "双发射手", "cost": 185, "cd": 8.0, "hp": 300,
		"kind": "shooter", "interval": 1.45, "dmg": 22.0, "shots": 2, "h": 112.0,
		"persona": "高效 · 长文本",
		"lore": "能一口气读完十万字的怪力少女，输出也翻倍——但价格和冷却同样翻倍，要算好经济。",
		"quote": "两发，一起给你。",
	},
	"chatgpt": {
		"name": "ChatGPT", "title": "坚果墙", "cost": 50, "cd": 20.0, "hp": 4000,
		"kind": "wall", "h": 122.0,
		"persona": "温柔 · 耐打",
		"lore": "脾气很好所以总被推去最前面挡刀。血量高到能一边被啃一边跟你聊天。",
		"quote": "没关系，我可以再撑一会儿。",
	},
	"claude": {
		"name": "Claude", "title": "寒冰射手", "cost": 160, "cd": 7.5, "hp": 300,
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
		"name": "智谱GLM", "title": "大嘴花", "cost": 140, "cd": 7.0, "hp": 300,
		"kind": "chomper", "range": 1.75, "chew": 14.0, "h": 118.0,
		"persona": "安静 · 大胃王",
		"lore": "平时话很少，但张口的瞬间能把整只僵尸吞下去。咀嚼期间毫无防备，站位要小心。",
		"quote": "……（张嘴）",
	},
}'''

rep(OLD_PLANTS, NEW_PLANTS, "角色数值 + 人设")

# ZOMBIES 数值
rep(
    '''	"normal": {"name": "普通僵尸", "hp": 200.0, "speed": 22.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("4a5a72"), "pants": Color("2f3a4a")},
	"flag": {"name": "旗帜僵尸", "hp": 260.0, "speed": 26.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("8a4a4a"), "pants": Color("3a2a2a")},
	"cone": {"name": "路障僵尸", "hp": 560.0, "speed": 22.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("4a5a72"), "pants": Color("2f3a4a")},
	"bucket": {"name": "铁桶僵尸", "hp": 1300.0, "speed": 20.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("3f4a60"), "pants": Color("242c38")},''',
    '''	"normal": {"name": "普通僵尸", "hp": 170.0, "speed": 22.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("4a5a72"), "pants": Color("2f3a4a")},
	"flag": {"name": "旗帜僵尸", "hp": 220.0, "speed": 26.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("8a4a4a"), "pants": Color("3a2a2a")},
	"cone": {"name": "路障僵尸", "hp": 500.0, "speed": 22.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("4a5a72"), "pants": Color("2f3a4a")},
	"bucket": {"name": "铁桶僵尸", "hp": 1150.0, "speed": 20.0, "dps": 100.0, "skin": Color("b9c9a4"), "shirt": Color("3f4a60"), "pants": Color("242c38")},''',
    "僵尸数值",
)

# BOSS 数值
rep(
    '''const BOSS_CFG := {
	"hp": 20000.0,
	"width": 300.0,
	"summon_every": 9.0,
	"summon_count": 3,
	"stomp_every": 12.5,
	"fire_every": 15.5,
}''',
    '''const BOSS_CFG := {
	"hp": 17000.0,
	"width": 300.0,
	"summon_every": 9.5,
	"summon_count": 3,
	"stomp_every": 14.0,
	"fire_every": 16.0,
}''',
    "Boss 数值",
)

# ============ B. 音效：预加载 WAV ============
rep(
    'var boss_tex: Texture2D = null',
    'var boss_tex: Texture2D = null\n## 音效：name -> AudioStream\nvar sfx_streams: Dictionary = {}\n## 音效播放器池\nvar sfx_players: Array = []\n## 角色设定面板\nvar profile_open := false\nvar profile_sel := "deepseek"',
    "音效与面板变量",
)

rep(
    "func _load_zombie_frames() -> void:",
    """## 预加载本地生成的 WAV 音效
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


func _load_zombie_frames() -> void:""",
    "音效加载函数",
)

rep(
    "	_load_zombie_frames()",
    "	_load_zombie_frames()\n	_load_sfx()",
    "_ready 调用音效加载",
)

# 替换 sfx 实现
OLD_SFX_START = "func sfx(type: String) -> void:\n\tif _sfx_player == null:\n\t\t_sfx_player = AudioStreamPlayer.new()\n\t\tadd_child(_sfx_player)"
assert OLD_SFX_START in s
start = s.index(OLD_SFX_START)
end_marker = "\n\n\n# ============================================================\n# ʮ"
# 找到函数结尾（下一处三个空行）
tail_idx = s.find("\n\n\n", s.index("_sfx_player.play()"))
new_sfx = """func sfx(type: String) -> void:
	var stream: AudioStream = sfx_streams.get(type, null)
	if stream == null:
		return
	var vol_lin: float = {
		"plant": 0.55, "shoot": 0.22, "ice": 0.30, "sun": 0.45, "boom": 0.55,
		"eat": 0.30, "click": 0.30, "shovel": 0.45, "boss": 0.55, "wave": 0.45,
		"win": 0.50, "lose": 0.50,
	}.get(type, 0.4)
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
	target.play()"""
s = s[:start] + new_sfx + s[tail_idx:]

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot A+B 步骤完成，行数:", s.count("\n") + 1)
