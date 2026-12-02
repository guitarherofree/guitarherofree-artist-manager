import SwiftUI

struct TodayView: View {
    @EnvironmentObject var model: AppModel

    private var ws: Workspace { model.workspace }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                header
                if !ws.profile.onboardingCompleted {
                    Card("Set up Manager", symbol: "sparkles") {
                        Text("Tell Manager about your music, goals, team, budget and approval rules to get a career plan.")
                        Button("Start Setup") { model.showOnboarding = true }.buttonStyle(.borderedProminent)
                    }
                }
                if let release = nextRelease { ReleaseCountdown(release: release) }
                glance
                HStack(alignment: .top, spacing: Theme.sectionSpacing) {
                    VStack(spacing: Theme.sectionSpacing) {
                        needsAttention
                        nextSteps
                    }
                    upcoming
                        .frame(width: 330)
                }
            }
            .pageFrame(maxWidth: 1180)
        }
    }

    private var header: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date().formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .font(Theme.pageTitle)
                    .accessibilityAddTraits(.isHeader)
                Text(greeting).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button {
                model.runAutomation()
            } label: {
                Label("Run Routine Work", systemImage: "arrow.clockwise")
            }
            .help("Applies the routine work you've allowed and queues anything that needs approval.")
        }
        .padding(.bottom, 4)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let part = hour < 12 ? "Good morning" : (hour < 18 ? "Good afternoon" : "Good evening")
        return ws.profile.artistName.isBlank ? part + "." : "\(part), \(ws.profile.artistName)."
    }

    private var nextRelease: Release? {
        ws.releases.filter { $0.stage.isActive && ($0.releaseDate ?? .distantPast) >= Date().startOfDay }
            .sorted { ($0.releaseDate ?? .distantFuture) < ($1.releaseDate ?? .distantFuture) }.first
    }

    // MARK: At a glance

    private var glance: some View {
        let waiting = ws.pendingApprovals.count + ws.outreach.filter { $0.status == .approved }.count
        let weekEnd = Date().startOfDay.adding(days: 7)
        let dueSoon = ws.tasks.filter { $0.isOpen && ($0.due ?? .distantFuture) < weekEnd }
        let overdue = dueSoon.filter { $0.isOverdue() }.count
        let pitchesOut = ws.outreach.filter { $0.status == .sent }.count
        let fans = ws.subscribers.filter { $0.status == .subscribed }.count
        return HStack(spacing: 12) {
            GlanceTile(value: waiting, label: waiting == 1 ? "thing waiting for you" : "things waiting for you",
                       tint: waiting > 0 ? Theme.brass : .secondary) { model.selection = .approvals }
            GlanceTile(value: dueSoon.count, label: overdue > 0 ? "due this week, \(overdue) overdue" : "tasks due this week",
                       tint: overdue > 0 ? Theme.oxblood : .secondary) { model.selection = .tasks }
            GlanceTile(value: pitchesOut, label: pitchesOut == 1 ? "pitch awaiting a reply" : "pitches awaiting a reply",
                       tint: .secondary) { model.open(.press, tab: "outreach") }
            GlanceTile(value: fans, label: fans == 1 ? "fan on your email list" : "fans on your email list",
                       tint: .secondary) { model.selection = .email }
        }
    }

    // MARK: Needs attention

    private var needsAttention: some View {
        let pending = ws.pendingApprovals
        let overdue = ws.tasks.filter { $0.isOverdue() }.sorted { ($0.due ?? .distantPast) < ($1.due ?? .distantPast) }
        let conflicts = CalendarService.conflicts(in: ws, days: 30)
        let readyToSend = ws.outreach.filter { $0.status == .approved }
        let campaignsReady = ws.campaigns.filter { $0.status == .approved || $0.status == .exported }
        let total = pending.count + overdue.count + conflicts.count + readyToSend.count + campaignsReady.count

        return Card("Needs your attention", symbol: "exclamationmark.bubble") {
            if total == 0 {
                Label("You're all caught up.", systemImage: "checkmark.circle").foregroundStyle(Theme.moss)
            }
            if !pending.isEmpty {
                AttentionRow(symbol: "hourglass", tint: Theme.brass,
                             title: "\(pending.count) waiting for your approval",
                             detail: pending.prefix(3).map(\.title).joined(separator: " · ")) {
                    model.selection = .approvals
                }
            }
            if !readyToSend.isEmpty {
                AttentionRow(symbol: "paperplane", tint: Theme.indigo,
                             title: "\(readyToSend.count) approved message\(readyToSend.count == 1 ? "" : "s") ready for you to send",
                             detail: "Approved, not sent yet. Send each one from your mail app (or Spotify for Artists for an editorial pitch), then mark it sent.") {
                    model.open(.press, tab: "outreach")
                }
            }
            if !campaignsReady.isEmpty {
                AttentionRow(symbol: "envelope.badge", tint: Theme.indigo,
                             title: "\(campaignsReady.count) approved email campaign\(campaignsReady.count == 1 ? "" : "s") not sent yet",
                             detail: "Export to your email provider, send it there, then record it as sent.") {
                    model.open(.email, tab: "campaigns")
                }
            }
            if !overdue.isEmpty {
                AttentionRow(symbol: "calendar.badge.exclamationmark", tint: Theme.oxblood,
                             title: "\(overdue.count) overdue task\(overdue.count == 1 ? "" : "s")",
                             detail: overdue.prefix(3).map(\.title).joined(separator: " · ")) {
                    model.selection = .tasks
                }
            }
            if !conflicts.isEmpty {
                AttentionRow(symbol: "exclamationmark.triangle", tint: Theme.brass,
                             title: "\(conflicts.count) schedule conflict\(conflicts.count == 1 ? "" : "s")",
                             detail: conflicts.prefix(2).map(\.title).joined(separator: " · ")) {
                    model.selection = .calendar
                }
            }
        }
    }

    // MARK: Next steps

    private var nextSteps: some View {
        let open = ws.recommendations.filter { $0.status == .open }
            .sorted { $0.priority != $1.priority ? $0.priority > $1.priority : ($0.suggestedDue ?? .distantFuture) < ($1.suggestedDue ?? .distantFuture) }
        return Card("Recommended next steps", symbol: "lightbulb") {
            if open.isEmpty {
                Text(ws.profile.onboardingCompleted ? "No open recommendations. Refresh the plan after you add releases or goals." : "Finish setup to get recommendations.")
                    .foregroundStyle(.secondary)
            }
            ForEach(open.prefix(5)) { rec in
                RecommendationRow(rec: rec, compact: true)
                if rec.id != open.prefix(5).last?.id { Divider() }
            }
            if open.count > 5 {
                Button("See all \(open.count) in Career Plan") { model.selection = .plan }.buttonStyle(.link)
            }
        }
    }

    // MARK: Upcoming

    private var upcoming: some View {
        let items = CalendarService.agenda(in: ws, from: Date().startOfDay, to: Date().startOfDay.adding(days: 14))
        return Card("Coming up", symbol: "calendar") {
            if items.isEmpty {
                Text("Nothing in the next two weeks.").foregroundStyle(.secondary)
            }
            let shown = Array(items.prefix(9))
            ForEach(Array(shown.enumerated()), id: \.element.id) { index, item in
                let firstOfDay = index == 0 || !Calendar.current.isDate(shown[index - 1].date, inSameDayAs: item.date)
                HStack(alignment: .top, spacing: 12) {
                    if firstOfDay {
                        DateMark(date: item.date)
                    } else {
                        Color.clear.frame(width: 36, height: 1)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).lineLimit(2)
                        Text(item.isAllDay ? item.subtitle : "\(item.date.formatted(date: .omitted, time: .shortened)), \(item.subtitle)")
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.top, firstOfDay && index > 0 ? 6 : 0)
                .accessibilityElement(children: .combine)
            }
            Button("Open Calendar") { model.selection = .calendar }.buttonStyle(.link)
        }
    }
}

/// The next release, how close it is, and how much of its campaign is done.
struct ReleaseCountdown: View {
    @EnvironmentObject var model: AppModel
    var release: Release

    var body: some View {
        let tasks = model.workspace.tasks.filter { ReleaseTimeline.isTimelineTask($0, release: release.id) }
        let done = tasks.filter { !$0.isOpen }.count
        let next = tasks.filter(\.isOpen).sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }.first
        let days = release.releaseDate.map { Date.daysBetween(Date().startOfDay, $0.startOfDay) } ?? 0
        return HStack(alignment: .center, spacing: 24) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Next release").font(.callout).foregroundStyle(.secondary)
                    Text(release.title.isBlank ? "Untitled release" : release.title).font(Theme.display(24))
                    Text("\(release.type.label), out \(release.releaseDate?.formatted(.dateTime.weekday(.wide).month(.wide).day()) ?? "soon")")
                        .foregroundStyle(.secondary)
                }
                if !tasks.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ProgressView(value: Double(done), total: Double(max(tasks.count, 1)))
                            .tint(Theme.indigo)
                            .frame(maxWidth: 420)
                            .accessibilityLabel("\(done) of \(tasks.count) release steps done")
                        HStack(spacing: 6) {
                            Text("\(done) of \(tasks.count) steps done.").foregroundStyle(.secondary)
                            if let next {
                                Text("Next: \(next.title)\(next.due.map { ", " + Self.dueText($0) } ?? "")")
                                    .foregroundStyle(next.isOverdue() ? Theme.oxblood : Color.primary)
                                    .lineLimit(1)
                            }
                        }
                        .font(.callout)
                    }
                }
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 0) {
                Text(days <= 0 ? "Today" : "\(days)")
                    .font(Theme.display(54, weight: .regular).monospacedDigit())
                    .foregroundStyle(Theme.indigo)
                Text(days == 1 ? "day to go" : (days <= 0 ? "release day" : "days to go"))
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            Divider().frame(height: 70)
            Button("Open Release") { model.open(.releases, record: release.id) }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .surface()
    }
}

extension ReleaseCountdown {
    static func dueText(_ date: Date, now: Date = Date()) -> String {
        let days = Date.daysBetween(now.startOfDay, date.startOfDay)
        switch days {
        case ..<0: return "overdue"
        case 0: return "due today"
        case 1: return "due tomorrow"
        case 2...6: return "due " + date.formatted(.dateTime.weekday(.wide))
        default: return "due " + date.formatted(.dateTime.month(.abbreviated).day())
        }
    }
}

/// A count with a plain-language label; clicking it opens the page behind it.
struct GlanceTile: View {
    var value: Int
    var label: String
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(value)").font(Theme.figure).foregroundStyle(value > 0 ? tint : Color.secondary)
                Text(label).font(.callout).foregroundStyle(.secondary).lineLimit(2).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .surface()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// A small calendar leaf: weekday over the day number, like the date window on a watch.
struct DateMark: View {
    var date: Date

    var body: some View {
        VStack(spacing: 0) {
            Text(date.formatted(.dateTime.weekday(.abbreviated)))
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Calendar.current.isDateInToday(date) ? Theme.indigo : .secondary)
            Text(date.formatted(.dateTime.day()))
                .font(Theme.display(17, weight: .medium).monospacedDigit())
        }
        .frame(width: 36, height: 38)
        .background(Theme.well, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct AttentionRow: View {
    var symbol: String
    var tint: Color
    var title: String
    var detail: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 26, height: 26)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).fontWeight(.medium)
                    if !detail.isBlank { Text(detail).font(.callout).foregroundStyle(.secondary).lineLimit(2) }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

struct RecommendationRow: View {
    @EnvironmentObject var model: AppModel
    var rec: Recommendation
    var compact = false
    @State private var showWhy = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: rec.area.symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.indigo)
                .frame(width: 26, height: 26)
                .background(Theme.well, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline) {
                    Text(rec.title).fontWeight(.medium).fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    if rec.priority == .high { rec.priority.badge }
                    if rec.status != .open || !compact {
                        StatusBadge(text: rec.status.label, tone: rec.status == .open ? .info : .neutral)
                    }
                }
                Text(rec.detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if showWhy || !compact {
                    Text("Why: \(rec.rationale)").font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 8) {
                    Button("Go There") { model.open(rec.destination, record: rec.relatedID, tab: rec.destinationTab) }
                    if rec.status == .open {
                        Button("Add to Tasks") { accept() }
                        Menu {
                            Button("Mark Done") { setStatus(.done, title: "Marked done") }
                            Button("Dismiss") { setStatus(.dismissed, title: "Dismissed") }
                        } label: {
                            Image(systemName: "ellipsis")
                        }
                        .menuIndicator(.hidden)
                        .fixedSize()
                        .help("More")
                        .accessibilityLabel("More actions")
                    } else if rec.status != .resolved {
                        Button("Reopen") { setStatus(.open, title: "Reopened") }
                    }
                    if compact && !showWhy {
                        Button("Why?") { showWhy = true }.buttonStyle(.link)
                    }
                }
                .controlSize(.small)
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
    }

    private func setStatus(_ status: RecommendationStatus, title: String) {
        model.perform("\(title): \(rec.title)", kind: .editRecord, showUndo: true) { ws in
            if let i = ws.recommendations.firstIndex(where: { $0.id == rec.id }) {
                ws.recommendations[i].status = status
                ws.recommendations[i].updatedAt = Date()
            }
        }
    }

    private func accept() {
        let task = TaskItem(title: rec.title, notes: rec.detail + "\n\nWhy: " + rec.rationale, due: rec.suggestedDue ?? Date().startOfDay.adding(days: 7),
                            area: rec.area, priority: rec.priority, releaseID: rec.destination == .releases ? rec.relatedID : nil,
                            createdBy: .artist, templateKey: "recommendation:\(rec.ruleKey)")
        model.perform("Added to tasks: \(rec.title)", kind: .createTasks, showUndo: true) { ws in
            if !ws.tasks.contains(where: { $0.templateKey == task.templateKey }) { ws.tasks.append(task) }
            if let i = ws.recommendations.firstIndex(where: { $0.id == rec.id }) {
                ws.recommendations[i].status = .accepted
                ws.recommendations[i].updatedAt = Date()
            }
        }
    }
}
