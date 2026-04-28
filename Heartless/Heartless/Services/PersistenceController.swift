import CoreData
import Foundation

class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentContainer
    private let storeFailed: Bool

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "Heartless")

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        var storeLoadError: Error?
        container.loadPersistentStores { _, error in
            storeLoadError = error
        }

        if let error = storeLoadError {
            NSLog("[Heartless] Persistent store load failed, falling back to in-memory: \(error.localizedDescription)")
            storeFailed = true
            recreateAsInMemory()
        } else {
            storeFailed = false
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy

        seedDataIfNeeded()
    }

    private func recreateAsInMemory() {
        let description = NSPersistentStoreDescription()
        description.url = URL(fileURLWithPath: "/dev/null")
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in
            if let error = error {
                NSLog("[Heartless] In-memory fallback also failed: \(error.localizedDescription)")
            }
        }
    }

    func save() {
        let context = container.viewContext
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            NSLog("[Heartless] Save failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Mood Entry CRUD

    func createMoodEntry(intensity: Int16, tags: [String], triggerEvent: String?, note: String?) -> MoodEntry {
        let entry = MoodEntry(context: container.viewContext)
        entry.id = UUID()
        entry.intensity = intensity
        entry.tags = tags.joined(separator: ",")
        entry.triggerEvent = triggerEvent
        entry.note = note
        entry.isEmergency = intensity <= 3
        entry.createdAt = Date()
        entry.updatedAt = Date()
        save()
        return entry
    }

    func fetchEntries(from startDate: Date, to endDate: Date) -> [MoodEntry] {
        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.predicate = NSPredicate(format: "createdAt >= %@ AND createdAt < %@", startDate as NSDate, endDate as NSDate)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \MoodEntry.createdAt, ascending: false)]
        do {
            return try container.viewContext.fetch(request)
        } catch {
            NSLog("[Heartless] Fetch failed: \(error.localizedDescription)")
            return []
        }
    }

    func fetchAllEntries() -> [MoodEntry] {
        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \MoodEntry.createdAt, ascending: false)]
        do {
            return try container.viewContext.fetch(request)
        } catch {
            NSLog("[Heartless] Fetch failed: \(error.localizedDescription)")
            return []
        }
    }

    func updateComfort(entryId: UUID, comfortType: String, comfortContent: String) {
        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", entryId as CVarArg)
        do {
            if let entry = try container.viewContext.fetch(request).first {
                entry.comfortType = comfortType
                entry.comfortContent = comfortContent
                entry.updatedAt = Date()
                save()
            }
        } catch {
            NSLog("[Heartless] Update comfort failed: \(error.localizedDescription)")
        }
    }

    func updateFeedback(entryId: UUID, feedback: String) {
        let request: NSFetchRequest<MoodEntry> = MoodEntry.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", entryId as CVarArg)
        do {
            if let entry = try container.viewContext.fetch(request).first {
                entry.feedback = feedback
                entry.updatedAt = Date()
                save()
            }
        } catch {
            NSLog("[Heartless] Update feedback failed: \(error.localizedDescription)")
        }
    }

    func deleteEntry(_ entry: MoodEntry) {
        container.viewContext.delete(entry)
        save()
    }

    // MARK: - Seed comfort data

    private func seedDataIfNeeded() {
        let key = "comfortDataSeeded"
        let needsSeed = storeFailed || !UserDefaults.standard.bool(forKey: key)
        guard needsSeed else { return }

        ComfortData.seed(into: container.viewContext)
        UserDefaults.standard.set(true, forKey: key)
    }
}

// MARK: - Comfort Data Seeding

enum ComfortData {
    static func seed(into context: NSManagedObjectContext) {
        let templates: [(String, String, String, String, Int16)] = [
            // tag, intensityRange, type, jsonContent, priority
            ("焦虑", "1-5", "text", #"{"title":"深呼吸，先停下来","body":"我知道你现在的焦虑让心跳都变快了。不用逼自己立刻好起来，先停下来30秒，做一次深呼吸就够了。吸气…呼气…对，就是这样。此刻的焦虑不会永远持续，它只是路过。"}"#, 10),
            ("焦虑", "1-5", "breathing", #"{"title":"4-7-8呼吸法","body":"跟着节奏呼吸：吸气4秒→屏息7秒→缓慢呼气8秒。重复3次，让心跳慢下来。","pattern":"4-7-8","cycles":3}"#, 9),
            ("焦虑", "6-10", "text", #"{"title":"你的焦虑说明你在乎","body":"焦虑不是弱点，它恰恰说明你对这件事足够在乎。试着把这种能量从'担心做不好'转向'我想做好它'。你已经比大多数人更勇敢了。"}"#, 8),
            ("低落", "1-5", "text", #"{"title":"今天不用假装很好","body":"低落没关系，不是每一天都必须光芒万丈。如果今天只能做一件事，那就好好照顾自己。泡杯热茶，裹上毯子，允许自己就这样待着。明天太阳照常升起。"}"#, 10),
            ("低落", "1-5", "action", #"{"title":"写下3件小事","body":"试着写下今天发生的3件小事。可以是'喝到了热咖啡'、'阳光照在桌上很好看'、'收到了朋友的问候'。不需要惊天动地，微小但确实存在的温暖就够了。"}"#, 9),
            ("低落", "6-10", "text", #"{"title":"别急着否定自己","body":"我知道你现在很想说'我不行'。但请等一下——那些你曾经以为过不去的坎，现在回头看不都过去了吗？你比自己想象的更有韧性。先睡一觉，明天再重新评估。"}"#, 8),
            ("烦躁", "1-5", "action", #"{"title":"5分钟宣泄法","body":"找个不影响别人的地方，用力甩手、跺脚，把烦躁从身体里甩出去。或者拿纸随便乱画，画到纸破掉都没关系。给情绪一个出口，它不是你的敌人。"}"#, 10),
            ("烦躁", "1-5", "text", #"{"title":"烦躁是在告诉你需要边界","body":"烦躁通常意味着有东西越界了。是工作太多了？是别人打扰你了？还是环境太吵了？找到那个源头，烦躁就是你内心的警报器，它在保护你。"}"#, 9),
            ("疲惫", "1-5", "action", #"{"title":"现在就站起来拉伸30秒","body":"双手举过头顶，深吸一口气，慢慢后仰。然后慢慢弯下腰，让手臂自然下垂。脊椎一节一节地卷起来。感受身体，回到当下。","duration":30}"#, 10),
            ("疲惫", "1-5", "text", #"{"title":"你不是机器，不需要24小时运转","body":"疲惫是身体最诚实的信号。今天已经做得够多了，剩下的明天再说。真正的效率不是硬撑，是懂得什么时候该停下来充电。休息本身就是一种生产力。"}"#, 9),
            ("委屈", "1-5", "text", #"{"title":"我听到了，你的委屈是真实的","body":"没人理解你的时候，连自己都会怀疑是不是自己太矫情。但你的感受是真实的，不是放大，不是矫情。把那些说不出口的话，在这里说出来吧，我听着。"}"#, 10),
            ("委屈", "1-5", "action", #"{"title":"写一封不寄出的信","body":"把所有委屈写下来，写给那个让你委屈的人或事。写完之后不需要寄出，不需要给任何人看。写下的那一刻，你已经为自己出了声。写完可以撕掉、删除，也可以留着。"}"#, 9),
            ("愉悦", "1-10", "text", #"{"title":"记住这个感觉","body":"太棒了！你的快乐指数在发光。试着把这一刻储存起来——闭上眼睛，让这个感觉浸泡你全身。以后在阴天的时候，可以从记忆里取出来晒一晒。这就是你的情绪储蓄罐。"}"#, 5),
            ("满足", "1-10", "text", #"{"title":"满足是一种很高级的情绪","body":"不需要更多的成就来证明什么。此刻的满足感，是你对自己最好的礼物。感谢今天的自己，做了应该做的事，也感谢生活的恰到好处。这份宁静是你应得的。"}"#, 5),
            ("平静", "1-10", "text", #"{"title":"平静是情绪的港湾","body":"不是每一天都有故事发生。平静的日子就像海平面，看似平淡，却承载着一切。享受这份安宁，它是一切力量的来源。在平静中积蓄能量，风浪来时才不会倾倒。"}"#, 5),
        ]

        for (tag, range, type, content, priority) in templates {
            let template = ComfortTemplate(context: context)
            template.id = UUID()
            template.emotionTag = tag
            template.intensityRange = range
            template.comfortType = type
            template.content = content
            template.priority = priority
        }

        let emergencies: [(String, String, String, Int16, Int16)] = [
            ("接地技巧 5-4-3-2-1", "grounding", #"{"title":"接地技巧","body":"帮你回到当下：找到5样你能看到的东西→触碰4样你能摸到的东西→找到3种你能听到的声音→闻到2种你能闻到的气味→尝到1种你能尝到的味道。现在，慢慢地做一遍。","duration":300}"#, 1, 300),
            ("方块呼吸法", "breathing", #"{"title":"方块呼吸引导","body":"吸气4秒→屏息4秒→呼气4秒→屏息4秒，跟着这个节奏循环。把注意力完全放在呼吸上。吸气…屏住…呼气…屏住……","pattern":"4-4-4-4","cycles":5,"duration":180}"#, 2, 180),
            ("情绪急救包", "text", #"{"title":"你现在是安全的","body":"深呼吸。你现在所在的空间是安全的。情绪像暴风雨，来得猛烈但终会过去。你不是一个人在面对这一切。如果需要帮助，请拨打全国心理援助热线：400-161-9995（24小时）。","duration":0}"#, 0, 0),
            ("渐进式肌肉放松", "action", #"{"title":"5分钟渐进放松","body":"从脚趾开始，逐一收紧然后放松每个部位：脚趾→脚掌→小腿→大腿→腹部→胸部→手指→手臂→肩膀→脖子→面部。每个部位收紧5秒，然后放松10秒，感受紧张的释放。","duration":300}"#, 3, 300),
        ]

        for (title, type, content, sort, duration) in emergencies {
            let resource = EmergencyResource(context: context)
            resource.id = UUID()
            resource.title = title
            resource.type = type
            resource.content = content
            resource.sortOrder = sort
            resource.durationSeconds = Int32(duration)
        }

        do {
            try context.save()
        } catch {
            NSLog("[Heartless] Seed data save failed: \(error.localizedDescription)")
        }
    }
}
