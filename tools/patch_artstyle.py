"""Godot 版：加入美术风格切换（原版抠图立绘 / 海报风）。"""

import io
import shutil
import os
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

# 先把海报素材复制到 Godot 工程
SRC = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz\assets\posters"
DST = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot\assets\posters"
os.makedirs(DST, exist_ok=True)
n = 0
for f in os.listdir(SRC):
    if f.endswith(".png") and ("-tall" in f or "-face" in f):
        shutil.copy2(os.path.join(SRC, f), os.path.join(DST, f))
        n += 1
print(f"已复制 {n} 张海报衍生图到 Godot 工程")

P = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot\scripts\Main.gd"
s = io.open(P, encoding="utf-8").read()


def rep(old, new, tag):
    global s
    assert old in s, f"锚点未找到: {tag}"
    s = s.replace(old, new, 1)
    print("OK  " + tag)


# 1) 资源与状态
rep(
    "var tex: Dictionary = {}",
    "var tex: Dictionary = {}\n## 海报风场上立绘\nvar poster_tall: Dictionary = {}\n## 海报风卡面头像\nvar poster_face: Dictionary = {}",
    "海报资源字典",
)

rep(
    "var gm_mode := false",
    "var gm_mode := false\n## 美术风格：cut = 原版抠图立绘，poster = 海报风\nvar art_style := \"cut\"",
    "art_style 变量",
)

# 2) 加载
rep(
    """		var path := "res://assets/cut/%s.png" % key
		if ResourceLoader.exists(path):
			tex[key] = load(path)""",
    """		var path := "res://assets/cut/%s.png" % key
		if ResourceLoader.exists(path):
			tex[key] = load(path)
		var p_tall := "res://assets/posters/%s-tall.png" % key
		if ResourceLoader.exists(p_tall):
			poster_tall[key] = load(p_tall)
		var p_face := "res://assets/posters/%s-face.png" % key
		if ResourceLoader.exists(p_face):
			poster_face[key] = load(p_face)""",
    "加载海报贴图",
)

# 3) 命令行支持 --style=poster
rep(
    '\t\telif arg == "--gm=1":\n\t\t\tgm_mode = true',
    '\t\telif arg == "--gm=1":\n\t\t\tgm_mode = true\n\t\telif arg.begins_with("--style="):\n\t\t\tart_style = arg.substr(8)',
    "命令行支持 --style",
)

# 4) 场上立绘按风格取图
rep(
    """		var w := h
		var t: Texture2D = tex.get(key, null)
		if t != null:
			w = h * (float(t.get_width()) / float(t.get_height()))""",
    """		var w := h
		# 海报风时用海报立绘，原版时用抠图立绘
		var use_poster := art_style == "poster" and poster_tall.has(key)
		var t: Texture2D = poster_tall.get(key, null) if use_poster else tex.get(key, null)
		if t != null:
			w = h * (float(t.get_width()) / float(t.get_height()))""",
    "场上立绘按风格取图",
)

# 5) 海报时加金色描边
rep(
    """		if t != null:
			draw_set_transform(Vector2(px, py), 0.0, Vector2(squash, 2.0 - squash))
			draw_texture_rect(t, Rect2(-w * 0.5, -h, w, h), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:""",
    """		if t != null:
			draw_set_transform(Vector2(px, py), 0.0, Vector2(squash, 2.0 - squash))
			draw_texture_rect(t, Rect2(-w * 0.5, -h, w, h), false)
			if use_poster:
				# 海报相框：金色描边 + 底部压深
				draw_rect(Rect2(-w * 0.5, -h, w, h), Color(1.0, 0.84, 0.47, 0.9), false, 2.5)
				draw_rect(Rect2(-w * 0.5, -h * 0.22, w, h * 0.22), Color(0, 0, 0, 0.22))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:""",
    "场上立绘加相框",
)

# 6) 卡面按风格取图（cover 填充）
rep(
    """		var t: Texture2D = tex.get(key, null)
		if t != null:
			var ih := CARD_H - 20.0
			var iw := ih * (float(t.get_width()) / float(t.get_height()))
			draw_texture_rect(t, Rect2(x + (CARD_W - iw) * 0.5, y + 1.0, iw, ih), false)
		else:""",
    """		var t: Texture2D = poster_face.get(key, null) if art_style == "poster" else tex.get(key, null)
		if t != null:
			if art_style == "poster":
				# cover 方式填满卡片区域
				var bw := CARD_W - 4.0
				var bh := CARD_H - 22.0
				var sc := maxf(bw / float(t.get_width()), bh / float(t.get_height()))
				var dw := float(t.get_width()) * sc
				var dh := float(t.get_height()) * sc
				draw_texture_rect(t, Rect2(x + 2.0 + (bw - dw) * 0.5, y + 2.0 + (bh - dh) * 0.5, dw, dh), false)
			else:
				var ih := CARD_H - 20.0
				var iw := ih * (float(t.get_width()) / float(t.get_height()))
				draw_texture_rect(t, Rect2(x + (CARD_W - iw) * 0.5, y + 1.0, iw, ih), false)
		else:""",
    "卡面按风格取图",
)

# 7) 菜单角色展示按风格取图
rep(
    """		for k in keys:
			if tex.has(k):
				var t: Texture2D = tex[k]
				total_w += ih * (float(t.get_width()) / float(t.get_height())) + gap""",
    """		for k in keys:
			var tk: Texture2D = poster_tall.get(k, tex.get(k, null)) if art_style == "poster" else tex.get(k, null)
			if tk != null:
				total_w += ih * (float(tk.get_width()) / float(tk.get_height())) + gap""",
    "菜单宽度按风格",
)

rep(
    """		for k in keys:
			if not tex.has(k):
				continue
			var t: Texture2D = tex[k]
			var iw := ih * (float(t.get_width()) / float(t.get_height()))
			draw_texture_rect(t, Rect2(x, base_y - ih, iw, ih), false)
			x += iw + gap""",
    """		for k in keys:
			var tk2: Texture2D = poster_tall.get(k, tex.get(k, null)) if art_style == "poster" else tex.get(k, null)
			if tk2 == null:
				continue
			var iw := ih * (float(tk2.get_width()) / float(tk2.get_height()))
			draw_texture_rect(tk2, Rect2(x, base_y - ih, iw, ih), false)
			draw_rect(Rect2(x, base_y - ih, iw, ih), Color(1.0, 0.84, 0.47, 0.85), false, 2.0)
			x += iw + gap""",
    "菜单取图按风格",
)

# 8) 菜单加美术风格按钮
rep(
    """		draw_button(Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0, "普通模式")""",
    """		# 美术风格切换
		var style_y := H * 0.755
		text("美术风格", Vector2(0, style_y + 6.0), 15, Color(0.78, 0.84, 0.90), HORIZONTAL_ALIGNMENT_RIGHT, W * 0.5 - 46.0)
		draw_button(Vector2(W * 0.5 - 30.0, style_y), 128.0, 36.0, "原版立绘",
				Color("7ad0ff") if art_style == "cut" else Color("33404d"),
				Color("08222e") if art_style == "cut" else Color("c8d6e2"))
		draw_button(Vector2(W * 0.5 + 112.0, style_y), 128.0, 36.0, "海报风",
				Color("ffb14d") if art_style == "poster" else Color("33404d"),
				Color("2a1403") if art_style == "poster" else Color("c8d6e2"))

		draw_button(Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0, "普通模式")""",
    "菜单加美术风格按钮",
)

# 9) 点击处理
rep(
    """	if mode == "menu":
		# 普通模式
		if hit_button(pos, Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0):""",
    """	if mode == "menu":
		# 美术风格切换
		var style_y := H * 0.755
		if hit_button(pos, Vector2(W * 0.5 - 30.0, style_y), 128.0, 36.0):
			art_style = "cut"
			return
		if hit_button(pos, Vector2(W * 0.5 + 112.0, style_y), 128.0, 36.0):
			art_style = "poster"
			return
		# 普通模式
		if hit_button(pos, Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0):""",
    "点击切换美术风格",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 美术风格切换完成，行数:", s.count("\n") + 1)
