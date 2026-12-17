"""修复 Godot 安卓触摸：坐标换算 + 事件去重。"""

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


# 1) 坐标换算 + 事件去重
rep(
    '''func _input(event: InputEvent) -> void:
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
		var st := event as InputEventScreenTouch
		pos = st.position
		pressed = st.pressed
	else:
		return
	if not pressed:
		return
	handle_click(pos)''',
    '''## 屏幕坐标 -> 游戏逻辑坐标（1000x640，等比居中）
## 安卓窗口是 2400x1080 这种尺寸，不做换算的话点哪都不对
func screen_to_game(p: Vector2, view_size: Vector2) -> Vector2:
	var sc := minf(view_size.x / W, view_size.y / H)
	if sc <= 0.001:
		return p
	var off := (view_size - Vector2(W, H) * sc) * 0.5
	return (p - off) / sc


func _screen_to_game(p: Vector2) -> Vector2:
	return screen_to_game(p, Vector2(get_viewport().get_visible_rect().size))


func _input(event: InputEvent) -> void:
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
	handle_click(_screen_to_game(pos))''',
    "触摸坐标换算",
)

# 2) 自检里加坐标换算用例
rep(
    '''	results.append(["夜晚僵尸加速", absf(float(nz.get("speed_mul", 0.0)) - 1.35) < 0.01])''',
    '''	results.append(["夜晚僵尸加速", absf(float(nz.get("speed_mul", 0.0)) - 1.35) < 0.01])

	# 触摸坐标换算（安卓屏幕尺寸 -> 1000x640 逻辑坐标）
	results.append(["坐标换算 1000x640",
			screen_to_game(Vector2(500, 320), Vector2(1000, 640)).distance_to(Vector2(500, 320)) < 0.5])
	results.append(["坐标换算 2400x1080",
			screen_to_game(Vector2(1200, 540), Vector2(2400, 1080)).distance_to(Vector2(500, 320)) < 1.0])
	# 顶栏卡片区域：屏幕左上角对应的逻辑坐标必须落在 seedbar 内
	var card_pt := screen_to_game(Vector2(2400.0 * 0.2, 1080.0 * 0.05), Vector2(2400, 1080))
	results.append(["触摸能点到顶栏卡牌", card_pt.y >= 0.0 and card_pt.y < SEEDBAR_H and card_pt.x < W])''',
    "坐标换算自检",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\n触摸修复完成")
