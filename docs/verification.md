# V2 验证与证据索引

更新：2026-11-07。V2 基线为 `271e7af`；当前普通全屏呈现、安静页脚与材质细化仍在整体验收中，工作窗口持续至当日08:16。**已有基线通过证据，不等于最新工作区已全部验收。** 原计时版记录保留于[历史验证页](archive/verification-v1.md)。

当前依据为 [V2 契约](specs/v2-contracts.md)和[产品说明](../PRODUCT.md)：一句具体落点与辅助提示保持稳定；无练习时长、倒计时、进度、自动换句、完成页或自动结束；一次操作退出。后台只暂停画面，回前台自动恢复允许的动效；一次真实呈现只记一次「最近打开」，新记录不制造时长或完成值。独立的用户开启八小时陪伴不构成练习计时。

## 已取得的证据

| 范围与日期（上海时间） | 结果与实际含义 | 报告／原始证据 |
| --- | --- | --- |
| 核心、内容、会话与动画时钟；11月7日01:30 | `scripts/test-core.sh`：36项核心、23项内容测试通过；真实 PracticeSession 与 MotionDriver 两个检查程序通过。涵盖旧UUID/日期/秒数/两种完成值保留、新记录无测量字段、偏好兼容、清空保留收藏、路由与民用时段。 | [日志](../artifacts/logs/core-checks-v2.log)、[核心范围](reports/untimed-core-v2.md)、[内容范围](reports/content-v2.md) |
| V2 原生行为基线；11月6日23:56至7日00:05 | **11通过，0失败／跳过**。包含真实至少75秒停留、稳定文字、无任务语义、立即退出、补充引导、一次访问一次记录、收藏与偏好持久化、冷／热URL及嵌套页路由、最大辅助字号。 | [报告](reports/untimed-qa-v2.md)、[结果包](../artifacts/untimed-v2-ui/20261106-235645-34473/TestResults.xcresult)、[结果摘要](../artifacts/untimed-v2-ui/20261106-235645-34473/summary.json) |
| V2 原生动效基线；11月7日00:17–00:23 | **4通过，0失败／跳过**。呼吸花瓣与心绪光场实际像素变化；手动冻结和真实系统 Reduce Motion 均为艺术区域零变化；继续及回前台自动恢复。实际录屏各约20秒。 | [报告](reports/untimed-motion-v2.md)、[像素数据](../artifacts/v2-motion/pixel-evidence.json)、[花瓣录屏](../artifacts/v2-motion/petal-native-20s.mov)、[光场录屏](../artifacts/v2-motion/flow-native-20s.mov) |
| 核心／服务与交付卫生源码审查；11月7日 | 核心、持久化、呈现协调、陪伴恢复与动画生命周期未发现可操作缺陷；交付审查另列旧测试、长测隔离、文档及版本配置问题，修复尚需核实。源码审查不替代原生执行。 | [代码审查](reports/code-review-v2.md)、[交付卫生审查](reports/release-hygiene-v2.md) |

原生基线环境为 Xcode27.2、iPhone16Pro 模拟器、iOS27.2（`24B8117`），QA设备 `17BB6E55-DB12-4182-BD8C-BD1E43A3AE08`。UI与动效运行均实际编译 App、Metal、Widget 和测试目标；它们不构成当前改动的最终 Release／真机安装证明。

## 源码对应关系

本页更新时只读比对了原生基线的运行前后清单：UI的56项、动效的33项记录均无变化；清单中 App／Shared／Widgets 文件均与 `271e7af` 对应。完整哈希见 [UI前](../artifacts/untimed-v2-ui/20261106-235645-34473/source-before.json)／[后](../artifacts/untimed-v2-ui/20261106-235645-34473/source-after.json)、[动效前](../artifacts/v2-motion/source-provenance-before.json)／[后](../artifacts/v2-motion/source-provenance-after.json)。这些清单覆盖各自列出的文件，不能推及遗漏输入；核心复检日志没有同等的前后哈希清单。

最新工作区的 PracticeView、PresenceField 和 Metal shader 已不同于上述基线，需使用新结果与新哈希确认。01:12–01:17的[四项转场通过报告](reports/transition-qa-v2.md)对应已撤回的 Home zoom 原型；可保留其当时的状态／路由证据，**不能作为当前普通全屏转场已通过的证明**。

## 当前待闭合

- 最新普通全屏呈现、页脚、文字显隐与同ID排队路由的原生回归及录屏；最新手／脚／心绪材质的连续运动、冻结与 Reduce Motion；小屏、深浅主题和最大字号的当前布局。相关运行与报告正在整理，尚未在本页记为通过。
- 八小时 ActivityKit 观察的实际到期／恢复证据；当前版本的系统小组件与陪伴集成结论。旧系统界面截图或「已开始长测」不能替代完整结果，也不能把系统未暴露的界面算通过。
- 旧计时测试归档、长测专用入口隔离、版本字段与最终源码包一致性。交付前应以最新日志及源清单更新本页，保留历史结果的适用版本。

## 验证边界与复核入口

最低部署目标为 iOS17；已有 iOS17目标的编译／类型检查，**iOS17–26尚无运行验收**。物理iPhone安装、真实触感、VoiceOver朗读与手势、常亮低亮度、低电量／专注模式、热量、电池与长期帧表现均按约定留给[真机检查](iphone-install.md)。模拟器共享宿主网络，本地流程未打开外部链接不等于已证实断网运行。无网络客户端、普通通知申请或追踪代码的源码检查，也不是完整网络流量审计。

常规复核使用 `scripts/test-core.sh` 和 `scripts/test-simulator.sh QA_UDID`，先确认当前源码与目标测试范围；动效／系统探针按相应报告选定类，不直接运行混有旧探针或长测的整个系统目标。专用八小时设备不得用于安装、启动或普通回归。构建、模拟器行为、视觉判断与真机结论分别记录，不互相代替。
