"""给 Godot 版加入「普通/开挂」双模式，并把僵尸重画为原版风格。"""

import io
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

PATH = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot\scripts\Main.gd"
s = io.open(PATH, encoding="utf-8").read()


def rep(old, new, tag):
    global s
    assert old in s, f"锚点未找到: {tag}"
    s = s.replace(old, new, 1)
    print(f"OK  {tag}")


# ---------- 1. 新增 gm_mode 变量 ----------
rep(
    '## 界面模式：menu / play / win / lose\nvar mode := "menu"',
    '## 界面模式：menu / play / win / lose\nvar mode := "menu"\n## 是否处于开挂模式（阳光无限、种植无冷却）\nvar gm_mode := false',
    "新增 gm_mode 变量",
)

# ---------- 2. can_afford / is_ready ----------
rep(
    "func can_afford(key: String) -> bool:\n\treturn sun >= int(PLANTS[key][\"cost\"])",
    "func can_afford(key: String) -> bool:\n\t# 开挂模式下任何角色都买得起\n\tif gm_mode:\n\t\treturn true\n\treturn sun >= int(PLANTS[key][\"cost\"])",
    "can_afford 支持开挂",
)

rep(
    "func is_ready(key: String) -> bool:\n\treturn float(cooldowns.get(key, 0.0)) <= 0.0",
    "func is_ready(key: String) -> bool:\n\t# 开挂模式下没有冷却\n\tif gm_mode:\n\t\treturn true\n\treturn float(cooldowns.get(key, 0.0)) <= 0.0",
    "is_ready 支持开挂",
)

# ---------- 3. try_plant 不扣阳光、不进冷却 ----------
rep(
    '\tvar def: Dictionary = PLANTS[key]\n\tsun -= int(def["cost"])\n\tcooldowns[key] = float(def["cd"])',
    '\tvar def: Dictionary = PLANTS[key]\n\t# 开挂模式不扣阳光、不进入冷却\n\tif not gm_mode:\n\t\tsun -= int(def["cost"])\n\t\tcooldowns[key] = float(def["cd"])',
    "try_plant 支持开挂",
)

# ---------- 4. 冷却不再递减（开挂时） ----------
rep(
    "\t# 卡片冷却\n\tfor k in cooldowns.keys():\n\t\tif float(cooldowns[k]) > 0.0:\n\t\t\tcooldowns[k] = maxf(0.0, float(cooldowns[k]) - dt)",
    "\t# 卡片冷却（开挂模式下恒为就绪）\n\tif not gm_mode:\n\t\tfor k in cooldowns.keys():\n\t\t\tif float(cooldowns[k]) > 0.0:\n\t\t\t\tcooldowns[k] = maxf(0.0, float(cooldowns[k]) - dt)",
    "冷却递减支持开挂",
)

# ---------- 5. 菜单双按钮 ----------
rep(
    """	if mode == "menu":
		if hit_button(pos, Vector2(W * 0.5, H * 0.83), 210.0, 52.0):
			reset_game()
		return""",
    """	if mode == "menu":
		# 普通模式
		if hit_button(pos, Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0):
			gm_mode = false
			reset_game()
		# 开挂模式
		elif hit_button(pos, Vector2(W * 0.5 + 115.0, H * 0.83), 200.0, 52.0):
			gm_mode = true
			reset_game()
		return""",
    "菜单双按钮点击",
)

# ---------- 6. 菜单绘制双按钮 ----------
rep(
    '\t\tdraw_button(Vector2(W * 0.5, H * 0.83), 210.0, 52.0, "开始游戏")',
    """		draw_button(Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0, "普通模式")
		draw_button(Vector2(W * 0.5 + 115.0, H * 0.83), 200.0, 52.0, "开挂模式",
				Color("ff6b6b"), Color("2a0d0d"))
		text("开挂模式：阳光无限 · 种植无冷却", Vector2(0, H * 0.83 + 42.0), 14,
				Color(1, 0.55, 0.55), HORIZONTAL_ALIGNMENT_CENTER, W)""",
    "菜单双按钮绘制",
)

# ---------- 7. draw_button 支持自定义配色 ----------
rep(
    """func draw_button(center: Vector2, bw: float, bh: float, label: String) -> void:
	rrect(Rect2(center.x - bw * 0.5, center.y - bh * 0.5, bw, bh), Color("ffd93d"), 12)
	text(label, Vector2(center.x - bw * 0.5, center.y + 8.0), 20, Color("3a2a10"),
			HORIZONTAL_ALIGNMENT_CENTER, bw)""",
    """func draw_button(center: Vector2, bw: float, bh: float, label: String,
		bg: Color = Color("ffd93d"), fg: Color = Color("3a2a10")) -> void:
	rrect(Rect2(center.x - bw * 0.5, center.y - bh * 0.5, bw, bh), bg, 12)
	text(label, Vector2(center.x - bw * 0.5, center.y + 8.0), 20, fg,
			HORIZONTAL_ALIGNMENT_CENTER, bw)""",
    "draw_button 支持配色",
)

# ---------- 8. 阳光显示 ∞ + 开挂角标 ----------
rep(
    '\ttext(str(sun), Vector2(46, SEEDBAR_H * 0.5 + 7.0), 20, Color("fffbe6"))',
    '\ttext("∞" if gm_mode else str(sun), Vector2(46, SEEDBAR_H * 0.5 + 7.0), 20, Color("fffbe6"))',
    "阳光显示 ∞",
)

# ---------- 9. 草地上方的开挂提示条 ----------
rep(
    "\t# 倍速\n\trrect(SPEED_BTN, Color(1, 1, 1, 0.14), 8)",
    """	# 开挂模式角标
	if gm_mode:
		rrect(Rect2(LAWN_X, LAWN_Y + LAWN_H + 8.0, 268.0, 22.0), Color(0.72, 0.16, 0.16, 0.82), 11)
		text("开挂模式：阳光无限 · 种植无冷却", Vector2(LAWN_X + 10.0, LAWN_Y + LAWN_H + 23.0), 12,
				Color(1, 0.92, 0.92))

	# 倍速
	rrect(SPEED_BTN, Color(1, 1, 1, 0.14), 8)""",
    "开挂角标",
)

# ---------- 10. 僵尸重画为原版风格 ----------
start = s.index("func draw_zombies() -> void:")
end = s.index("func draw_projectiles() -> void:")

NEW_ZOMBIES = '''func draw_zombies() -> void:
	var sorted := zombies.duplicate()
	sorted.sort_custom(func(a, b): return int(a["row"]) < int(b["row"]))
	for z in sorted:
		var zx := float(z["x"])
		var base_y := cell_cy(int(z["row"])) + CELL_H * 0.30
		var dead: bool = z["dead"]
		var tt := minf(1.0, float(z["death_t"]) / 0.9) if dead else 0.0
		var rot := -tt * 1.2 if dead else 0.0
		var alpha := 1.0 - tt if dead else 1.0

		var eating: bool = z["eating"]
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
		draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, alpha * 0.20))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 整体变换（死亡时倒地旋转）
		draw_set_transform(Vector2(zx, base_y - bob), rot, Vector2.ONE)

		var swing := walk_phase * 6.0
		# 腿
		draw_line(Vector2(-6, -40), Vector2(-9 + swing, -8), Color(pants, alpha), 8.0)
		draw_line(Vector2(6, -40), Vector2(9 - swing, -8), Color(pants, alpha), 8.0)
		# 鞋（压扁的椭圆）
		draw_set_transform(Vector2(zx - 9 + swing, base_y - bob - 4.0), rot, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 8.5, Color(0.10, 0.10, 0.09, alpha))
		draw_set_transform(Vector2(zx + 9 - swing, base_y - bob - 4.0), rot, Vector2(1.0, 0.42))
		draw_circle(Vector2.ZERO, 8.5, Color(0.10, 0.10, 0.09, alpha))
		# 回到整体变换
		draw_set_transform(Vector2(zx, base_y - bob), rot, Vector2.ONE)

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
			rrect(Rect2(zx - bw * 0.5, base_y - 152.0, bw, 6.0), Color(0, 0, 0, 0.55), 3)
			var hp_col := Color("7ed957") if ratio > 0.5 else (Color("f1c40f") if ratio > 0.25 else Color("e74c3c"))
			rrect(Rect2(zx - bw * 0.5 + 1.0, base_y - 151.0, (bw - 2.0) * ratio, 4.0), hp_col, 2)


'''

s = s[:start] + NEW_ZOMBIES + s[end:]
print("OK  僵尸重画为原版风格")

# ---------- 11. 自检补充开挂模式 ----------
rep(
    """	# 6. 清场后判胜""",
    """	# 6. 开挂模式：阳光无限 + 无冷却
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

	# 7. 清场后判胜""",
    "自检补充开挂模式",
)

io.open(PATH, "w", encoding="utf-8", newline="").write(s)
print("\n全部补丁应用完成，文件行数:", s.count("\n") + 1)
