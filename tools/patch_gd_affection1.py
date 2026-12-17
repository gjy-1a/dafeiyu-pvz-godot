"""Godot 版：好感度系统（存档 + 加成 + 面板 UI）。"""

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


# 1) 数据与函数（放在 PLANT_ORDER 之后）
rep(
    'const PLANT_ORDER := ["deepseek", "qwen", "kimi", "chatgpt", "claude", "gemini", "grok", "glm"]',
    '''const PLANT_ORDER := ["deepseek", "qwen", "kimi", "chatgpt", "claude", "gemini", "grok", "glm"]

# ============================================================
# 角色数据·好感度
# ============================================================

## 升级所需累计好感度（索引 = 等级-1）
const AFFECTION_STEPS := [0, 20, 55, 110, 200]
const AFFECTION_SAVE := "user://affection.cfg"

## 好感度数据：pts[key] = 累计点数
var affection := {"pts": {}, "total_gain": 0.0}

## 升级台词
const AFFECTION_LINES := {
	2: "……好像更熟了一点。",
	3: "今天的配合不错嘛。",
	4: "我会一直在你身边的。",
	5: "把草坪交给我吧，放心。",
}


func affection_lv(key: String) -> int:
	var pts := int(float(affection["pts"].get(key, 0.0)))
	var lv := 1
	for i in range(1, AFFECTION_STEPS.size()):
		if pts >= int(AFFECTION_STEPS[i]):
			lv = i + 1
	return mini(lv, AFFECTION_STEPS.size())


func affection_pts(key: String) -> int:
	return int(float(affection["pts"].get(key, 0.0)))


func affection_next(key: String) -> int:
	var lv := affection_lv(key)
	if lv >= AFFECTION_STEPS.size():
		return -1
	return int(AFFECTION_STEPS[lv])


func affection_stat_mul(key: String) -> float:
	return 1.0 + float(affection_lv(key) - 1) * 0.04


func affection_cd_mul(key: String) -> float:
	return maxf(0.7, 1.0 - float(affection_lv(key) - 1) * 0.03)


func load_affection() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(AFFECTION_SAVE) != OK:
		return
	for k in PLANT_ORDER:
		if cfg.has_section_key("pts", k):
			affection["pts"][k] = maxf(0.0, float(cfg.get_value("pts", k)))
	affection["total_gain"] = float(cfg.get_value("meta", "total_gain", 0.0))


func save_affection() -> void:
	var cfg := ConfigFile.new()
	for k in PLANT_ORDER:
		cfg.set_value("pts", k, float(affection["pts"].get(k, 0.0)))
	cfg.set_value("meta", "total_gain", float(affection["total_gain"]))
	cfg.save(AFFECTION_SAVE)


## 增加好感度，返回是否升级
func affection_gain(key: String, amount: float) -> bool:
	if not PLANTS.has(key):
		return false
	var before := affection_lv(key)
	affection["pts"][key] = float(affection["pts"].get(key, 0.0)) + amount
	affection["total_gain"] = float(affection["total_gain"]) + amount
	var after := affection_lv(key)
	if after > before:
		var def: Dictionary = PLANTS[key]
		banner_text = "%s 的好感度提升到 Lv.%d！%s" % [
				String(def["name"]), after, String(AFFECTION_LINES.get(after, ""))]
		banner_time = 3.2
		sfx("win")
	save_affection()
	return after > before''',
    "好感度数据与存档",
)

# 2) 伤害归因
rep(
    '''func damage_zombie(z: Dictionary, dmg: float) -> void:
	if z["dead"]:
		return''',
    '''func damage_zombie(z: Dictionary, dmg: float, src_key: String = "") -> void:
	if z["dead"]:
		return
	if src_key != "":
		affection_gain(src_key, dmg / 260.0)''',
    "伤害归因",
)

# 3) 炸弹/辣椒归因
rep("				damage_zombie(z, float(def[\"dmg\"]))", "				damage_zombie(z, float(def[\"dmg\"]), String(p[\"key\"]))", "辣椒归因")
rep("				damage_zombie(z, float(def[\"dmg\"]))\n		for i in 30:",
    "				damage_zombie(z, float(def[\"dmg\"]), String(p[\"key\"]))\n		for i in 30:",
    "炸弹归因")

# 4) 子弹来源 + 伤害加成
rep(
    '''					projectiles.append({
						"x": float(p["x"]) + 22.0 + s * 14.0,
						"y": float(p["y"]) - 30.0,
						"row": int(p["row"]),
						"dmg": float(def["dmg"]),
						"freeze": bool(def.get("freeze", false)),
						"speed": 430.0,
					})''',
    '''					projectiles.append({
						"x": float(p["x"]) + 22.0 + s * 14.0,
						"y": float(p["y"]) - 30.0,
						"row": int(p["row"]),
						"dmg": rounded(float(def["dmg"]) * affection_stat_mul(String(p["key"]))),
						"freeze": bool(def.get("freeze", false)),
						"speed": 430.0,
						"src": String(p["key"]),
					})''',
    "子弹加成 + 来源",
)
rep('			damage_zombie(hit_z, float(pr["dmg"]))',
    '			damage_zombie(hit_z, float(pr["dmg"]), String(pr.get("src", "")))',
    "子弹归因")

# 5) Boss 归因
rep(
    '''			boss["hp"] = float(boss["hp"]) - float(pr["dmg"])''',
    '''			boss["hp"] = float(boss["hp"]) - float(pr["dmg"])
			if String(pr.get("src", "")) != "":
				affection_gain(String(pr["src"]), float(pr["dmg"]) / 400.0)''',
    "Boss 归因",
)

# 6) 吞噬 / 种植 / 产阳光 / 冷却加成
rep(
    '''					p["lunge"] = 0.35
					p["kick"] = 0.2
					sfx("eat")''',
    '''					p["lunge"] = 0.35
					p["kick"] = 0.2
					p["chew_t"] = float(def["chew"]) * affection_cd_mul(String(p["key"]))
					affection_gain(String(p["key"]), 3.0)
					sfx("eat")''',
    "吞噬好感",
)
rep(
    '''		"hp": float(def["hp"]),
		"max_hp": float(def["hp"]),''',
    '''		"hp": rounded(float(def["hp"]) * affection_stat_mul(key)),
		"max_hp": rounded(float(def["hp"]) * affection_stat_mul(key)),''',
    "种植血量加成",
)
rep(
    '''				add_sun(float(p["x"]) + (randf() - 0.5) * 18.0, float(p["y"]) - 18.0,
						float(p["y"]) + 16.0, int(def["sun_value"]))''',
    '''				add_sun(float(p["x"]) + (randf() - 0.5) * 18.0, float(p["y"]) - 18.0,
						float(p["y"]) + 16.0, int(round(float(def["sun_value"]) * affection_stat_mul(String(p["key"])))))
				affection_gain(String(p["key"]), 0.4)''',
    "产阳光加成 + 好感",
)
rep(
    '''	grid[row][col] = p''',
    '''	grid[row][col] = p
	affection_gain(key, 1.0)''',
    "种植好感",
)
rep(
    '''		cooldowns[key] = float(def["cd"])''',
    '''		cooldowns[key] = float(def["cd"]) * affection_cd_mul(key)''',
    "冷却加成",
)

# 7) 启动加载
rep(
    "	_load_sfx()",
    "	_load_sfx()\n	load_affection()",
    "启动加载好感度",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 好感度核心完成")
