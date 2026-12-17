"""Godot 版：对局内「返回主页」按钮 + 胜负界面返回。"""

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


# 1) 常量与工具函数（放在 draw_ally_hud 之前）
rep(
    "func draw_ally_hud() -> void:",
    """## 对局内「返回主页」按钮
const HOME_BTN := {"w": 116.0, "h": 40.0}
func home_btn_rect() -> Rect2:
	return Rect2(W - HOME_BTN["w"] - 10.0, H - HOME_BTN["h"] - 10.0,
			HOME_BTN["w"], HOME_BTN["h"])
func back_to_menu() -> void:
	mode = "menu"
	paused = false
	selected_card = ""
	shovel = false
	banner = null
	sfx("click")


func draw_home_button() -> void:
	if mode != "play":
		return
	var r := home_btn_rect()
	rrect(r, Color(0.05, 0.07, 0.10, 0.82), 10)
	rrect_border(r, Color(1, 1, 1, 0.28), 1.5, 10)
	draw_string(font, Vector2(r.position.x + 12.0, r.position.y + 26.0), "⌂ 返回主页",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("dfe9f3"))


func draw_ally_hud() -> void:""",
    "常量/绘制函数",
)

# 2) 我方 Boss HUD 上移
rep("	var hy := H - 56.0", "	var hy := H - 102.0", "Boss HUD 上移")

# 3) 绘制接入（_draw 里 draw_ally_hud 之后）
rep("		draw_ally_hud()", "		draw_ally_hud()\n		draw_home_button()", "绘制接入")

# 4) 点击处理：对局内最前面
rep(
    'func handle_click(pos: Vector2) -> void:\n	# 菜单 / 结算界面\n	if mode == "menu":',
    """func handle_click(pos: Vector2) -> void:
	# 对局内：返回主页（优先级最高）
	if mode == "play":
		var hr := home_btn_rect()
		if hit_button(pos, hr.position + hr.size * 0.5, hr.size.x + 8.0, hr.size.y + 8.0):
			back_to_menu()
			return
	# 菜单 / 结算界面
	if mode == "menu":""",
    "对局内点击返回",
)

# 5) 胜负界面：加返回主页按钮 + 点击
rep(
    '		draw_button(Vector2(W * 0.5, H * 0.58), 200.0, 50.0, "再玩一次")',
    """		draw_button(Vector2(W * 0.5, H * 0.58), 200.0, 50.0, "再玩一次")
		draw_button(Vector2(W * 0.5, H * 0.58 + 64.0), 200.0, 44.0, "返回主页",
				Color("33404d"), Color("c8d6e2"))""",
    "胜负界面按钮",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 返回按钮完成")
