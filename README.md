# 此刻正念

一款安静留在锁屏上的原生 iPhone 正念 App。看见一句邀请，感受一下此刻；打开后可以自然停留，也可以随时回到手边的事。

## 目前包含
- 锁屏矩形和单行小组件：按一天四个时段轮换原创提示，轻点进入对应练习。
- 用户主动开启的八小时实时活动：支持锁屏及灵动岛，无小时弹窗、声音、角标或自动续期。
- 六类、18个原创练习：双手、脚下、声音、目光、自然呼吸和心绪；花瓣持续展开／回拢，承托面滚动，波前与光幕穿行，心绪光场流动交叠。
- 练习没有倒计时、进度、自动翻页或完成页。一句邀请保持不变，补充引导按需展开，退出立即生效。
- 分类切换、按压、进入与阅读层切换均有即时动效反馈；练习文字保持稳定。
- 独立可选的呼吸节奏触感，默认关闭；只在前台呼吸画面允许运动时跟随实际花瓣阶段，模拟器不能验证手感。
- 收藏、最近100次打开记录、练习依据与来源、深色模式、大字体和辅助功能标签；系统“减少动态效果”及应用内开关均可停下画面。
- 离线内容、本地存储，无账号、广告、分析追踪或远程推送。

提醒的形式由系统决定。小组件需要用户手动添加；灵动岛不是永久悬浮层，单次实时活动最长八小时。研究剂量与本产品微练习有明确区别，应用不承诺临床疗效。

## 在 Mac 上运行
当前构建与模拟器验证使用 Xcode27.2 和 iOS27.2 runtime。最低部署目标是 iOS17；较旧系统尚未做运行验证。工程已经生成，日常运行不需要安装第三方依赖。

1. 打开 NowMindful.xcodeproj。
2. 选择 NowMindful scheme 与 iPhone16Pro 模拟器。
3. Run。也可以在项目目录运行：

```bash
scripts/run-simulator.sh
```

模拟器不需要登录 Apple ID 或连接 iPhone。下载 runtime 可用：

```bash
xcodebuild -downloadPlatform iOS -buildVersion 24B8117 -architectureVariant arm64
```

这里固定的是支持iPhone16Pro的iOS27.2运行时。仅填写27.2可能选中同版本号的Duo专用运行时；启动脚本也会检查机型兼容性。

工程包含原生 Metal 光影。如果新环境提示缺少 Metal Toolchain，可运行 `xcodebuild -downloadComponent metalToolchain` 后再构建；本机已安装并完成实际编译。

## 回来后安装到 iPhone
详见 [iPhone 安装与验证](docs/iphone-install.md)。使用现有 Apple ID 的 Personal Team 即可尝试本机签名；免费签名七天后需重新构建安装。手机端尚未验证的行为不会用模拟器结果代替。

## 构建与测试
```bash
scripts/build-simulator.sh
scripts/test-core.sh
scripts/test-simulator.sh SIMULATOR_UDID
```

核心脚本包含内容、旧记录迁移、路由、无计时会话和动画时钟检查。最后一条运行真实 XCUITest；日志、xcresult 和截图在 artifacts/，构建产品在 build/。最新检查记录见 [验证记录](docs/verification.md)。

普通 `NowMindful` 测试方案只运行常规界面回归。系统界面探针放在 `NowMindfulSystemSurfaces`；八小时观察和长时间性能探针分别使用独立的手动方案与明确启用条件，不会随普通测试启动。

## 项目结构
- App：SwiftUI页面、会话状态与ActivityKit服务。
- Shared/Core：跨App/扩展共用的模型、内容校验、日历时段、路由与本地存储；可单独做Swift Package测试。
- Shared/Resources：原创练习与可追溯来源。
- Widgets：WidgetKit和实时活动的原生界面。
- Tests：核心、内容、会话状态、动画时钟与原生界面测试。

工程由 project.yml 生成。只有修改构建结构时才需 XcodeGen2.46.0及 scripts/generate-project.sh；生成后的Xcode工程已纳入版本管理。没有运行时第三方库。

## 内容与来源
书目与研究核查边界、原始链接及开源借鉴记录见 [研究与内容说明](docs/research.md)。文案和几何动效为本项目原创；没有复制书籍长段落、第三方音频或其他App的素材。

使用场景和设计取舍见 [产品设计说明](docs/产品设计说明.md)。
