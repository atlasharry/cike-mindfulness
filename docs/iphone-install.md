# iPhone 安装与真机检查

目标手机：iPhone16Pro，iOS27.2。Mac上的开发和模拟器测试不需要手机；以下步骤留到用户回来后进行。

## 安装
1. 用数据线连接iPhone与Mac，解锁手机，按提示信任电脑。
2. 在Xcode → Settings → Accounts登录自己的Apple Account。密码和验证码由本人输入。
3. 打开NowMindful.xcodeproj，在NowMindful和NowMindfulWidgets两个target的Signing & Capabilities中选择同一个Personal Team，保留Automatically manage signing。
4. 若Apple提示Bundle ID冲突，为两个target改成自己的唯一前缀，extension ID必须以主App ID开头；URL scheme cikemindfulness不需要更改。
5. Xcode中选择真实iPhone。按系统提示开启“设置 → 隐私与安全性 → 开发者模式”，完成重启与确认；首次配对前此入口可能不出现。
6. Run；若系统要求信任开发者证书，在“设置 → 通用 → VPN与设备管理”完成。安装后App可以独立运行，无需一直连接Mac。

免费Personal Team配置文件七天到期，届时用相同Bundle ID重新构建安装。不要为续签删除App，否则可能丢失本地记录。TestFlight或正式分发不属于本次首版范围。

## 添加锁屏入口
先打开App一次，再长按锁屏 → 自定 → 锁定屏幕 → 时间下方小组件区域 → 此刻正念，添加矩形版本。日期旁也可以添加单行版本。系统控制组件刷新、颜色与可见性；另一张未添加组件的锁屏不会自动继承。

## 真机验收
- [ ] 锁屏矩形/单行文案可读，点击进入对应练习。
- [ ] 开启陪伴后出现真实锁屏实时活动；灵动岛紧凑、长按展开与返回App正常。
- [ ] 手动结束、App重开后恢复状态、系统结束后的状态一致。
- [ ] 常亮显示低亮度、锁屏、低电量、专注模式以及与其他活动并存时的表现可接受。
- [ ] 练习可一直停留，文字不自动变化；没有计时、进度或完成页。
- [ ] 后台/锁屏期间画面暂停，返回后自动续动；若之前主动停止画面，返回后仍保持停止。
- [ ] 系统“减少动态效果”生效；应用内关闭“光影流动”后保持静止，文字和操作仍可用。
- [ ] 最大字号下邀请、补充引导和退出均可阅读和操作；用 VoiceOver 检查焦点顺序与朗读。
- [ ] 在真机上连续观看花瓣与流光，检查流畅度、发热和电量影响；模拟器不能代替这些检查。
- [ ] 进入练习反馈与呼吸节奏触感均默认关闭。单独开启「呼吸节奏触感」，在呼吸练习检查展开／回落的触感，以及停止画面、打开说明、锁屏或退出后及时停止。系统设置可能使触感无效；无需强迫自身呼吸与画面一致。
- [ ] 飞行模式下内容与练习仍可使用。
- [ ] 无定时通知、声音、角标或通知权限申请。
- [ ] 免费签名有效期内可脱离Mac独立启动。

## 官方依据
- [个人团队与七天限制](https://developer.apple.com/help/account/basics/about-your-developer-account)
- [设备开发者模式](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device)
- [添加锁屏小组件](https://support.apple.com/en-nz/118610)
- [实时活动生命周期](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)
