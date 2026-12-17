import SwiftUI
import UIKit

private struct JournalColors {
    let dark: Bool
    var practice: Color { Color(hex: dark ? 0xF4C398 : 0xE3A26F) }
    var sit: Color { Color(hex: dark ? 0x92D0D2 : 0x70B3BC) }
    var empty: Color { Color(hex: dark ? 0x423B32 : 0xF3EDE1) }
    var card: Color { Color(hex: dark ? 0x373129 : 0xFFFFFE) }
    func intensity(_ seconds: Double, maximum: Double) -> Color {
        if seconds <= 0 { return empty }
        let f = sqrt(min(1, seconds / max(1, maximum)))
        let ramp: [UInt32] = dark
            ? [0x654B3A,0x916146,0xB57955,0xDA9F70,0xF4C799]
            : [0xFCEBD4,0xFADBBB,0xF6C59E,0xF2B182,0xE9A06E]
        return Color(hex: ramp[min(ramp.count-1, Int(f*5))])
    }
}

func journalDate(_ date: Date, year: Bool = false) -> String {
    let c = Calendar.current.dateComponents([.year,.month,.day], from: date)
    let prefix = year ? "\(c.year ?? 0) 年 " : ""
    return prefix + "\(c.month ?? 1) 月 \(c.day ?? 1) 日"
}

func clockTime(_ date: Date) -> String {
    let parts = Calendar.current.dateComponents([.hour,.minute], from: date)
    return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
}

private let weekdays = ["一","二","三","四","五","六","日"]

struct JournalView: View {
    @Bindable var model: AppModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var scale = JournalScale.week
    @State private var anchor = Date()
    @State private var selection: Int?
    @State private var currentTime = Date()
    @State private var deleteVisit: JournalVisit?
    @State private var expanded = false
    @State private var showSettings = false
    private var paper: PaperPalette { PaperPalette(scheme, .clay) }
    private var colors: JournalColors { .init(dark: paper.dark) }
    private var showingCurrent: Bool {
        let cal = Calendar.current
        return cal.isDateInToday(anchor)
    }

    var body: some View {
        let report = JournalReport(model.journal.visits, around: anchor, scale: scale)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                Picker("时间范围", selection: $scale) {
                    ForEach(JournalScale.allCases, id: \.self) { kind in
                        Text(kind.rawValue).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("journal.period")
                .onChange(of: scale) { _, _ in selection = nil; model.feedback(.selection) }

                VStack(alignment: .leading, spacing: 15) {
                    periodHeader(report)
                    summary(report)
                    if scale == .month {
                        MonthActivity(report: report, selection: $selection, today: currentTime)
                    } else {
                        ActivityBars(report: report, selection: $selection, today: currentTime)
                    }
                    legend(report)
                }
                .padding(.horizontal, 16).padding(.vertical, 16)
                .background(colors.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .onChange(of: selection) { _, _ in model.feedback(.selection) }
                if !model.preferences.recordTime {
                    Label("已暂停记录。可在设置中重新开启。", systemImage: "pause.circle")
                        .font(.subheadline).foregroundStyle(paper.secondary)
                }
                let visits = selectedVisits(report)
                if !visits.isEmpty || selection != nil {
                    visitList(visits, report: report)
                } else {
                    emptyState(report)
                }
                if scale != .day && !report.visits.isEmpty {
                    HourHeatmap(report: report).id(report.range.start)
                }
                Button {
                    model.sheet = .history
                } label: {
                    Label("最近打开过的练习", systemImage: "clock.arrow.circlepath")
                        .font(.subheadline).foregroundStyle(paper.accent).frame(minHeight: 45)
                }.buttonStyle(FastPressStyle()).accessibilityIdentifier("journal.history")
            }
            .padding(.horizontal, 22).padding(.bottom, 32)
            .frame(maxWidth: 600, alignment: .leading).frame(maxWidth: .infinity)
        }
        .background(paper.ground.ignoresSafeArea())
        .foregroundStyle(paper.ink).tint(paper.accent)
        .navigationTitle("我的")
        .navigationDestination(isPresented: $showSettings) { SettingsView(model: model) }
        .onChange(of: model.selectedTab) { _, tab in
            if tab != 2 { showSettings = false }
        }
        .onChange(of: model.journalRequest, initial: true) { _, _ in
            if model.selectedTab == 2 && model.journalRequest != nil {
                anchor = .now
                selection = nil
                scale = .day
                showSettings = false
                model.journalRequest = nil
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { refreshDate() }
        .onChange(of: scenePhase) { _, value in if value == .active { refreshDate() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refreshDate() }
        .confirmationDialog("删除这次记录？相应的停留时间会从图表中移除。", isPresented: Binding(
            get: { deleteVisit != nil }, set: { if !$0 { deleteVisit = nil } }
        ), titleVisibility: .visible, presenting: deleteVisit) { visit in
            Button("删除这次记录", role: .destructive) { model.removeVisit(visit.id) }
            Button("取消", role: .cancel) {}
        }
    }

    private var header: some View {
        HStack {
            Text("我的").font(.reading(30)).tracking(1.8)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            RoundAction(symbol: "bookmark", title: "我的收藏") { model.browseFavorites() }
                .accessibilityIdentifier("journal.favorites")
            Button { showSettings = true } label: {
                Image(systemName: "gearshape").font(.system(size: 21, weight: .regular))
                    .frame(width: 46, height: 46).contentShape(Rectangle())
            }
            .buttonStyle(FastPressStyle()).accessibilityLabel("设置")
            .accessibilityIdentifier("journal.settings")
        }
        .padding(.leading, 4).padding(.trailing, -6).padding(.top, 14)
    }

    private func refreshDate() {
        let now = Date()
        if Calendar.current.isDate(anchor, inSameDayAs: currentTime) && !Calendar.current.isDate(anchor, inSameDayAs: now) {
            anchor = now
            selection = nil
        }
        currentTime = now
    }

    private func title(_ report: JournalReport) -> String {
        let cal = report.calendar
        let year = !cal.isDate(report.range.start, equalTo: currentTime, toGranularity: .year)
        switch scale {
        case .day: return journalDate(anchor, year: year) + (showingCurrent ? " · 今天" : "")
        case .week:
            let first = report.range.start
            let last = report.days.last ?? anchor
            let m = cal.component(.month, from: first)
            let n = cal.component(.month, from: last)
            let prefix = year ? "\(cal.component(.year, from: first)) 年 " : ""
            return prefix + "\(m) 月 \(cal.component(.day, from: first)) 日 – " +
                (m == n ? "" : "\(n) 月 ") + "\(cal.component(.day, from: last)) 日"
        case .month: return "\(cal.component(.year, from: anchor)) 年 \(cal.component(.month, from: anchor)) 月"
        }
    }

    private func periodHeader(_ report: JournalReport) -> some View {
        HStack(spacing: 0) {
            RoundAction(symbol: "chevron.left", title: "上一" + scale.rawValue) { shift(-1, report: report) }
                .accessibilityIdentifier("journal.previous")
            Button {
                anchor = .now
                currentTime = .now
                selection = nil
            } label: {
                Text(title(report)).font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityHint("回到今天").accessibilityIdentifier("journal.today")
            .buttonStyle(FastPressStyle())
            RoundAction(symbol: "chevron.right", title: "下一" + scale.rawValue) { shift(1, report: report) }
                .disabled(report.range.end > currentTime)
                .accessibilityIdentifier("journal.next")
        }.padding(.horizontal, -8)
    }

    private func shift(_ direction: Int, report: JournalReport) {
        guard let next = report.calendar.date(byAdding: scale.component, value: direction, to: anchor) else { return }
        anchor = min(next, currentTime)
        selection = nil
        model.feedback(.selection)
    }

    private func selectionName(_ report: JournalReport) -> String {
        if let selection, report.bins.indices.contains(selection) {
            if scale == .day { return String(format: "%02d:00 – %02d:00", selection, selection + 1) }
            return journalDate(report.days[selection])
        }
        switch scale {
        case .day: return showingCurrent ? "今天" : "当天"
        case .week: return report.range.end > currentTime ? "本周" : "这一周"
        case .month: return report.range.end > currentTime ? "本月" : "这个月"
        }
    }

    private func selectedVisits(_ report: JournalReport) -> [JournalVisit] {
        guard let selection, report.bins.indices.contains(selection) else { return report.visits }
        if scale == .day { return report.hourVisits(selection) }
        let day = report.days[selection]
        guard let window = report.calendar.dateInterval(of: .day, for: day) else { return [] }
        return report.visits.compactMap { $0.clipped(to: window) }
    }

    private func summary(_ report: JournalReport) -> some View {
        let shown = selection.flatMap { report.bins.indices.contains($0) ? report.bins[$0] : nil } ?? report.total
        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(selectionName(report) + " · 停留时间")
                    .font(.subheadline).foregroundStyle(paper.secondary)
                Spacer()
                if selection != nil {
                    Button("看全部") { selection = nil }
                        .font(.subheadline).foregroundStyle(paper.accent)
                        .accessibilityIdentifier("journal.all")
                }
            }
            Text(JournalReport.length(shown.seconds))
                .font(.system(.largeTitle, design: .rounded, weight: .medium)).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("journal.total")
            Text("\(selectedVisits(report).count) 次停留")
                .font(.subheadline).foregroundStyle(paper.secondary)
                .accessibilityIdentifier("journal.count")
        }
        .padding(.horizontal, 4)
    }

    private func legend(_ report: JournalReport) -> some View {
        let shown = selection.flatMap { report.bins.indices.contains($0) ? report.bins[$0] : nil } ?? report.total
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 16))
        return layout {
            Label { Text("练习 " + JournalReport.length(shown.practice)) } icon: {
                Circle().fill(colors.practice).frame(width: 9, height: 9)
            }
            Label { Text("静坐 " + JournalReport.length(shown.sit)) } icon: {
                Circle().fill(colors.sit).frame(width: 9, height: 9)
            }
        }
        .font(.footnote).foregroundStyle(paper.secondary)
        .padding(.horizontal, 4).padding(.bottom, 3)
    }

    private func emptyState(_ report: JournalReport) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(report.range.end > currentTime ? "从今天的一个片刻开始" : "这段时间没有记录")
                .font(.reading(21, relativeTo: .headline))
            Text(!model.journal.visits.isEmpty ? "切换日期，就能查看其他时段的停留。" :
                    model.records.isEmpty ? "做一次练习，或安静坐一会儿。下次回来，就能看到开始时间和停留了多久。" :
                    "以前的记录只有打开时间，仍然可以找回。图表从有实际时长的记录开始。")
                .font(.subheadline).lineSpacing(4).foregroundStyle(paper.secondary)
            Button("挑一个场景") { model.browseAll() }
                .buttonStyle(FastPressStyle(surface: .tinted)).foregroundStyle(paper.accent).padding(.top, 5)
                .accessibilityIdentifier("journal.browse")
        }.padding(.horizontal, 5).padding(.top, 4)
    }

    @ViewBuilder private func visitList(_ visits: [JournalVisit], report: JournalReport) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(selection == nil ? "停留记录" : selectionName(report))
                    .font(.reading(21, relativeTo: .headline)).accessibilityAddTraits(.isHeader)
                Spacer()
                if let selection, scale != .day, report.days.indices.contains(selection) {
                    Button("看这一天") { anchor = report.days[selection]; scale = .day }
                        .font(.subheadline).foregroundStyle(paper.accent)
                        .frame(minHeight: 44).accessibilityIdentifier("journal.openDay")
                }
            }
            if visits.isEmpty {
                Text("这个时段没有停留。").font(.subheadline).foregroundStyle(paper.secondary)
            }
            ForEach(visits.prefix(expanded ? visits.count : 3)) { visit in
                visitRow(visit, report: report)
            }
            if visits.count > 3 {
                Button {
                    expanded.toggle()
                } label: {
                    HStack {
                        Text(expanded ? "收起" : "全部 \(visits.count) 次记录")
                        Spacer()
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    }.font(.subheadline).foregroundStyle(paper.accent)
                     .frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(FastPressStyle())
            }
        }
        .padding(.horizontal, 4)
    }

    private func visitRow(_ visit: JournalVisit, report: JournalReport) -> some View {
        let start = report.rawStarts[visit.id] ?? visit.started
        let showDate = !Calendar.current.isDateInToday(start)
        let date = showDate ? journalDate(start) + " " : "今天 "
        let duration = JournalReport.length(visit.duration)
        let segment = selection != nil || visit.started != start
        let timing = date + clockTime(start) + " 开始 · " + (segment ? "本段 " : "停留 ") + duration
        return HStack(spacing: 9) {
            Button { model.reopen(visit) } label: {
                HStack(spacing: 12) {
                    Circle().fill(visit.isSit ? colors.sit : colors.practice)
                        .frame(width: 9, height: 9).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(visit.label + " · " + visit.title(in: model.catalog))
                            .font(.body.weight(.medium)).foregroundStyle(paper.ink)
                        Text(timing)
                            .font(.footnote).lineSpacing(3).foregroundStyle(paper.secondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .multilineTextAlignment(.leading).contentShape(Rectangle())
            }
            .buttonStyle(FastPressStyle())
            .accessibilityHint("再次打开")
            .accessibilityIdentifier("journal.visit." + visit.id.uuidString)
            Menu {
                Button("再来一次") { model.reopen(visit) }
                Button("删除记录", role: .destructive) { deleteVisit = visit }
            } label: {
                Image(systemName: "ellipsis").foregroundStyle(paper.secondary)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }.accessibilityLabel("记录选项")
        }
        .padding(.vertical, 9)
        .overlay(alignment: .bottom) { Rectangle().fill(paper.line).frame(height: 0.6) }
    }
}

private struct ActivityBars: View {
    let report: JournalReport
    @Binding var selection: Int?
    let today: Date
    @Environment(\.colorScheme) private var scheme
    private var palette: PaperPalette { PaperPalette(scheme, .clay) }
    private var colors: JournalColors { .init(dark: palette.dark) }
    private var day: Bool { report.scale == .day }
    private var ceiling: Double {
        let high = report.bins.map(\.seconds).max() ?? 0
        if high <= 0 { return 60 }
        let step = [5.0,10,15,30,60,120,180,300,600,900,1800,3600,7200,14400].first { $0 * 3 >= high } ?? 28800
        return step * 3
    }

    private func tick(_ seconds: Double) -> String {
        if seconds <= 0 { return "0" }
        if seconds >= 3600 { return "\(Int(seconds/3600)) 时" }
        if seconds.truncatingRemainder(dividingBy: 60) == 0 { return "\(Int(seconds/60)) 分" }
        return "\(Int(seconds)) 秒"
    }

    private func bar(_ bin: TimeBreakdown, index: Int) -> some View {
        let current = !day && report.calendar.isDate(report.days[index], inSameDayAs: today)
        let active = selection == index
        let h = 130 * bin.seconds / ceiling
        let length = bin.seconds > 0 ? max(3, h) : 0
        let split = length * bin.sit / max(0.01, bin.seconds)
        let width: CGFloat = day ? 9 : 22
        return VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                if active { RoundedRectangle(cornerRadius: 7).fill(palette.wash.opacity(0.52)) }
                VStack(spacing: 0) {
                    Rectangle().fill(colors.sit).frame(height: split)
                    Rectangle().fill(colors.practice).frame(height: max(0, length - split))
                }
                .frame(maxWidth: width)
                .clipShape(RoundedRectangle(cornerRadius: min(5, length * 0.35), style: .continuous))
                .opacity(selection == nil || active ? 1 : 0.44)
            }
            .frame(maxWidth: .infinity).frame(height: 130, alignment: .bottom)
            if !day {
                VStack(spacing: 3) {
                    Text(weekdays[index % 7]).font(.caption)
                    Text("\(report.calendar.component(.day, from: report.days[index]))")
                        .font(.caption.weight(.medium)).monospacedDigit()
                }
                .padding(.top, 8)
                .foregroundStyle(active || current ? palette.accent : palette.secondary)
                .overlay(alignment: .bottom) {
                    if current { Capsule().fill(palette.accent).frame(width: 13,height: 2).offset(y: 5) }
                }
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day ? "\(index) 点" : journalDate(report.days[index]))
        .accessibilityValue(JournalReport.length(bin.seconds))
        .accessibilityAddTraits(active ? [.isButton,.isSelected] : .isButton)
        .accessibilityAction { select(index) }
        .accessibilityIdentifier("journal.bin.\(index)")
        .onTapGesture { select(index) }
    }

    private func select(_ index: Int) {
        if !day && report.days[index] > today { return }
        selection = selection == index ? nil : index
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .topLeading) {
                    ForEach(0..<4, id: \.self) { tickIndex in
                        let y = 130.0 * Double(tickIndex)/3
                        HStack(spacing: 7) {
                            Rectangle().fill(palette.line.opacity(0.85)).frame(height: 0.65)
                            Text(tick(ceiling * Double(3-tickIndex)/3))
                                .font(.caption2).monospacedDigit().foregroundStyle(palette.secondary)
                                .frame(width: 42, alignment: .leading)
                        }
                        .frame(height: 16).offset(y: y-8)
                        .accessibilityHidden(true)
                    }
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(report.bins.indices, id: \.self) { i in bar(report.bins[i], index: i) }
                    }
                    .frame(width: max(1,w-49))
                    .contentShape(Rectangle())
                    .simultaneousGesture(DragGesture(minimumDistance: 6).onChanged { value in
                        guard abs(value.translation.width) > abs(value.translation.height) else { return }
                        let position = value.location.x / max(1, w-49)
                        let bin = min(report.bins.count - 1, max(0, Int(position * CGFloat(report.bins.count))))
                        guard bin >= 0, day || report.days[bin] <= today else { return }
                        if selection != bin { selection = bin }
                    })
                    if day {
                        HStack(spacing: 0) {
                            ForEach([0,6,12,18], id: \.self) { hour in
                                Text(String(format: "%02d时",hour)).font(.caption2)
                                    .foregroundStyle(palette.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }.frame(width: max(1,w-49)).offset(y: 138)
                    }
                }
            }
            .frame(height: day ? 159 : 179)
            .padding(.top, 8).padding(.horizontal, 4)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

private struct MonthActivity: View {
    let report: JournalReport
    @Binding var selection: Int?
    let today: Date
    @Environment(\.colorScheme) private var scheme
    private var palette: PaperPalette { PaperPalette(scheme, .clay) }
    private var colors: JournalColors { .init(dark: palette.dark) }
    private var prefix: Int { (report.calendar.component(.weekday, from: report.range.start) + 5) % 7 }
    private var high: Double { report.bins.map(\.seconds).max() ?? 0 }

    var body: some View {
        VStack(spacing: 13) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(),spacing: 5),count: 7),spacing: 6) {
                ForEach(weekdays, id: \.self) { name in
                    Text(name).font(.caption).foregroundStyle(palette.secondary)
                }
                ForEach((-prefix)..<0, id: \.self) { _ in Color.clear.frame(height: 3) }
                ForEach(report.days.indices, id: \.self) { i in
                    let date = report.days[i]
                    let future = date > today
                    let selected = selection == i
                    let current = report.calendar.isDate(date, inSameDayAs: today)
                    let seconds = report.bins[i].seconds
                    let darkMark = palette.dark && seconds > 0 && seconds >= high * 0.36
                    Button {
                        selection = selected ? nil : i
                    } label: {
                        Text("\(report.calendar.component(.day, from: date))")
                            .font(.subheadline.weight(current || selected ? .bold : .regular)).monospacedDigit()
                            .foregroundStyle(darkMark ? Color(hex: 0x362314) : palette.ink)
                            .opacity(future ? 0.31 : 1)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(future ? Color.clear : colors.intensity(seconds, maximum: high),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(palette.accent.opacity(selected ? 1 : current ? 0.56 : 0), lineWidth: selected ? 2 : 1.1)
                            }
                    }
                    .buttonStyle(.plain).disabled(future)
                    .accessibilityLabel(journalDate(date))
                    .accessibilityValue(future ? "未到" : JournalReport.length(seconds))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityIdentifier("journal.date.\(i+1)")
                }
            }
            HStack(spacing: 5) {
                Text("颜色越深，停留越久")
                Spacer()
                ForEach(0..<5,id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3).fill(colors.intensity(pow((Double(i)+0.4)/5,2)*100,maximum:100))
                        .frame(width: 14,height: 10)
                }
            }.font(.caption2).foregroundStyle(palette.secondary)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityIdentifier("journal.calendar")
    }
}

/// Six four-hour windows, always Monday through Sunday. Empty cells really
/// are zero, and every mark can reveal an exact duration.
private struct HourHeatmap: View {
    let report: JournalReport
    @Environment(\.colorScheme) private var scheme
    @State private var picked: Int?
    private var palette: PaperPalette { PaperPalette(scheme, .clay) }
    private var maximum: Double { report.heat.flatMap { $0 }.map(\.seconds).max() ?? 0 }
    private var topHour: Int { report.hourly.indices.max { report.hourly[$0].seconds < report.hourly[$1].seconds } ?? 0 }
    private var caption: String {
        if let picked {
            let d = picked / 6, h = picked % 6
            let period = String(format: "%02d:00 – %02d:00",h*4,(h+1)*4)
            return "周\(weekdays[d]) \(period) · " + JournalReport.length(report.heat[d][h].seconds)
        }
        let range = String(format: "%02d:00 – %02d:00",topHour,topHour+1)
        return "停留最多的时段是 " + range
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("一天里的分布").font(.reading(21,relativeTo:.headline)).accessibilityAddTraits(.isHeader)
            Text(caption).font(.subheadline).foregroundStyle(palette.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("journal.window")
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Color.clear.frame(width: 20,height: 15)
                    ForEach(["凌晨","清晨","上午","午后","傍晚","夜间"],id: \.self) { title in
                        Text(title).font(.caption2).lineLimit(1).minimumScaleFactor(0.77)
                            .frame(maxWidth:.infinity).foregroundStyle(palette.secondary)
                    }
                }
                ForEach(0..<7, id: \.self) { d in
                    HStack(spacing: 5) {
                        Text(weekdays[d]).font(.caption).foregroundStyle(palette.secondary).frame(width:20)
                        ForEach(0..<6, id: \.self) { h in heatCell(d,h) }
                    }
                }
            }.dynamicTypeSize(...DynamicTypeSize.xLarge)
            Text("每格 4 小时，轻点查看累计时间。").font(.caption).foregroundStyle(palette.secondary)
        }
        .padding(.horizontal, 16).padding(.vertical, 19)
        .background(JournalColors(dark: palette.dark).card, in: RoundedRectangle(cornerRadius: 24))
    }

    private func heatCell(_ d: Int, _ h: Int) -> some View {
        let key = d*6+h
        let seconds = report.heat[d][h].seconds
        let strength = sqrt(seconds/max(1, maximum))
        let fill = seconds == 0 ? JournalColors(dark: palette.dark).empty :
            Color(hex: palette.dark ? 0x9DDDE2 : 0x4298A7).opacity(0.21+strength*0.68)
        return Button { picked = picked == key ? nil : key } label: {
            RoundedRectangle(cornerRadius: 5.5,style:.continuous)
                .fill(fill).frame(maxWidth:.infinity,minHeight:25)
                .overlay(RoundedRectangle(cornerRadius:5.5).strokeBorder(picked == key ? palette.accent : .clear, lineWidth: 1.6))
        }
        .buttonStyle(.plain).accessibilityIdentifier("journal.heat.\(key)")
        .accessibilityLabel("周\(weekdays[d])，\(h*4) 点到 \((h+1)*4) 点")
        .accessibilityValue(JournalReport.length(seconds))
    }
}
