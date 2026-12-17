"""Godot 版：草坪 & 小推车贴图。"""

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


# 1) 变量
rep(
    "## Boss 贴图\nvar boss_tex: Texture2D = null",
    "## Boss 贴图\nvar boss_tex: Texture2D = null\n## 草坪贴图\nvar lawn_tex: Texture2D = null\n## 小推车车身 / 轮子\nvar mower_body_tex: Texture2D = null\nvar mower_wheel_tex: Texture2D = null",
    "场景贴图变量",
)

# 2) 加载
rep(
    '''	if ResourceLoader.exists("res://assets/boss/boss.png"):
		boss_tex = load("res://assets/boss/boss.png")''',
    '''	if ResourceLoader.exists("res://assets/boss/boss.png"):
		boss_tex = load("res://assets/boss/boss.png")
	if ResourceLoader.exists("res://assets/scene/lawn.png"):
		lawn_tex = load("res://assets/scene/lawn.png")
	if ResourceLoader.exists("res://assets/scene/mower_body.png"):
		mower_body_tex = load("res://assets/scene/mower_body.png")
	if ResourceLoader.exists("res://assets/scene/mower_wheel.png"):
		mower_wheel_tex = load("res://assets/scene/mower_wheel.png")''',
    "加载场景贴图",
)

# 3) 草坪贴图
rep(
    '''func draw_lawn() -> void:
	for r in ROWS:
		for c in COLS:
			var x := LAWN_X + c * CELL_W
			var y := LAWN_Y + r * CELL_H
			var dark := (r + c) % 2 == 0
			var col := Color("57963f") if dark else Color("64a648")
			draw_rect(Rect2(x, y, CELL_W, CELL_H), col)
	rrect_border(Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H), Color(0.08, 0.16, 0.08, 0.55), 3, 0)''',
    '''func draw_lawn() -> void:
	if lawn_tex != null:
		# 真实草坪贴图（自带 9x5 明暗格）
		draw_texture_rect(lawn_tex, Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H), false)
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
	rrect_border(Rect2(LAWN_X, LAWN_Y, LAWN_W, LAWN_H), Color(0.08, 0.16, 0.08, 0.55), 3, 0)''',
    "草坪贴图",
)

# 4) 小推车贴图
rep(
    '''		var y := cell_cy(int(m["row"])) + 22.0
		var mx := float(m["x"])
		rrect(Rect2(mx - 20.0, y - 14.0, 40.0, 22.0), Color("c0392b"), 5)
		draw_rect(Rect2(mx - 20.0, y - 20.0, 26.0, 8.0), Color("e74c3c"))
		draw_circle(Vector2(mx - 12.0, y + 10.0), 7.0, Color("2c3e50"))
		draw_circle(Vector2(mx + 12.0, y + 10.0), 7.0, Color("2c3e50"))
		draw_arc(Vector2(mx, y - 6.0), 9.0, 0.0, TAU, 20, Color("bdc3c7"), 2.0)''',
    '''		var y := cell_cy(int(m["row"])) + 22.0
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
		draw_arc(Vector2(mx, y - 6.0), 9.0, 0.0, TAU, 20, Color("bdc3c7"), 2.0)''',
    "小推车贴图",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 场景贴图完成")
