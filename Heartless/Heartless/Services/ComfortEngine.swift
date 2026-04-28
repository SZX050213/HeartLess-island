import Foundation

struct ComfortResult: Identifiable {
    let id = UUID()
    let type: ComfortType
    let title: String
    let body: String
    let metadata: [String: Any]

    enum ComfortType: String {
        case text = "text"
        case breathing = "breathing"
        case action = "action"
        case grounding = "grounding"
    }

    // Typed metadata accessors
    var breathingPattern: String? { metadata["pattern"] as? String }
    var breathingCycles: Int { metadata["cycles"] as? Int ?? 3 }
    var steps: [String]? { metadata["steps"] as? [String] }
    var duration: Int { metadata["duration"] as? Int ?? 0 }
    var priority: Int16 { metadata["priority"] as? Int16 ?? 0 }
}

class ComfortEngine {
    static let shared = ComfortEngine()
    static let nationalHotline = "400-161-9995"

    private init() {}

    func matchComfort(emotionTags: [String], intensity: Int16, triggerEvent: String?, context: CoreDataStack) -> [ComfortResult] {
        var results: [ComfortResult] = []

        for tag in emotionTags {
            let templates = context.fetchTemplates(for: tag, intensity: intensity)
            for template in templates {
                if let result = parseTemplate(template) {
                    results.append(result)
                }
            }
        }

        results.sort { a, b in
            let priorityA = a.metadata["priority"] as? Int16 ?? 0
            let priorityB = b.metadata["priority"] as? Int16 ?? 0
            return priorityA > priorityB
        }

        if results.isEmpty {
            results.append(ComfortResult(
                type: .text,
                title: "我在听",
                body: "谢谢你愿意记录下这一刻。无论是什么样的情绪，它都值得被看见。要看看其他可能对你有帮助的方式吗？",
                metadata: [:]
            ))
        }

        return Array(results.prefix(4))
    }

    func getEmergencyResources(context: CoreDataStack) -> [ComfortResult] {
        let resources = context.fetchEmergencyResources()
        return resources.compactMap { resource in
            guard let data = resource.content?.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return nil
            }
            let type = ComfortResult.ComfortType(rawValue: resource.type ?? "text") ?? .text
            return ComfortResult(
                type: type,
                title: (json["title"] as? String) ?? resource.title ?? "",
                body: (json["body"] as? String) ?? "",
                metadata: json
            )
        }
    }

    private func parseTemplate(_ template: ComfortTemplate) -> ComfortResult? {
        guard let data = template.content?.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let type = ComfortResult.ComfortType(rawValue: template.comfortType ?? "text") ?? .text
        var metadata = json
        metadata["priority"] = template.priority
        return ComfortResult(
            type: type,
            title: (json["title"] as? String) ?? "",
            body: (json["body"] as? String) ?? "",
            metadata: metadata
        )
    }
}

// MARK: - CoreData Stack (protocol for testability)

protocol CoreDataStack {
    func fetchTemplates(for tag: String, intensity: Int16) -> [ComfortTemplate]
    func fetchEmergencyResources() -> [EmergencyResource]
}
