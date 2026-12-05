import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.selection) {
                Section {
                    row(.today)
                    row(.plan)
                }
                Section("Music") {
                    row(.releases)
                    row(.calendar)
                    row(.tasks)
                }
                Section("Promotion") {
                    row(.press)
                    row(.coverage)
                    row(.targets, badge: model.targetsDueCount)
                    row(.email)
                }
                Section("People") {
                    row(.team)
                    row(.contacts)
                }
                Section("You") {
                    row(.profile)
                    row(.orbit)
                    row(.legacy)
                }
                Section("Manager") {
                    row(.approvals, badge: model.pendingApprovalCount)
                    row(.integrations)
                    row(.roadmap)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) { identity }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 280)
            .safeAreaInset(edge: .bottom) { updateFooter }
        } detail: {
            VStack(spacing: 0) {
                if let banner = model.banner {
                    BannerView(banner: banner, onUndo: { model.undo($0) }, onDismiss: { model.banner = nil })
                }
                detail
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $model.showOnboarding) {
            OnboardingView(existing: model.workspace)
                .environmentObject(model)
                .frame(minWidth: 760, minHeight: 600)
        }
    }

    private func row(_ item: SidebarItem, badge: Int = 0) -> some View {
        Label(item.title, systemImage: item.symbol)
            .badge(badge)
            .tag(item)
            .accessibilityLabel(badge > 0 ? "\(item.title), \(badge) waiting" : item.title)
    }

    private var detail: some View { Self.page(model.selection ?? .today) }

    @ViewBuilder static func page(_ item: SidebarItem) -> some View {
        switch item {
        case .today: TodayView()
        case .plan: PlanView()
        case .profile: ProfileView()
        case .orbit: OrbitView()
        case .legacy: LegacyView()
        case .releases: ReleasesView()
        case .press: PressView()
        case .coverage: CoverageView()
        case .targets: TargetsView()
        case .email: EmailListView()
        case .calendar: CalendarView()
        case .tasks: TasksView()
        case .team: ContactsView(audience: .team).id("team")
        case .contacts: ContactsView(audience: .contacts).id("contacts")
        case .approvals: ApprovalsView()
        case .integrations: IntegrationsView()
        case .roadmap: RoadmapView()
        }
    }

    /// Whose career this is, at the top of the sidebar.
    private var identity: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 26, height: 26)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(model.workspace.profile.artistName.isBlank ? "Manager" : model.workspace.profile.artistName)
                    .font(Theme.display(15))
                    .lineLimit(1)
                Text(model.workspace.profile.genres.first ?? "Your career, in one place")
                    .font(Theme.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 8)
        .accessibilityElement(children: .combine)
    }

    private var updateFooter: some View {
        HStack {
            Text("Version \(AppInfo.version)").font(.caption).foregroundStyle(.secondary)
            Spacer()
            CheckForUpdatesButton()
                .buttonStyle(.link)
                .font(.caption)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}
