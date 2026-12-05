import Foundation
@testable import ArtistManager

/// A realistic, fictional workspace for screenshots: an indie folk artist a few weeks before a single,
/// with an album out, a small team, pitches in flight, coverage, targets and an email list.
enum DemoWorkspace {
    static func make(now: Date = Date()) -> Workspace {
        var ws = Workspace.onboarded(goals: [])
        let today = now.startOfDay
        ws.profile.artistName = "Juniper Vale"
        ws.profile.genres = ["Indie folk", "Americana"]
        ws.profile.location = "Atlanta, GA"
        ws.profile.bioShort = "Juniper Vale writes late-night folk songs about small towns and long drives."
        ws.profile.links.website = "https://junipervale.example"
        ws.profile.links.spotify = "https://open.spotify.com/artist/demo"
        ws.profile.links.bandcamp = "https://junipervale.bandcamp.com"
        ws.profile.links.instagram = "https://instagram.com/junipervale"
        ws.profile.audience.comparableArtists = "Adrianne Lenker, Gillian Welch, Waxahatchee"
        ws.profile.rightsMemberships = [
            RightsMembership(organization: "BMI", type: .performingRights, status: .registered),
            RightsMembership(organization: "The MLC", type: .mechanical, status: .inProgress),
            RightsMembership(organization: "SoundExchange", type: .neighboringRights, status: .registered),
        ]
        ws.goals = [
            CareerGoal(title: "Reach 10,000 monthly listeners", category: .streaming, metric: "Monthly listeners", targetDate: today.adding(days: 180), status: .inProgress),
            CareerGoal(title: "Play 12 shows across the Southeast", category: .live, metric: "Shows", targetDate: today.adding(days: 240), status: .inProgress),
            CareerGoal(title: "Land three reviews for the single", category: .press, metric: "Reviews", targetDate: today.adding(days: 60), status: .notStarted),
        ]

        // Team and contacts
        var riley = Contact(name: "Riley Shaw", organization: "Southbound Booking", role: .bookingAgent, email: "riley@southbound.example", isTeamMember: true)
        riley.responsibilities = "Routing, holds and show offers"
        riley.interactions = [Interaction(date: today.adding(days: -5), summary: "Caught up")]
        var priya = Contact(name: "Priya Nair", organization: "Nair Law", role: .attorney, email: "priya@nairlaw.example", isTeamMember: true)
        priya.responsibilities = "Contracts, splits and the label conversation"
        priya.interactions = [Interaction(date: today.adding(days: -40), summary: "Caught up")]
        var ava = Contact(name: "Ava Brooks", organization: "Brooks PR", role: .publicist, email: "ava@brookspr.example", isTeamMember: true)
        ava.responsibilities = "Press campaign for Low Country"
        ava.interactions = [Interaction(date: today.adding(days: -2), summary: "Caught up")]
        var dana = Contact(name: "Dana Reyes", organization: "The Lantern", role: .journalist, email: "dana@thelantern.example")
        dana.interactions = [Interaction(date: today.adding(days: -10), summary: "Caught up")]
        var sam = Contact(name: "Sam Ortiz", organization: "Fresh Folk", role: .playlistCurator, email: "sam@freshfolk.example")
        sam.nextFollowUp = today
        let leah = Contact(name: "Leah Kim", organization: "Night Shift Radio", role: .radio, email: "leah@nightshift.example")
        let tomas = Contact(name: "Tomás Rivera", organization: "Eddie's Attic", role: .promoter, email: "tomas@eddiesattic.example")
        let ana = Contact(name: "Ana Ruiz", organization: "Quiet Records", role: .label, email: "ana@quietrecords.example")
        let maya = Contact(name: "Maya Vale", role: .other, email: "maya@example.com")
        ws.contacts = [riley, priya, ava, dana, sam, leah, tomas, ana, maya]

        // Releases
        var album = Release()
        album.title = "Northern Lights"
        album.type = .album
        album.stage = .released
        album.releaseDate = today.adding(days: -70)
        album.distributor = "DistroKid"
        album.upc = "196871234567"
        album.artworkStatus = .final
        album.tracks = ["Northern Lights", "Red Clay", "Kudzu Summer", "Porch Light", "Last Exit to Macon"].enumerated().map { i, title in
            var t = Track(title: title, isrc: "QZ-ES1-25-0000\(i + 1)", durationSeconds: 200 + i * 17)
            t.writers = [Split(name: "Juniper Vale", share: 100, pro: "BMI")]
            t.mastered = true
            return t
        }
        var single = Release()
        single.title = "Low Country"
        single.type = .single
        single.stage = .production
        single.releaseDate = today.adding(days: 24)
        single.distributor = "DistroKid"
        single.artworkStatus = .inProgress
        var lowCountry = Track(title: "Low Country", durationSeconds: 236)
        lowCountry.writers = [Split(name: "Juniper Vale", share: 70, pro: "BMI"), Split(name: "Sam Patel", share: 30, pro: "ASCAP")]
        single.tracks = [lowCountry]
        single.budget = 2400
        ws.releases = [album, single]
        ws.tasks = ReleaseTimeline.missingTasks(for: single, existing: [], actor: .automation)
        for i in ws.tasks.indices where (ws.tasks[i].due ?? .distantFuture) < today.adding(days: -2) { ws.tasks[i].status = .done }
        if let day = ReleaseTimeline.releaseDayEvent(for: single, actor: .automation) { ws.events.append(day) }
        ws.tasks.append(TaskItem(title: "Send stems to Sam for the radio edit", due: today.adding(days: 1), area: .release, priority: .high, releaseID: single.id))
        ws.tasks.append(TaskItem(title: "Confirm rehearsal space for the Eddie's Attic show", due: today, area: .live))

        // Calendar
        ws.events.append(CalendarEvent(title: "Eddie's Attic — headline", kind: .show, start: today.adding(days: 10).adding(hours: 20), end: today.adding(days: 10).adding(hours: 22), location: "Decatur, GA"))
        ws.events.append(CalendarEvent(title: "Mix review with Sam", kind: .studio, start: today.adding(days: 3).adding(hours: 14), end: today.adding(days: 3).adding(hours: 17), location: "Echo Studio"))
        ws.events.append(CalendarEvent(title: "Interview with The Lantern", kind: .press, start: today.adding(days: 6).adding(hours: 11), end: today.adding(days: 6).adding(hours: 12)))

        // Pitches
        let review = Outreach(kind: .review, contactID: dana.id, releaseID: single.id, subject: "Low Country — new single from Juniper Vale",
                              body: "Hi Dana,", status: .sent, sentAt: today.adding(days: -9), followUpDue: today.adding(days: 2))
        let playlist = Outreach(kind: .playlist, contactID: sam.id, releaseID: single.id, subject: "For Fresh Folk: Low Country", body: "Hi Sam,")
        let radio = Outreach(kind: .radio, contactID: leah.id, releaseID: album.id, subject: "Northern Lights for Night Shift", body: "Hi Leah,",
                             status: .replied, sentAt: today.adding(days: -30), responseNotes: "Playing “Red Clay” next week")
        let label = Outreach(kind: .label, contactID: ana.id, subject: "Juniper Vale — music for Quiet Records to consider", body: "Hi Ana,")
        ws.outreach = [review, playlist, radio, label]
        _ = ApprovalService.requestForOutreach(playlist, in: &ws)

        // Coverage
        var lanternReview = Coverage(outlet: "The Lantern", title: "Juniper Vale's Northern Lights is a hushed, luminous debut",
                                     url: "https://thelantern.example/reviews/northern-lights", date: today.adding(days: -60), kind: .review,
                                     quote: "A record that sounds like headlights on a wet road", includeInPressKit: true, releaseID: album.id, contactID: dana.id, verified: true)
        lanternReview.author = "Dana Reyes"
        lanternReview.rating = "8.2/10"
        lanternReview.linkCheckedAt = today.adding(days: -3)
        var interview = Coverage(outlet: "Night Shift Radio", title: "In the studio with Juniper Vale", url: "https://nightshift.example/sessions/juniper-vale",
                                 date: today.adding(days: -21), kind: .interview, includeInPressKit: true, releaseID: album.id, verified: true)
        interview.author = "Leah Kim"
        let playlistAdd = Coverage(outlet: "Fresh Folk", title: "Red Clay", url: "https://open.spotify.com/playlist/demo",
                                   date: today.adding(days: -45), kind: .playlistAdd, includeInPressKit: false, releaseID: album.id, verified: true)
        ws.coverage = [lanternReview, interview, playlistAdd]

        // Targets
        var lantern = Target(name: "The Lantern", kind: .publication, status: .won, tier: .realistic)
        lantern.website = "https://thelantern.example"
        lantern.genres = ["Folk", "Americana"]
        var quiet = Target(name: "Quiet Records", kind: .label, status: .ready, tier: .stretch)
        quiet.website = "https://quietrecords.example"
        quiet.submissionEmail = "demos@quietrecords.example"
        quiet.submissionPolicy = .open
        quiet.similarArtists = "Adrianne Lenker"
        var nightShift = Target(name: "Night Shift Radio", kind: .radio, status: .talking, tier: .realistic)
        nightShift.nextCheck = today.adding(days: -1)
        var pitchfork = Target(name: "Paper Moon Magazine", kind: .publication, status: .watching, tier: .dream)
        pitchfork.location = "Brooklyn, NY"
        ws.targets = [lantern, quiet, nightShift, pitchfork]

        // Email list
        let first = ["Alex", "Bea", "Cal", "Dee", "Eli", "Fay", "Gus", "Hana", "Ivy", "Jo", "Kai", "Lou", "Mo", "Nia", "Oz", "Pia", "Quinn", "Rae"]
        ws.subscribers = first.enumerated().map { i, name in
            var s = Subscriber(email: "\(name.lowercased())@example.com", firstName: name)
            s.status = i % 9 == 8 ? .unsubscribed : .subscribed
            s.consent = ConsentRecord(method: .webForm, source: "Website form", capturedAt: today.adding(days: -i * 7))
            s.signupSource = i % 3 == 0 ? "Show sign-up sheet" : "Website form"
            s.location = i % 2 == 0 ? "Atlanta, GA" : "Athens, GA"
            s.createdAt = today.adding(days: -i * 7)
            return s
        }
        ws.campaigns = [EmailCampaign(name: "Low Country announcement", subject: "Low Country is out on the 24th", releaseID: single.id,
                                      scheduledFor: single.releaseDate)]

        // Press kit and legacy
        ws.pressKit.achievements = "Played Eddie's Attic and the Variety Playhouse.\nFeatured on Night Shift Radio."
        ws.legacy.executorID = maya.id
        ws.legacy.attorneyID = priya.id
        ws.legacy.documents[0].status = .inPlace
        ws.legacy.documents[0].location = "Nair Law, with a copy at home"
        ws.legacy.archive = [ArchiveLocation(what: "Masters", location: "Studio drive “Masters 2026”", backupLocation: "Backblaze")]

        // Orbit: the usual year, a residency during the Mexico stretch and one still waiting to hear back.
        ws.orbit = OrbitStarter.usual(year: OrbitPlan.suggestedYear(now: now))
        var pines = OrbitStop(kind: .residency, name: "Hollow Pines Residency", location: "Oaxaca, Mexico",
                              mix: FocusMix(production: 80, visibility: 0, expansion: 20),
                              host: "Hollow Pines Arts", status: .accepted)
        pines.weeks = 4
        pines.withinStopID = ws.orbit.stops[0].id
        var tidewater = OrbitStop(kind: .residency, name: "Tidewater Sound", location: "Lisbon, Portugal",
                                  mix: FocusMix(production: 60, visibility: 10, expansion: 30),
                                  host: "Tidewater Studios", status: .applied, deadline: today.adding(days: 20))
        tidewater.weeks = 4
        ws.orbit.stops += [pines, tidewater]

        let output = PlanGenerator.generate(for: ws, now: now)
        PlanGenerator.proposal(merging: output, into: ws.recommendations).apply(to: &ws)
        return ws
    }
}

import XCTest

final class DemoWorkspaceTests: XCTestCase {
    func testSampleWorkspaceFillsEveryPage() {
        let ws = DemoWorkspace.make(now: TestDates.now)
        XCTAssertFalse(ws.recommendations.isEmpty)
        XCTAssertEqual(ws.approvals.filter { $0.state == .pending }.count, 1)
        XCTAssertFalse(ws.tasks.isEmpty)
        XCTAssertEqual(ws.teamMembers.count, 3)
        XCTAssertEqual(ws.coverage.count, 3)
        XCTAssertEqual(ws.targets.count, 4)
    }
}
