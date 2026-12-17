# 此刻正念

等页面打开，刚挂断电话，或者坐到了饭桌前。留意一下手指还在不在用力，听听房间里还有什么声音。屏幕可以随时放下。

「此刻正念」是一个离线的中文 iPhone App。首页给出一句此刻能试的动作。点「开始练习」后，一段时间按落花或流水的方式经过。

## 2.0.0（10）

**此刻**　按住花瓣、卵石或曲带，向任意方向拖动。松手后物体保持新朝向，表面的形变慢慢消退。再次拖动从现有角度继续。换练习用开始按钮右侧的换一换图标，右上角柱状图直达今天的记录。

**练习**　按吃饭、运动、工作学习、通勤、起床、睡前、午休、等候、回消息和散会十个场景选择。六类共 66 条，每个场景也能按感官和收藏筛选。试着搜「吃饭目光」「运动呼吸」「等消息心绪」。

**听引导**　默认使用随应用提供的轻柔女声，也可选温和男声或系统朗读。在「我的 → 设置」试听，或在练习中的更多选项直接切换。两套内置音频都是预先制作的合成语音，运行时无需调用网络服务或下载模型。只有主动点听引导或试听才会播放。

**看时间经过**　默认一分钟、落花。可选半分钟、1、2、3、5、10、15、20 或 30 分钟，也可以不限时。落花依次落进水里，流水中一片叶子漂向另一岸。切换画面保留进度，确认新时长才重新计时。练习结束时留下一句收尾，可以再来一次，或随时离开。

**静坐**　可选静水、雨、远浪与风鸟。轻点收起或显示操作，拖动拨水。切到后台会停声并暂停，回到前台后手动继续。结束磬声单独开启。

**我的**　按日看小时、按周看每天的停留，月历用深浅显示每天的时长。点按或横向滑过柱子查看细节。时段热力图每格四小时。点停留记录可以再来一次。首页、练习和静坐分别采用淡杏、晴空蓝和浅水青，「我的」采用奶油黄。

**触感**　光影流动、轻触反馈与呼吸节奏触感默认开启，分别可关。画面触感有轻柔、适中和清晰三档。系统减少动态效果优先。按自己的节奏呼吸即可。

**主屏幕与锁屏**　打开 App 后在前台请求「回到正念」实时活动。单次最长约 8 小时，具体显示由系统和用户授权决定。可以在「我的 → 设置」关闭。锁屏与主屏幕的固定小组件由用户另行添加。

**隐私**　自然声在设备上合成。无需账号，没有广告、分析追踪或定时推送。应用只在本机保存收藏、偏好、最近打开和停留时间。可关闭新的停留记录，或删除已有记录。心情选择只用于当下推荐。没有排行榜、打卡或连续天数。

## 在 Mac 上运行

使用 Xcode 打开 `NowMindful.xcodeproj`，选择 `NowMindful` 方案与 iPhone 16 Pro 模拟器，点击 Run。也可以从仓库根目录执行下面的脚本。

```bash
scripts/run-simulator.sh
```

构建主应用需要 Xcode 的 Metal 编译组件。本次使用 Xcode 27.2、iOS 27.2 的模拟器。最低部署目标为 iOS 17，较旧系统未实测。脚本会核对机型和运行时。只有修改工程结构时才需要 XcodeGen 2.46.0 及以上版本，运行 `scripts/generate-project.sh` 重新生成已纳入版本管理的工程。没有第三方运行时依赖。

已打包的模拟器版可解压后双击「在模拟器中打开.command」，会创建或复用单独的「此刻正念 · 2.0 体验」模拟器。安装到真实 iPhone 需要另行签名，步骤和实机检查见 [iPhone 安装与验证](docs/iphone-install.md)。

## 三维图形与触感

主图使用 Metal 实时绘制。`Shared/Core/Orbit.swift` 独立处理旋转与减速。`Shared/Core/PracticeJournal.swift` 以实际前台时间记录片段并按本地日历切分。几何、光照和折射效果在 `App/Shaders/Relief.metal`，渲染管线和视图在 `App/Rendering`。手势、形变和触感路径分别在 `Shared/Core/SurfaceGesture.swift`、`Shared/Core/SurfaceContact.swift` 和 `App/Services/SurfaceHaptics.swift`。轻触反馈与独立呼吸触感由各自的开关控制。

`Shared/Visuals/Forms.xcassets` 保存随应用和组件分发的静态模型图。改动几何、着色或光照后在支持 Metal 的 Mac 上运行 `scripts/render-form-stills.sh`，即可从同一份模型重新生成日夜两套图。正常安装和运行不需要重新生成。

场景页的十幅小图由 `scripts/render-occasions.py` 离线渲染。源码包包含成图与制作脚本，正常运行不需要 Blender。`App/Guides` 保存两套离线引导和文案索引，修改口播文字时同步更新两套对应的音频及索引。导出脚本会比对文字和资源。

## 构建与验证

```bash
scripts/build-simulator.sh
scripts/test-core.sh
scripts/test-simulator.sh
```

核心脚本运行 Swift 核心、内容、脚本、会话、时钟及模拟音频边界检查。模拟器脚本可在末尾指定一台测试用 iPhone 模拟器的 UDID，原生截图和测试结果在 `artifacts/`。部分旧界面用例沿用早期菜单和无计时假设，当前关键路径见下方验证记录。系统界面测试会操作专用模拟器的桌面、锁屏与系统设置，位于 `NowMindfulSystemSurfaces`。长时性能与八小时陪伴观察分别使用独立方案和专用设备。

从仓库导出源码，或将当前 Release 模拟器构建与启动脚本一起打包，可执行以下命令。导出脚本会校验文件、资源、平台、应用标识和可执行权限。

```bash
python3 scripts/package-release.py --source --output 交付/2.0.0-10
xcodebuild -project NowMindful.xcodeproj -scheme NowMindful -configuration Release \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/Release CODE_SIGNING_ALLOWED=NO ARCHS=arm64 build
python3 scripts/package-release.py --output 交付/2.0.0-10 \
  --simulator build/Release/Build/Products/Release-iphonesimulator/NowMindful.app
```

## 项目结构与依据

- `App` 包含 SwiftUI 页面、交互状态、朗读、自然声、触感和锁屏陪伴服务。
- `Shared/Core` 提供练习目录、筛选、时段、路由、本地记录、前台计时与静坐状态。`Shared/Visuals` 和 `Shared/Activity` 供主应用与扩展共用。
- `Shared/Resources` 包含原创中文练习和来源说明。`Widgets` 包含锁屏、主屏幕小组件与实时活动。
- `Tests` 包含功能测试、原生交互、系统表面与长时观察。

[使用场景与产品设计](docs/产品设计说明.md) · [书目、研究与字体来源](docs/research.md) · [验证记录](docs/verification.md)
