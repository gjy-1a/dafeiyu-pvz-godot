"""Godot 版 C 步骤：放置后的简单动作。"""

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


# 1) 种植时初始化动画字段
rep(
    '''		"flash": 0.0,
		"born": 0.0,
	}''',
    '''		"flash": 0.0,
		"born": 0.0,
		"drop": 1.0,     # 落下动作
		"kick": 0.0,     # 出手后坐
		"pulse": 0.0,    # 产出脉冲
		"lunge": 0.0,    # 吞噬前扑
	}''',
    "种植动画字段",
)

# 2) 衰减（植物循环开头）
rep(
    """		if float(p["born"]) < 1.0:
			p["born"] = minf(1.0, float(p["born"]) + dt * 4.0)""",
    """		if float(p["born"]) < 1.0:
			p["born"] = minf(1.0, float(p["born"]) + dt * 4.0)
		if float(p["drop"]) > 0.0:
			p["drop"] = maxf(0.0, float(p["drop"]) - dt / 0.32)
		if float(p["kick"]) > 0.0:
			p["kick"] = maxf(0.0, float(p["kick"]) - dt)
		if float(p["pulse"]) > 0.0:
			p["pulse"] = maxf(0.0, float(p["pulse"]) - dt)
		if float(p["lunge"]) > 0.0:
			p["lunge"] = maxf(0.0, float(p["lunge"]) - dt)""",
    "动画衰减",
)

# 3) 触发
rep(
    '''			add_sun(float(p["x"]) + (randf() - 0.5) * 18.0, float(p["y"]) - 18.0,
					float(p["y"]) + 16.0, int(def["sun_value"]))
			p["flash"] = 0.25''',
    '''			add_sun(float(p["x"]) + (randf() - 0.5) * 18.0, float(p["y"]) - 18.0,
					float(p["y"]) + 16.0, int(def["sun_value"]))
			p["flash"] = 0.25
			p["pulse"] = 0.35''',
    "产出脉冲",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot C-1 完成")
