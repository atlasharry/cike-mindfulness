# Build3 源码包与模拟器交付验证

运行代码检查点为 `10f9a890dc6d20516fb55d545da4de5d49ad83c4`，版本1.0.0（3）。文档后续补齐不会改变该运行代码快照。

## 独立导出与重新构建

从 Git 检查点导出 `artifacts/package-rebuild/source-candidate-build3.zip`，用 macOS `ditto` 解压到独立的 `candidate-build3/此刻正念` 目录。逐项比对43个运行／构建输入，与工作区一致；执行权限也在归档解压中保留。来源及哈希见 `artifacts/package-rebuild/build3-runtime-source.json`。

在解压目录运行实际的 `scripts/test-core.sh`：36项核心、23项内容测试和两个生产状态检查程序均通过。随后以该目录的已生成 Xcode 工程进行独立 Release 构建，返回 `BUILD SUCCEEDED`；没有依赖工作区的 DerivedData 或源文件路径。构建使用本机已安装的 Xcode27.2、SDK和Metal工具链，并不声称无开发工具也能重新编译。

- 原始日志：`artifacts/package-rebuild/fresh-core.log`、`fresh-release-build.log`。
- 产品：`build/PackagedReleaseDerivedData/Build/Products/Release-iphonesimulator/NowMindful.app`。
- App和嵌入扩展均为1.0.0（3）；内容资源、隐私清单、Metal库与图标均随包提供。

## 实际安装与运行

将这个精确 Release 包安装到预览模拟器后，所有14个包内文件与构建结果的哈希一致。独立、无 AUT 构建依赖的烟测 Runner 执行3项真实界面检查，全部通过；前后安装路径、inode、创建时间及14个文件哈希保持不变，证明测试没有把它替换成另一份 Debug 应用。详见 [Release 烟测报告](package-smoke-v3.md)。

实际录制两段约20.5秒的花瓣／流光 MOV，保留稳定文字与原生操作界面。交付 MP4 为比例转码的884×1920版本，不补帧、不加速；未用于像素或性能数值断言。PNG均直接复制自原生截图，来源清单随预览文件提供。

## 可直接运行的交付文件

`交付/此刻正念-模拟器/NowMindful.app` 与上述烟测产品逐文件一致。随包的 `在模拟器中打开.command` 通过语法检查，并在QA17模拟器上实际完成安装、启动；原生截图 `artifacts/package-rebuild/delivery-launch-native.png` 显示正常首次介绍页。该脚本不传入清空数据或测试模式参数。

另实测了专用八小时设备的拒绝分支：退出1，提示设备受保护，没有执行安装。对应日志为 `delivery-launch-test.log`、`delivery-launch-test-final.log` 与 `delivery-protected-device.log`。启动提示随后改为可读设备名称，并已再次实际运行。

该包是 Mac 模拟器产品，未提供或伪装为签名的 iPhone IPA。真机签名、实际触感、常亮低亮度、VoiceOver朗读及手机功耗仍按约定等待连接设备。模拟器内系统呈现和八小时观察分别由其专属报告确认。

模拟器ZIP已独立解压核对：14个应用文件与原Release哈希一致，启动脚本内容与执行权限保留；见 `artifacts/package-rebuild/delivery-archive-check-final.json`。最终源码ZIP由后续文档提交快照导出，运行代码仍固定于10f9a89；其43项输入与归档哈希另行记录。交付目录包含原生预览、验收摘要及SHA-256清单。上述结果不能外推到今后的运行代码修改。
