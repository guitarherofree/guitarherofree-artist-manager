import Foundation

// MARK: - Model

/// Where the artist spends the year, in travel order, and what each stay is for.
struct OrbitPlan: Codable, Equatable {
    var year: Int = OrbitPlan.suggestedYear()
    /// The month the plan's year starts in (1 = January).
    var startMonth = 1
    /// Places and residencies in the order you'll be there.
    var stops: [OrbitStop] = []

    /// Late in the year, plan the next one.
    static func suggestedYear(now: Date = Date()) -> Int {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: now)
        let year = parts.year ?? 2026
        return (parts.month ?? 1) >= 10 ? year + 1 : year
    }
}

enum OrbitStopKind: String, Codable, CaseIterable, Identifiable {
    case place, residency
    var id: String { rawValue }
}

enum ResidencyStatus: String, Codable, CaseIterable, Identifiable {
    case idea, applying, applied, accepted, declined, done
    var id: String { rawValue }
    var label: String {
        switch self {
        case .idea: return "Idea"
        case .applying: return "Applying"
        case .applied: return "Applied"
        case .accepted: return "Accepted"
        case .declined: return "Didn't happen"
        case .done: return "Done"
        }
    }
    /// Counted in the year but not confirmed yet.
    var isTentative: Bool { self == .idea || self == .applying || self == .applied }
    var isOpenApplication: Bool { self == .idea || self == .applying }
}

/// Production, visibility and expansion: what a stretch of time is for.
enum Focus: String, Codable, CaseIterable, Identifiable {
    case production, visibility, expansion
    var id: String { rawValue }
    var label: String {
        switch self {
        case .production: return "Production"
        case .visibility: return "Visibility"
        case .expansion: return "Expansion"
        }
    }
    var explanation: String {
        switch self {
        case .production: return "Writing, recording and finishing the work."
        case .visibility: return "Shows, press, content and being seen."
        case .expansion: return "New collaborators, labels, markets and audiences."
        }
    }
    var symbol: String {
        switch self {
        case .production: return "music.note"
        case .visibility: return "eye"
        case .expansion: return "arrow.up.right.circle"
        }
    }
}

/// How a stay divides between the three focuses, in whole percents that always add up to 100.
struct FocusMix: Codable, Equatable {
    var production = 34
    var visibility = 33
    var expansion = 33

    init(production: Int = 34, visibility: Int = 33, expansion: Int = 33) {
        self.production = production
        self.visibility = visibility
        self.expansion = expansion
    }

    subscript(focus: Focus) -> Int {
        get {
            switch focus {
            case .production: return production
            case .visibility: return visibility
            case .expansion: return expansion
            }
        }
        set {
            switch focus {
            case .production: production = newValue
            case .visibility: visibility = newValue
            case .expansion: expansion = newValue
            }
        }
    }

    /// Sets one focus and shares what's left between the other two in their current proportion,
    /// so the three always add up to 100.
    func setting(_ focus: Focus, to percent: Int) -> FocusMix {
        let value = min(100, max(0, percent))
        let others = Focus.allCases.filter { $0 != focus }
        let remaining = 100 - value
        let a = self[others[0]], b = self[others[1]]
        var first: Int
        if a + b == 0 {
            first = remaining / 2
        } else {
            first = Int((Double(remaining) * Double(a) / Double(a + b)).rounded())
        }
        first = min(remaining, max(0, first))
        var result = self
        result[focus] = value
        result[others[0]] = first
        result[others[1]] = remaining - first
        return result
    }

    /// The focus with the largest share.
    var leading: Focus {
        Focus.allCases.max { self[$0] < self[$1] } ?? .production
    }
}

struct OrbitStop: Codable, Equatable, Identifiable {
    var id = UUID()
    var kind: OrbitStopKind = .place
    /// The place ("Mexico", "Berlin") or, for a residency, the program's name.
    var name = ""
    /// For a residency: where it is.
    var location = ""
    /// Planned length. Half-month steps for places; residencies are entered in weeks.
    var months: Double = 1
    /// How long you usually stay, if you have a range in mind.
    var minMonths: Double?
    var maxMonths: Double?
    var mix = FocusMix()
    var isHomeBase = false
    var notes = ""

    // Residencies
    var host = ""
    var status: ResidencyStatus = .idea
    var deadline: Date?
    var link = ""
    /// A residency during your time at another stop: it doesn't add time of its own.
    var withinStopID: UUID?

    var isResidency: Bool { kind == .residency }
    var displayName: String { name.isBlank ? (isResidency ? "Untitled residency" : "Untitled place") : name }

    /// Residencies that didn't happen drop out of the year.
    var counts: Bool { !(isResidency && status == .declined) }
    var isTentative: Bool { isResidency && status.isTentative }

    var weeks: Int {
        get { Int((months * 52 / 12).rounded()) }
        set { months = Double(max(0, newValue)) * 12 / 52 }
    }

    var hasRange: Bool { minMonths != nil || maxMonths != nil }
    var lowerBound: Double { minMonths ?? 0 }
    var upperBound: Double { maxMonths ?? 12 }
    var isOutsideRange: Bool { hasRange && (months < lowerBound - 0.001 || months > upperBound + 0.001) }
}

// MARK: - Starting points

enum OrbitStarter {
    /// Mexico as home base, with stretches in Georgia, Berlin, New York and London: 11 months, leaving one open for a residency.
    static func usual(year: Int = OrbitPlan.suggestedYear()) -> OrbitPlan {
        var plan = OrbitPlan()
        plan.year = year
        plan.stops = [
            OrbitStop(name: "Mexico", months: 7, minMonths: 6, maxMonths: 8,
                      mix: FocusMix(production: 70, visibility: 10, expansion: 20), isHomeBase: true),
            OrbitStop(name: "Georgia", months: 1.5, minMonths: 1, maxMonths: 2,
                      mix: FocusMix(production: 40, visibility: 40, expansion: 20)),
            OrbitStop(name: "Berlin", months: 1.5, minMonths: 1, maxMonths: 2,
                      mix: FocusMix(production: 30, visibility: 30, expansion: 40)),
            OrbitStop(name: "New York", months: 0.5, minMonths: 0, maxMonths: 1,
                      mix: FocusMix(production: 10, visibility: 50, expansion: 40)),
            OrbitStop(name: "London", months: 0.5, minMonths: 0, maxMonths: 1,
                      mix: FocusMix(production: 10, visibility: 50, expansion: 40)),
        ]
        return plan
    }
}

// MARK: - Math

/// One stretch on the year line.
struct OrbitSegment: Equatable, Identifiable {
    var stop: OrbitStop
    /// Months from the start of the plan's year.
    var start: Double
    var length: Double
    var id: UUID { stop.id }
    var end: Double { start + length }
}

enum OrbitMath {
    static let yearMonths = 12.0

    /// Stops with time of their own, in travel order (residencies inside another stop are left out).
    static func topLevel(_ plan: OrbitPlan) -> [OrbitStop] {
        let ids = Set(plan.stops.map(\.id))
        return plan.stops.filter { stop in
            guard stop.counts else { return false }
            if let host = stop.withinStopID, ids.contains(host), host != stop.id { return false }
            return true
        }
    }

    /// Residencies that happen during another stop.
    static func nested(in host: OrbitStop, _ plan: OrbitPlan) -> [OrbitStop] {
        plan.stops.filter { $0.withinStopID == host.id && $0.id != host.id }
    }

    static func segments(_ plan: OrbitPlan) -> [OrbitSegment] {
        var offset = 0.0
        var result: [OrbitSegment] = []
        for stop in topLevel(plan) where stop.months > 0 {
            result.append(OrbitSegment(stop: stop, start: offset, length: stop.months))
            offset += stop.months
        }
        return result
    }

    static func plannedMonths(_ plan: OrbitPlan) -> Double {
        topLevel(plan).reduce(0) { $0 + max(0, $1.months) }
    }

    /// Positive when time is left over, negative when the stays run past a year.
    static func openMonths(_ plan: OrbitPlan) -> Double {
        yearMonths - plannedMonths(plan)
    }

    /// Months counted for residencies you haven't heard back on.
    static func tentativeMonths(_ plan: OrbitPlan) -> Double {
        topLevel(plan).filter(\.isTentative).reduce(0) { $0 + $1.months }
    }

    /// The year's split between production, visibility and expansion, weighted by time.
    /// A residency inside a stay takes its weeks out of that stay and counts with its own focus.
    static func yearMix(_ plan: OrbitPlan) -> [Focus: Double] {
        var totals: [Focus: Double] = [:]
        var weightSum = 0.0
        func add(_ mix: FocusMix, weight: Double) {
            guard weight > 0 else { return }
            weightSum += weight
            for focus in Focus.allCases {
                totals[focus, default: 0] += Double(mix[focus]) / 100 * weight
            }
        }
        for stop in topLevel(plan) {
            let inside = nested(in: stop, plan).filter(\.counts)
            let insideMonths = min(stop.months, inside.reduce(0) { $0 + max(0, $1.months) })
            add(stop.mix, weight: max(0, stop.months) - insideMonths)
            let scale = insideMonths > 0 ? insideMonths / inside.reduce(0) { $0 + max(0, $1.months) } : 0
            for residency in inside {
                add(residency.mix, weight: max(0, residency.months) * scale)
            }
        }
        guard weightSum > 0 else { return [:] }
        return totals.mapValues { $0 / weightSum }
    }

    /// Months spent on each focus across the year.
    static func focusMonths(_ plan: OrbitPlan) -> [Focus: Double] {
        let planned = min(plannedMonths(plan), yearMonths * 2)
        return yearMix(plan).mapValues { $0 * planned }
    }

    // MARK: Dates

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone.current
        return calendar
    }

    static func startDate(_ plan: OrbitPlan) -> Date {
        calendar.date(from: DateComponents(year: plan.year, month: min(12, max(1, plan.startMonth)), day: 1)) ?? Date()
    }

    /// The date a number of months into the plan. Half a month lands mid-month.
    static func date(_ plan: OrbitPlan, atMonth offset: Double) -> Date {
        let whole = Int(offset.rounded(.down))
        let fraction = offset - Double(whole)
        let cal = calendar
        let monthStart = cal.date(byAdding: .month, value: whole, to: startDate(plan)) ?? startDate(plan)
        let days = cal.range(of: .day, in: .month, for: monthStart)?.count ?? 30
        return cal.date(byAdding: .day, value: Int((fraction * Double(days)).rounded()), to: monthStart) ?? monthStart
    }

    /// First and last day of a segment.
    static func dates(_ plan: OrbitPlan, _ segment: OrbitSegment) -> (start: Date, end: Date) {
        let start = date(plan, atMonth: segment.start)
        let next = date(plan, atMonth: segment.end)
        let end = calendar.date(byAdding: .day, value: -1, to: next) ?? next
        return (start, max(start, end))
    }

    static func spanText(_ plan: OrbitPlan, _ segment: OrbitSegment) -> String {
        let (start, end) = dates(plan, segment)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MMM d"
        let startYear = calendar.component(.year, from: start)
        let endYear = calendar.component(.year, from: end)
        if startYear != endYear {
            formatter.dateFormat = "MMM d, yyyy"
        }
        return "\(formatter.string(from: start)) – \(formatter.string(from: end))"
    }

    /// Short month names in the order the plan's year runs.
    static func monthInitials(_ plan: OrbitPlan) -> [String] {
        let names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let start = min(12, max(1, plan.startMonth)) - 1
        return (0..<12).map { names[(start + $0) % 12] }
    }

    /// Where `now` falls on the year line, if it falls inside the plan.
    static func position(of now: Date, in plan: OrbitPlan) -> Double? {
        let start = startDate(plan)
        guard now >= start else { return nil }
        let cal = calendar
        let months = cal.dateComponents([.month], from: start, to: now).month ?? 0
        let monthStart = cal.date(byAdding: .month, value: months, to: start) ?? start
        let days = Double(cal.range(of: .day, in: .month, for: monthStart)?.count ?? 30)
        let into = now.timeIntervalSince(monthStart) / 86_400 / days
        let position = Double(months) + min(1, max(0, into))
        return position <= max(yearMonths, plannedMonths(plan)) ? position : nil
    }

    /// The stop you're at on a given day, if the plan covers it.
    static func stop(at now: Date, in plan: OrbitPlan) -> OrbitStop? {
        guard let position = position(of: now, in: plan) else { return nil }
        return segments(plan).first { position >= $0.start && position < $0.end }?.stop
    }

    // MARK: Fitting the year

    /// Adjusts the places (not residencies) so everything adds up to a year, keeping their proportions,
    /// staying inside each place's usual range, and putting any rounding on the home base.
    static func fitToYear(_ plan: OrbitPlan) -> (plan: OrbitPlan, note: String) {
        let top = topLevel(plan)
        let places = top.filter { !$0.isResidency }
        guard !places.isEmpty else { return (plan, "Add a place first.") }
        let fixed = top.filter(\.isResidency).reduce(0) { $0 + max(0, $1.months) }
        let target = max(0, yearMonths - fixed)
        let current = places.reduce(0) { $0 + max(0, $1.months) }

        func halves(_ value: Double) -> Double { (value * 2).rounded() / 2 }

        var proposed: [UUID: Double] = [:]
        for place in places {
            let share = current > 0 ? max(0, place.months) / current : 1 / Double(places.count)
            proposed[place.id] = min(place.upperBound, max(place.lowerBound, halves(target * share)))
        }
        var difference = target - proposed.values.reduce(0, +)

        // Settle what's left in half-month steps: home base first, then the longest stays.
        let order = places.sorted {
            if $0.isHomeBase != $1.isHomeBase { return $0.isHomeBase }
            return (proposed[$0.id] ?? 0) > (proposed[$1.id] ?? 0)
        }
        var moved = true
        while abs(difference) >= 0.25 && moved {
            moved = false
            for place in order where abs(difference) >= 0.25 {
                let step = difference > 0 ? 0.5 : -0.5
                let next = (proposed[place.id] ?? 0) + step
                if next >= place.lowerBound - 0.001 && next <= place.upperBound + 0.001 && next >= 0 {
                    proposed[place.id] = next
                    difference -= step
                    moved = true
                }
            }
        }

        var result = plan
        for index in result.stops.indices {
            if let months = proposed[result.stops[index].id] { result.stops[index].months = months }
        }
        let note: String
        if abs(difference) < 0.25 {
            note = "Your stays now add up to 12 months."
        } else if difference > 0 {
            note = "Even at their longest, your usual stays leave \(monthsText(difference)) open."
        } else {
            note = "Even at their shortest, your usual stays run \(monthsText(-difference)) past a year."
        }
        return (result, note)
    }

    // MARK: Text

    /// "7 months", "1½ months", "½ month", "2 weeks".
    static func monthsText(_ months: Double) -> String {
        let value = max(0, months)
        if value > 0 && value < 0.5 - 0.001 {
            let weeks = max(1, Int((value * 52 / 12).rounded()))
            return weeks == 1 ? "1 week" : "\(weeks) weeks"
        }
        let halves = Int((value * 2).rounded())
        let whole = halves / 2
        let half = halves % 2 == 1
        if whole == 0 { return half ? "½ month" : "0 months" }
        let number = half ? "\(whole)½" : "\(whole)"
        return whole == 1 && !half ? "1 month" : "\(number) months"
    }

    static func weeksText(_ weeks: Int) -> String { weeks == 1 ? "1 week" : "\(weeks) weeks" }

    static func rangeText(_ stop: OrbitStop) -> String? {
        guard stop.hasRange else { return nil }
        func short(_ value: Double) -> String {
            let halves = Int((value * 2).rounded())
            return halves % 2 == 1 ? (halves / 2 == 0 ? "½" : "\(halves / 2)½") : "\(halves / 2)"
        }
        let low = stop.lowerBound, high = stop.upperBound
        if stop.minMonths != nil && stop.maxMonths != nil {
            if low == high { return "Usually \(monthsText(low))" }
            if low == 0 { return "Usually up to \(monthsText(high))" }
            return "Usually \(short(low))–\(short(high)) months"
        }
        return stop.minMonths != nil ? "Usually at least \(monthsText(low))" : "Usually up to \(monthsText(high))"
    }

    static func percentText(_ fraction: Double) -> String { "\(Int((fraction * 100).rounded()))%" }

    // MARK: Summary

    /// A plain-text outline of the year, for sharing or keeping.
    static func markdown(_ plan: OrbitPlan, artist: String) -> String {
        var lines: [String] = []
        let title = artist.isBlank ? "Orbit \(plan.year)" : "\(artist) — Orbit \(plan.year)"
        lines.append("# \(title)")
        lines.append("")
        let open = openMonths(plan)
        if abs(open) >= 0.25 {
            lines.append(open > 0 ? "\(monthsText(open)) still open." : "\(monthsText(-open)) more than a year planned.")
            lines.append("")
        }
        let mix = yearMix(plan)
        if !mix.isEmpty {
            lines.append("## The year")
            for focus in Focus.allCases {
                lines.append("- \(focus.label): \(percentText(mix[focus] ?? 0))")
            }
            lines.append("")
        }
        lines.append("## Where")
        for segment in segments(plan) {
            let stop = segment.stop
            var line = "- **\(stop.displayName)**, \(spanText(plan, segment)) (\(monthsText(stop.months)))"
            if stop.isHomeBase { line += ", home base" }
            if stop.isResidency {
                let details = [stop.host, stop.location, stop.status.label].filter { !$0.isBlank }
                if !details.isEmpty { line += " — residency: " + details.joined(separator: ", ") }
            }
            lines.append(line)
            lines.append("  - Production \(stop.mix.production)%, visibility \(stop.mix.visibility)%, expansion \(stop.mix.expansion)%")
            for residency in nested(in: stop, plan) where residency.counts {
                let details = [residency.host, residency.status.label].filter { !$0.isBlank }.joined(separator: ", ")
                lines.append("  - During this stay: \(residency.displayName), \(weeksText(residency.weeks))\(details.isEmpty ? "" : " (\(details))")")
            }
            if !stop.notes.isBlank { lines.append("  - \(stop.notes)") }
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
