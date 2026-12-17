# 素材与组件授权清单（CREDITS）

> 结论先说：**这个项目整体不是开源项目**。代码是我们自己写的，但美术资源大部分来自《植物大战僵尸》（PopCap/EA）以及你提供的图片，这些都不属于开源素材。适合自用，不适合公开发布或商用。
> 下面逐项列出。

## 一、闭源 / 版权不属于我们（不可再分发）

| 内容 | 位置 | 权利方 | 说明 |
|---|---|---|---|
| PvZ 原版草坪、泳池贴图 | `assets/scene/lawn*.png`、`pool*.png`、`bg_*.jpg` | PopCap / EA | 从原版场景图裁切 |
| PvZ 僵尸帧动画（普通/路障/铁桶/旗帜） | `assets/zombies/*.png`（124 帧） | PopCap / EA | 来自 `marblexu/PythonPlantsVsZombies`，该仓库**未声明开源许可证**，即便有也覆盖不到 EA 的美术 |
| 小推车拆件 | `assets/scene/mower_body.png`、`mower_wheel.png` | PopCap / EA | 来自 `17hwliao/ZombossRise`（同样**未声明许可证**）的 LawnMower reanim 图 |
| 僵王博士 | `assets/boss/boss.png`、`boss-head.png` | PopCap / EA | 原版 Boss 立绘 |
| 蹦极僵尸 / 撑杆跳僵尸 | `assets/zombies/special/*.png` | PopCap / EA | 来自 ZombossRise 图鉴图 |
| 两位真人 cosplay 立绘（小樱、粉樱·夏） | `assets/boss/ally_s.png`、`ally_f.png` | 摄影师 + 出镜者 | **肖像权 + 摄影著作权**；即使是本人照片，也不能随意公开分发 |
| 8 位 AI 拟人立绘 / 海报 / 头像 | `assets/characters`、`assets/poster`、`assets/cut`、`assets/fine` | 生成平台条款为准 | AI 生成物的版权归属依所用模型/平台的服务条款而定，**不是开源素材** |
| 3 张蓝发动漫插画（蓝羽·翼 / 澜 / 沫） | `assets/boss/ally_g|h|i.png` | 原插画作者 | 从音乐 App 截屏提取，版权归原画师 |
| 游戏名「大肥鱼大战僵尸」、僵尸博士等角色名 | 全局 | PopCap / EA（商标/角色） | 名称与角色形象受保护 |

## 二、开源 / 可自由使用（可以再分发）

| 内容 | 位置 | 许可证 |
|---|---|---|
| **特效贴图**：星芒 `flare` `spikes` `star` `star8`、光晕 `glow` `spot` | `assets/vfx/*.png` | **CC0-1.0**（来自 [RPicster/Godot-particle-and-vfx-textures](https://github.com/RPicster/Godot-particle-and-vfx-textures)，可商用、免署名） |
| **程序生成的特效**：花瓣、魔法阵、光束、冲击波 | `assets/vfx/petal.png` `magic*.png` `beam.png` `shockwave.png` | 本项目原创（脚本生成） |
| **12 个音效 WAV** | `assets/sfx/*.wav` | 本项目原创（numpy 合成） |
| **游戏代码** | `game.js`、`scripts/Main.gd` | 原创代码，可按 MIT 授权（但要先剥离上面第一部分的素材） |
| **Godot 引擎** 4.7.2 | 运行时 + 导出模板 | **MIT** |
| **BiRefNet 抠图模型** | 仅用于离线处理素材 | **MIT**（[ZhengPeng7/BiRefNet](https://github.com/ZhengPeng7/BiRefNet)） |
| **rembg** | 仅用于离线处理素材 | **MIT** |
| **onnxruntime** | 仅用于离线跑模型 | **MIT** |
| **qrcode**（Python 库） | 生成手机访问二维码 | **BSD** |
| **OpenJDK 17** | 仅构建时用（签名 / keytool） | **GPLv2 + Classpath Exception** |
| **Android SDK / build-tools / cmdline-tools** | 仅构建时用 | Apache-2.0 + Google SDK 许可条款（可用来构建并分发 APK，但不能单独再分发 SDK） |
| **numpy / Pillow / scipy** | 离线处理素材与音效 | BSD 类 |

## 三、按使用场景能做什么

| 场景 | 是否可行 |
|---|---|
| 自己电脑/手机上玩 | ✅ 没问题 |
| 局域网给朋友玩（不公开传播） | ⚠️ 技术上没问题，法律上是灰色地带 |
| 公开发布 / 上架应用商店 / 收费 | ❌ 不行：EA 美术 + 真人照片 + 第三方插画 |
| 把代码单独开源 | ⚠️ 可以，但必须先剥离全部非开源美术，只留代码 + 自生成素材 |

## 四、如果想做成能公开发布的版本

1. **美术全换**：草坪/泳池/僵尸/道具改用 CC0 素材（Kenney、OpenGameArt）或自绘
2. **角色图换血**：真人照片与动漫插画换成自有或商用授权（含 AI 生成且平台允许商用）的图
3. **改名换角色**：不叫「植物大战僵尸」，不出现「僵尸博士」等原版角色
4. **保留玩法**：游戏机制本身通常不受版权保护（具体以当地法律为准），PvZ-like 玩法可以做
5. **代码标 MIT**，素材逐项标注来源与许可证（本文件即可作为模板）

---

*生成时间：2026-11-15。许可证信息以各来源仓库当下声明为准。*
