# 此刻正念：来源与证据边界

来源核对日期：2026-11-06。本文记录项目已有的内容依据，不是系统综述，也不是临床有效性评估。2.0 的练习沿用下面的书目与研究范围。交互、平台和字体的核对另列在文末。

本应用提供六十六个原创中文练习。每个提示有具体的注意落点，也允许感受模糊、心绪仍在或注意转移；需要时可以主动展开补充引导，随时离开。我们没有开展这些提示及其交互方式的效果或安全性试验。打开过练习、停留较久或主观上舒服，都不构成疗效证明。应用提供一次可选择的觉察机会，不保证减压、提高效率、改善睡眠或改变情绪。

## 三种来源，各自承担什么

| 层次 | 用途 | 不代表什么 |
| --- | --- | --- |
| 书籍与实践传统 | 启发在日常动作、感官与工作间隙中练习觉察 | 作者认可应用、逐字转述、已读完整著作或临床证据 |
| 相关研究 | 解释为什么值得区分觉察、接纳、训练剂量和结果指标 | 原创微练习已经有效，或研究结果可以按时长等比例换算 |
| 公共健康指导 | 帮助设计可选择、能停止、能转向外部感官的提示 | WHO / NIH 认证、个体安全保证或专业支持的替代品 |

`Shared/Resources/sources.json` 中，`kind` 对应以上类型；`summary` 说明有关内容，`limitation` 保留外推限制。每个练习的 `sourceIDs` 是来源关系，不是疗效认证；`evidenceNote` 进一步说明该练习的证据边界。

## 书籍：仅使用公开介绍作为灵感

1. **Sharon Salzberg，Real Happiness at Work**。作者公开页面介绍工作中的正念、善意，以及可融入日常的短练习。本应用据此选择工作间隙作为情境，没有照译页面举例，也不采用其宣传性疗效语言。[作者介绍](https://www.sharonsalzberg.com/real-happiness-at-work)

   中文识别名为《一平方米的静心》，ISBN 9787569918878（项目此前提供的版本元数据；本轮核对的是英文作者页，未以此核对中文全文）。作者页标注最初于 2013 年推出；应用的年份明确注明这是作者页所列初版信息。

2. **Thich Nhat Hanh，The Miracle of Mindfulness**。Beacon Press 的简介用洗碗、接电话等例子说明日常活动也可以成为觉察机会。应用借鉴这个方向，使用手部接触、动作和自然呼吸等入口；具体的中文感官提示由本应用编写。[出版社介绍](https://www.beacon.org/The-Miracle-of-Mindfulness-P2248.aspx)

   当前链接指向 2025 年版，应用标注的是该链接版本年份，不能把它当作著作最初出版年。

3. **Thich Nhat Hanh，Work: How to Find Joy and Meaning in Each Hour of the Day**，项目中文识别名《和繁重的工作一起修行》。Parallax Press 介绍了工作、家庭与日常选择中的实践。本应用据此将提示安排在任务切换与普通动作中。[出版社介绍](https://www.parallax.org/product/work/)

   本轮读取的出版社页未明确列出年份，应用保留“出版页未标注”，没有推测出版年。

**三本书的完整正文均未阅读。** 不声称复现其中某章的方法，不提供未经核对的原句、页码或作者授权。书目用于说明灵感来源，而非让原创内容借用权威。

2026年11月7日补充复核：再次打开上述三个作者／出版社页面，确认作者页仍标注 2013、Beacon 所链接版本仍标注 2025年10月7日、Parallax 页面仍未明确列出出版年份。Beacon 的 Excerpt 标签在本次读取中没有返回正文，因此没有把该标签计为已经阅读的书摘；完整著作未读的边界不变。本次只复核公开书目信息，没有修改应用内文案或增加疗效结论。

## 相关研究：训练与本应用存在剂量和场景差异

### Schumer、Lindsay 与 Creswell（2018）

*Brief mindfulness training for negative affectivity: A systematic review and meta-analysis*，Journal of Consulting and Clinical Psychology，86(7)，569–583。DOI：10.1037/ccp0000324。[论文摘要与元数据](https://pubmed.ncbi.nlm.nih.gov/29939051/)；[出版社补充材料入口](https://supp.apa.org/psycarticles/supplemental/ccp0000324/ccp0000324_supp.html)

摘要报告六十五项随机试验、5,489 人，训练包含单次至两周的多种方案。负性情绪的合并标准化效应较小（g = 0.21），对发表偏倚作校正后为 g = 0.04。不能只选未校正的结果作为宣传；也不能把统计显著性理解为每个人都能觉察到改善。综述没有验证本应用的具体文案。

### Norris、Creem、Hendler 与 Kober（2018）

*Brief Mindfulness Meditation Improves Attention in Novices: Evidence From ERPs and Moderation by Neuroticism*，Frontiers in Human Neuroscience，12，315。DOI：10.3389/fnhum.2018.00315。[公开论文](https://pmc.ncbi.nlm.nih.gov/articles/PMC6088366/)；[作者机构提供的论文 PDF](https://canlab.yale.edu/sites/default/files/Norris_2018_Mindfulness_Meditation_Attention.pdf)

两项实验以没有冥想经验的大学生为样本，使用**十分钟**引导与对照活动，考察实验注意任务及事件相关电位。部分任务指标出现组间差异，结果也受到个体特征影响。这支持继续研究较短训练的可能性，不能直接推导本产品的提示改善注意或提高工作效率。选择同样的时长也不能视作接受了相同的干预。

### Lindsay、Young、Smyth、Brown 与 Creswell（2018）

*Acceptance lowers stress reactivity: Dismantling mindfulness training in a randomized controlled trial*，Psychoneuroendocrinology，87，63–73。DOI：10.1016/j.psyneuen.2017.09.015。[论文摘要与元数据](https://pubmed.ncbi.nlm.nih.gov/29040891/)

一百五十三名有压力的成年人参加三组随机试验，比较**十五课**手机训练：监测加接纳、仅监测和主动对照。联合训练在实验室压力任务中的皮质醇及收缩压反应上呈现组间差异，三组均报告一定主观压力。生理结果不能改写为每个人都会觉得更平静。应用以此提醒编辑者保留接纳与不评判的态度，但没有复制整套干预，也不能声称原创提示具有同等结果。

项目来源核对使用了上述论文的公开摘要及可获得的作者／期刊资料，没有对所有纳入试验重新提取数据或完成独立偏倚评级。本次 v2 修订未重新核对原文。文中的限制是应用适用性的审慎判断，不是新研究发现。

## 公共健康指导与可选择的练习

WHO 的 *Doing What Matters in Times of Stress: An Illustrated Guide*（2020）面向公众提供应对压力的自助方向，建议日常花几分钟练习。应用选择其中与感官落地、留意当下和困难感受相近的方向，编写原创中文提示。**完整英文指南在项目来源核对时下载返回 403，因此没有宣称逐页核对了指南**；当时直接核对的是官方出版介绍。应用默认的一分钟仅出于使用便利，指南未验证这一时长。[WHO 官方出版介绍与指南入口](https://www.who.int/publications/i/item/9789240003927)

NCCIH 的公开概述指出，研究对潜在不良体验的考察有限，不能作确定的安全保证；也提醒不要用正念代替常规照护。应用因此保留停止或更换落点的选择，不要求闭眼、刻意深呼吸、屏息或配合节奏。若注意呼吸不舒服，可选择手、脚或目光；心绪练习不要求回忆最难受的经历。[NCCIH 效果与安全性资料](https://www.nccih.nih.gov/health/meditation-and-mindfulness-effectiveness-and-safety)

这些替代选项来自审慎的内容设计，未证明能预防所有不适。若练习加重不适，可以停止；如果不适持续或很强烈，建议寻求合适的专业支持。

## 原创改编与验证范围

双手、脚下、声音、目光、自然呼吸与心绪各有十一条练习。等候、散会、用餐和运动这四组共二十四条，沿用此前四十二条的编辑方法。原有标识和来源关系保留。用餐组的筷子、碗沿、饭菜香和心里催促自己的话，都是为这个应用创作的情境。

锁屏使用十六字以内的 `invitation`。首页的 `homeText` 先抛出一个日常细节。进入练习后，`anchorText` 给出动作，`supportText` 提供容许分心、停下或更换感官的选择。呼吸保持自然，无需配合画面。各条练习另有三至四段 `steps`，可自行切句、从目录选句或开启普通话朗读。

每次停留采用用户选择的时长，默认一分钟。计时独立于文字，落花和流水只表示经过的时间。到时显示 `closing`，可以重新开始或离开。不限时时由读者决定何时结束。历史只记录打开，旧时间字段用于兼容。

内容校验检查六十六个稳定标识、六类数量、首页短句、无固定时长和编号的正文、锁屏字数及来源关系。通过校验只代表内容符合数据格式。默认时长、触感和画面均未经临床效果验证。

## 2.0 的字体与组件

中文标题和练习主句使用随应用提供的本地字形。源字体为 [Google Fonts 的 Noto Serif SC](https://raw.githubusercontent.com/google/fonts/main/ofl/notoserifsc/METADATA.pb)，按 [SIL Open Font License 1.1](https://raw.githubusercontent.com/google/fonts/main/ofl/notoserifsc/OFL.txt) 提供。项目把可变字体固定到 480 字重，截取实际用字，改名为 Cike Reading。字体版权信息保留在字库中，授权文件随应用一起分发，见 [OFL-NotoSerifSC.txt](../App/Fonts/OFL-NotoSerifSC.txt)。

需要更新字形时，可在独立的 Python 环境安装 `fonttools==4.60.1`，下载[原始可变字体](https://raw.githubusercontent.com/google/fonts/main/ofl/notoserifsc/NotoSerifSC%5Bwght%5D.ttf)，执行 `python3 scripts/subset-reading-font.py /path/to/NotoSerifSC.ttf`。脚本先核对原文件的 SHA-256。App 运行及常规构建都无需 Python 字体工具或额外下载。

主屏幕的换句按钮使用 [WidgetKit 与 App Intents](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities)。锁屏小组件按时段提供预先准备的提示，系统安排[实际刷新](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date)。应用请求的锁屏入口是独立的[实时活动](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)。这些平台资料只用于核对交互与系统限制。

## 语音、场景与时间

第 10 版使用 [Qwen3-TTS CustomVoice](https://huggingface.co/Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice) 的 Serena 与 Uncle Fu 两个预设音色，在本机通过 [MLX 转换版](https://huggingface.co/mlx-community/Qwen3-TTS-12Hz-1.7B-CustomVoice-8bit) 制作普通话引导。没有采集真人样本或克隆用户声音。随应用提供的是音频文件，模型权重不进入应用。音色标明为合成语音，不以真人教师名义呈现。

数据可视化参考 Apple 对[图表信息层次与可读性](https://developer.apple.com/design/human-interface-guidelines/charting-data)的设计建议。日、周、月视图提供时间和单位，颜色之外再用分段、位置和文字说明。记录为应用在前台的实际片段，不推断用户情绪或身心状态，不写入 Apple 健康。

锁屏入口参考 Apple 的[实时活动生命周期与启动条件](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)。应用在前台请求一次有结束时间的活动，不安排后台循环续期。
