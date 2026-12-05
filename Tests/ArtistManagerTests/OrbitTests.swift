import XCTest
@testable import ArtistManager

final class OrbitTests: XCTestCase {
    private func usual() -> OrbitPlan { OrbitStarter.usual(year: 2027) }

    private func stop(_ plan: OrbitPlan, _ name: String) -> OrbitStop {
        plan.stops.first { $0.name == name }!
    }

    // MARK: Categories

    func testEveryStayHasOneCategory() {
        let plan = usual()
        XCTAssertEqual(plan.stops.map(\.group), [.production, .visibility, .expansion, .visibility, .expansion])
        var stay = OrbitStop(name: "Paris")
        XCTAssertEqual(stay.group, .production, "New stays start in production")
        stay.group = .visibility
        XCTAssertEqual(stay.category, .visibility)
    }

    func testPlansSavedWithPercentagesPickTheLargestShare() throws {
        let json = #"{"orbit":{"year":2027,"stops":[{"id":"\#(UUID().uuidString)","name":"Berlin","months":1.5,"mix":{"production":20,"visibility":30,"expansion":50}},{"id":"\#(UUID().uuidString)","name":"Georgia","months":1.5,"mix":{"production":40,"visibility":40,"expansion":20}}]}}"#
        let ws = try TolerantDecoding.decodeWorkspace(Data(json.utf8))
        XCTAssertEqual(ws.orbit.stops.map(\.group), [.expansion, .production])
        var berlin = ws.orbit.stops[0]
        berlin.group = .visibility
        XCTAssertNil(berlin.mix, "Choosing a category replaces the old percentages")
    }

    // MARK: Year

    func testUsualYearLeavesAMonthOpen() {
        let plan = usual()
        XCTAssertEqual(plan.stops.map(\.name), ["Mexico", "Georgia", "Berlin", "New York", "London"])
        XCTAssertTrue(stop(plan, "Mexico").isHomeBase)
        XCTAssertEqual(OrbitMath.plannedMonths(plan), 11)
        XCTAssertEqual(OrbitMath.openMonths(plan), 1)
        XCTAssertEqual(OrbitMath.rangeText(stop(plan, "Mexico")), "Usually 6–8 months")
        XCTAssertEqual(OrbitMath.rangeText(stop(plan, "New York")), "Usually up to 1 month")
    }

    func testSegmentsRunInTravelOrderWithDates() {
        let plan = usual()
        let segments = OrbitMath.segments(plan)
        XCTAssertEqual(segments.map(\.stop.name), ["Mexico", "Georgia", "Berlin", "New York", "London"])
        XCTAssertEqual(segments.map(\.start), [0, 7, 8.5, 10, 10.5])
        XCTAssertEqual(OrbitMath.spanText(plan, segments[0]), "Jan 1 – Jul 31")
        XCTAssertEqual(OrbitMath.spanText(plan, segments[1]), "Aug 1 – Sep 15")
        XCTAssertEqual(OrbitMath.spanText(plan, segments[2]), "Sep 16 – Oct 31")
    }

    func testAYearStartingMidwayCrossesIntoTheNextYear() {
        var plan = usual()
        plan.startMonth = 7
        XCTAssertEqual(OrbitMath.monthInitials(plan).prefix(3), ["Jul", "Aug", "Sep"])
        let mexico = OrbitMath.segments(plan)[0]
        XCTAssertEqual(OrbitMath.spanText(plan, mexico), "Jul 1, 2027 – Jan 31, 2028")
    }

    func testResidenciesAddTimeUnlessTheyHappenDuringAStay() {
        var plan = usual()
        var lab = OrbitStop(kind: .residency, name: "Sound Lab")
        lab.weeks = 4
        lab.status = .accepted
        plan.stops.append(lab)
        XCTAssertEqual(OrbitMath.plannedMonths(plan), 11 + 48.0 / 52, accuracy: 0.001)
        XCTAssertEqual(OrbitMath.segments(plan).last?.stop.name, "Sound Lab")

        // During Berlin: no time of its own, listed under Berlin.
        plan.stops[5].withinStopID = stop(plan, "Berlin").id
        XCTAssertEqual(OrbitMath.plannedMonths(plan), 11)
        XCTAssertEqual(OrbitMath.nested(in: stop(plan, "Berlin"), plan).map(\.name), ["Sound Lab"])
        XCTAssertFalse(OrbitMath.segments(plan).contains { $0.stop.name == "Sound Lab" })

        // Didn't happen: drops out of the year.
        plan.stops[5].withinStopID = nil
        plan.stops[5].status = .declined
        XCTAssertEqual(OrbitMath.plannedMonths(plan), 11)
        XCTAssertEqual(OrbitMath.tentativeMonths(plan), 0)

        plan.stops[5].status = .applied
        XCTAssertEqual(OrbitMath.tentativeMonths(plan), 48.0 / 52, accuracy: 0.001)
    }

    func testMonthsAddUpByCategory() {
        var plan = usual()
        var months = OrbitMath.categoryMonths(plan)
        XCTAssertEqual(months[.production], 7)
        XCTAssertEqual(months[.visibility], 2)
        XCTAssertEqual(months[.expansion], 2)
        XCTAssertEqual(OrbitMath.categoryShares(plan)[.production]!, 7.0 / 11, accuracy: 0.0001)
        XCTAssertEqual(OrbitMath.stops(in: .visibility, plan).map(\.name), ["Georgia", "New York"])

        // A month-long expansion residency during Mexico takes its time out of production.
        var residency = OrbitStop(kind: .residency, name: "Label camp", months: 1, category: .expansion)
        residency.withinStopID = plan.stops[0].id
        residency.status = .accepted
        plan.stops.append(residency)
        months = OrbitMath.categoryMonths(plan)
        XCTAssertEqual(months[.production], 6)
        XCTAssertEqual(months[.expansion], 3)
        XCTAssertEqual(OrbitMath.plannedMonths(plan), 11)
        XCTAssertEqual(OrbitMath.stops(in: .expansion, plan).map(\.name), ["Label camp", "Berlin", "London"])
    }

    // MARK: Fitting

    func testFitToYearKeepsProportionsAndUsesTheHomeBase() {
        let result = OrbitMath.fitToYear(usual())
        XCTAssertEqual(OrbitMath.plannedMonths(result.plan), 12)
        XCTAssertEqual(stop(result.plan, "Mexico").months, 8)
        XCTAssertEqual(stop(result.plan, "Georgia").months, 1.5)
        XCTAssertEqual(stop(result.plan, "New York").months, 0.5)
        XCTAssertEqual(result.note, "Your stays now add up to 12 months.")
    }

    func testFitToYearLeavesResidenciesAlone() {
        var plan = usual()
        var residency = OrbitStop(kind: .residency, name: "Sound Lab", months: 1)
        residency.status = .accepted
        plan.stops.append(residency)
        let result = OrbitMath.fitToYear(plan)
        XCTAssertEqual(result.plan, plan, "Already a year: nothing changes")

        plan.stops[0].months = 9   // Mexico past its range, a month over
        let fitted = OrbitMath.fitToYear(plan).plan
        XCTAssertEqual(stop(fitted, "Sound Lab").months, 1)
        XCTAssertEqual(OrbitMath.plannedMonths(fitted), 12)
        XCTAssertLessThanOrEqual(stop(fitted, "Mexico").months, 8)
    }

    func testFitToYearSaysWhenRangesCantReach() {
        var plan = OrbitPlan()
        plan.stops = [OrbitStop(name: "A", months: 2, minMonths: 1, maxMonths: 3),
                      OrbitStop(name: "B", months: 2, minMonths: 1, maxMonths: 3)]
        let result = OrbitMath.fitToYear(plan)
        XCTAssertEqual(OrbitMath.plannedMonths(result.plan), 6)
        XCTAssertEqual(result.note, "Even at their longest, your usual stays leave 6 months open.")
        XCTAssertEqual(OrbitMath.fitToYear(OrbitPlan()).note, "Add a place first.")
    }

    // MARK: Text and dates

    func testMonthAndWeekText() {
        XCTAssertEqual(OrbitMath.monthsText(7), "7 months")
        XCTAssertEqual(OrbitMath.monthsText(1), "1 month")
        XCTAssertEqual(OrbitMath.monthsText(1.5), "1½ months")
        XCTAssertEqual(OrbitMath.monthsText(0.5), "½ month")
        XCTAssertEqual(OrbitMath.monthsText(0.25), "1 week")
        // Typed amounts and residency weeks round to the nearest quarter month.
        XCTAssertEqual(OrbitMath.monthsText(1.25), "1¼ months")
        XCTAssertEqual(OrbitMath.monthsText(2.75), "2¾ months")
        XCTAssertEqual(OrbitMath.monthsText(0.75), "¾ month")
        XCTAssertEqual(OrbitMath.monthsText(48.0 / 52), "1 month")
        XCTAssertEqual(OrbitMath.monthsText(2 + 48.0 / 52), "3 months")
        XCTAssertEqual(OrbitMath.weeksText(4), "4 weeks")
        var residency = OrbitStop(kind: .residency)
        residency.weeks = 6
        XCTAssertEqual(residency.weeks, 6)
    }

    func testWhereYouAreToday() {
        let plan = usual()
        XCTAssertEqual(OrbitMath.stop(at: TestDates.day(2027, 3, 10), in: plan)?.name, "Mexico")
        XCTAssertEqual(OrbitMath.stop(at: TestDates.day(2027, 10, 20), in: plan)?.name, "Berlin")
        XCTAssertNil(OrbitMath.stop(at: TestDates.day(2027, 12, 20), in: plan), "December is open")
        XCTAssertNil(OrbitMath.position(of: TestDates.day(2026, 12, 5), in: plan))
    }

    func testSuggestedYear() {
        XCTAssertEqual(OrbitPlan.suggestedYear(now: TestDates.day(2026, 12, 5)), 2027)
        XCTAssertEqual(OrbitPlan.suggestedYear(now: TestDates.day(2026, 3, 5)), 2026)
    }

    func testMarkdownOutline() {
        var plan = usual()
        var residency = OrbitStop(kind: .residency, name: "Sound Lab", host: "Hollow Pines", status: .accepted)
        residency.weeks = 4
        residency.withinStopID = plan.stops[0].id
        plan.stops.append(residency)
        let text = OrbitMath.markdown(plan, artist: "Juniper Vale")
        XCTAssertTrue(text.hasPrefix("# Juniper Vale — Orbit 2027"))
        XCTAssertTrue(text.contains("- **Mexico** (production), Jan 1 – Jul 31, 7 months, home base"))
        XCTAssertTrue(text.contains("During this stay: Sound Lab (production), 4 weeks, Hollow Pines, Accepted"))
        XCTAssertTrue(text.contains("- Visibility: 2 months (18%)"))
        XCTAssertTrue(text.contains("1 month still open."))
    }

    // MARK: Storage

    func testOlderFilesLoadWithAnEmptyOrbit() throws {
        let ws = try TolerantDecoding.decodeWorkspace(Data(#"{"contacts":[]}"#.utf8))
        XCTAssertTrue(ws.orbit.stops.isEmpty, "No blank sample stop appears")
        XCTAssertEqual(ws.orbit.startMonth, 1)

        let partial = #"{"orbit":{"year":2027,"stops":[{"id":"\#(UUID().uuidString)","name":"Berlin","months":1.5}]}}"#
        let loaded = try TolerantDecoding.decodeWorkspace(Data(partial.utf8))
        XCTAssertEqual(loaded.orbit.year, 2027)
        XCTAssertEqual(loaded.orbit.stops.first?.name, "Berlin")
        XCTAssertEqual(loaded.orbit.stops.first?.kind, .place)
        XCTAssertEqual(loaded.orbit.stops.first?.group, .production)
        XCTAssertNil(loaded.orbit.stops.first?.minMonths)
    }

    func testChangesAreUndoable() throws {
        let before = Workspace()
        var after = before
        after.orbit = usual()
        let changes = Workspace.diff(before, after)
        XCTAssertEqual(changes.map(\.kind), [.orbit])
        try after.revert(changes)
        XCTAssertEqual(after, before)
    }
}
