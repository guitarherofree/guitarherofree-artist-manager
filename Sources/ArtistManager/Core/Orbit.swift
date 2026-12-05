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

/// The three categories a stretch of the year belongs to.
enum OrbitCategory: String, Codable, CaseIterable, Identifiable {
    case production, visibility, expansion
    var id: String { rawValue }
    var label: String {
        switch self {
        case .production: return "Production"
        case .visibility: return "Visibility"
        case .expansion: return "Expansion"
        }
    }
}

/// How 0.5.0 stored a stay's purpose (three percentages). Read only, to pick a category for plans saved then.
struct FocusMix: Codable, Equatable {
    var production = 34
    var visibility = 33
    var expansion = 33

    /// The largest share; the first one wins a tie.
    var leading: OrbitCategory {
        var best = OrbitCategory.production
        var bestValue = production
        if visibility > bestValue { best = .visibility; bestValue = visibility }
        if expansion > bestValue { best = .expansion }
        return best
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
    var category: OrbitCategory?
    /// Saved by 0.5.0 before stays had a single category.
    var mix: FocusMix?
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

    /// The stay's category. Plans saved before categories use whichever share was largest.
    var group: OrbitCategory {
        get { category ?? mix?.leading ?? .production }
        set { category = newValue; mix = nil }
    }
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
            OrbitStop(name: "Mexico", months: 7, minMonths: 6, maxMonths: 8, category: .production, isHomeBase: true),
            OrbitStop(name: "Georgia", months: 1.5, minMonths: 1, maxMonths: 2, category: .visibility),
            OrbitStop(name: "Berlin", months: 1.5, minMonths: 1, maxMonths: 2, category: .expansion),
            OrbitStop(name: "New York", months: 0.5, minMonths: 0, maxMonths: 1, category: .visibility),
            OrbitStop(name: "London", months: 0.5, minMonths: 0, maxMonths: 1, category: .expansion),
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

    /// Months in each category. A residency during a stay takes its weeks out of that stay and counts in its own category.
    static func categoryMonths(_ plan: OrbitPlan) -> [OrbitCategory: Double] {
        var totals: [OrbitCategory: Double] = [:]
        for stop in topLevel(plan) {
            let inside = nested(in: stop, plan).filter(\.counts)
            let insideTotal = inside.reduce(0) { $0 + max(0, $1.months) }
            let insideMonths = min(max(0, stop.months), insideTotal)
            totals[stop.group, default: 0] += max(0, stop.months) - insideMonths
            let scale = insideTotal > 0 ? insideMonths / insideTotal : 0
            for residency in inside {
                totals[residency.group, default: 0] += max(0, residency.months) * scale
            }
        }
        return totals
    }

    /// Each category's share of the planned time.
    static func categoryShares(_ plan: OrbitPlan) -> [OrbitCategory: Double] {
        let months = categoryMonths(plan)
        let total = months.values.reduce(0, +)
        guard total > 0 else { return [:] }
        return months.mapValues { $0 / total }
    }

    /// The stays in a category, in travel order, including residencies during other stays.
    static func stops(in category: OrbitCategory, _ plan: OrbitPlan) -> [OrbitStop] {
        var result: [OrbitStop] = []
        for stop in topLevel(plan) {
            if stop.group == category && stop.months > 0 { result.append(stop) }
            result += nested(in: stop, plan).filter { $0.counts && $0.group == category && $0.months > 0 }
        }
        return result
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
        if abs(value * 2 - (value * 2).rounded()) > 0.01 {
            // A typed amount like 1.25: show it as entered, up to two decimals.
            var number = String(format: "%.2f", value)
            while number.hasSuffix("0") { number.removeLast() }
            if number.hasSuffix(".") { number.removeLast() }
            return "\(number) months"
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
        let months = categoryMonths(plan)
        let shares = categoryShares(plan)
        if !shares.isEmpty {
            lines.append("## The year")
            for category in OrbitCategory.allCases {
                lines.append("- \(category.label): \(monthsText(months[category] ?? 0)) (\(percentText(shares[category] ?? 0)))")
            }
            lines.append("")
        }
        lines.append("## Where")
        for segment in segments(plan) {
            let stop = segment.stop
            var line = "- **\(stop.displayName)** (\(stop.group.label.lowercased())), \(spanText(plan, segment)), \(monthsText(stop.months))"
            if stop.isHomeBase { line += ", home base" }
            if stop.isResidency {
                let details = [stop.host, stop.location, stop.status.label].filter { !$0.isBlank }
                if !details.isEmpty { line += " — residency: " + details.joined(separator: ", ") }
            }
            lines.append(line)
            for residency in nested(in: stop, plan) where residency.counts {
                let details = [residency.host, residency.status.label].filter { !$0.isBlank }.joined(separator: ", ")
                lines.append("  - During this stay: \(residency.displayName) (\(residency.group.label.lowercased())), \(weeksText(residency.weeks))\(details.isEmpty ? "" : ", \(details)")")
            }
            if !stop.notes.isBlank { lines.append("  - \(stop.notes)") }
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
