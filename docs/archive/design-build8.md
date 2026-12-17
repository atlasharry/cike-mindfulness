---
name: "此刻正念"
description: "雾白与石墨之间，以细线感受触碰，以落花或流水看见时间。"
colors:
  ground: "#F5F5F1"
  ground-dark: "#161918"
  raised: "#FCFCF9"
  raised-dark: "#222624"
  ink: "#252B28"
  ink-dark: "#EBEDE8"
  secondary: "#636B65"
  secondary-dark: "#A9B0AA"
  accent: "#394A41"
  accent-dark: "#C6CFC6"
  on-accent: "#FFFFFF"
  on-accent-dark: "#19211D"
  wash: "#EAEDE7"
  wash-dark: "#2D3330"
  quiet: "#68716B"
  quiet-dark: "#99A09A"
  line: "rgba(37, 43, 40, 0.13)"
  line-dark: "rgba(235, 237, 232, 0.17)"
  silk-deep: "#35443D"
  silk-deep-dark: "#C9D2C9"
  silk-middle: "#798D82"
  silk-middle-dark: "#95A69D"
  silk-pale: "#B4C0B6"
  silk-pale-dark: "#5C6D64"
  silk-milk: "#FFFFFB"
  silk-milk-dark: "#EBEEE6"
  silk-warm: "#928D80"
  silk-warm-dark: "#C3BEB2"
typography:
  display:
    fontFamily: "Cike Reading"
    fontSize: "30pt"
    fontWeight: 480
    letterSpacing: "1.9pt"
  invitation:
    fontFamily: "Cike Reading"
    fontSize: "22pt"
    fontWeight: 480
  section:
    fontFamily: "Cike Reading"
    fontSize: "23pt"
    fontWeight: 480
  row-title:
    fontFamily: "Cike Reading"
    fontSize: "19pt"
    fontWeight: 480
  body:
    fontFamily: "system-ui"
    fontWeight: 400
  action:
    fontFamily: "system-ui"
    fontWeight: 500
rounded:
  duration-choice: "14pt"
  field-and-preview: "16pt"
spacing:
  invitation-gap: "14pt"
  reading-gap: "10pt"
  control-gap: "10pt"
  reading-inset: "24pt"
  sheet-inset: "26pt"
  home-inset: "28pt"
  section-gap: "24pt"
  footer-horizontal-inset: "18pt"
  footer-vertical-inset: "14pt"
components:
  button-primary-light:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
    typography: "{typography.action}"
    padding: "13pt 28pt"
  duration-selected-light:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
    rounded: "{rounded.duration-choice}"
  duration-idle-light:
    backgroundColor: "{colors.wash}"
    textColor: "{colors.ink}"
    rounded: "{rounded.duration-choice}"
  search-field-light:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
    rounded: "{rounded.field-and-preview}"
  library-row-light:
    backgroundColor: "transparent"
    textColor: "{colors.ink}"
  button-primary-dark:
    backgroundColor: "{colors.accent-dark}"
    textColor: "{colors.on-accent-dark}"
    typography: "{typography.action}"
    padding: "13pt 28pt"
  duration-selected-dark:
    backgroundColor: "{colors.accent-dark}"
    textColor: "{colors.on-accent-dark}"
    rounded: "{rounded.duration-choice}"
  duration-idle-dark:
    backgroundColor: "{colors.wash-dark}"
    textColor: "{colors.ink-dark}"
    rounded: "{rounded.duration-choice}"
  search-field-dark:
    backgroundColor: "{colors.raised-dark}"
    textColor: "{colors.ink-dark}"
    rounded: "{rounded.field-and-preview}"
  library-row-dark:
    backgroundColor: "transparent"
    textColor: "{colors.ink-dark}"
---

# Design System: 此刻正念

## Overview

**Creative North Star: "一段安静的时间"**

雾白或石墨色的平面托住文字与一幅细线图形。曲线像半透明织物，靠交叠、弯折和疏密形成体积；六类练习共用灰绿与银灰色墨。颜色保持统一，感官差异交给形态与运动。触碰时图形回应手指，松开后慢慢舒展。

时间是另一幅小画面：六片花瓣依次落水，或一叶沿水面移动。它与上方可触碰的图形分别表达经过的时间和当下的接触。正文保持稳定，结束时出现一句收尾文字。本地宋体、留白与原生控件承载这些变化，声音和运动由用户选择。

**Key Characteristics:**

- 同一套雾白、石墨、灰绿与银灰贯穿六类练习和四种静坐场景。
- 细线的密度、折面与透明叠加形成体积，主操作保持平面。
- 本地宋体承担标题与主句，系统字体承担说明与操作。
- 可触碰的图形与时间画面分开，倒计时通过落花或流水表达。
- 原生导航和 Sheet、可滚动阅读区、按可用宽度重排的操作。

本文件记录 2.0.0（8）的实际实现。已对照 `App/UI/`、`Shared/Visuals/Silk.swift`、`.impeccable/review/build8/` 的首页、时长选择、深色截图及 `交付/2.0.0-8/此刻正念.png`。旧世界见 [build 7 存档](docs/archive/design-build7.md)。旧版运行记录不作为本版验证结论。

## Colors

### Primary

`accent` 是日间灰绿，`accent-dark` 是夜间浅银灰，承担主操作、选中状态与可操作文字。相应 `on-accent` 用于实心操作的前景；六类练习共用同一分配。

### Neutral

`ground` 是整页底色，`raised` 承载搜索输入等局部容器，`wash` 表示轻选中或低层级填充。`ink` 承担主文，`secondary` 承担说明，`quiet` 用于更轻的细节。`line` 来自主文字色的透明度，承担细分隔与未选中描边。每个角色均有对应深色值。

`silk-deep`、`silk-middle`、`silk-pale`、`silk-milk` 与 `silk-warm` 是绘图用墨，不新增交互色。`SilkInk` 将它们用于练习图形、时间画面和静坐场景，纸面沿用 ground。

**The One Ink Rule.** 六类练习与四种静坐场景共享同一套绘图用墨；用形态、明度、线密度与运动区分内容，不为类别重新指定彩色主题。

## Typography

**Display Font:** 本地 `Cike Reading`，PostScript 名 `CikeReading`，由 `scripts/subset-reading-font.py` 固定为宋体笔重（480），随应用打包。

**Body Font:** SwiftUI 系统语义字体；说明与操作使用 `.body`、`.subheadline`、`.callout` 和 `.footnote`。系统字的字号由语义样式决定，未将其伪装成固定网页字号。

前置 token 中的点数是默认阅读尺寸，不是缩放上限。display 对应首页主标题，invitation 对应练习主句，section 对应选择面板标题，row-title 对应列表标题。自定义字体通过 `.custom(..., relativeTo:)` 参与 Dynamic Type。主句附加行距（7 pt），辅助句（5 pt）；句间使用 invitation-gap。列表标题与副句间距（7 pt）。

`BalancedText` 优先在中文标点附近平衡短句，空间不足时回到原生换行。练习主句普通字号居中，辅助字号左对齐，完整保留文字。

**The Reading First Rule.** 字号增大时先让文字换行、滚动和改变控件排列，允许图形缩小或让位；不压缩正文或截断操作标签来保持构图。

## Layout

页面以内容驱动的竖向堆叠为主，留白分隔图形、阅读与操作。首页中央阅读区最大宽度（480 pt）；练习阅读栏（530 pt），朗读控件（390 pt）。这是各组件的上限，不是统一设备断点。横向边距依场景使用 reading-inset、sheet-inset 或 home-inset。

横屏首页在宽度大于（570 pt）、高度小于（465 pt）且非辅助字号时改为两栏；练习页在宽度至少（570 pt）、高度小于（460 pt）、非辅助字号且文字可见时改为两栏。其他尺寸允许垂直滚动。底部操作位于阅读滚动区之外，退出入口保持可用。

开始与时长通常位于同一胶囊；宽度不足时分成上下两行。时长网格普通字号三列、辅助字号两列；落花／流水预览在辅助字号下纵排。朗读控件通过 ViewThatFits 在一行、两层和逐项纵排间选择。Sheet 使用系统呈现，辅助字号使用大面板。

## Elevation & Depth

应用自绘操作面没有投影。按钮、选项和列表通过填充、细线与留白分层；Sheet 与 TabView 的材质、圆角及阴影由系统提供。图形体积来自低透明度曲线、交叠与渐变墨色；柔和晕染属于绘画本身。

**The Flat Controls Rule.** 自绘操作保持平面；空间深度由图形内部的线与墨承担，系统容器继续使用系统提供的层次。

## Shapes

主操作使用 SwiftUI Capsule，图标操作使用 Circle 或透明触摸框，不为系统容器推导固定圆角。时长选项使用 duration-choice 连续圆角矩形；输入与时间预览使用 field-and-preview。时间预览边框（0.8 pt），选中时同时增加填充、描边与勾选。

双手图形由左右交叠的曲线翼面组成，呼吸是八片曲面花瓣；脚下、声音、目光和心绪共用帷幔模型，以截面、孔隙与运动参数区分。完整图形与缩略图共用 SilkDrawing，缩略图减少采样与线数。计时的六片花瓣与呼吸的八片花瓣是不同组件。

## Components

### Buttons

主按钮是无投影胶囊，使用 accent / on-accent、系统中等正文与可选 SF Symbol。PrimaryButton 的有效内边距见前置 token，内容最小高度（28 pt）。首页和静坐的组合胶囊包含两个独立按钮；开始区最小高度（54 pt），细分隔线区分开始与时长。

FastPressStyle 按下透明度（0.74），禁用透明度（0.45），通常缩放至（0.956），弹簧时长（0.23 s）、回弹（0.08）。减少动态效果或关闭应用动效时取消空间缩放。RoundAction 操作框（46 × 46 pt），未选中透明，选中使用 wash；原生触摸界面没有自定义 hover 样式。

### Selection and sheets

时长选项最小高度（47 pt），选中使用主色，未选中使用 wash。不限时有独立标记。落花／流水预览复用真实 WaterStudy，勾选、描边与文字共同表达选择。取消不应用编辑，确定后保存。PracticeChoices 收纳心情与感官选择，感官用同源缩略图、文字与选中短线表达。

### Reading and library

InvitationText 组合主句与辅助句，完整换行。GuideTransport 使用轻量的上一句、朗读和下一句；普通字号方向操作显示 SF Symbol，辅助字号同时显示文字。

练习库为原生普通样式 List，透明行背景透出 ground，以细线分隔。条目包含同源缩略图、宋体标题、系统副句与独立收藏按钮；辅助字号收起缩略图。搜索框使用 raised 填充、field-and-preview 圆角与最小高度（50 pt），由系统 TextField 提供输入行为。

### Navigation

原生 TabView 包含「此刻、练习、静坐、设置」，各自使用 NavigationStack；详细任务通过 Sheet 或全屏呈现。图标使用 SF Symbols，系统容器继续采用系统材质。

### Touchable filament

SilkImage / PresenceField 绘制回应手指的细线图形，触点改变折面与局部位置，抬手后释放。装饰不进入 VoiceOver 顺序，交互由具名的外层控件提供。呼吸花瓣不代表用户的身体或情绪状态，也不要求用户配合。

### Passing time and closing

PassingTime / WaterStudy 用六片翻转、落水并消散的花瓣，或沿水面移动的一叶表达时间。初次选择一分钟与落花，支持其他时长和不限时。顶部显示所选时长，不显示逐秒跳动的数字。辅助功能以「刚刚开始、还没过半、已经过半、快到尾声了」表达阶段。

暂停与后台不推进本次时间；仅切换画面沿用进度，确认改变时长才重新开始。到时图形轻收、正文换为收尾句，操作成为「再来一次」与离开。不限时不显示时间画面。减少动态效果时取消连续漂移并分阶段更新。

**The Separate Clocks Rule.** 大图表达触碰，小画面表达经过的时间；改变触点不改变计时进度，切换落花与流水也不重置进度。

### Quiet scenes

静坐共用同一纸面与 SilkInk，四种画面分别表现安静水面、雨滴、潮汐和叶间风。静态晕染与运动前景分开绘制，场景用密度和运动区分。声音、时长和静止控制保持独立。

动画受前台可见性、系统减少动态效果与应用设置约束。当前练习图形请求（45 Hz），静坐装饰时间源默认（30 Hz），连续时间画面（24 Hz）、静止模式时间更新（1 Hz），面板预览（20 Hz）。这些是代码请求频率，不是设备实测帧率。

## Do's and Don'ts

### Do:

- **Do** 复用 PaperPalette 与 SilkInk，并同时处理浅色和深色外观。
- **Do** 用曲线、折面、明度与运动区分感官和声景，保留统一用墨。
- **Do** 让可触碰的大图与落花／流水计时各自清楚，保留暂停与随时离开的入口。
- **Do** 让正文随 Dynamic Type 换行与滚动，让选择状态同时具有文字或形状提示。
- **Do** 使用原生 Sheet、导航、输入、系统图标和至少 44 pt 的操作区域。
- **Do** 分开记录代码实现、截图观察、独立评审与实机验证的范围。

### Don't:

- **Don't** 为六类练习恢复互相独立的高饱和度色系，或把旧湖景配色当作当前 token。
- **Don't** 把主操作画成带自绘投影的浮卡，或用装饰盖住正文和退出入口。
- **Don't** 用逐秒数字、完成率、分数或庆祝效果替代安静的时间画面与收尾。
- **Don't** 把呼吸图形当成必须跟随的节拍，或将图形变化解释为用户状态。
- **Don't** 用当前截图证明连续动画舒适度、实际帧率、触感、功耗或真实锁屏表现。
