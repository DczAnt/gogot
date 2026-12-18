# gogot · 牧场养羊

一款 Godot 4.7 制作的牧场经营小游戏：**放牧吃草 → 羊长毛/产羔 → 看行情卖羊(毛) → 换钱扩产** 的循环，把 64 个羊毛品种做成 4 档品阶的"活行情"，低买高卖、扩地养羊。

## 特性

- **64 品种行情市场**：C/B/A/S 四品阶 × 16 品种，随机游走 + 均值回归 + 板块轮动 + 狂热/泡沫事件，每 3 秒跳动；
- **新闻系统**：1000+ 条搞笑市场梗驱动行情冲击，新闻窗实时推送；
- **奇遇收购**：神秘商人高价收购羊/羊毛，择时博弈；
- **繁殖与剪毛**：按天结算繁殖（受容量与牧区加成限制），每 20 天剪毛产出分品阶羊毛；
- **408 围栏圈大地图**：layout.json 驱动的程序化牧场布局，品阶对应路面/围栏/水棚/点缀，买地扩圈、升级提容；
- **图鉴收集**：64 张品种卡（编号+趣味介绍），买到/拥有即解锁，集齐有成就；
- **里程碑成就**：羊群/资产/牧区/图鉴 7 项里程碑发奖金；
- **存读档 + 离线结算**：存档至 `user://`，离线最多补 60 天（收益 80%）；
- **芯片风音频**：程序化合成音效 + 五声音阶 BGM 循环；
- **中/EN 双语**：顶栏 EN/中文 一键切换，界面/图鉴/帮助全翻译；
- **headless 回归测试**：`tools/test_economy.gd` 365 天经济闭环模拟。

## 目录结构

| 路径 | 说明 |
|---|---|
| `scenes/world.tscn` | 主场景（世界/相机/牧区/HUD/市场/图鉴） |
| `scripts/` | 核心逻辑：`economy`(经济Autoload)、`pastures`(世界牧区)、`market`/`panel`/`hud`/`codex`(UI)、`audio` |
| `assets/` | 图块/道具/UI/字体/音频/动画帧 |
| `raw_assets/` | AI 出图原始素材（再生源，1024px） |
| `tools/` | 导入/审计/回归脚本（GDScript + Python） |
| `批量生图_*.csv` | ComfyUI 工作台导入用的生图提示词 |
| `editor.html` | 场景布局编辑器（产出 layout.json） |
| `牧场养羊设计.md` / `经济设计.md` / `场景与UI规划.md` | 设计文档 |
| `导入文件生成规范.md` | 批量生图 CSV 格式规范 |

## 运行

- 环境：Godot 4.7.2+（GL Compatibility）；
- 双击 `start_game.bat`，或 `godot --path .`；
- 首次进入自动弹玩法指南，顶栏"帮助"可随时查看；
- 开发调试：F3 开关坐标尺子，`--verify` 截图校验世界，`--codex` 直开图鉴。

## Demo / 商店页

- **在线即玩（GitHub Pages）**：https://dczant.github.io/gogot-web/ （浏览器直接玩，仓库 `DczAnt/gogot-web`）；
- **itch 页**：https://dongzhanfeng.itch.io/gogot-sheep-ranch （Win zip 43MB + Web zip 16MB，免费）；
- Windows Demo 包：`export/gogot-win-demo.zip`；网页版：`export/web/`（均不入库）；
- 商店页文案：`store/itch_page.md`（中/英，可复用到 B站/小红书）。

## 许可

个人项目，暂未声明开源许可，保留所有权利（All Rights Reserved）。