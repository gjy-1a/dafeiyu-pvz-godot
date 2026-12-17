"""Godot 版：新增第三种美术风格「精美立绘」。"""

import io
import shutil
import os
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

# 复制精美立绘素材
SRC = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz\assets\fine"
DST = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot\assets\fine"
os.makedirs(DST, exist_ok=True)
n = 0
for f in os.listdir(SRC):
    if f.endswith(".png") and not f.startswith("_"):
        shutil.copy2(os.path.join(SRC, f), os.path.join(DST, f))
        n += 1
print(f"已复制 {n} 张精美立绘到 Godot 工程")

P = r"C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot\scripts\Main.gd"
s = io.open(P, encoding="utf-8").read()


def rep(old, new, tag):
    global s
    assert old in s, f"锚点未找到: {tag}"
    s = s.replace(old, new, 1)
    print("OK  " + tag)


# 1) 资源字典
rep(
    "## 海报风卡面头像\nvar poster_face: Dictionary = {}",
    "## 海报风卡面头像\nvar poster_face: Dictionary = {}\n## 精美版全身立绘（透明底）\nvar fine_tex: Dictionary = {}",
    "精美立绘字典",
)

# 2) 加载
rep(
    """		var p_face := "res://assets/posters/%s-face.png" % key
		if ResourceLoader.exists(p_face):
			poster_face[key] = load(p_face)""",
    """		var p_face := "res://assets/posters/%s-face.png" % key
		if ResourceLoader.exists(p_face):
			poster_face[key] = load(p_face)
		var p_fine := "res://assets/fine/%s.png" % key
		if ResourceLoader.exists(p_fine):
			fine_tex[key] = load(p_fine)""",
    "加载精美立绘",
)

# 3) 场上立绘
rep(
    """		# 海报风时用海报立绘，原版时用抠图立绘
		var use_poster := art_style == "poster" and poster_tall.has(key)
		var t: Texture2D = poster_tall.get(key, null) if use_poster else tex.get(key, null)""",
    """		# 三种风格取图：海报风用海报，精美版用全身立绘，原版用抠图立绘
		var use_poster := art_style == "poster" and poster_tall.has(key)
		var use_fine := art_style == "fine" and fine_tex.has(key)
		var t: Texture2D = poster_tall.get(key, null) if use_poster else (
				fine_tex.get(key, null) if use_fine else tex.get(key, null))
		# 精美立绘是全身比例，画得更高
		if use_fine:
			h = float(def["h"]) * 1.45 * (0.55 + 0.45 * ease_out(float(p["born"])))""",
    "场上立绘支持精美风格",
)

# 4) 卡面
rep(
    """		var t: Texture2D = poster_face.get(key, null) if art_style == "poster" else tex.get(key, null)""",
    """		var t: Texture2D = poster_face.get(key, null) if art_style == "poster" else (
				fine_tex.get(key, null) if art_style == "fine" else tex.get(key, null))""",
    "卡面支持精美风格",
)
rep(
    """			else:
				var ih := CARD_H - 20.0
				var iw := ih * (float(t.get_width()) / float(t.get_height()))
				draw_texture_rect(t, Rect2(x + (CARD_W - iw) * 0.5, y + 1.0, iw, ih), false)""",
    """			else:
				var ih := CARD_H - (16.0 if art_style == "fine" else 20.0)
				var iw := ih * (float(t.get_width()) / float(t.get_height()))
				draw_texture_rect(t, Rect2(x + (CARD_W - iw) * 0.5, y + 1.0, iw, ih), false)""",
    "卡面尺寸适配精美风格",
)

# 5) 菜单取图
rep(
    """			var tk: Texture2D = poster_tall.get(k, tex.get(k, null)) if art_style == "poster" else tex.get(k, null)
			if tk != null:
				total_w += ih * (float(tk.get_width()) / float(tk.get_height())) + gap""",
    """			var tk: Texture2D = _menu_tex(k)
			if tk != null:
				total_w += ih * (float(tk.get_width()) / float(tk.get_height())) + gap""",
    "菜单宽度支持三风格",
)
rep(
    """			var tk2: Texture2D = poster_tall.get(k, tex.get(k, null)) if art_style == "poster" else tex.get(k, null)
			if tk2 == null:
				continue""",
    """			var tk2: Texture2D = _menu_tex(k)
			if tk2 == null:
				continue""",
    "菜单取图支持三风格",
)

# 6) 菜单工具函数
rep(
    "func draw_overlays() -> void:",
    """## 按当前美术风格取选角界面用的贴图
func _menu_tex(key: String) -> Texture2D:
	if art_style == "poster":
		return poster_tall.get(key, tex.get(key, null))
	if art_style == "fine":
		return fine_tex.get(key, tex.get(key, null))
	return tex.get(key, null)


func draw_overlays() -> void:""",
    "新增 _menu_tex 辅助函数",
)

# 7) 三个风格按钮
rep(
    """		draw_button(Vector2(W * 0.5 - 30.0, style_y), 128.0, 36.0, "原版立绘",
				Color("7ad0ff") if art_style == "cut" else Color("33404d"),
				Color("08222e") if art_style == "cut" else Color("c8d6e2"))
		draw_button(Vector2(W * 0.5 + 112.0, style_y), 128.0, 36.0, "海报风",
				Color("ffb14d") if art_style == "poster" else Color("33404d"),
				Color("2a1403") if art_style == "poster" else Color("c8d6e2"))""",
    """		# 三个风格按钮排成一行
		var style_opts := [["cut", "原版立绘", Color("7ad0ff"), Color("08222e")],
				["poster", "海报风", Color("ffb14d"), Color("2a1403")],
				["fine", "精美立绘", Color("e3a6ff"), Color("22092e")]]
		var sbw := 112.0
		var sgap := 8.0
		var style_start := W * 0.5 - (sbw * 3.0 + sgap * 2.0) * 0.5 + sbw * 0.5 + 24.0
		for si in style_opts.size():
			var opt: Array = style_opts[si]
			var on: bool = art_style == String(opt[0])
			draw_button(Vector2(style_start + si * (sbw + sgap), style_y), sbw, 36.0, String(opt[1]),
					opt[2] if on else Color("33404d"),
					opt[3] if on else Color("c8d6e2"))""",
    "菜单三个风格按钮",
)
rep(
    """		text("美术风格", Vector2(0, style_y + 6.0), 15, Color(0.78, 0.84, 0.90), HORIZONTAL_ALIGNMENT_RIGHT, W * 0.5 - 102.0)""",
    """		text("美术风格", Vector2(0, style_y + 6.0), 15, Color(0.78, 0.84, 0.90),
				HORIZONTAL_ALIGNMENT_RIGHT, W * 0.5 - 152.0)""",
    "美术风格标签位置",
)

# 8) 点击三风格
rep(
    """		if hit_button(pos, Vector2(W * 0.5 - 30.0, style_y), 128.0, 36.0):
			art_style = "cut"
			return
		if hit_button(pos, Vector2(W * 0.5 + 112.0, style_y), 128.0, 36.0):
			art_style = "poster"
			return""",
    """		var s_keys := ["cut", "poster", "fine"]
		var sbw2 := 112.0
		var sgap2 := 8.0
		var s_start := W * 0.5 - (sbw2 * 3.0 + sgap2 * 2.0) * 0.5 + sbw2 * 0.5 + 24.0
		for si2 in s_keys.size():
			if hit_button(pos, Vector2(s_start + si2 * (sbw2 + sgap2), style_y), sbw2, 36.0):
				art_style = String(s_keys[si2])
				return""",
    "点击三风格",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 精美立绘完成，行数:", s.count("\n") + 1)
