---
name: 此刻正念
description: 从一次触碰、一处声音或一口自然的呼吸开始。
colors:
  ground: "#F5F7F3"
  ground-dark: "#0E2027"
  raised: "#FFFFFF"
  raised-dark: "#1D3339"
  ink: "#183F3C"
  ink-dark: "#EFF5EE"
  secondary: "#506764"
  secondary-dark: "#ACBFBD"
  accent: "#14645B"
  accent-dark: "#A5E1CF"
  on-accent: "#FFFFFF"
  on-accent-dark: "#103230"
rounded:
  family-selection: "17pt"
spacing:
  invitation-gap: "14pt"
  reading-gap: "10pt"
  content-inset: "24pt"
  section-gap: "24pt"
  control-gap: "10pt"
  footer-horizontal-gap: "16pt"
  footer-vertical-inset: "9pt"
components:
  button-primary-light:
    backgroundColor: "{colors.accent}"
    textColor: "{colors.on-accent}"
  button-primary-dark:
    backgroundColor: "{colors.accent-dark}"
    textColor: "{colors.on-accent-dark}"
  library-row-light:
    backgroundColor: "{colors.raised}"
    textColor: "{colors.ink}"
  library-row-dark:
    backgroundColor: "{colors.raised-dark}"
    textColor: "{colors.ink-dark}"
---

# 此刻正念 2.0 设计说明

## 先让人感受到一次触碰

初次打开时，轻点水面就能试一次。第一句把注意放在接触的瞬间，第二句问松开后有什么变化。没有测验，也不要求“做对”后才能进入。首页的湖面继续接受触碰，左右轻扫才换练习，浏览和试触都不写入历史。

## 画面与阅读

- 首页把一个动作放在标题下方，前景是可操作的湖面。日夜两套天空、远山、树林、水面和日轮颜色由 `LakePalette` 按练习类别提供。图形变化时，主操作的位置保持一致。
- 正文与图形分区。标题和主句使用宋体，操作与说明使用系统字体。短句尽量在标点处断行，动态大字优先保证内容完整。辅助字号下阅读区为文字让出空间，收起文字可单独观看画面。
- 练习库的场景卡片有标题和选中标记，筛选结果不单靠颜色区分。横向空间不足时，场景改为菜单，筛选控件上下排列。阅读按钮和底部操作也按可用宽度切换排列。
- 原有「接住光」图标继续作为系统桌面标识。应用内的日轮和三道水纹呼应湖面，锁屏与灵动岛使用系统图标，遵循宿主的渲染方式。

## 触摸与动效

湖岸和树影由静态 Canvas 绘制，水光、帆船、飞鸟和星光单独更新。静坐场景里的荷塘、海岸与山林也分开绘制静态和运动部分。静态卡片无需独立时钟。全屏画面使用前台单调时钟，暂停后从原来的相位继续。30 Hz 是请求的更新频率，实际流畅度取决于设备。

手掌、脚下、声音、目光、呼吸和心绪各有独立图形。按住时光圈跟随手指，画面细节略慢一步，抬手后从落点散开。滚动、遮挡或切到后台会取消跟踪。轻触反馈默认开启，可以在初次使用或设置中关闭。呼吸花瓣的节奏触感单独开启，画面暂停时一同停止。系统减少动态效果优先。

## 声音与时间

- 初始无声。练习默认等待读者，主动开启朗读才会前进。系统朗读和自然声可以并行。切句后废弃旧句的完成回调，切后台或音频中断后停止。
- 明确选择静坐时长才启动时间限制。静坐时可轻点场景收起操作，也保留显式按钮和退出入口。暂停期间不计时，结束时的磬声须单独选择。未计时的日常练习没有完成页。
- 动效、时长和声音都不代表用户的身体或情绪状态。练习不会要求跟随图形吸气或呼气。

旧设计记录见 [1.0.0（5）存档](docs/archive/design-build5.md)，其中的画面参数与测试结果限于旧版。
