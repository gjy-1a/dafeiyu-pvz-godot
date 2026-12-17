"""Godot 版 D 步骤（安全版）：角色设定面板，按函数作用域定位。"""

import io
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

P = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot\scripts\Main.gd"
s = io.open(P, encoding="utf-8").read()

assert "draw_profile_panel" not in s, "已经打过补丁了"

PANEL_AND_HELPERS = '''## 按宽度折行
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


## 角色设定面板
func draw_profile_panel() -> void:
	var pw := 860.0
	var ph := 520.0
	var px0 := (W - pw) * 0.5
	var py0 := (H - ph) * 0.5
	draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.03, 0.05, 0.86))
	rrect(Rect2(px0, py0, pw, ph), Color("16222e"), 16)
	rrect_border(Rect2(px0, py0, pw, ph), Color(0.47, 0.78, 1.0, 0.5), 2, 16)

	text("角色设定", Vector2(px0 + 26.0, py0 + 30.0), 26, Color("8fd8ff"))
	text("8 位 AI 拟人 · 点击左侧切换", Vector2(px0 + 158.0, py0 + 38.0), 13, Color(0.63, 0.71, 0.78))
	draw_button(Vector2(px0 + pw - 38.0, py0 + 32.0), 44.0, 32.0, "关闭", Color("e05a5a"), Color.WHITE)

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
		rrect_border(Rect2(bx, by, cw, chh),
				Color("7ad0ff") if on else Color(1, 1, 1, 0.12), 3 if on else 1, 10)
		var face: Texture2D = poster_face.get(key, tex.get(key, null))
		if face != null:
			var fh := chh - 16.0
			var fw := fh * (float(face.get_width()) / float(face.get_height()))
			draw_texture_rect(face, Rect2(bx + 8.0 + (64.0 - fw) * 0.5, by + 8.0, fw, fh), false)
		text(String(def["name"]), Vector2(bx + 80.0, by + 22.0), 14,
				Color(0.92, 0.96, 1.0) if on else Color("c8d6e2"))
		text(String(def["title"]), Vector2(bx + 80.0, by + 44.0), 12, Color(0.59, 0.67, 0.75))
		text("%d ☀" % int(def["cost"]), Vector2(bx + 80.0, by + 64.0), 12, Color("ffd678"))

	var def2: Dictionary = PLANTS[profile_sel]
	var rx := px0 + 360.0
	var rw := pw - 360.0 - 24.0
	var portrait: Texture2D = fine_tex.get(profile_sel, null)
	if portrait != null:
		var ih := 150.0
		var iw := ih * (float(portrait.get_width()) / float(portrait.get_height()))
		draw_texture_rect(portrait, Rect2(rx + (96.0 - iw) * 0.5, py0 + 66.0, iw, ih), false)
		rrect_border(Rect2(rx, py0 + 66.0, 96.0, ih), Color(1.0, 0.84, 0.47, 0.6), 2, 10)
	var tx := rx + 108.0
	text(String(def2["name"]), Vector2(tx, py0 + 68.0), 24, Color.WHITE)
	text(String(def2["title"]), Vector2(tx + 110.0, py0 + 76.0), 14, Color(0.63, 0.71, 0.78))
	if def2.has("persona"):
		var persona := String(def2["persona"])
		var tw := font.get_string_size(persona, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
		rrect(Rect2(tx, py0 + 102.0, tw, 22.0), Color(0.48, 0.82, 1.0, 0.18), 11)
		rrect_border(Rect2(tx, py0 + 102.0, tw, 22.0), Color(0.48, 0.82, 1.0, 0.6), 1, 11)
		text(persona, Vector2(tx, py0 + 107.0), 12, Color("9fdcff"))

	var sy := py0 + 232.0
	for row in _profile_stats(def2):
		text(String(row[0]), Vector2(rx, sy), 13, Color(0.59, 0.67, 0.75))
		text(String(row[1]), Vector2(rx + 70.0, sy), 13, Color(0.90, 0.95, 1.0))
		sy += 24.0

	sy += 8.0
	text("角色设定", Vector2(rx, sy), 14, Color("8fd8ff"))
	sy += 22.0
	for line in _wrap_lines(String(def2.get("lore", "")), rw, 13):
		text(line, Vector2(rx, sy), 13, Color(0.86, 0.91, 0.95))
		sy += 21.0

	var quote_y := py0 + ph - 74.0
	text("“%s”" % String(def2.get("quote", "")), Vector2(rx, quote_y), 15, Color("ffd678"))
	text("— %s" % String(def2["name"]), Vector2(rx, quote_y + 26.0), 12, Color(0.55, 0.63, 0.71))


'''

# 1) 在 draw_overlays 之前插入面板函数
anchor = "func draw_overlays() -> void:"
assert s.count(anchor) == 1
s = s.replace(anchor, PANEL_AND_HELPERS + anchor, 1)
print("OK  插入面板函数")

# 2) draw_overlays 开头：面板优先
do_idx = s.index("func draw_overlays() -> void:")
do_head = s[do_idx:do_idx + 200]
old_head = 'func draw_overlays() -> void:\n\tif mode == "play":\n\t\treturn\n'
assert do_head.startswith(old_head), do_head[:80]
s = s[:do_idx] + old_head + '\tif mode == "menu" and profile_open:\n\t\tdraw_profile_panel()\n\t\treturn\n' + s[do_idx + len(old_head):]
print("OK  面板优先绘制")

# 3) 菜单绘制：在 draw_overlays 作用域内的“关卡选择”前插入按钮
do_idx = s.index("func draw_overlays() -> void:")
lv = s.index("\t\t# 关卡选择", do_idx)
btn_code = ('\t\t# 角色设定入口\n'
            '\t\tdraw_button(Vector2(W - 92.0, H * 0.30), 132.0, 40.0, "角色设定",\n'
            '\t\t\t\tColor("4aa3df"), Color("06202e"))\n\n')
s = s[:lv] + btn_code + s[lv:]
print("OK  菜单按钮")

# 4) handle_click 作用域内的“关卡选择”前插入面板点击逻辑
hc_idx = s.index("func handle_click")
lv2 = s.index("\t\t# 关卡选择", hc_idx)
click_code = '''\t\t# 角色设定面板
\t\tif profile_open:
\t\t\tvar pw := 860.0
\t\t\tvar ph := 520.0
\t\t\tvar px0 := (W - pw) * 0.5
\t\t\tvar py0 := (H - ph) * 0.5
\t\t\tvar outside: bool = pos.x < px0 or pos.x > px0 + pw or pos.y < py0 or pos.y > py0 + ph
\t\t\tif hit_button(pos, Vector2(px0 + pw - 38.0, py0 + 32.0), 44.0, 32.0) or outside:
\t\t\t\tprofile_open = false
\t\t\t\treturn
\t\t\tvar cw := 150.0
\t\t\tvar chh := 96.0
\t\t\tvar gap := 12.0
\t\t\tvar gx := px0 + 24.0
\t\t\tvar gy := py0 + 66.0
\t\t\tfor i in PLANT_ORDER.size():
\t\t\t\tvar bx := gx + (i % 2) * (cw + gap)
\t\t\t\tvar by := gy + (i / 2) * (chh + gap)
\t\t\t\tif hit_button(pos, Vector2(bx + cw * 0.5, by + chh * 0.5), cw, chh):
\t\t\t\t\tprofile_sel = PLANT_ORDER[i]
\t\t\t\t\tsfx("click")
\t\t\t\t\treturn
\t\t\treturn
\t\t# 角色设定按钮
\t\tif hit_button(pos, Vector2(W - 92.0, H * 0.30), 132.0, 40.0):
\t\t\tprofile_open = true
\t\t\tsfx("click")
\t\t\treturn
'''
s = s[:lv2] + click_code + s[lv2:]
print("OK  面板点击")

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot D 步骤完成，行数:", s.count("\n") + 1)
