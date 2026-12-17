"""Godot 版：新增第二关「僵王博士」Boss 关。"""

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


# 1) 常量
rep(
    "const WAVES := [",
    """## 第二关：僵王博士
const BOSS_CFG := {
	"hp": 20000.0,
	"width": 300.0,
	"summon_every": 9.0,
	"summon_count": 3,
	"stomp_every": 12.5,
	"fire_every": 15.5,
}
## 关卡列表
const LEVELS := [
	{"name": "第一关", "sub": "常规进攻", "boss": false},
	{"name": "第二关", "sub": "僵王博士", "boss": true},
]

const WAVES := [""",
    "Boss 与关卡常量",
)

# 2) 状态变量
rep(
    "var wave_index := 0",
    "## 当前关卡：1 = 第一关，2 = 第二关（僵王博士）\nvar level := 1\n## Boss 状态（字典）或 null\nvar boss = null\n## 砸地震屏强度\nvar boss_shake := 0.0\n## Boss 贴图\nvar boss_tex: Texture2D = null\nvar wave_index := 0",
    "关卡与 Boss 变量",
)

# 3) 加载 Boss 贴图
rep(
    "	_load_zombie_frames()",
    "	_load_zombie_frames()\n	if ResourceLoader.exists(\"res://assets/boss/boss.png\"):\n		boss_tex = load(\"res://assets/boss/boss.png\")",
    "加载 Boss 贴图",
)

# 4) reset_game
rep(
    "	wave_index = 0",
    """	boss = null
	boss_shake = 0.0
	if level == 2:
		boss = {
			"hp": float(BOSS_CFG["hp"]), "max_hp": float(BOSS_CFG["hp"]),
			"x": LAWN_X + LAWN_W + 24.0,
			"y": LAWN_Y + LAWN_H * 0.5,
			"t": 0.0, "flash": 0.0,
			"summon_t": 5.0, "stomp_t": 9.0, "fire_t": 12.0,
			"dead": false, "death_t": 0.0,
		}
		banner_text = "僵王博士来袭！"
		banner_time = 3.0
	wave_index = 0""",
    "reset_game 初始化 Boss",
)

# 5) 波次仅第一关
rep(
    "	while wave_index < WAVES.size() and game_time >= float(WAVES[wave_index][\"at\"]):",
    "	while level == 1 and wave_index < WAVES.size() and game_time >= float(WAVES[wave_index][\"at\"]):",
    "波次仅第一关",
)

# 6) Boss 更新调用
rep(
    "	# 波次调度",
    "	if boss_shake > 0.0:\n		boss_shake = maxf(0.0, boss_shake - dt * 2.0)\n	if boss != null:\n		update_boss(dt)\n\n	# 波次调度",
    "Boss 更新调用",
)

# 7) 子弹：火球 + 打 Boss
rep(
    "		if float(pr[\"x\"]) > LAWN_X + LAWN_W + 40.0:\n			projectiles.erase(pr)\n			continue",
    """		if float(pr["x"]) > LAWN_X + LAWN_W + 40.0:
			projectiles.erase(pr)
			continue
		# Boss 火球：沿途烧毁植物，最多 3 棵
		if bool(pr.get("fire", false)):
			var burn = null
			for pl in plants:
				if int(pl["row"]) != int(pr["row"]):
					continue
				if float(pr["x"]) <= float(pl["x"]) + 30.0 and float(pr["x"]) >= float(pl["x"]) - 30.0:
					burn = pl
					break
			if burn != null:
				remove_plant(burn)
				pr["hits"] = int(pr.get("hits", 0)) + 1
				burst(float(pr["x"]), float(pr["y"]), Color("ff9a3d"), 12, 1.6)
				if int(pr["hits"]) >= 3:
					projectiles.erase(pr)
					continue
			if float(pr["x"]) < LAWN_X - 40.0:
				projectiles.erase(pr)
				continue
			continue
		# 打到 Boss
		if boss != null and not bool(boss["dead"]) and float(pr["x"]) >= float(boss["x"]) - 70.0:
			boss["hp"] = float(boss["hp"]) - float(pr["dmg"])
			boss["flash"] = 0.12
			projectiles.erase(pr)
			burst(float(pr["x"]), float(pr["y"]),
					Color("8fd8ff") if bool(pr["freeze"]) else Color("b6e37a"), 4, 1.0)
			if float(boss["hp"]) <= 0.0:
				boss["hp"] = 0.0
				boss["dead"] = true
				boss["death_t"] = 0.0
				banner_text = "僵王博士倒下了！"
				banner_time = 3.0
			continue""",
    "火球与打 Boss",
)

# 8) 胜利条件
rep(
    """	if wave_index >= WAVES.size() and zombies.is_empty() and spawned_total >= total_zombies:
		mode = "win\"""",
    """	if level == 2:
		if boss != null and bool(boss["dead"]) and float(boss["death_t"]) > 1.8:
			mode = "win"
	elif wave_index >= WAVES.size() and zombies.is_empty() and spawned_total >= total_zombies:
		mode = "win\"""",
    "胜利条件区分关卡",
)

# 9) Boss 逻辑与绘制函数
rep(
    "func spawn_zombie(ztype: String, _delay: float) -> void:",
    """## Boss 行为：召唤 / 砸地 / 火球
func update_boss(dt: float) -> void:
	var b: Dictionary = boss
	b["t"] = float(b["t"]) + dt
	if float(b["flash"]) > 0.0:
		b["flash"] = float(b["flash"]) - dt
	if bool(b["dead"]):
		b["death_t"] = float(b["death_t"]) + dt
		return

	# 召唤僵尸
	b["summon_t"] = float(b["summon_t"]) - dt
	if float(b["summon_t"]) <= 0.0:
		b["summon_t"] = float(BOSS_CFG["summon_every"])
		var pool := ["normal", "normal", "cone", "bucket", "flag"]
		for i in int(BOSS_CFG["summon_count"]):
			spawn_zombie(pool[randi() % pool.size()], 0.0)
		banner_text = "僵王博士召唤了僵尸！"
		banner_time = 1.8

	# 砸地：清空一整行植物
	b["stomp_t"] = float(b["stomp_t"]) - dt
	if float(b["stomp_t"]) <= 0.0:
		b["stomp_t"] = float(BOSS_CFG["stomp_every"])
		var row := randi_range(0, ROWS - 1)
		for pl in plants.duplicate():
			if int(pl["row"]) == row:
				remove_plant(pl)
		boss_shake = 0.6
		for i in 20:
			burst(LAWN_X + randf() * LAWN_W, LAWN_Y + row * CELL_H + CELL_H * 0.7,
					Color("c9a227"), 3, 1.4)
		banner_text = "僵王博士砸平了第 %d 行！" % (row + 1)
		banner_time = 1.8

	# 火球
	b["fire_t"] = float(b["fire_t"]) - dt
	if float(b["fire_t"]) <= 0.0:
		b["fire_t"] = float(BOSS_CFG["fire_every"])
		var row2 := randi_range(0, ROWS - 1)
		projectiles.append({
			"x": float(b["x"]) - 90.0,
			"y": LAWN_Y + row2 * CELL_H + CELL_H * 0.5,
			"row": row2, "speed": -300.0, "dmg": 0.0,
			"freeze": false, "fire": true, "hits": 0,
		})
		banner_text = "小心僵王火球！"
		banner_time = 1.4


## 绘制僵王博士本体
func draw_boss() -> void:
	if boss == null:
		return
	var b: Dictionary = boss
	var bw: float = float(BOSS_CFG["width"])
	var bh := bw * 640.0 / 520.0
	var bob := sin(float(b["t"]) * 1.8) * 6.0
	var shake := 0.0
	if boss_shake > 0.0:
		shake = (randf() - 0.5) * 14.0 * boss_shake
	var alpha := 1.0
	var rot := 0.0
	if bool(b["dead"]):
		alpha = maxf(0.0, 1.0 - float(b["death_t"]) / 1.8)
		rot = minf(0.9, float(b["death_t"]) * 0.6)
	var sc := 1.04 if float(b["flash"]) > 0.0 else 1.0
	draw_set_transform(Vector2(float(b["x"]) + shake, float(b["y"]) + bob), rot, Vector2(sc, sc))
	if boss_tex != null:
		draw_texture_rect(boss_tex, Rect2(-bw * 0.5, -bh * 0.5, bw, bh), false, Color(1, 1, 1, alpha))
	else:
		draw_rect(Rect2(-bw * 0.5, -bh * 0.5, bw, bh), Color(0.36, 0.39, 0.42, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 绘制 Boss 血条（最上层）
func draw_boss_bar() -> void:
	if boss == null or bool(boss["dead"]):
		return
	var bar_w := 340.0
	var bar_h := 18.0
	var bx := LAWN_X + LAWN_W * 0.5 - bar_w * 0.5
	var by := LAWN_Y + 10.0
	rrect(Rect2(bx - 3.0, by - 3.0, bar_w + 6.0, bar_h + 6.0), Color(0, 0, 0, 0.6), 9)
	rrect(Rect2(bx, by, bar_w, bar_h), Color(0.24, 0.04, 0.04, 0.9), 7)
	var ratio := maxf(0.0, float(boss["hp"]) / float(boss["max_hp"]))
	rrect(Rect2(bx + 1.0, by + 1.0, maxf(0.0, (bar_w - 2.0) * ratio), bar_h - 2.0), Color("f2622f"), 6)
	text("僵王博士  %d / %d" % [int(ceil(float(boss["hp"]))), int(float(boss["max_hp"]))],
			Vector2(bx, by - 4.0), 13, Color("ffe9c9"), HORIZONTAL_ALIGNMENT_CENTER, bar_w)


func spawn_zombie(ztype: String, _delay: float) -> void:""",
    "Boss 逻辑与绘制函数",
)

# 10) 绘制顺序
rep(
    "	draw_mowers()\n	draw_plants()",
    "	draw_mowers()\n	draw_boss()\n	draw_plants()",
    "绘制 Boss",
)
rep(
    "	draw_particles()\n	draw_seedbar()",
    "	draw_particles()\n	draw_boss_bar()\n	draw_seedbar()",
    "Boss 血条置顶",
)

# 11) 顶栏进度：Boss 关显示血量
rep(
    """	var prog := clampf(float(spawned_total) / float(max(total_zombies, 1)), 0.0, 1.0)""",
    """	var is_boss_level := level == 2 and boss != null
	var prog := clampf(float(boss["hp"]) / float(boss["max_hp"]), 0.0, 1.0) if is_boss_level else clampf(float(spawned_total) / float(max(total_zombies, 1)), 0.0, 1.0)""",
    "顶栏进度改血量",
)
rep(
    """	text("僵尸进度", Vector2(bar_x, SEEDBAR_H * 0.5 - 4.0), 11, Color("d9c9a3"))""",
    """	text("僵王博士血量" if is_boss_level else "僵尸进度", Vector2(bar_x, SEEDBAR_H * 0.5 - 4.0), 11,
			Color("ffb37a") if is_boss_level else Color("d9c9a3"))""",
    "顶栏文字",
)

# 12) 胜利文案
rep(
    '	text("草坪守住了！", Vector2(0, H * 0.34), 50, Color("7ed957"),',
    '	text("僵王博士被击败！" if level == 2 else "草坪守住了！", Vector2(0, H * 0.34), 50, Color("7ed957"),',
    "胜利文案",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot Boss 关完成，行数:", s.count("\n") + 1)
