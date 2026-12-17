"""Godot 版：伤害数字（僵尸 / 植物 / Boss 掉血显示数值）。"""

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


# 1) 容器
rep(
    "## 砸地震屏强度\nvar boss_shake := 0.0",
    "## 砸地震屏强度\nvar boss_shake := 0.0\n## 伤害飘字列表\nvar dmg_texts: Array = []",
    "飘字容器",
)
rep(
    "	boss = null\n	boss_shake = 0.0",
    "	boss = null\n	boss_shake = 0.0\n	dmg_texts = []",
    "reset 清空飘字",
)

# 2) 工具函数（放在 damage_zombie 之前）
rep(
    "func damage_zombie(z: Dictionary, dmg: float, src_key: String = \"\") -> void:",
    '''## 飘字 Y 下限（避免被顶栏遮住）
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


func damage_zombie(z: Dictionary, dmg: float, src_key: String = "") -> void:''',
    "飘字工具函数",
)

# 3) 僵尸掉血
rep(
    '''	z["hp"] = float(z["hp"]) - dmg
	z["flash"] = 0.12''',
    '''	z["hp"] = float(z["hp"]) - dmg
	z["flash"] = 0.12
	var freeze_hit := src_key != "" and PLANTS.has(src_key) and bool(PLANTS[src_key].get("freeze", false))
	add_damage_text(z, float(z["x"]), _text_y(cell_cy(int(z["row"])) - 78.0),
			dmg, Color("9fe3ff") if freeze_hit else Color("ffe066"))''',
    "僵尸伤害数字",
)

# 4) 植物掉血
rep(
    '''			target_plant["hp"] = float(target_plant["hp"]) - float(z["def"]["dps"]) * dt''',
    '''			target_plant["hp"] = float(target_plant["hp"]) - float(z["def"]["dps"]) * dt
			add_damage_text(target_plant, float(target_plant["x"]),
					_text_y(float(target_plant["y"]) - 84.0), float(z["def"]["dps"]) * dt, Color("ff7a6b"))''',
    "植物伤害数字",
)

# 5) Boss 掉血
rep(
    '''			boss["hp"] = float(boss["hp"]) - float(pr["dmg"])''',
    '''			boss["hp"] = float(boss["hp"]) - float(pr["dmg"])
			add_damage_text(boss, float(pr["x"]), float(pr["y"]) - 26.0, float(pr["dmg"]), Color("ff9a3d"))''',
    "Boss 伤害数字",
)

# 6) 吞噬 / 烧毁飘字
rep(
    '''					affection_gain(String(p["key"]), 3.0)
					sfx("eat")''',
    '''					add_floating_text(float(p["x"]) + 30.0, _text_y(float(p["y"]) - 96.0),
							"吞噬！", Color("b6f36b"))
					affection_gain(String(p["key"]), 3.0)
					sfx("eat")''',
    "吞噬飘字",
)
rep(
    '''				remove_plant(burn)
				pr["hits"] = int(pr.get("hits", 0)) + 1''',
    '''				add_floating_text(float(burn["x"]), _text_y(float(burn["y"]) - 80.0),
						"烧毁", Color("ff7a3d"))
				remove_plant(burn)
				pr["hits"] = int(pr.get("hits", 0)) + 1''',
    "烧毁飘字",
)

# 7) 更新
rep(
    """	# 粒子
	for p in particles.duplicate():""",
    """	# 伤害飘字
	for t in dmg_texts.duplicate():
		t["life"] = float(t["life"]) - dt
		t["x"] = float(t["x"]) + float(t["vx"]) * dt
		t["y"] = float(t["y"]) + float(t["vy"]) * dt
		t["vy"] = float(t["vy"]) + 70.0 * dt
		if float(t["life"]) <= 0.0:
			dmg_texts.erase(t)

	# 粒子
	for p in particles.duplicate():""",
    "飘字更新",
)

# 8) 绘制函数
rep(
    "func draw_particles() -> void:",
    '''## 绘制伤害飘字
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


func draw_particles() -> void:''',
    "飘字绘制函数",
)

rep(
    "	draw_particles()",
    "	draw_particles()\n	draw_damage_texts()",
    "绘制调用",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 伤害数字完成")
