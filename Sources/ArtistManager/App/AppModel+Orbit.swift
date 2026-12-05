import Foundation
import UniformTypeIdentifiers

extension AppModel {
    func saveOrbit(_ plan: OrbitPlan, title: String = "Updated your orbit") {
        perform(title, showUndo: true) { $0.orbit = plan }
    }

    func exportOrbit() {
        let artist = workspace.profile.artistName
        exportText(OrbitMath.markdown(workspace.orbit, artist: artist),
                   suggestedName: "\(safeFileName(artist.isBlank ? "Manager" : artist)) Orbit \(workspace.orbit.year).md",
                   types: [.plainText], logTitle: "Exported your orbit")
    }

    /// Puts a residency's application deadline on the task list (once).
    func addResidencyDeadlineTask(_ stop: OrbitStop) {
        guard let deadline = stop.deadline else { return }
        let key = "orbit-deadline-\(stop.id.uuidString)"
        if workspace.tasks.contains(where: { $0.templateKey == key && $0.isOpen }) {
            open(.tasks)
            return
        }
        var task = TaskItem()
        task.title = "Apply to \(stop.displayName)"
        task.notes = [stop.host, stop.location, stop.link].filter { !$0.isBlank }.joined(separator: "\n")
        task.due = deadline
        task.area = .strategy
        task.priority = .high
        task.templateKey = key
        perform("Added “\(task.title)” to Tasks", showUndo: true) { $0.tasks.append(task) }
    }

    func hasDeadlineTask(_ stop: OrbitStop) -> Bool {
        workspace.tasks.contains { $0.templateKey == "orbit-deadline-\(stop.id.uuidString)" && $0.isOpen }
    }
}
