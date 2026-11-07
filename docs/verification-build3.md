# V2 验证与证据索引

更新：2026-11-07。当前运行时检查点为 **`10f9a89`，版本1.0.0（3）**。当前完整UI回归、独立源码重建、Release包烟测、交付启动器及静态小组件实际换段均已取得证据；build2一小时停留、原安装版本的八小时终态与随后恢复也已闭合各自范围。本页记录已取得的原生与源码证据；交付文件及哈希清单位于项目的 `交付/` 目录，开发目标的时间窗口另由任务状态管理。

依据 [V2 契约](specs/v2-contracts.md)和[产品说明](../PRODUCT.md)：一句落点与辅助提示保持稳定；无练习时长、倒计时、进度、自动换句、完成页或自动结束；一次操作退出。后台只暂停画面，回前台自动恢复允许的动效；一次真实呈现只记一次「最近打开」，新记录不制造测量值。独立八小时陪伴不构成练习计时。

## 当前可用证据

以下列出各范围的适用结果，不把重叠回归累加成更多测试。日期均为2026年11月7日、上海时间。

| 范围 | 已观察结果与适用范围 | 证据入口 |
| --- | --- | --- |
| 当前导出源码的核心／内容／状态 | 独立解压目录内运行脚本，36项核心、23项内容测试及两个生产状态检查程序通过。覆盖旧记录原值保留、新记录无假时长、偏好兼容、清空保留收藏、路由、民用时段及动画相位。 | [交付构建报告](reports/delivery-package-v3.md)、[本次日志](../artifacts/package-rebuild/fresh-core.log)、[核心范围](reports/untimed-core-v2.md)、[内容范围](reports/content-v2.md) |
| 当前版本完整UI回归，04:55–05:04 | **11/11通过，0失败／跳过**；build3两项窄修均在构建内。实际停留92.74033秒，文字稳定、无任务语义；直接退出、一次访问一次记录、偏好、冷／热与嵌套路由、最大字号均通过。43项运行／构建输入前后不变。 | [build3最终UI报告](reports/final-ui-regression-v3.md)、[结果包](../artifacts/final-ui-regression-v3/20261107-045523/TestResults.xcresult)、[摘要](../artifacts/final-ui-regression-v3/20261107-045523/summary.json) |
| 普通全屏与材质工艺 | 普通进入／返回、同／不同ID排队路由、隐藏文字／收藏／冻结保留及真实Reduce Motion切换通过。六类首页／练习的有效浅色与**校正后真实深色**图像经复核，五项原视觉问题已解决。四类材质各有实际20秒录屏与运动像素证据。 | [普通呈现QA](reports/craft-qa-v2.md)、[独立工艺确认](reports/craft-confirmation-v2.md)、[材质动效](reports/material-motion-v2.md) |
| SE3小屏与build3两分支 | 先前四项标准字号、四项最大字号及I／J分项通过保留，**不合称最终二进制重跑八项**。build3焦点M另通过：Home标准XXL/XXXL内在高度遮底修正局部对比至浅色约4.98:1／深色8.83:1；AX隐藏文字时显示现有艺术，允许运动时实际变化，关闭全局动效／手动冻结／真实Reduce Motion时均零变化。 | [小屏分次结果与最终M](reports/small-layout-v2.md)、[M结果目录](../artifacts/small-layout-v2/20261107-043241/) |
| 锁屏／灵动岛系统表面 | 新系统默认底材与语义文字样式下，浅色、真实深色、最大辅助字号三次实际开启／恢复／结束各通过。所查锁屏宿主主／次文字对比约21:1／6.36:1。未把未重测的minimal岛或重新放置inline算作新通过。 | [系统设计与原生结果](reports/system-design-v2.md) |
| build3静态小组件实际换段 | 正常矩形宿主在**05:56:11**显示「留意两边不同的触感」，**06:04:02**显示预定的「感受一次轻微的变化」。未启动目标App、点击／强制刷新小组件或改时钟；前后内容匹配实际Core调度。证明这一次观察区间内换段，**不证明精确06:00更新**。 | [实际换段报告](reports/widget-rollover-v3.md)、[机器比较](../artifacts/widget-rollover-v3/comparison.json) |
| 独立八小时终态与原App恢复 | 原1.0（1）安装保留：到期前后独立系统观察各1项通过，07:09锁屏已显示结束卡片，取证均早于目标App重开；原生录像直接解码显示内容在PTS **75.011667–75.130000秒**由可辨变为不可辨，**不映射为精确UTC**。之后恢复检查1项通过、07:12:54结束：Start可用、End缺席，未点Start／End，本次区间未自动续期；原17个包文件不变。 | [八小时观察](reports/eight-hour-soak.md)、[恢复结果](reports/soak-recovery-result.md)、[媒体时间证据](../artifacts/soak-v2/cap-transition/transition-evidence.json)、[恢复溯源](../artifacts/soak-recovery-probe/result-provenance.json) |
| 新图标 | 实际SpringBoard的Default／Dark选择与正常首页捕获：最终1项通过，系统圆角、透明深色前景与恢复Default均已核实；发现控件的探针另计。 | [图标报告](reports/icon-v2.md)、[原生结果](../artifacts/icon-v2/native/selected-appearances-v2.xcresult) |
| build2 Release短性能，约02:54–03:00 | `a5cf45b`的30秒预热＋120秒运动／60秒冻结／120秒运动完成；native与resource有效、无错误。冻结验证0通道变化；宿主单CPU核等效占用中位数约**15.42%／0%／13.75%**。Time Profiler表有已导出样本。**不是build3重新测量。** | [性能报告](reports/performance-v2.md)、[短测状态](../artifacts/performance-v2/profile-final/status.json)、[资源窗口](../artifacts/performance-v2/profile-final/resource-summary.json)、[trace摘要](../artifacts/performance-v2/profile-final/trace-summary.json) |
| build2 Release一小时前台停留，03:11–04:11 | **3608.77真实秒完成**，同一邀请、五次运动检查、恰好一个打开记录；239个资源样本、四个15分钟窗口均有效，原PID未替换、无观察到的后台／崩溃，清理完成。未观察到持续上升RSS趋势，不等于证明无泄漏。 | [长停留报告](reports/performance-v2.md)、[最终状态](../artifacts/performance-v2/longstay-final/status.json)、[四窗口资源数据](../artifacts/performance-v2/longstay-final/resource-summary.json) |
| 当前源码包重建与Release烟测 | 导出`10f9a89`、独立解压后Release构建成功。独立NO-AUT依赖Runner **3/3通过**：首次介绍、呼吸与心绪、稳定文字、运动、冻结／恢复和直接退出；全部14个已安装Release文件前后哈希不变，未被Debug产品替换。 | [交付构建报告](reports/delivery-package-v3.md)、[烟测报告](reports/package-smoke-v3.md)、[本次构建日志](../artifacts/package-rebuild/fresh-release-build.log) |
| 交付启动器与源码卫生 | `.command`已实际安装／启动交付的build3模拟器包，保护八小时设备的拒绝分支也已检查。旧探针归档、手动测试隔离、版本字段已核实；未授权长测的1项跳过仅证明守卫。build2生产差异审查未见可操作问题，build3窄修由M及当前11项回归验证。 | [交付报告](reports/delivery-package-v3.md)、[卫生修复复核](reports/release-hygiene-v2.md)、[既有代码审查](reports/final-code-review-v2.md)、[探针复核](reports/performance-probe-review.md) |

环境为Xcode27.2、iOS27.2（`24B8117`）；当前11项UI在QA iPhone16Pro，导出Release包烟测在预览iPhone16Pro，小屏使用SE3。build2性能数字属于Mac宿主的被测App进程，不能外推为iPhone CPU/GPU、电池或热量表现，也不证明零泄漏或零掉帧。工艺确认查看的是原生图像与录屏提取帧，不认证连续播放舒适度。

## 版本与证据对应

[build3冻结清单](../artifacts/package-rebuild/build3-runtime-source.json)的43项输入已只读核对，均与当前文件及`10f9a89`提交内容一致；当前11项UI前后43项不变、测试文件另行核对，见[build3检查点核对](../artifacts/final-ui-regression-v3/20261107-045523/checkpoint-verification.json)。导出源码重建及Release烟测对应这组输入；后补文档不改变这43项运行输入。最终源码归档再次按该清单核对，摘要见交付目录。

性能短测与一小时停留固定对应**build2／`a5cf45b`**的[43项清单](../artifacts/performance-v2/final-runtime-source.json)，各自前后均无漂移。之后运行代码仅增加Home标准XXL/XXXL遮底、AX主动隐藏文字后显示艺术两个UI分支，并调整build元数据；引擎、shader、Core与服务未改。**build3不称为当时精确测量的build2**，也不把旧43项清单称为匹配当前整个工作区。

八小时观察保留的是**1.0（1）旧安装及旧视觉**；CompanionService、CompanionSessionPolicy、MindfulnessAttributes三份生命周期源码已核对，与当时及当前`10f9a89`逐字节相同，见[生命周期范围](../artifacts/soak-v2/lifecycle-scope.json)。本结果验证这条未变路径，**不是最终build3视觉运行八小时**。独立系统观察前后安装／数据容器身份与17个包文件相同，进程快照无目标进程；这些快照不是连续进程追踪。恢复启动后的系统卡片消失，也未冒充启动前系统自行到期的证据。

工艺／材料捕获对应较早`0439273b…`的PracticeView；材质与shader仍对应当前值。后续页脚／菜单／遮底／AX隐藏艺术分支由小屏分项、M及当前11项回归补充覆盖，未把旧画面重标为最终二进制证据。真实深色采用[校正后的完整图组](../artifacts/craft-qa-v2/appearance-final/20261107-020159/)，排除初始错标dark组。

历史仍可查：[原计时版索引](archive/verification-v1.md)、[V2初始UI](reports/untimed-qa-v2.md)、[build2完整UI](reports/final-ui-regression-v2.md)、[初始动效／冻结／Reduce Motion](reports/untimed-motion-v2.md)、[已撤回zoom原型](reports/transition-qa-v2.md)。历史通过保留版本边界，未与本表相加或用作当前zoom承诺。

## 交付文件与验证边界

交付包含可双击启动的模拟器包、完整源码、原生录屏／截图、独立验收摘要与SHA-256清单。模拟器压缩包解压后，14个应用文件与已烟测Release一致，启动脚本权限保留。源码采用提交快照导出，并另行核对43项运行输入；原始大型xcresult与未改动MOV保留在工作目录 `artifacts/`，不是应用运行依赖。

最低部署目标为iOS17；已有目标编译／类型检查，**iOS17–26仍无运行验收**。真机安装、触感、VoiceOver朗读／手势、常亮低亮度、低电量／专注模式及持续性能均留给[真机检查](iphone-install.md)。模拟器共享宿主网络，未打开外链不等于断网实测；源码无网络客户端／追踪不等于完整流量审计。

常规复核入口为`scripts/test-core.sh`和`scripts/test-simulator.sh 指定UDID`；系统、动效、性能与长测按各自显式范围执行，专用八小时设备不用于普通回归。构建、行为、视觉与真机结论分别记录。
