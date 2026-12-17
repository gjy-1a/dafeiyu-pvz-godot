"""Godot 版：新增「开局阳光」选择。"""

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


# 常量与状态
rep(
    "const START_SUN := 100",
    "const START_SUN := 100\n## 可选的开局阳光档位\nconst SUN_OPTIONS := [100, 500, 2000]",
    "阳光档位常量",
)

rep(
    '## 美术风格：cut = 原版抠图立绘，poster = 海报风\nvar art_style := "cut"',
    '## 美术风格：cut = 原版抠图立绘，poster = 海报风\nvar art_style := "cut"\n## 开局阳光数量\nvar start_sun := START_SUN',
    "start_sun 变量",
)

rep("\tsun = START_SUN", "\tsun = start_sun", "reset_game 使用 start_sun")

# 菜单布局：角色上移、风格行上移、新增阳光行、模式行下移
rep("\t\tvar ih := 132.0", "\t\tvar ih := 124.0", "角色展示尺寸")
rep("\t\tvar base_y := H * 0.62", "\t\tvar base_y := H * 0.575", "角色展示位置")
rep("\t\tvar style_y := H * 0.755", "\t\tvar style_y := H * 0.685", "风格行位置（绘制）")
rep("\tvar style_y := H * 0.755", "\tvar style_y := H * 0.685", "风格行位置（点击）")

# 绘制阳光行
rep(
    '\t\tdraw_button(Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0, "普通模式")',
    '''\t\t# 开局阳光选择
\t\tvar sun_y := H * 0.765
\t\ttext("开局阳光", Vector2(0, sun_y + 5.0), 15, Color(0.78, 0.84, 0.90), HORIZONTAL_ALIGNMENT_RIGHT, W * 0.5 - 152.0)
\t\tfor i in SUN_OPTIONS.size():
\t\t\tvar v: int = SUN_OPTIONS[i]
\t\t\tvar on := start_sun == v
\t\t\tdraw_button(Vector2(W * 0.5 - 40.0 + i * 108.0, sun_y), 96.0, 36.0, str(v),
\t\t\t\t\tColor("9be07a") if on else Color("33404d"),
\t\t\t\t\tColor("0d2a06") if on else Color("c8d6e2"))

\t\tdraw_button(Vector2(W * 0.5 - 115.0, H * 0.855), 200.0, 52.0, "普通模式")''',
    "绘制阳光行",
)

rep(
    '\t\tdraw_button(Vector2(W * 0.5 + 115.0, H * 0.83), 200.0, 52.0, "开挂模式",',
    '\t\tdraw_button(Vector2(W * 0.5 + 115.0, H * 0.855), 200.0, 52.0, "开挂模式",',
    "开挂按钮下移",
)
rep(
    '\t\ttext("开挂模式：阳光无限 · 种植无冷却", Vector2(0, H * 0.83 + 42.0), 14,',
    '\t\ttext("开挂模式：阳光无限 · 种植无冷却", Vector2(0, H * 0.855 + 42.0), 14,',
    "提示文字下移",
)

# 点击：阳光档位
rep(
    "\t\t# 普通模式\n\t\tif hit_button(pos, Vector2(W * 0.5 - 115.0, H * 0.83), 200.0, 52.0):",
    """\t\t# 开局阳光档位
\t\tvar sun_y := H * 0.765
\t\tfor i in SUN_OPTIONS.size():
\t\t\tif hit_button(pos, Vector2(W * 0.5 - 40.0 + i * 108.0, sun_y), 96.0, 36.0):
\t\t\t\tstart_sun = SUN_OPTIONS[i]
\t\t\t\treturn
\t\t# 普通模式
\t\tif hit_button(pos, Vector2(W * 0.5 - 115.0, H * 0.855), 200.0, 52.0):""",
    "点击选择阳光",
)
rep(
    "\t\telif hit_button(pos, Vector2(W * 0.5 + 115.0, H * 0.83), 200.0, 52.0):",
    "\t\telif hit_button(pos, Vector2(W * 0.5 + 115.0, H * 0.855), 200.0, 52.0):",
    "开挂点击坐标",
)

io.open(P, "w", encoding="utf-8", newline="").write(s)
print("\nGodot 开局阳光完成，行数:", s.count("\n") + 1)
