# HANDOFF.md — 《大肥鱼大战僵尸》八角色详情页项目交接文档

> 本交接文档供新对话或协作者在零前置上下文的情况下无缝接手本工程。文档仅记录已核实的工程现状、架构设计、验证命令、Git 提交与后续开发红线。

---

## 1. 项目背景、技术栈与工程路径

- **游戏名称**：《大肥鱼大战僵尸》（离线单机塔防 + 角色好感养成 + 剧情阅读）
- **引擎与版本**：Godot Engine `4.7.2-stable`（`GL Compatibility` 渲染器，GDScript 4.x）
- **目标平台与画布**：Android 横屏 + Windows 桌面；逻辑画布 `1000 × 640`（`canvas_items` 等比缩放适配，支持 16:9 / 20:9 等宽屏，`pointing/emulate_mouse_from_touch=false` 避免安卓触摸与鼠标双触发）
- **本地工程根目录**：`C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot`
- **主场景**：`res://Main.tscn`（单 `Node2D` 节点挂载 `res://scripts/Main.gd`，全部 UI 与游戏画面通过自定义 `_draw()` 绘制）
- **本地工具路径**：
  - Godot 控制台版：`C:\Users\egg\Documents\deepseek-harness\default-workspace\tools\Godot_v4.7.2-stable_win64_console.exe`
  - Godot 桌面版：`C:\Users\egg\Documents\deepseek-harness\default-workspace\tools\Godot_v4.7.2-stable_win64.exe`
  - Android 打包环境（JDK 17 / Android SDK / 4.7.2 导出模板 / `debug.keystore` / `build-apk.ps1`）：`C:\Users\egg\Documents\deepseek-harness\default-workspace\tools\android-build\`
  - 原始功能方案文档：`c:\Users\egg\Documents\xwechat_files\wxid_sk2suidpjtbf22_1303\msg\file\2026-12\八角色详情页功能方案_Antigravity.md`
  - 阶段 0 原始脚本备份：`C:\Users\egg\.gemini\antigravity\brain\e4bbcddc-93b0-410d-97af-1ec8bb9ee8a6\scratch\phase0_backup\scripts\`

---

## 2. 已完成的全部功能与开发阶段

按照《八角色详情页功能方案》严格分阶段实施，**阶段 0 至阶段 4 已全部完成**，全量自动化自检 **237 / 237 PASS**，并完成 Android 调试测试 APK 导出校验。

### 已实现核心功能（全员 8 位角色覆盖，无任何虚假占位按钮）
1. **四个好感互动按钮**（每角色每日独立首奖，免费项可重玩，收过首奖后按钮文案切换为「再聊聊 / 再摸摸 / 再去看看」）：
   - **和她聊天（`chat`，首奖 +20）**：每人 3 个话题（共 24 话题 / 48 分支），前两次不重复抽题；打开/取消/未选前不加分，仅到达分支末句结算；保存选择记忆，下次进入详情优先触发对应回访。
   - **赠送礼物（`present`，首赠 +40 = 基础 25 + 首赠 15，同日再赠 +25）**：通用礼物「手写便笺」+ 每人 1 件专属礼物（共 16 组回应）；确认弹窗展示心意代币余额、消耗与预计收益，需点击「确认送出」；与旧资料页「送心意（+25）」共用同一扣款核心，绝不叠加发放 `25+40`；0 币时提示「通关可获得心意代币」。
   - **轻抚她的头（`pat`，首奖 +30）**：默认进入头部椭圆引导，支持轻点或单次按下滑过头部区域（按压到抬起只结算一次，连续滑动不重复结算），轻点空白取消；每人 3 条轮换反应（共 24 条）；支持设置开启「点按钮直接轻抚」；24 套外观各自独立标定归一化头部椭圆。
   - **一起看风景（`view`，首奖 +50）**：全屏短场景并收起两侧面板；开场按已有聊天记忆分支；遇到双结局选项无条件暂停计时；支持「直接看结尾」与「返回」（中途返回不扣次数）；到达结局结算并生成文字纪念卡（共 8 风景 / 16 张纪念卡），次日重进详情优先播风景回访。
2. **顶部礼盒与四档好感奖励**（替代原 `gem/art/dress/orb` 占位数字）：
   - `Lv.2 (80)` 本角色「日常装」、`Lv.4 (400)` 本角色「礼装」、`Lv.6 (1100)` 本角色「夜景相框」、`Lv.9 (3000)` 专属「值班结束短笺」+ 动态主页问候。
   - 礼盒内含「好感奖励（支持单领/一键领取，幂等不重发，不强制换装）」与「纪念册（Lv.1 起可用，支持夜景相框预览、重看纪念卡不加分、空状态引导看风景）」。有未领奖励时礼盒右上显示红点。
   - 好感度 3000–3999 显示 `Lv.9 · 距第九章还差 N`，4000 起沿用原溢出与徽章规则。
3. **语音鉴赏（`voice` 页签）**：
   - 全员正篇共 **466 条**（大肥鱼 90 / ChatGPT 50 / Claude 50 / Gemini 55 / Grok 67 / Kimi 53 / 智谱GLM 46 / 通义千问 55），严格按整数 `(chapter, line_idx)` 排序，大肥鱼不双计旧 MP3、不混入 `boost_*`。
   - 权限复用原章节解锁逻辑（ch1–ch8 对应 Lv.2–Lv.9，ch9 严格 `pts >= 4000`）；未解锁章节隐藏原文、收藏与音频入口；首次播放某章轻提示「含第 X 章剧情」。
   - 支持「全部 / 收藏」、章筛选、单句 / 连播（列表末尾停止、每次重查权限、版本号防失效回调）、快速连点防串音、离页/切人/退后台自动停音、有界 LRU 音频缓存（上限 16）。
4. **换装（`dress` 页签）**：
   - 8 角色 × 3 外观（原画 / `cut` 日常装 / `fine` 礼装）= **24 套外观状态**。
   - 严格按「干净主题底图 → 单人物立绘 → 光点特效 → UI → 弹窗」合成，绝不把新立绘叠在已含人物的原画上；支持未解锁试穿、返回撤销预览、确认穿戴、一键恢复默认；仅作用于详情页与看风景，不影响剧情插图、战斗卡面和双方皮肤。
   - 大肥鱼兼容：`bg_deepseek.png` 原画含烘焙旧 UI，在详情主界面用不透明底板干净遮盖并保留左下 Q 版头像；进入看风景时自动切至独立晴空泡泡底图 + `fine/deepseek.png` 单人物立绘。
5. **设置（`setting` 页签）**：
   - 全局声音：BGM / SFX / Voice 三路独立滑条 + 静音开关（调 BGM 不重置播放位置；关闭语音立即停播；`--mute` 与 `--voiceoff=1` 仅本次有效不覆盖存档）。
   - 全局阅读：打字速度 4 档（慢 18 / 标准 30 / 快速 60 / 瞬显），同步作用于详情对话与剧情阅读器（`baked` 行不受影响）。
   - 全局操作：减少动效、点按钮直接轻抚、风景自动推进（遇选项必停）。
   - 分角色设置：Lv.9 专属主页问候开关；「恢复默认偏好设置」只重置偏好，保留好感、服装、奖励、回忆与剧情。

---

## 3. 核心文件结构与模块职责

| 文件路径 | 行数 / 大小 | 核心职责 |
|---|---:|---|
| `scripts/Main.gd` | 10,719 行 / ~428 KB | 主场景控制器：战斗/塔防/BOSS/无尽/剧情阅读器/原好感系统/原子存档 `save_affection_atomic`、`import_save`、`export_save`/输入路由 `_input`、`_notification`/全量 228 项自动化自检 `run_selftest()`。 |
| `scripts/DetailContent.gd` | 1,681 行 / ~63 KB | 纯数据配置与静态校验器：通用礼物、四档奖励、互动元数据、全 8 位角色内容表（主题色与干净底图风格、专属礼物、3 话题/6 分支、轻抚、双结局风景、Lv.9 记忆联动短笺与问候、3 外观配置与独立 `head_norm` 头部椭圆）及 `validate_role()`。 |
| `scripts/DetailState.gd` | 882 行 / ~31 KB | 持久化状态与核心业务引擎：统一事务结算（`settle_interaction`、`settle_heart_token`、`claim_rewards`）、操作 ID 幂等、防时钟回拨日期判定、满级彩蛋「体验模式」影子状态隔离、466 条语音索引/排序/权限/LRU 缓存（上限 16）、全局偏好与 `affection.cfg` 分区序列化、`dafeiyu-save` v4 导出与 v3 兼容导入。 |
| `scripts/DetailUI.gd` | 2,316 行 / ~97 KB | 详情页全套渲染与交互层：干净底图与单人物合成、顶栏/左页签/右面板/对话框绘制、聊天选项、送礼确认、轻抚手势追踪、全屏风景与纪念卡、礼盒与纪念册、语音鉴赏、换装预览、设置面板；最高层模态优先拦截触摸/拖动/滚轮，返回键层级栈 `handle_back()`。 |
| `scripts/CharacterStories.gd` | ~132 KB | 非大肥鱼 7 位角色的 9 章剧情数据（保留未改动）。 |
| `scripts/DialogueVoiceMap.gd` | ~102 KB | 全角色 473 条语音映射（466 正篇 + 7 大肥鱼彩蛋，保留未改动）。 |
| `CHANGELOG_DETAIL.md` | 55 行 | 阶段 0–4 提交历史、八角色内容覆盖表、存档说明与实测/未验证项清单。 |

> **关键依赖注意**：`Main.gd`、`DetailState.gd`、`DetailUI.gd` 之间统一使用 `const ... := preload("res://scripts/....gd")` 引用，**不要改回依赖全局 `class_name` 缓存**，否则无头 CLI 环境下未先打开编辑器会导致解析失败。

---

## 4. 存档机制、兼容性与特殊注意事项

1. **统一配置文件**：`user://affection.cfg`（Windows 桌面版通过 `project.godot` 配置 `custom_user_dir_name="DafeiyuPVZ"` 落在 `%APPDATA%\DafeiyuPVZ\`；通过 `启动游戏-Godot版.bat` 启动时落在工程内 `game-data\Roaming\DafeiyuPVZ\`）。
   - 原有分区：`[pts]`、`[meta]`、`[daily]`、`[daily_used]`（保留原有格式与含义，战斗每日首用 `+8` 与本局 `session_gain` 绝不与详情互动混记）。
   - 新增分区：`[detail_meta]`、`[detail_prefs]`、`[detail_roles]`（单次提交，确保点数、代币、首奖、奖励、记忆、收藏、外观、设置同步落盘）。
2. **原子写入与坏档恢复（`save_affection_atomic`）**：
   - 写入 `user://affection.cfg.tmp` → 重新 `load` 校验核心分区（`pts`、`meta`、`tokens`、`detail_meta`、`detail_prefs`）→ 轮转备份 `user://affection.cfg.bak` → 通过 `DirAccess.rename_absolute` 原子替换正式档（Windows 目标存在时先移至 `.old`，换入失败立即把 `.old` 恢复回正式档）。
   - `load_affection()` 检测到主档丢失或损坏时，自动按 `.old` → `.bak` 顺序恢复并重写主档。
3. **导入导出（`dafeiyu-save` v4，向后兼容 v3）**：
   - `export_save()` 导出 `"ver": 4` 并含 `"detail"` 分区；若处于满级彩蛋模式，仅导出真实快照点数与真实 `detail` 进度，绝不把 `102999` 临时满级写入导出档。
   - `import_save()` 必须在修改任何内存前通过 `_validate_import_dict()` 严格校验（`kind`、`ver ∈ [1,4]` 整数、非空有效角色非负 `pts`、非负 `tokens`、`total_gain`、v4 必填 `detail` 字典）。校验失败直接返回错误，绝不清空原档。
   - 写盘前先快照全部内存并备份正式档至 `user://affection_pre_import.bak`；若 `save_affection_atomic()` 失败则全量回滚内存并返回错误。
   - 导入 v3 旧档时保留原好感与代币，并重置 `detail` 为干净默认态，不跨存档混入收集权益。
4. **满级彩蛋「体验模式」（`aff_boost_mode`）**：
   - 严禁靠好感分数猜测是否彩蛋，必须读 `host.aff_boost_mode`。
   - 开启时所有新互动进入 `trial_roles` 影子态，不扣币、不发真奖励、不污染真实首奖/回忆/收藏/穿戴，且 **`import_save()` 明确禁止导入**；关闭彩蛋时停止音频、丢弃 `trial_roles`、恢复 `aff_boost.cfg` 真实快照并重算权限。
5. **自然日与防时钟回拨**：
   - `DetailState.effective_date()` 对比 `meta["last_settle_date"]`，仅当日历严格前进时刷新每日首奖；系统时间回拨时维持较晚日期，禁止反复刷每日首奖。

---

## 5. 测试方法、启动命令与 APK 导出方法

### 5.1 运行完整自动化自检（237 / 237，务必使用隔离 `APPDATA`）
```powershell
$proj = "C:\Users\egg\Documents\deepseek-harness\default-workspace\dafeiyu-pvz-godot"
$godot = "C:\Users\egg\Documents\deepseek-harness\default-workspace\tools\Godot_v4.7.2-stable_win64_console.exe"
$iso = "C:\Users\egg\Documents\deepseek-harness\default-workspace\tools\godot-userdata-iso-test"
New-Item -ItemType Directory -Force -Path "$iso\DafeiyuPVZ\logs" | Out-Null
$env:APPDATA = $iso
& $godot --headless --path $proj -- --selftest=1 --mute
```
> **注意**：不要把隔离 `APPDATA` 指到带点号的目录（如 `.gemini` 下），Godot 在 Windows 下 `make_dir_recursive` 可能报错；请放在普通路径（如 `tools\godot-userdata-*`）。

### 5.2 快速启动游戏或截取指定角色/页签界面
- **桌面试玩**：双击运行 `启动游戏-Godot版.bat`，或直接 `& $godot --path $proj`
- **命令行直达详情页与截图**（支持 `--detail=1`、`--char=<id>`、`--pts=<n>`、`--tokens=<n>`、`--detailtab=interact|story|voice|dress|setting`、`--detailact=chat|present|pat|view|gift`、`--outfit=default|daily|formal`、`--shot=<png路径>`、`--shot-frames=8`、`--nointro=1`、`--mute`）：
```powershell
& $godot --path $proj -- --nointro=1 --detail=1 --char=kimi --pts=400 --detailtab=dress --outfit=daily --shot="$proj\shots\test.png" --shot-frames=8 --mute
```

### 5.3 导出 Android 调试测试 APK（不自动发布）
```powershell
$WS = "C:\Users\egg\Documents\deepseek-harness\default-workspace"
$PROJ = "$WS\dafeiyu-pvz-godot"
$GODOT = "$WS\tools\Godot_v4.7.2-stable_win64_console.exe"
$APK_OUT = "$PROJ\build\dafeiyu-pvz-test.apk"
$env:APPDATA = "$PROJ\game-data\Roaming"
$env:LOCALAPPDATA = "$PROJ\game-data\Local"
$env:TMP = "$WS\tools\tmp"
$env:TEMP = "$WS\tools\tmp"
& $GODOT --headless --path $PROJ --export-debug "Android" $APK_OUT
```
- 当前已导出并校验通过的本地测试包：`build\dafeiyu-pvz-test.apk`（289.13 MB，`build/` 已在 `.gitignore` 中忽略）。
- 完整脚本参考：`tools\android-build\build-apk.ps1`（注意该脚本第 57 行会复制到 `dafeiyu-pvz\dafeiyu-pvz.apk`，仅做本地测试时请勿自动覆盖发布目录）。

---

## 6. GitHub 仓库地址与最新提交

- **仓库地址（Public）**：https://github.com/gjy-1a/dafeiyu-pvz-godot
- **已授权账号**：`gjy-1a`（本机已安装 `gh` v2.108.0 并完成 `gh auth setup-git`）
- **默认分支**：`main`（同步追踪 `origin/main`）
- **提交历史（从新到旧，均独立可回退）**：
  - `ce963ae` — `docs(phase4): add script UIDs and Phase 0-4 delivery changelog (228/228 pass + debug APK verified)`（创建本 `HANDOFF.md` 前的最新提交）
  - `ea15e5d` — `feat(phase3): add remaining 6 roles (24 topics, 466 voices, 24 outfits & hitboxes) + 228/228 selftest`
  - `71063c5` — `feat(phase2): integrate DeepSeek compatibility, clean scenic fallback & 90-voice dedup`
  - `6114ad1` — `fix(phase1): harden import/atomic save, block boost import, fix preview touch priority & remove hardcoded Kimi strings`
  - `6ea4ec7` — `feat: add dafeiyu-pvz-godot source project with Phase 1 Kimi detail page`
- **`.gitignore` 已排除**：`.godot/`、`build/`、`shots/`、`game-data/`、`export_templates/`、`*.tmp`、`*.bak`、`*.log`、`*.keystore`、`*.jks`。

---

## 7. 尚未完成的任务与已知问题

### 尚未完成 / 待用户实机验证
1. **Android 真机手测**：当前开发机未连接实体 Android 设备，待将 `build\dafeiyu-pvz-test.apk` 安装到真机上实测：
   - 16:9 / 20:9 屏幕下的实际触摸手感与黑边点击屏蔽；
   - 物理/手势返回键在「纪念卡预览 → 礼盒/弹窗 → 子页签 → 详情页 → 角色面板」的逐层退回；
   - 外放扬声器下 BGM、SFX、466 条语音的音量平衡与切后台自动停音。
2. **GPT / 外部智能体复审终版**：`6114ad1` 修复及阶段 2–4 提交已全部推送至 GitHub，后续如用户带来新审查意见，按本交接文档直接定位修改即可。
3. **美术/内容后续扩展（非首版范围）**：首版换装复用 `cut`（Q 版）与 `fine`（精细全身像）两套透明立绘；若后续要补同画风换装立绘、新语音或额外聊天话题，直接在 `DetailContent.gd` 的对应角色配置下增补即可。

### 已知注意点 / 边界现象
- 无头运行 Godot 时 stderr 会固定打印一行 `ERROR: Failed to read the root certificate store.`，属 Windows 无头环境正常提示，不影响功能与退出码。
- `run_selftest()` 中刻意触发一次坏 JSON 导入测试（`import_save("{not-json!!!")`），Godot 内置 `JSON.parse_string` 会在日志里打印一条 `ERROR: Parse JSON failed`，属于预期测试日志。
- `assets/detail/layout.json` 是旧导出残留文件（礼盒坐标与代码不一致），**实际绘制与点击全部以 `Main.gd` 中的 `DETAIL_LAYOUT` 为唯一真源**，切勿误读 `layout.json`。

---

## 8. 后续开发必须遵循的约束

1. **禁止改包重签**：一切修改必须在 Godot 源工程 `dafeiyu-pvz-godot` 内完成，再用 Godot 导出 APK，严禁直接解包修改或重签外部 APK。
2. **禁止虚假占位功能**：所有界面按钮与页签必须具备真实逻辑与状态反馈，不得出现“敬请期待/功能暂未开放”式占位按钮。
3. **数据驱动、不复制八套逻辑**：所有角色文案、礼物、风景、短笺、外观锚点与头部热区必须写在 `DetailContent.gd`，禁止在 `DetailUI.gd` / `DetailState.gd` / `Main.gd` 中硬编码单个角色名称或文案。
4. **单人物干净合成**：禁止将透明立绘直接叠在已含人物的 `bg_*_story.png` 或 `bg_deepseek.png` 上；换装与含旧 UI 角色的风景必须走独立干净底图 + 单人物立绘。
5. **最高层模态输入隔离**：新增任何弹窗或覆盖层时，必须在 `DetailUI.handle_input_event()` 的最高层优先拦截触摸/鼠标/拖动/滚轮，禁止下层滚动区或热区抢占事件。
6. **保留已有核心系统与回归基线**：改动前先跑通隔离自检，改动后必须确保全部既有剧情、战斗数值、塔防、双皮肤系统、旧「送心意 (+25)」及 `228/228`（及新增测试）全部 PASS，且触摸交互必须使用真实 `InputEventScreenTouch`（按下+抬起）分发测试。
7. **分阶段提交与不自动发布**：每次独立功能或修复完成后提交清晰 commit 并推送到 `origin/main`；导出测试 APK 仅供测试验证，未经用户明确要求不自动发布到线上或覆盖外部发布目录。


