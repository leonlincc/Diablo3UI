# Diablo3UI

《艾泽拉斯幸存者·重生》（Azeroth Survivors Reborn）的暗黑破坏神 3 风格 HUD 插件。

把游戏自带的动作条、首饰行、玩家血条、目标框换成一套暗黑 3 风格的界面：左右两颗球、
中间上下两排各 6 个格子，上方再叠经验条和增益 / 减益图标。

> 非官方插件，与游戏开发方无关。使用风险自负。

当前版本 **v1.0.0**。安装包见 [Releases](https://github.com/leonlincc/Diablo3UI/releases)。

> **本插件仍在开发中，功能尚未完善，已知问题会在后续版本逐步修复。**
> 遇到问题请提 [Issue](https://github.com/leonlincc/Diablo3UI/issues)。

## 功能

- **生命球 / 护盾球** —— 左球红色填充加白色星光，右球蓝色填充显示吸收值。
  护盾上限按"本局见过的最大值"动态封顶，新开一局自动重置。
- **物品排（上排 6 格）** —— 1、2 戒指，3、4 饰品，5 护符，6 坐骑。坐骑格可以点击直接上马。
- **技能排（下排 6 格）** —— 按本局获取技能的先后顺序排列，带等级角标和冷却读秒。
- **经验条** —— 压在物品排上方。
- **增益 / 减益** —— 增益从左往右排，减益从右往左排，排在经验条上方。右键可取消增益。
- **目标血条** —— 屏幕中下方居中，可点击选中目标。
- **接管游戏 HUD** —— 默认隐藏游戏自带的技能栏、首饰行、坐骑按钮、玩家血条和目标框，
  并把"查看结算"按钮挪到 HUD 上方。每一项都能在 `Config.lua` 里单独关掉。
- **鼠标提示** —— 球、技能、首饰、坐骑都有提示框，显示数值、等级、冷却和效果描述。
- **13 种语言** —— 中文（简 / 繁）、英、德、法、西、葡、俄、意、波兰、土、日、韩。
  默认跟随游戏语言，也可手动指定。

后续功能有待继续完善。
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/58324a2f-1a30-488a-beaf-1747ba8d38ab" />



## 安装

1. 把 `Diablo3UI` 文件夹放进 `<游戏目录>\Interface\AddOns\Diablo3UI`。
2. 插件依赖 `AzerothSurvivors` 与 `AzerothSurvivorsAPI`（已在 toc 里声明）。
3. 进游戏 `/reload`。

## 命令

| 命令 | 作用 |
|---|---|
| `/d3ui show` | 重新显示 HUD |
| `/d3ui lang` | 查看当前语言和可用语言列表 |
| `/d3ui lang zhCN` | 强制指定语言（代码不分大小写） |
| `/d3ui lang auto` | 恢复跟随游戏语言 |

切换语言后，鼠标提示、聊天消息立刻生效；已经建好的界面文字需要 `/reload` 才会全部换掉。

## 配置

所有可调项都在 `Diablo3UI/Config.lua` 的 `D3UI.DEFAULTS` 里：左右球的数据源与填充色 / 星光色、
整体缩放与落点、经验条、增益图标、目标血条、是否隐藏游戏自带 HUD 等。
改完 `/reload` 生效。存档保存在 `Diablo3UI_DB`，版本号不匹配时会被整张丢弃重建。

想彻底恢复默认，删掉 `WTF\Account\<账号>\SavedVariables\Diablo3UI.lua` 再 `/reload`。

## 多语言

语言文件都在 `Diablo3UI/Locales/`，每种语言一个文件：

```
Locales/
  Locale.lua   多语言核心：注册表、取值代理、语言判定
  enUS.lua     基准语言，也是键表
  zhCN.lua  zhTW.lua  deDE.lua  frFR.lua  esES.lua  ptBR.lua
  ruRU.lua  itIT.lua  plPL.lua  trTR.lua  jaJP.lua  koKR.lua
```

约定：**键 = 英文原句，值 = 译文**；带 `%s` / `%d` 的键就是 `string.format` 的格式串。
取不到译文时按 `当前语言 → enUS → 键本身` 回退，漏译不会报错，只会显示英文。

新增一种语言：在 `Locales\` 下放一个 `<语言代码>.lua`，里面一句
`D3UI.RegisterLocale("<语言代码>", "<语言名>", { ... })`，再在 `Diablo3UI.toc` 里加一行。不用改别的文件。

## 目录结构

```
Diablo3UI/
  Diablo3UI.toc   加载顺序与依赖声明
  Config.lua      默认配置与底板几何
  Core.lua        命名空间、素材、文本工具、图标、HUD 隐藏
  Orbs.lua        左右球、星光、低血量效果
  SpellRow.lua    技能排
  GearRow.lua     物品排
  XpBar.lua       经验条
  Buffs.lua       增益 / 减益
  TargetFrame.lua 目标血条
  Results.lua     "查看结算"按钮挪位
  Tip.lua         鼠标提示
  Options.lua     配置面板
  Diablo3UI.lua   底板拼接、布局、事件、命令
  Locales/        多语言
  Media/          贴图
  Fonts/          字体
```

## 许可

MIT，见 [LICENSE](LICENSE)。

---

## English

A Diablo 3 style HUD for *Azeroth Survivors Reborn*.

> **Work in progress.** Not feature-complete yet; known issues are being fixed in upcoming
> releases. Please open an [Issue](https://github.com/leonlincc/Diablo3UI/issues) if you hit one.

Current version **v1.0.0**.

Replaces the game's own action bar, jewelry row, player frame and target frame with a
Diablo-style layout: two orbs on the sides, two rows of six slots in the middle, plus an
experience bar and buff / debuff icons stacked above.

- **Health orb / shield orb** — red fill with white galaxy on the left, blue fill for absorbs on
  the right. The shield cap tracks the highest value seen in the current run and resets per run.
- **Item row (top, 6 slots)** — rings, trinkets, amulet and a clickable mount slot.
- **Spell row (bottom, 6 slots)** — in acquisition order, with rank badges and cooldown text.
- **Experience bar**, **buffs / debuffs**, **target health bar**.
- **Takes over the game HUD** — hides the native spell bar, jewelry row, mount button, player
  frame and target frame, and moves the "Show results" button above the HUD. Each item can be
  turned off individually.
- **Tooltips** for orbs, spells, jewelry and the mount.
- **13 languages**, following the game language by default.

### Install

1. Copy the `Diablo3UI` folder to `<game folder>\Interface\AddOns\Diablo3UI`.
2. Requires `AzerothSurvivors` and `AzerothSurvivorsAPI`.
3. In game, `/reload`.

### Commands

| Command | Effect |
|---|---|
| `/d3ui show` | Show the HUD again |
| `/d3ui lang` | Show the current language and the available list |
| `/d3ui lang zhCN` | Force a language (case-insensitive) |
| `/d3ui lang auto` | Follow the game language again |

Run `/reload` after switching to refresh text on already-built frames.

### Localization

One file per language under `Diablo3UI/Locales/`. Keys are the original English strings, values
are the translations; keys containing `%s` / `%d` are `string.format` format strings. Lookup falls
back `current language → enUS → the key itself`.

To add a language, drop a `<code>.lua` into `Locales/` calling
`D3UI.RegisterLocale("<code>", "<name>", { ... })` and add one line to `Diablo3UI.toc`.

### License

MIT. See [LICENSE](LICENSE).
