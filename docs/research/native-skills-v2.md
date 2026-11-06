# 原生 SwiftUI 审美、动效与流光：第二轮来源审查

核对日期：2026-11-06。目标工程为原生 iPhone SwiftUI，`NowMindful.xcodeproj/project.pbxproj` 与 `Package.swift` 的最低 iOS 均为 17。本文是来源选择和实现建议，不代表已安装技能、已引入依赖、已实现效果或已完成真机性能验证。没有运行远程仓库代码。

这次应采用的组合：**AvdLee 的 SwiftUI 工程审查方式 + 动画技能中的“先读父视图与相邻元素、再选择动作”方法**。审美审查辅助采用 Josh Adams 的截图对照流程。流光与花瓣适合一个局部 Metal 色彩场配一个 Canvas；无需把应用改成网页、粒子演示或完整流体模拟。

## 经过实际文件阅读的五个来源

公开元数据和文件通过 GitHub connector 读取；下面链接固定在本次读取的主分支提交。所有五个仓库在读取时均为 public、未 archived。最近提交时间是维护信号，不是质量或兼容性证明；没有按 stars 排名。

| 来源 | 本次主分支提交 / 时间 UTC | 实际许可核对 | 对本应用最有用的部分 |
| --- | --- | --- | --- |
| [AvdLee / SwiftUI-Agent-Skill](https://github.com/AvdLee/SwiftUI-Agent-Skill) | `62bd760f005093d1e2e4de5db156e456a5f96400`，2026-11-06 08:39:42 | [MIT，Antoine van der Lee，2026](https://github.com/AvdLee/SwiftUI-Agent-Skill/blob/62bd760f005093d1e2e4de5db156e456a5f96400/LICENSE) | 局部状态与重绘边界、版本门控、触发式动画、明确的主题参考路由 |
| [vermont42 / iOS-Design-Agent-Skill](https://github.com/vermont42/iOS-Design-Agent-Skill) | `7606a41ad51fd040dc9cc813533e4d7552be4c49`，2026-03-22 18:54:36 | [MIT，Josh Adams，2026](https://github.com/vermont42/iOS-Design-Agent-Skill/blob/7606a41ad51fd040dc9cc813533e4d7552be4c49/LICENSE) | 截图 → 代码 → 按停留时长和严重程度排序 → 文件级建议的审美检查 |
| [Krythz43 / SwiftUI-Animations-Claude-Skill](https://github.com/Krythz43/SwiftUI-Animations-Claude-Skill) | `9a139ddb074b91173f24996254ae12e9c66d1e1d`，2026-05-12 05:33:14 | [MIT，Krythz43，2026](https://github.com/Krythz43/SwiftUI-Animations-Claude-Skill/blob/9a139ddb074b91173f24996254ae12e9c66d1e1d/LICENSE) | 交互上下文、安静的结束状态、减少动态效果、只对有意义的时刻反馈 |
| [twostraws / Inferno](https://github.com/twostraws/Inferno) | `a40c7a0bdec03aae1bd0b96c41d6a75451bafd2c`，2026-05-17 08:21:54 | [文件正文为 MIT，Paul Hudson 等；包含部分 shader 的原作者说明](https://github.com/twostraws/Inferno/blob/a40c7a0bdec03aae1bd0b96c41d6a75451bafd2c/LICENSE) | 小型 stitchable Metal 函数、时间参数、局部变形和 SwiftUI shader 接线 |
| [twostraws / Vortex](https://github.com/twostraws/Vortex) | `c9efc55beaf0837a8806f06615085365a3257b6d`，2026-04-03 10:26:15 | [MIT，Paul Hudson，2024](https://github.com/twostraws/Vortex/blob/c9efc55beaf0837a8806f06615085365a3257b6d/LICENSE) | 单 Canvas 复用 symbol、独立图形上下文、三轴投影，适合有翻转层次的少量花瓣 |

Inferno 的 GitHub 元数据返回 `NOASSERTION`，但仓库 `LICENSE` 正文明确是 MIT，并列出若干移植 shader 的来源。许可判断以所读文件正文为依据。若实质复制任一 MIT 来源代码或说明，应在分发物中保留相应版权和许可；本轮仅研究，没有复制生产代码。

### 1. AvdLee：作为工程检查主参考，局部采用

实际读过：[`skills/swiftui-expert-skill/SKILL.md`](https://github.com/AvdLee/SwiftUI-Agent-Skill/blob/62bd760f005093d1e2e4de5db156e456a5f96400/skills/swiftui-expert-skill/SKILL.md)、[`references/animation-advanced.md`](https://github.com/AvdLee/SwiftUI-Agent-Skill/blob/62bd760f005093d1e2e4de5db156e456a5f96400/skills/swiftui-expert-skill/references/animation-advanced.md)、[`references/performance-patterns.md`](https://github.com/AvdLee/SwiftUI-Agent-Skill/blob/62bd760f005093d1e2e4de5db156e456a5f96400/skills/swiftui-expert-skill/references/performance-patterns.md)、LICENSE；另读公开元数据、目录树、最新提交。

质量判断：它把 View 当作重绘边界，要求状态靠近消费方，使用原生控件并对新 API 做 availability 检查；高级动画参考区分 iOS 17 的 phase/keyframe 与 iOS 26 的宏。适合本应用的最低系统限制和局部装饰动画。

采用：动画时间只使图形子树更新，练习文本、导航和按钮不跟随每帧刷新；一次动作使用 trigger，避免手写多段 `DispatchQueue.asyncAfter`。不因“现代”而引入 iOS 26/27 功能。

局限：该仓库包含较新系统乃至未来硬件主题，不能全文照搬。其性能参考中的 POD/`memcmp` 等实现描述不应当作稳定 API 合同；“改变父状态会重绘所有子视图”等概括也需结合实际依赖和 Instruments 验证。这里只采用可审查的状态隔离原则。

### 2. Josh Adams：截图审美检查有用，装饰清单需要裁剪

实际读过：[`ios-design-agent-skill/SKILL.md`](https://github.com/vermont42/iOS-Design-Agent-Skill/blob/7606a41ad51fd040dc9cc813533e4d7552be4c49/ios-design-agent-skill/SKILL.md)、LICENSE，以及元数据、目录树、提交。

质量判断：技能明确面向 iOS 17+，要求语义字体、Dynamic Type、深浅色、对比度与减少动态效果；给出了截图和具体 SwiftUI 文件相互验证的流程。它较少依赖网页设计习惯。

采用：以用户停留最久的练习页为首要审查对象；每条改动应说明屏幕、截图中的问题、对应文件与实际收益。中文显示标题和正文要以真实排版判断字形、行长和节奏，不能只靠 `.fontDesign(.serif)` 认定高级。

局限：它把颜色少、空白多、没有卡片或装饰分隔线当作警讯，容易让正念界面过度装饰。“原生动画声明式就自动无障碍且性能好”也不是可以直接依赖的保证。安静阅读页可以保持低彩度和大留白；反馈仅用于必要的交互确认。

### 3. SwiftUI Animator：采用动作选择方法，保留本产品节奏

实际读过：[`skills/swiftui-animator/SKILL.md`](https://github.com/Krythz43/SwiftUI-Animations-Claude-Skill/blob/9a139ddb074b91173f24996254ae12e9c66d1e1d/skills/swiftui-animator/SKILL.md)、[`references/motion-principles.md`](https://github.com/Krythz43/SwiftUI-Animations-Claude-Skill/blob/9a139ddb074b91173f24996254ae12e9c66d1e1d/skills/swiftui-animator/references/motion-principles.md)、LICENSE，以及元数据、目录树、提交。未读其余子参考，未使用 npm 安装器。

质量判断：可操作性强。先识别目标元素、相邻元素和父容器，再决定轻反馈或重点动作；区分触摸反馈、过渡、装饰，并要求一次性反馈结束后静止。比“全加弹簧、全加呼吸光”更贴近原生交互。

采用：按钮只提供短促按下反馈，正文不逐字飞入；结束页安静落定，不加入庆祝粒子或连续成功脉冲。流光属于可关闭的装饰，不能成为呼吸节拍、进度暗示或倒计时替身。用户开启 Reduce Motion 时整个装饰冻结，而非仅按技能中的时长/距离阈值才处理。

局限：它给出的毫秒范围、80% 弹簧统一度、交错数量等是设计经验值，并非科学阈值。其 `drawingGroup()`、父状态与性能的概括需要测量；不把栅格化当作默认优化。本轮长期自主迭代授权高于其默认逐项确认模式，无需为了借用方法再索取批准。

### 4. Inferno：短函数和接线方式值得读，不把波形当流体

实际读过：[`Water.metal`](https://github.com/twostraws/Inferno/blob/a40c7a0bdec03aae1bd0b96c41d6a75451bafd2c/Sources/Inferno/Shaders/Transformation/Water.metal)、[`RelativeWave.metal`](https://github.com/twostraws/Inferno/blob/a40c7a0bdec03aae1bd0b96c41d6a75451bafd2c/Sources/Inferno/Shaders/Transformation/RelativeWave.metal)、[`GenerativePreview.swift`](https://github.com/twostraws/Inferno/blob/a40c7a0bdec03aae1bd0b96c41d6a75451bafd2c/Sandbox/Inferno/ShaderPreviews/GenerativePreview.swift)、[`Package.swift`](https://github.com/twostraws/Inferno/blob/a40c7a0bdec03aae1bd0b96c41d6a75451bafd2c/Package.swift)、LICENSE，以及元数据、目录树、提交。

`Water` 在 float 精度下计算时间相位并做周期约束，适合作为长时间运行的稳定性参考；`RelativeWave` 展示只需一个短函数就能做局部像素位移；预览展示 TimelineView、尺寸和 colorEffect 的参数接线。

边界：这些是解析波形变形，没有流体状态、压力求解或流场反馈。只扭曲原有平面色块仍会显得是平面色块。要改善流光，应让局部亮度、宽度、透明度和沿流线移动的高光共同变化。不要移植彩虹、闪烁和大范围波纹默认样式。Package 声明 iOS 15 不代表 shader 接口 iOS 15 可用；本工程直接以 Apple 核对的 iOS 17 接口为准。

### 5. Vortex：借鉴花瓣翻转和绘制复用，不引入粒子系统

实际读过：[`VortexView.swift`](https://github.com/twostraws/Vortex/blob/c9efc55beaf0837a8806f06615085365a3257b6d/Sources/Vortex/Views/VortexView.swift)、[`Particle.swift`](https://github.com/twostraws/Vortex/blob/c9efc55beaf0837a8806f06615085365a3257b6d/Sources/Vortex/System/Particle.swift)、[`Fireflies.swift`](https://github.com/twostraws/Vortex/blob/c9efc55beaf0837a8806f06615085365a3257b6d/Sources/Vortex/Presets/Fireflies.swift)、[`Package.swift`](https://github.com/twostraws/Vortex/blob/c9efc55beaf0837a8806f06615085365a3257b6d/Package.swift)、LICENSE，以及元数据、目录树、提交。

实际代码把 TimelineView 接到单 Canvas，通过 `resolveSymbol` 找图形，复制 context 后应用平移、缩放、颜色和三轴投影。对花瓣的价值在于：有些瓣面逐渐侧转、露出薄边、再转回，而不是所有轮廓只在同一平面缩放。

边界：默认目标 60 fps；所读 fireflies 预设每秒产生 200 粒子，不适合直接搬进正念页。所读 VortexView 内没有 Reduce Motion 或场景暂停门控，因此不能认为库替应用解决了这些要求。建议借用少量 symbol 与投影的构图方法，不安装整库、不增加源源不断的落花。

## 一条有边界的原生图形路线

**建议：局部 shader 流光 + 单 Canvas 花瓣，文本与控件保留普通 SwiftUI。** 这是一条待原型和测量的设计路线，不是本轮已实现结论。

| 路线 | 适合做什么 | 本项目的代价与限制 |
| --- | --- | --- |
| Canvas + TimelineView | 可控的曲面轮廓、透明叠层、少量花瓣、有限路径和 symbol | 需要设计好曲率、材质和遮挡；单纯反复 sin 缩放仍会像程序花。每帧复杂路径和大模糊需测量 |
| SwiftUI stitchable Metal shader | 连续的空间色彩场、沿局部流线移动的光、细微折射；iOS 17 可用 | 像素数和采样量决定负担；需要数值边界、预乘 alpha 和设备验证。不是用了 GPU 就自动省电 |
| Core Animation / CAShapeLayer | 已有静态画面或固定路径的平移、旋转、透明度和关键帧 | 可胜任有限层的瓣片动画，但新增 UIKit 桥接、暂停/恢复同步；对逐像素流光仍要额外方案 |

原型约束建议：

1. 图形只占练习页的一个限定区域；一个 shader pass，初始目标 30 fps，先验证视觉流动是否清晰。不要给整个页面或文字施加 distortion / layerEffect。
2. 花瓣保持约 8–14 个可识别的大面，深浅层有相互遮挡和透明传光；每一瓣的转角、开放幅度与相位略有差异，整体构图稳定。不做发射器、刚体、碰撞或无限粒子。
3. shader 先用 `colorEffect` 生成自足的光色与透明度，避免不必要的邻域采样。若确需折射，才对图形子层改用有限偏移的 `layerEffect` / `distortionEffect`，并声明准确的 `maxSampleOffset`。
4. 时间驱动的平流只改变细节；不要把整个形体按四秒/六秒规律涨缩。静止轮廓、暗处与高光流向都要在单张截图中成立。
5. 装饰动画与练习进度解耦；用户关闭动画、Reduce Motion、场景失活或视图不可见时停止更新并保留经过设计的静帧。
6. 在真实 iPhone 检查帧时间、发热与能耗；模拟器截图只能证明布局。至少对照正常/减少动态效果、深浅色、停留 30 秒后的画面和返回前台后的连贯性。若没有真机，记录为未验证。

Apple 的 [Canvas 文档](https://developer.apple.com/documentation/swiftui/canvas)说明了即时绘图、symbol、变换及每个绘图元素不具备独立交互/无障碍的限制；因此 Canvas 只放装饰。[colorEffect 文档](https://developer.apple.com/documentation/swiftui/view/coloreffect(_:isenabled:))的 Markdown availability 明确为 iOS 17。[layerEffect 文档](https://developer.apple.com/documentation/swiftui/view/layereffect(_:maxsampleoffset:isenabled:))要求正确声明跨像素采样距离。[CAAnimation 文档](https://developer.apple.com/documentation/quartzcore/caanimation)说明了通过具体子类驱动 CALayer 的路线。

Apple [WWDC24《Create custom visual effects with SwiftUI》19:40 之后](https://developer.apple.com/videos/play/wwdc2024/10151/)展示 shader 参数、GPU 执行与由 SwiftUI 传入时间；也展示用调试参数界面反复比较效果。可借鉴其“可暂停、可定位到同一时刻再比较”的验证方式。该视频同时涉及 iOS 18 的 TextRenderer / MeshGradient，不能整体照搬为 iOS 17 功能。本次官方网页部分只返回 JavaScript 提示，Canvas / colorEffect / CAAnimation 的官方 `.md` 内容通过只读 HTTP 获取后核对。

## 看过但没有选为主参考

- [Wholiver / swiftui-design-skill](https://github.com/Wholiver/swiftui-design-skill)：读了根 `SKILL.md`、元数据、目录树。上下文优先、不要廉价 SVG/emoji、先定义 tokens 等建议可用；但暖白、衬线、单暖色和“一屏一个炫技点”的配方也会制造另一种模板感。其前提写 iOS 18+ SDK，禁止 GeometryReader/UIColor 等表述过于绝对。未核对其 LICENSE 正文，未安装，不作为依赖来源。
- [eleev / swiftui-new-metal-shaders](https://github.com/eleev/swiftui-new-metal-shaders)：读了 `GlowingWave.metal`、对应 SwiftUI 组件、MIT LICENSE 和公开元数据；最后 push 为 2024-05-23。展示效果与 colorEffect 接线有参考价值，但所读 shader 中 `sqrt(min(uv.y, 40))` 可能接收负值，`tan` 也有奇点，不能原样用于长期运行。保留为视觉实验来源，不作为生产实现依据。
- Expo skills：适用技术栈不匹配；本工程原生 SwiftUI，不为套用技能引入 React Native 或网页容器。

本轮研究没有参与当前动画时钟故障的修复，也没有修改生产源文件。所读 `ContourField.swift` 用于判断当前画面以 Canvas 路径、透明渐变、光晕为主；时钟故障由独立工作处理。

## 产品边界

以上来源指导的是交互和绘制，不支持任何减压、睡眠、注意力或治疗效果主张。保留科学微练习、可选择/可停止的提示和无倒计时体验。花瓣与流光应承托觉察，不承担呼吸指导、完成奖励或“情绪正在改善”的暗示。
