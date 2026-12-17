"""Godot 版：用原版 PvZ 僵尸帧动画替换手绘僵尸。"""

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


# 1) 帧数据与容器
rep(
    "## 精美版全身立绘（透明底）\nvar fine_tex: Dictionary = {}",
    "## 精美版全身立绘（透明底）\nvar fine_tex: Dictionary = {}\n"
    "## 原版僵尸帧动画：{kind: {\"walk\": [...], \"attack\": [...]}}\n"
    "var zombie_tex: Dictionary = {}\n"
    "## 各类型僵尸的帧数（来自 marblexu/PythonPlantsVsZombies 素材）\n"
    "const ZOMBIE_FRAMES := {\n"
    "\t\"normal\": {\"walk\": 22, \"attack\": 21},\n"
    "\t\"cone\": {\"walk\": 21, \"attack\": 11},\n"
    "\t\"bucket\": {\"walk\": 15, \"attack\": 11},\n"
    "\t\"flag\": {\"walk\": 12, \"attack\": 11},\n"
    "}",
    "僵尸帧数表",
)

# 2) 加载
rep(
    """		var p_fine := "res://assets/fine/%s.png" % key
		if ResourceLoader.exists(p_fine):
			fine_tex[key] = load(p_fine)""",
    """		var p_fine := "res://assets/fine/%s.png" % key
		if ResourceLoader.exists(p_fine):
			fine_tex[key] = load(p_fine)""",
    "（精美立绘加载保持）",
)

rep(
    "func _ready() -> void:",
    """## 载入原版僵尸帧动画
func _load_zombie_frames() -> void:
	for kind in ZOMBIE_FRAMES.keys():
		zombie_tex[kind] = {"walk": [], "attack": []}
		for anim in ["walk", "attack"]:
			var n: int = int(ZOMBIE_FRAMES[kind][anim])
			for i in n:
				var path := "res://assets/zombies/%s/%s/%02d.png" % [kind, anim, i]
				if ResourceLoader.exists(path):
					zombie_tex[kind][anim].append(load(path))


func _ready() -> void:""",
    "新增僵尸帧加载函数",
)

# 在 _ready 里调用（放在加载角色贴图之后）
_OLD_READY = '\treset_game()\n\tmode = "menu"\n'
_NEW_READY = '\t_load_zombie_frames()\n\treset_game()\n\tmode = "menu"\n'
rep(_OLD_READY, _NEW_READY, "_ready 调用僵尸帧加载")

# 3) 绘制：插入精灵渲染
rep(
    """		var eating: bool = z["eating"]
		var walk_phase := sin(float(z["chomp"]) * 14.0) if eating else sin(float(z["walk"]) * 4.2)""",
    """		var eating: bool = z["eating"]

		# ---- 原版帧动画渲染 ----
		var frames_kind: Dictionary = zombie_tex.get(String(z["type"]), {})
		if not frames_kind.is_empty():
			var walk_frames: Array = frames_kind.get("walk", [])
			var atk_frames: Array = frames_kind.get("attack", [])
			var use_atk := eating and atk_frames.size() > 0
			var frames: Array = atk_frames if use_atk else walk_frames
			if frames.size() > 0:
				var t_anim := float(z["chomp"]) if eating else float(z["walk"])
				var idx := int(absf(t_anim) * (11.0 if use_atk else 9.0)) % frames.size()
				var ztex: Texture2D = frames[idx]
				if ztex != null:
					var sprite_h := 122.0
					var sprite_w := sprite_h * (float(ztex.get_width()) / float(ztex.get_height()))
					# 影子
					draw_set_transform(Vector2(zx, base_y + 3.0), 0.0, Vector2(1.0, 0.32))
					draw_circle(Vector2.ZERO, 21.0, Color(0, 0, 0, alpha * 0.20))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					# 僵尸本体（死亡时向后倒）
					var fall_rot := -tt * 1.15 if dead else 0.0
					var fall_dy := -tt * 6.0 if dead else 0.0
					draw_set_transform(Vector2(zx, base_y + fall_dy), fall_rot, Vector2.ONE)
					draw_texture_rect(ztex, Rect2(-sprite_w * 0.5, -sprite_h, sprite_w, sprite_h), false)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
					# 血条
					if not dead and float(z["hp"]) < float(z["max_hp"]):
						var ratio := maxf(0.0, float(z["hp"]) / float(z["max_hp"]))
						var bw := 40.0
						rrect(Rect2(zx - bw * 0.5, base_y - 132.0, bw, 6.0), Color(0, 0, 0, 0.55), 3)
						var hp_col := Color("5ad84c") if ratio > 0.6 else (Color("f5c542") if ratio > 0.3 else Color("e8452f"))
						rrect(Rect2(zx - bw * 0.5 + 1.0, base_y - 131.0, (bw - 2.0) * ratio, 4.0), hp_col, 2)
					continue

		var walk_phase := sin(float(z["chomp"]) * 14.0) if eating else sin(float(z["walk"]) * 4.2)""",
    "插入僵尸帧动画渲染",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 僵尸贴图完成，行数:", s.count("\n") + 1)
