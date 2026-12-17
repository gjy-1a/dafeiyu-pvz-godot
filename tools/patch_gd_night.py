"""Godot 版：第三关 · 夜晚（夜晚草坪 + 僵尸加速 + 无阳光掉落）。"""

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


# 1) 关卡配置
rep(
    '''const LEVELS := [
	{"name": "第一关", "sub": "常规进攻", "boss": false},
	{"name": "第二关", "sub": "僵王博士", "boss": true},
]''',
    '''const LEVELS := [
	{"name": "第一关", "sub": "常规进攻", "boss": false},
	{"name": "第二关", "sub": "僵王博士", "boss": true},
	{"name": "第三关", "sub": "夜晚", "boss": false, "night": true},
]

## 夜晚关参数
const NIGHT_CFG := {
	"speed_mul": 1.35,
	"tint": Color(0.04, 0.08, 0.24, 0.34),
}


## 当前关卡配置
func level_cfg() -> Dictionary:
	return LEVELS[clampi(level - 1, 0, LEVELS.size() - 1)]


## 是否夜晚关
func is_night() -> bool:
	return bool(level_cfg().get("night", false))''',
    "关卡配置加夜晚",
)

# 2) 夜晚草坪贴图
rep(
    "## 草坪贴图\nvar lawn_tex: Texture2D = null",
    "## 草坪贴图\nvar lawn_tex: Texture2D = null\n## 夜晚草坪贴图\nvar lawn_night_tex: Texture2D = null",
    "夜晚草坪变量",
)
rep(
    '''	if ResourceLoader.exists("res://assets/scene/lawn.png"):
		lawn_tex = load("res://assets/scene/lawn.png")''',
    '''	if ResourceLoader.exists("res://assets/scene/lawn.png"):
		lawn_tex = load("res://assets/scene/lawn.png")
	if ResourceLoader.exists("res://assets/scene/lawn_night.png"):
		lawn_night_tex = load("res://assets/scene/lawn_night.png")''',
    "加载夜晚草坪",
)

# 3) 草坪按关卡选图
rep(
    '''	if lawn_tex != null:
		# 真实草坪贴图（自带 9x5 明暗格）
		draw_texture_rect(lawn_tex, Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H), false)''',
    '''	var use_lawn: Texture2D = lawn_night_tex if is_night() else lawn_tex
	if use_lawn == null:
		use_lawn = lawn_tex
	if use_lawn != null:
		# 真实草坪贴图（自带 9x5 明暗格）
		draw_texture_rect(use_lawn, Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H), false)''',
    "草坪按关卡选图",
)

# 4) 夜晚氛围（画在 seedbar 之前）
rep(
    "	draw_particles()\n	draw_damage_texts()",
    "	draw_particles()\n	draw_damage_texts()\n	if is_night():\n		draw_night_tint()",
    "夜晚氛围调用",
)
rep(
    "func draw_damage_texts() -> void:",
    '''## 夜晚氛围：整体压暗 + 右上角月光
func draw_night_tint() -> void:
	draw_rect(Rect2(0, 0, W, H), NIGHT_CFG["tint"])
	# 月光（用半透明圆模拟径向渐变）
	var cx := W * 0.84
	var cy := 40.0
	for i in range(12, 0, -1):
		var r := 340.0 * float(i) / 12.0
		var a := 0.028
		draw_circle(Vector2(cx, cy), r, Color(0.67, 0.80, 1.0, a))


func draw_damage_texts() -> void:''',
    "夜晚氛围函数",
)

# 5) 夜晚关不掉阳光
rep(
    '''	sky_sun_timer -= dt
	if sky_sun_timer <= 0.0:''',
    '''	if not is_night():
		sky_sun_timer -= dt
	if not is_night() and sky_sun_timer <= 0.0:''',
    "夜晚无阳光掉落",
)

# 6) 僵尸速度倍率
rep(
    '''	zombies.append({''',
    '''	zombies.append({
		"speed_mul": float(NIGHT_CFG["speed_mul"]) if is_night() else 1.0,''',
    "僵尸速度倍率字段",
)
s = s.replace(
    'z["x"] = float(z["x"]) - float(z["def"]["speed"]) * slow_factor * dt',
    'z["x"] = float(z["x"]) - float(z["def"]["speed"]) * float(z.get("speed_mul", 1.0)) * slow_factor * dt',
)
print("OK  僵尸移动应用倍率（共", s.count('z.get("speed_mul"'), "处）")

# 7) 菜单布局：卡片上移 + 关卡行下移 + 三按钮
rep("		var base_y := H * 0.60", "		var base_y := H * 0.565", "菜单卡片上移")
s = s.replace("		var lv_y := H * 0.615", "		var lv_y := H * 0.62")
s = s.replace("	var lv_y := H * 0.615", "	var lv_y := H * 0.62")
print("OK  关卡行下移:", s.count("H * 0.62"))

rep(
    '''		for li in LEVELS.size():
			var lv: Dictionary = LEVELS[li]
			var lv_on: bool = level == li + 1
			var lv_bg := Color("33404d")
			var lv_fg := Color("c8d6e2")
			if lv_on:
				lv_bg = Color("ff8a5c") if bool(lv["boss"]) else Color("9be07a")
				lv_fg = Color("2a0d05")
			draw_button(Vector2(W * 0.5 - 96.0 + li * 196.0, lv_y), 184.0, 36.0,
					String(lv["name"]) + " · " + String(lv["sub"]), lv_bg, lv_fg)''',
    '''		var lv_w := 168.0
		var lv_gap := 10.0
		var lv_start := W * 0.5 - (lv_w * LEVELS.size() + lv_gap * (LEVELS.size() - 1)) * 0.5 + lv_w * 0.5
		for li in LEVELS.size():
			var lv: Dictionary = LEVELS[li]
			var lv_on: bool = level == li + 1
			var lv_bg := Color("33404d")
			var lv_fg := Color("c8d6e2")
			if lv_on:
				if bool(lv["boss"]):
					lv_bg = Color("ff8a5c")
				elif bool(lv.get("night", false)):
					lv_bg = Color("8fb4ff")
				else:
					lv_bg = Color("9be07a")
				lv_fg = Color("101a2a")
			draw_button(Vector2(lv_start + li * (lv_w + lv_gap), lv_y), lv_w, 36.0,
					String(lv["name"]) + " · " + String(lv["sub"]), lv_bg, lv_fg)''',
    "菜单三关卡按钮（绘制）",
)
rep(
    '''		var lv_y := H * 0.62
		for li in LEVELS.size():
			if hit_button(pos, Vector2(W * 0.5 - 96.0 + li * 196.0, lv_y), 184.0, 36.0):
				level = li + 1
				return''',
    '''		var lv_y := H * 0.62
		var lv_w := 168.0
		var lv_gap := 10.0
		var lv_start := W * 0.5 - (lv_w * LEVELS.size() + lv_gap * (LEVELS.size() - 1)) * 0.5 + lv_w * 0.5
		for li in LEVELS.size():
			if hit_button(pos, Vector2(lv_start + li * (lv_w + lv_gap), lv_y), lv_w, 36.0):
				level = li + 1
				return''',
    "菜单三关卡按钮（点击）",
)

# 8) 胜利文案
rep(
    '	text("僵王博士被击败！" if level == 2 else "草坪守住了！", Vector2(0, H * 0.34), 50, Color("7ed957"),',
    '	text("僵王博士被击败！" if level == 2 else ("夜晚的草坪也守住了！" if is_night() else "草坪守住了！"), Vector2(0, H * 0.34), 50, Color("7ed957"),',
    "胜利文案",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 第三关完成")
