import AppKit
import SwiftUI

/// Where the year goes: places and residencies in travel order, how long each one lasts,
/// and whether each stay is for production, visibility or expansion.
struct OrbitView: View {
    @EnvironmentObject var model: AppModel
    @State private var draft = OrbitPlan()
    @State private var loaded = false
    @State private var editing: OrbitStop?
    @State private var editingIsNew = false
    @State private var fitNote: String?

    private var hasChanges: Bool { loaded && draft != model.workspace.orbit }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            PageHeader("Orbit", subtitle: "Where you'll spend the year, how long you'll stay, and which category each stay is in.") {
                HStack {
                    Button("Revert") { draft = model.workspace.orbit; fitNote = nil }.disabled(!hasChanges)
                    Button("Save Changes") { save() }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut("s", modifiers: .command)
                        .disabled(!hasChanges)
                }
            }
            .padding([.horizontal, .top], 24)
            .padding(.bottom, 8)

            if draft.stops.isEmpty {
                emptyState
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                        yearCard
                        AdaptiveColumns(leadingWidth: 440, trailingWidth: 250) {
                            stopsCard
                        } trailing: {
                            categoriesCard
                        }
                    }
                    .pageFrame(maxWidth: 1120)
                }
            }
        }
        .sheet(item: $editing) { stop in
            OrbitStopEditor(stop: stop, isNew: editingIsNew, places: draft.stops.filter { !$0.isResidency && $0.id != stop.id }) { saved in
                apply(saved)
            }
        }
        .onAppear {
            if !loaded { draft = model.workspace.orbit; loaded = true }
        }
        .onChange(of: model.workspace.orbit) { _, newValue in
            // An undo or restore changed the plan; show it unless there are edits in progress.
            if !hasChanges { draft = newValue }
        }
        .onDisappear {
            if hasChanges { save() }
        }
    }

    private func save() {
        model.saveOrbit(draft)
        fitNote = nil
    }

    // MARK: Empty

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 40)
            Image(systemName: "globe.americas")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Theme.indigo)
                .accessibilityHidden(true)
            Text("Plan where your year goes").font(Theme.display(22))
            Text("Add the places you split your time between and how long you usually stay. Put each stay in production, visibility or expansion, slide the months, and Manager shows how the year adds up.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 460)
            VStack(spacing: 8) {
                Button("Start with Mexico, Georgia, Berlin, New York and London") {
                    var plan = OrbitStarter.usual(year: draft.year)
                    plan.startMonth = draft.startMonth
                    draft = plan
                }
                .buttonStyle(.borderedProminent)
                HStack {
                    Button("Add a Place") { add(.place) }
                    Button("Add a Residency") { add(.residency) }
                }
            }
            .padding(.top, 6)
            Spacer(minLength: 40)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    // MARK: Year

    private var yearCard: some View {
        let open = OrbitMath.openMonths(draft)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                HStack(spacing: 2) {
                    Button { draft.year -= 1 } label: { Image(systemName: "chevron.left") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Previous year")
                    Text(String(draft.year))
                        .font(Theme.display(22))
                        .monospacedDigit()
                        .frame(minWidth: 62)
                    Button { draft.year += 1 } label: { Image(systemName: "chevron.right") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Next year")
                }
                Picker("Starts in", selection: $draft.startMonth) {
                    ForEach(1...12, id: \.self) { month in
                        Text(Calendar.current.monthSymbols[month - 1]).tag(month)
                    }
                }
                .fixedSize()
                Spacer(minLength: 0)
                Menu {
                    Button("Export as Markdown…") { save(); model.exportOrbit() }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Export")
                .accessibilityLabel("More orbit actions")
            }

            YearLine(plan: draft)
            CategoryLegend()

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                balanceText(open)
                Spacer(minLength: 0)
                if abs(open) >= 0.25 {
                    Button("Fit to the Year") {
                        let result = OrbitMath.fitToYear(draft)
                        draft = result.plan
                        fitNote = result.note
                    }
                    .help("Adjust your places to add up to 12 months, keeping their proportions and usual ranges")
                }
            }
            if let fitNote {
                Text(fitNote).font(Theme.caption).foregroundStyle(.secondary)
            }
        }
        .padding(Theme.cardPadding)
        .surface()
    }

    @ViewBuilder private func balanceText(_ open: Double) -> some View {
        let planned = OrbitMath.plannedMonths(draft)
        if abs(open) < 0.25 {
            Label("12 months planned", systemImage: "checkmark.circle")
                .foregroundStyle(Theme.moss)
        } else if open > 0 {
            Label("\(OrbitMath.monthsText(planned)) planned, \(OrbitMath.monthsText(open)) open", systemImage: "circle.dashed")
                .foregroundStyle(.secondary)
        } else {
            Label("\(OrbitMath.monthsText(planned)) planned, \(OrbitMath.monthsText(-open)) more than a year", systemImage: "exclamationmark.triangle")
                .foregroundStyle(Theme.oxblood)
        }
    }

    // MARK: Stops

    private var stopsCard: some View {
        let segments = OrbitMath.segments(draft)
        let topLevel = OrbitMath.topLevel(draft)
        let nestedIDs = Set(draft.stops.filter { stop in
            guard let host = stop.withinStopID else { return false }
            return draft.stops.contains { $0.id == host }
        }.map(\.id))
        let declined = draft.stops.filter { !$0.counts && !nestedIDs.contains($0.id) }
        return Card("Where you'll be", symbol: "mappin.and.ellipse") {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(topLevel.enumerated()), id: \.element.id) { index, stop in
                    if index > 0 { Divider().padding(.vertical, 12) }
                    stopRow(stop, segment: segments.first { $0.id == stop.id }, position: index, count: topLevel.count)
                    ForEach(OrbitMath.nested(in: stop, draft)) { residency in
                        stopRow(residency, segment: nil, position: nil, count: 0)
                            .padding(.leading, 14)
                            .overlay(alignment: .leading) {
                                Rectangle().fill(Theme.hairline).frame(width: 2)
                            }
                            .padding(.top, 12)
                    }
                }
                if !declined.isEmpty {
                    Divider().padding(.vertical, 12)
                    Text("Not in the year").font(Theme.caption.weight(.semibold)).foregroundStyle(.secondary)
                    ForEach(declined) { stop in
                        HStack {
                            Text(stop.displayName).foregroundStyle(.secondary)
                            StatusBadge(text: stop.status.label, tone: .neutral)
                            Spacer()
                            rowMenu(stop, position: nil, count: 0)
                        }
                        .padding(.top, 6)
                    }
                }
                Divider().padding(.vertical, 12)
                HStack {
                    Button { add(.place) } label: { Label("Add a Place", systemImage: "plus") }
                    Button { add(.residency) } label: { Label("Add a Residency", systemImage: "plus") }
                }
                .controlSize(.small)
            }
        }
    }

    private func binding(_ id: UUID) -> Binding<OrbitStop> {
        Binding(
            get: { draft.stops.first { $0.id == id } ?? OrbitStop() },
            set: { value in
                if let index = draft.stops.firstIndex(where: { $0.id == id }) { draft.stops[index] = value }
            })
    }

    @ViewBuilder private func stopRow(_ stop: OrbitStop, segment: OrbitSegment?, position: Int?, count: Int) -> some View {
        let stopBinding = binding(stop.id)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        CategorySwatch(category: stop.group)
                        Text(stop.displayName).font(.system(size: 14, weight: .semibold))
                        if stop.isHomeBase { StatusBadge(text: "Home base", tone: .info, symbol: "house") }
                        if stop.isResidency {
                            StatusBadge(text: "Residency, \(stop.status.label.lowercased())", tone: residencyTone(stop.status))
                        }
                    }
                    detailLine(stop, segment: segment)
                }
                Spacer(minLength: 8)
                rowMenu(stop, position: position, count: count)
            }

            if stop.isResidency {
                HStack {
                    CategoryPicker(selection: stopBinding.group)
                    Spacer(minLength: 8)
                    WeeksField(weeks: stopBinding.weeks, name: stop.displayName)
                }
            } else {
                CategoryPicker(selection: stopBinding.group)
                HStack(spacing: 12) {
                    MonthsField(months: stopBinding.months, name: stop.displayName)
                    Slider(value: Binding(
                        get: { min(12, stop.months) },
                        set: { stopBinding.wrappedValue.months = ($0 * 2).rounded() / 2 }
                    ), in: 0...12) {
                        Text("Months in \(stop.displayName)")
                    } minimumValueLabel: {
                        Text("0").font(Theme.caption).foregroundStyle(.tertiary)
                    } maximumValueLabel: {
                        Text("12").font(Theme.caption).foregroundStyle(.tertiary)
                    }
                    .labelsHidden()
                    .accessibilityValue(OrbitMath.monthsText(stop.months))
                }
            }
        }
    }

    @ViewBuilder private func detailLine(_ stop: OrbitStop, segment: OrbitSegment?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 10) {
                if let segment {
                    Text(OrbitMath.spanText(draft, segment))
                } else if let host = draft.stops.first(where: { $0.id == stop.withinStopID }) {
                    Text("During your time in \(host.displayName)")
                }
                if !stop.isResidency, let range = OrbitMath.rangeText(stop) {
                    Text(stop.isOutsideRange ? "\(range) (this is outside it)" : range)
                        .foregroundStyle(stop.isOutsideRange ? Theme.brass : .secondary)
                }
            }
            if stop.isResidency {
                let place = [stop.host, stop.location].filter { !$0.isBlank }.joined(separator: ", ")
                if !place.isEmpty { Text(place) }
                if let deadline = stop.deadline, stop.status.isOpenApplication {
                    Text("Apply by \(deadline.formatted(.dateTime.month(.abbreviated).day()))")
                        .foregroundStyle(deadline < Date() ? Theme.oxblood : Theme.brass)
                }
            }
        }
        .font(Theme.caption)
        .foregroundStyle(.secondary)
    }

    private func residencyTone(_ status: ResidencyStatus) -> StatusBadge.Tone {
        switch status {
        case .accepted, .done: return .success
        case .applied, .applying: return .warning
        case .idea: return .draft
        case .declined: return .neutral
        }
    }

    private func rowMenu(_ stop: OrbitStop, position: Int?, count: Int) -> some View {
        Menu {
            Button("Edit…") { editingIsNew = false; editing = stop }
            if let position {
                Button("Move Earlier") { move(stop, by: -1) }.disabled(position == 0)
                Button("Move Later") { move(stop, by: 1) }.disabled(position >= count - 1)
            }
            if !stop.isResidency && !stop.isHomeBase {
                Button("Make Home Base") { makeHomeBase(stop) }
            }
            if stop.isResidency {
                if stop.deadline != nil && stop.status.isOpenApplication {
                    Button(model.hasDeadlineTask(stop) ? "Show Deadline in Tasks" : "Add Deadline to Tasks") {
                        model.addResidencyDeadlineTask(stop)
                    }
                }
                if let url = URL(string: stop.link.trimmingCharacters(in: .whitespaces)), !stop.link.isBlank, url.scheme != nil {
                    Button("Open Link") { NSWorkspace.shared.open(url) }
                }
            }
            Divider()
            Button("Remove", role: .destructive) { remove(stop) }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Actions for \(stop.displayName)")
    }

    // MARK: Categories

    private var categoriesCard: some View {
        let shares = OrbitMath.categoryShares(draft)
        let months = OrbitMath.categoryMonths(draft)
        let tentative = OrbitMath.tentativeMonths(draft)
        return Card("How the year splits", symbol: "chart.bar.xaxis") {
            VStack(alignment: .leading, spacing: 16) {
                if shares.isEmpty {
                    Text("Give a place some time to see how the year splits.")
                        .font(Theme.caption).foregroundStyle(.secondary)
                } else {
                    ForEach(OrbitCategory.allCases) { category in
                        CategoryMeter(category: category, share: shares[category] ?? 0, months: months[category] ?? 0,
                                      stops: OrbitMath.stops(in: category, draft).map(\.displayName))
                    }
                }
                if tentative > 0 {
                    Text("Includes \(OrbitMath.monthsText(tentative)) for residencies you haven't confirmed.")
                        .font(Theme.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: Editing

    private func add(_ kind: OrbitStopKind) {
        var stop = OrbitStop(kind: kind, category: .production)
        if kind == .residency { stop.weeks = 4 }
        editingIsNew = true
        editing = stop
    }

    private func apply(_ stop: OrbitStop) {
        var plan = draft
        if stop.isHomeBase {
            for index in plan.stops.indices where plan.stops[index].id != stop.id { plan.stops[index].isHomeBase = false }
        }
        if let index = plan.stops.firstIndex(where: { $0.id == stop.id }) {
            plan.stops[index] = stop
        } else {
            plan.stops.append(stop)
        }
        draft = plan
    }

    private func remove(_ stop: OrbitStop) {
        draft.stops.removeAll { $0.id == stop.id }
        for index in draft.stops.indices where draft.stops[index].withinStopID == stop.id {
            draft.stops[index].withinStopID = nil
        }
    }

    private func makeHomeBase(_ stop: OrbitStop) {
        for index in draft.stops.indices { draft.stops[index].isHomeBase = draft.stops[index].id == stop.id }
    }

    /// Swaps a stop with its neighbour on the year line.
    private func move(_ stop: OrbitStop, by step: Int) {
        let order = OrbitMath.topLevel(draft).map(\.id)
        guard let position = order.firstIndex(of: stop.id) else { return }
        let target = position + step
        guard order.indices.contains(target),
              let a = draft.stops.firstIndex(where: { $0.id == stop.id }),
              let b = draft.stops.firstIndex(where: { $0.id == order[target] }) else { return }
        draft.stops.swapAt(a, b)
    }
}

// MARK: - Year line

/// The year as one line: a segment per stay in travel order, month marks above, and whatever's left open.
private struct YearLine: View {
    var plan: OrbitPlan
    var now = Date()

    private let barHeight: CGFloat = 40

    var body: some View {
        let segments = OrbitMath.segments(plan)
        let planned = OrbitMath.plannedMonths(plan)
        let domain = max(OrbitMath.yearMonths, planned)
        let months = OrbitMath.monthInitials(plan)
        let today = OrbitMath.position(of: now, in: plan)
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .topLeading) {
                    ForEach(0..<12, id: \.self) { index in
                        Text(months[index])
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .offset(x: CGFloat(Double(index) / domain) * width)
                    }
                }
            }
            .frame(height: 13)
            .accessibilityHidden(true)

            GeometryReader { geo in
                let width = geo.size.width
                let scale = width / CGFloat(domain)
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Theme.well)
                        .frame(width: CGFloat(OrbitMath.yearMonths) * scale, height: barHeight)

                    // Month boundaries, kept faint.
                    ForEach(1..<12, id: \.self) { index in
                        Rectangle()
                            .fill(Theme.hairline)
                            .frame(width: 1, height: barHeight)
                            .offset(x: CGFloat(index) * scale)
                    }

                    if planned < OrbitMath.yearMonths - 0.25 {
                        let openWidth = CGFloat(OrbitMath.yearMonths - planned) * scale
                        ViewThatFits(in: .horizontal) {
                            Text("Open").font(Theme.caption).foregroundStyle(.secondary)
                            Color.clear
                        }
                        .frame(width: max(0, openWidth - 4), height: barHeight)
                        .offset(x: CGFloat(planned) * scale + 2)
                    }

                    ForEach(segments) { segment in
                        segmentView(segment, scale: scale)
                    }

                    if planned > OrbitMath.yearMonths + 0.25 {
                        Rectangle()
                            .fill(Theme.oxblood)
                            .frame(width: 2, height: barHeight + 10)
                            .offset(x: CGFloat(OrbitMath.yearMonths) * scale - 1, y: -5)
                            .help("The year ends here")
                    }

                    if let today {
                        Rectangle()
                            .fill(Color.primary)
                            .frame(width: 2, height: barHeight + 10)
                            .offset(x: CGFloat(today) * scale - 1, y: -5)
                            .help("Today")
                    }
                }
            }
            .frame(height: barHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilitySummary(segments))
        }
    }

    private func segmentView(_ segment: OrbitSegment, scale: CGFloat) -> some View {
        let width = max(2, CGFloat(segment.length) * scale - 2)
        let stop = segment.stop
        return ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Theme.category(stop.group).opacity(stop.isTentative ? 0.4 : 1))
            ViewThatFits(in: .horizontal) {
                Text(stop.displayName)
                Text(abbreviation(stop.displayName))
                Color.clear
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(stop.isTentative ? Color.primary : Theme.categoryInk(stop.group))
            .lineLimit(1)
            .padding(.horizontal, 4)
        }
        .frame(width: width, height: barHeight)
        .offset(x: CGFloat(segment.start) * scale)
        .help("\(stop.displayName), \(stop.group.label.lowercased()): \(OrbitMath.spanText(plan, segment)), \(stop.isResidency ? OrbitMath.weeksText(stop.weeks) : OrbitMath.monthsText(stop.months))\(stop.isTentative ? ", not confirmed yet" : "")")
    }

    /// "NY" for New York, "Ber" for Berlin.
    private func abbreviation(_ name: String) -> String {
        let words = name.split(separator: " ").filter { !$0.isEmpty }
        if words.count > 1 { return words.prefix(3).compactMap { $0.first.map(String.init) }.joined().uppercased() }
        return String(name.prefix(3))
    }

    private func accessibilitySummary(_ segments: [OrbitSegment]) -> String {
        let parts = segments.map { "\($0.stop.displayName), \($0.stop.group.label), \(OrbitMath.spanText(plan, $0))" }
        return "Year line: " + parts.joined(separator: "; ")
    }
}

// MARK: - Amount fields

/// Months you can type (any amount up to 12, like 1.25) or nudge by half a month.
private struct MonthsField: View {
    @Binding var months: Double
    var name: String

    var body: some View {
        let clamped = Binding<Double>(
            get: { months },
            set: { months = min(12, max(0, $0)) })
        HStack(spacing: 5) {
            TextField("Months", value: clamped, format: .number.precision(.fractionLength(0...2)))
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 48)
                .accessibilityLabel("Months in \(name)")
            Stepper("Months in \(name)", value: clamped, in: 0...12, step: 0.5)
                .labelsHidden()
            Text(abs(months - 1) < 0.001 ? "month" : "months")
                .foregroundStyle(.secondary)
        }
        .fixedSize()
        .help("Type the months, or use the arrows for half-month steps")
    }
}

/// A residency's length in weeks: typed or nudged by a week.
private struct WeeksField: View {
    @Binding var weeks: Int
    var name: String

    var body: some View {
        let clamped = Binding<Int>(
            get: { weeks },
            set: { weeks = min(52, max(1, $0)) })
        HStack(spacing: 5) {
            TextField("Weeks", value: clamped, format: .number)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 40)
                .accessibilityLabel("Weeks at \(name)")
            Stepper("Weeks at \(name)", value: clamped, in: 1...52)
                .labelsHidden()
            Text(weeks == 1 ? "week" : "weeks")
                .foregroundStyle(.secondary)
        }
        .fixedSize()
    }
}

// MARK: - Category controls

private struct CategorySwatch: View {
    var category: OrbitCategory
    var body: some View {
        RoundedRectangle(cornerRadius: 2.5, style: .continuous)
            .fill(Theme.category(category))
            .frame(width: 10, height: 10)
            .accessibilityHidden(true)
    }
}

private struct CategoryPicker: View {
    @Binding var selection: OrbitCategory
    var body: some View {
        Picker("Category", selection: $selection) {
            ForEach(OrbitCategory.allCases) { Text($0.label).tag($0) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
        .controlSize(.small)
    }
}

/// The key for the year line's colors.
private struct CategoryLegend: View {
    var body: some View {
        HStack(spacing: 16) {
            ForEach(OrbitCategory.allCases) { category in
                HStack(spacing: 6) {
                    CategorySwatch(category: category)
                    Text(category.label)
                }
            }
        }
        .font(Theme.caption)
        .foregroundStyle(.secondary)
    }
}

/// One category's share of the year: name, months, a bar against the whole year, and the stays in it.
private struct CategoryMeter: View {
    var category: OrbitCategory
    var share: Double
    var months: Double
    var stops: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                CategorySwatch(category: category)
                Text(category.label).font(.system(size: 13, weight: .medium))
                Spacer()
                Text(OrbitMath.percentText(share))
                    .font(Theme.display(18, weight: .medium))
                    .monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3).fill(Theme.well)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Theme.category(category))
                        .frame(width: max(0, geo.size.width * CGFloat(min(1, share))))
                }
            }
            .frame(height: 6)
            Text(stops.isEmpty ? "Nothing here yet." : "\(OrbitMath.monthsText(months)): \(stops.joined(separator: ", "))")
                .font(Theme.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Editor

private struct OrbitStopEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var stop: OrbitStop
    var isNew: Bool
    var places: [OrbitStop]
    var onSave: (OrbitStop) -> Void

    @State private var hasRange = false
    @State private var hasDeadline = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(Theme.display(22)).padding([.horizontal, .top], 20)
            Form {
                if stop.isResidency { residencyFields } else { placeFields }
                Section {
                    LabeledContent("Category") {
                        CategoryPicker(selection: $stop.group)
                    }
                }
                Section("Notes") {
                    TextField("Notes", text: $stop.notes, prompt: Text(stop.isResidency ? "What you'll make there" : "Studio, people to see, shows"), axis: .vertical)
                        .lineLimit(2...5)
                        .labelsHidden()
                }
            }
            .formStyle(.grouped)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button(isNew ? "Add" : "Done") {
                    var saved = stop
                    if !saved.isResidency {
                        if !hasRange { saved.minMonths = nil; saved.maxMonths = nil }
                    } else if !hasDeadline {
                        saved.deadline = nil
                    }
                    onSave(saved)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(stop.name.isBlank)
            }
            .padding(20)
        }
        .frame(width: 520)
        .frame(minHeight: 460)
        .onAppear {
            hasRange = stop.hasRange
            hasDeadline = stop.deadline != nil
        }
    }

    private var title: String {
        switch (isNew, stop.isResidency) {
        case (true, false): return "Add a Place"
        case (true, true): return "Add a Residency"
        case (false, false): return "Edit \(stop.displayName)"
        case (false, true): return "Edit Residency"
        }
    }

    @ViewBuilder private var placeFields: some View {
        Section {
            TextField("Place", text: $stop.name, prompt: Text("City, state or country"))
            Toggle("Home base", isOn: $stop.isHomeBase)
            LabeledContent("Planned stay") {
                Stepper(OrbitMath.monthsText(stop.months), value: $stop.months, in: 0...12, step: 0.5)
            }
        }
        Section {
            Toggle("I usually stay a set range", isOn: $hasRange)
            if hasRange {
                LabeledContent("At least") {
                    Stepper(OrbitMath.monthsText(stop.minMonths ?? 0), value: Binding(
                        get: { stop.minMonths ?? 0 },
                        set: { stop.minMonths = $0; if let high = stop.maxMonths, high < $0 { stop.maxMonths = $0 } }
                    ), in: 0...12, step: 0.5)
                }
                LabeledContent("At most") {
                    Stepper(OrbitMath.monthsText(stop.maxMonths ?? 12), value: Binding(
                        get: { stop.maxMonths ?? 12 },
                        set: { stop.maxMonths = $0; if let low = stop.minMonths, low > $0 { stop.minMonths = $0 } }
                    ), in: 0...12, step: 0.5)
                }
            }
        } footer: {
            Text("Fit to the Year keeps each place inside its range.")
        }
    }

    @ViewBuilder private var residencyFields: some View {
        Section {
            TextField("Residency", text: $stop.name, prompt: Text("Program name"))
            TextField("Host", text: $stop.host, prompt: Text("Organization or studio"))
            TextField("Where", text: $stop.location, prompt: Text("City, country"))
            TextField("Link", text: $stop.link, prompt: Text("https://"))
        }
        Section {
            Picker("Status", selection: $stop.status) {
                ForEach(ResidencyStatus.allCases) { Text($0.label).tag($0) }
            }
            Toggle("Application deadline", isOn: $hasDeadline)
            if hasDeadline {
                DatePicker("Apply by", selection: Binding(
                    get: { stop.deadline ?? Date().adding(days: 30) },
                    set: { stop.deadline = $0 }
                ), displayedComponents: .date)
            }
        }
        Section {
            LabeledContent("Length") {
                Stepper(OrbitMath.weeksText(stop.weeks), value: $stop.weeks, in: 1...52)
            }
            Picker("When", selection: $stop.withinStopID) {
                Text("Its own time in the year").tag(UUID?.none)
                ForEach(places) { place in
                    Text("During your time in \(place.displayName)").tag(UUID?.some(place.id))
                }
            }
        } footer: {
            Text("A residency during another stay doesn't add time; it takes its weeks out of that stay. Residencies you haven't confirmed still count, shown lighter on the year line.")
        }
    }
}
