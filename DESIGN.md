---
name: "此刻正念"
description: "从日常场景开始，指尖转动柔光里的形状，日历留下停留过的时间。"
colors:
  ground: "#FFF9F2"
  ink: "#48352B"
  secondary: "#796254"
  accent: "#955637"
  wash: "#F8E6D6"
  ground-dark: "#2C2825"
  ink-dark: "#FFF5EA"
  secondary-dark: "#D6C4B5"
  accent-dark: "#F1C39F"
  wash-dark: "#493A31"
  raised: "rgba(255, 255, 255, 0.87)"
  raised-dark: "rgba(73, 58, 49, 0.86)"
  on-accent: "#FFFFFF"
  on-accent-dark: "#251F22"
  line: "rgba(72, 53, 43, 0.12)"
  line-dark: "rgba(255, 245, 234, 0.17)"
  library-ground: "#F4F9FE"
  library-ink: "#293E52"
  library-secondary: "#526A80"
  library-accent: "#386E96"
  library-wash: "#E3EFF9"
  library-ground-dark: "#222C36"
  library-ink-dark: "#F1F7FF"
  library-secondary-dark: "#C4D4E1"
  library-accent-dark: "#AED7F5"
  library-wash-dark: "#34475C"
  sit-ground: "#F2FAF8"
  sit-ink: "#233F43"
  sit-secondary: "#4C696B"
  sit-accent: "#346F72"
  sit-wash: "#DDF2EF"
  sit-ground-dark: "#1D2E30"
  sit-ink-dark: "#E9F9F7"
  sit-secondary-dark: "#BDD6D5"
  sit-accent-dark: "#A5DCD8"
  sit-wash-dark: "#314849"
  journal-ground: "#FFFAF0"
  journal-ink: "#433425"
  journal-secondary: "#746148"
  journal-accent: "#8D5F25"
  journal-wash: "#FAEACB"
  journal-ground-dark: "#302A23"
  journal-ink-dark: "#FFF5E3"
  journal-secondary-dark: "#DCC7A8"
  journal-accent-dark: "#F1CF99"
  journal-wash-dark: "#4B3C2B"
  practice-bar: "#E3A26F"
  sit-bar: "#70B3BC"
  practice-bar-dark: "#F4C398"
  sit-bar-dark: "#92D0D2"
  heat: "#4298A7"
  heat-dark: "#9DDDE2"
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

首页是一幅可以翻到另一面的三维图形和一句日常提示。手指转动图形时，曲面与光影共同改变，松手后保留新的朝向。进入练习库，先从碗筷、列车、瑜伽垫等熟悉的物品辨认场景。回到「我的」，可以沿着日期和时段找回一次停留。

下方的小画面留给时间。六片花瓣依次落水，或一叶沿水面移动。它与上方可触碰的图形分别表达经过的时间和当下的接触。正文保持稳定，结束时出现一句收尾文字。本地宋体、留白与原生控件承载这些变化，声音和运动由用户选择。

**Key Characteristics:**

- 淡杏、晴空蓝、浅水青和奶油黄分别标识四个页面。
- 曲面的前后遮挡、透光和柔和投影建立空间感，主操作保持平面。
- 本地宋体承担标题与主句，系统字体承担说明与操作。
- 可触碰的图形与时间画面分开，倒计时通过落花或流水表达。
- 原生导航和 Sheet、可滚动阅读区、按可用宽度重排的操作。

当前版本为 2.0.0（10）。实时绘制见 `App/Rendering` 和 `App/Shaders/Relief.metal`。触摸与振动分别见 `App/UI/PresenceField.swift`、`App/Services/SurfaceHaptics.swift`。上一版留存于 [build 9 存档](docs/archive/design-build9.md)。

## Colors

### Primary

默认颜色对应「此刻」，带 library、sit、journal 前缀的颜色用于其他三个页面。主操作、标签选中状态和可点文字采用当前页的强调色。深色外观保留色相，使用较亮的强调色与较深底色。具体颜色按页面和感官在 `App/UI/Theme.swift` 的 PageTone 中选择。

### Neutral

底色轻微带暖或冷，文字以深暖灰、深蓝灰或深青灰保持阅读对比。图形的暗部保留自身颜色。六类图形的中间色来自 `App/Shaders/Relief.metal`。双手呈浅杏，脚下是浅砂，声音是雾蓝，目光是淡茶叶，呼吸是浅粉，心绪是青蓝。

**The One Ink Rule.** 一页使用一组主操作色。六类图形通过同一套柔光、透射与明度保持一致，保留各自的色相。

## Typography

**Display Font:** 本地 `Cike Reading`，PostScript 名 `CikeReading`，由 `scripts/subset-reading-font.py` 固定为宋体笔重（480），随应用打包。

**Body Font:** SwiftUI 系统语义字体。说明与操作使用 `.body`、`.subheadline`、`.callout` 和 `.footnote`。系统字的字号由语义样式决定，未将其伪装成固定网页字号。

前置 token 中的点数是默认阅读尺寸，不是缩放上限。display 对应首页主标题，invitation 对应练习主句，section 对应选择面板标题，row-title 对应列表标题。自定义字体通过 `.custom(..., relativeTo:)` 参与 Dynamic Type。主句附加行距（7 pt），辅助句（5 pt）。句间使用 invitation-gap。列表标题与副句间距（7 pt）。

`BalancedText` 优先在中文标点附近平衡短句，空间不足时回到原生换行。练习主句普通字号居中，辅助字号左对齐，完整保留文字。

**The Reading First Rule.** 字号增大时先让文字换行、滚动和改变控件排列，允许图形缩小或让位。不压缩正文或截断操作标签来保持构图。

## Layout

页面以内容驱动的竖向堆叠为主，留白分隔图形、阅读与操作。首页中央阅读区最大宽度（480 pt）。练习阅读栏（530 pt），朗读控件（390 pt）。这是各组件的上限，不是统一设备断点。横向边距依场景使用 reading-inset、sheet-inset 或 home-inset。

横屏首页在宽度大于（570 pt）、高度小于（465 pt）且非辅助字号时改为两栏。练习页在宽度至少（570 pt）、高度小于（460 pt）、非辅助字号且文字可见时改为两栏。其他尺寸允许垂直滚动。底部操作位于阅读滚动区之外，退出入口保持可用。

开始与时长通常位于同一胶囊。宽度不足时分成上下两行。时长网格普通字号三列、辅助字号两列。落花／流水预览在辅助字号下纵排。朗读控件通过 ViewThatFits 在一行、两层和逐项纵排间选择。Sheet 使用系统呈现，辅助字号使用大面板。

## Elevation & Depth

应用自绘操作面没有投影。按钮、选项和列表通过填充、细线与留白分层。Sheet 与 TabView 的材质、圆角及阴影由系统提供。主图用同一套网格计算相机视角与光源视角。表面法线决定柔光和边缘反射，光源方向的深度用于柔化自阴影。多层花瓣沿相机射线累积光学厚度，交叠处会透出下层的颜色。

**The Flat Controls Rule.** 自绘操作保持平面。空间深度由图形内部的光影与遮挡承担，系统容器继续使用系统提供的层次。

## Shapes

主操作使用 SwiftUI Capsule，图标操作使用 Circle 或透明触摸框，不为系统容器推导固定圆角。时长选项使用 duration-choice 连续圆角矩形。输入与时间预览使用 field-and-preview。时间预览边框（0.8 pt），选中时同时增加填充、描边与勾选。

| 练习 | 形态与动作 |
| --- | --- |
| 双手 | 两侧各四片曲面，按住时向中央的珠子轻轻合拢。 |
| 脚下 | 三颗卵石，各自保持硬度，重心随手指偏移。 |
| 声音 | 一层起伏的薄膜，轻触时波从指尖传开。 |
| 目光 | 五片旋转的弧面，按住时中间的孔隙打开。 |
| 呼吸 | 内外各八片花瓣，开合略有时差，转向时刻一致。 |
| 心绪 | 一条扭转的曲带，顺着手势翻面。 |

完整图形与缩略图共用模型。练习库、主屏幕与无实时绘制条件下的替代画面使用预先导出的静帧。下方计时的六片小花瓣与呼吸主图分开绘制。

## Components

### Buttons

主按钮是无投影胶囊，使用 accent / on-accent、系统中等正文与可选 SF Symbol。PrimaryButton 的有效内边距见前置 token，内容最小高度（28 pt）。首页和静坐的组合胶囊包含两个独立按钮。开始区最小高度（54 pt），细分隔线区分开始与时长。

FastPressStyle 按下透明度（0.74），禁用透明度（0.45），通常缩放至（0.956），弹簧时长（0.23 s）、回弹（0.08）。减少动态效果或关闭应用动效时取消空间缩放。RoundAction 操作框（46 × 46 pt），未选中透明，选中使用 wash。原生触摸界面没有自定义 hover 样式。

### Selection and sheets

时长选项最小高度（47 pt），选中使用主色，未选中使用 wash。不限时有独立标记。落花／流水预览复用真实 WaterStudy，勾选、描边与文字共同表达选择。取消不应用编辑，确定后保存。PracticeChoices 收纳心情与感官选择，感官用同源缩略图、文字与选中短线表达。

### Reading and library

InvitationText 组合主句与辅助句，完整换行。GuideTransport 使用轻量的上一句、朗读和下一句。普通字号方向操作显示 SF Symbol，辅助字号同时显示文字。

练习库第一层使用十幅场景图，常规宽度双列，较大字号改为单列。图像来自 `scripts/render-occasions.py` 渲染的原创建模。进入场景后使用原生 List，透明行背景透出 ground，以细线分隔。条目包含同源缩略图、宋体标题、系统副句与独立收藏按钮。辅助字号收起缩略图。搜索框使用 raised 填充、field-and-preview 圆角与最小高度（50 pt），由系统 TextField 提供输入行为。

### Navigation

原生 TabView 包含「此刻、练习、静坐、我的」，各自使用 NavigationStack。设置位于「我的」右上角。详细任务通过 Sheet 或全屏呈现。图标使用 SF Symbols，系统容器继续采用系统材质。

### Touch and haptics

按下后曲面轻微改变明暗，不在指尖附加装饰物。拖动起点位于图形时，横向与纵向输入都成为连续旋转。四元数累积方向，惯性只沿手势结束的方向短暂延续。手指离开后，角度与局部回弹分别处理。首页与练习共用本次使用中的朝向。换一换按钮负责切换练习。

画面触感分为轻柔、适中、清晰，默认适中。按下用轻触确认。移动时按路程取样，用移速调节短促的振动，手指停住后不会持续振动。离开画面、系统打断或关闭反馈后停止。呼吸节奏触感单独控制，主动触碰会让它暂时让开。

装饰本身不增加 VoiceOver 停靠项。指尖动作由有名称的触摸区域提供，切换练习也有显式按钮。呼吸图形只提供视觉落点，使用者保持自然呼吸即可。

### Passing time and closing

PassingTime / WaterStudy 用六片翻转、落水并消散的花瓣，或沿水面移动的一叶表达时间。初次选择一分钟与落花，支持其他时长和不限时。顶部显示所选时长，不显示逐秒跳动的数字。辅助功能以「刚刚开始、还没过半、已经过半、快到尾声了」表达阶段。

暂停与后台不推进本次时间。仅切换画面沿用进度，确认改变时长才重新开始。到时图形轻收、正文换为收尾句，操作成为「再来一次」与离开。不限时不显示时间画面。减少动态效果时取消连续漂移并分阶段更新。

**The Separate Clocks Rule.** 大图表达触碰，小画面表达经过的时间。改变触点不改变计时进度，切换落花与流水也不重置进度。

### Quiet scenes

静坐的珠子在水上起伏，雨滴与涟漪的落点对应。潮汐使用起伏的曲面，林风用随风弯动的长叶。音量、时长和画面开关各自独立。

系统减少动态效果与应用开关均可停住画面。进入后台、被覆盖或手动暂停时停止推进。练习与触摸期间请求 60 Hz，其他动态主图和低电量模式请求 30 Hz。时间画面连续更新时请求 24 Hz，静止模式下按阶段更新，面板预览请求 20 Hz。实际帧率由设备决定。

### Journal

日与周视图采用分段柱状图。暖杏色为练习，水青色为静坐，旁边分别列出文字和时长。月视图用日历与逐级深浅显示每日停留。周和月下方以星期为行、四小时时段为列，点选后显示精确时间范围与累计时长。没有记录的格子保持空白或浅底。列表清楚标出开始时间、场景和实际停留时间。

### Lock Screen

锁屏自动入口显示轻量圆点标记、回到正念与结束时间。手动固定具体练习后显示对应的邀请。锁屏上不放历史或个人统计。用户可在设置中关闭入口。

## Do's and Don'ts

### Do:

- **Do** 复用 PaperPalette 与 SilkInk，并同时处理浅色和深色外观。
- **Do** 保留六类图形的浅色与通透感，图表同时提供文字和时间单位。
- **Do** 让可触碰的大图与落花／流水计时各自清楚，保留暂停与随时离开的入口。
- **Do** 让正文随 Dynamic Type 换行与滚动，让选择状态同时具有文字或形状提示。
- **Do** 使用原生 Sheet、导航、输入、系统图标和至少 44 pt 的操作区域。
- **Do** 分开记录代码实现、截图观察、独立评审与实机验证的范围。

### Don't:

- **Don't** 恢复深绿单色、高饱和紫色或额外的跟手水珠。
- **Don't** 把主操作画成带自绘投影的浮卡，或用装饰盖住正文和退出入口。
- **Don't** 用逐秒数字、完成率、分数或庆祝效果替代安静的时间画面与收尾。
- **Don't** 把呼吸图形当成必须跟随的节拍，或将图形变化解释为用户状态。
- **Don't** 用当前截图证明连续动画舒适度、实际帧率、触感、功耗或真实锁屏表现。
