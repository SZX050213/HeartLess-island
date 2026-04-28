import CoreData

extension PersistenceController: CoreDataStack {
    func fetchTemplates(for tag: String, intensity: Int16) -> [ComfortTemplate] {
        let request: NSFetchRequest<ComfortTemplate> = ComfortTemplate.fetchRequest()
        request.predicate = NSPredicate(format: "emotionTag == %@", tag)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \ComfortTemplate.priority, ascending: false)]

        do {
            let all = try container.viewContext.fetch(request)
            return all.filter { template in
                guard let range = template.intensityRange else { return true }
                return isIntensity(intensity, inRange: range)
            }
        } catch {
            NSLog("[Heartless] Fetch templates failed: \(error.localizedDescription)")
            return []
        }
    }

    func fetchEmergencyResources() -> [EmergencyResource] {
        let request: NSFetchRequest<EmergencyResource> = EmergencyResource.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \EmergencyResource.sortOrder, ascending: true)]
        do {
            return try container.viewContext.fetch(request)
        } catch {
            NSLog("[Heartless] Fetch emergency resources failed: \(error.localizedDescription)")
            return []
        }
    }

    private func isIntensity(_ value: Int16, inRange range: String) -> Bool {
        let parts = range.components(separatedBy: "-")
        guard parts.count == 2,
              let low = Int16(parts[0]),
              let high = Int16(parts[1]) else { return true }
        return value >= low && value <= high
    }
}
