import Foundation

class OfflineCacheManager {
    static let shared = OfflineCacheManager()
    
    private let fileManager = FileManager.default
    private let cacheDirectoryUrl: URL
    private let lock = NSLock()
    
    private init() {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        cacheDirectoryUrl = docs.appendingPathComponent("offline_metadata", isDirectory: true)
        try? fileManager.createDirectory(at: cacheDirectoryUrl, withIntermediateDirectories: true, attributes: nil)
    }
    
    private func sanitizeFileName(_ key: String) -> String {
        return key.components(separatedBy: CharacterSet.alphanumerics.inverted).joined()
    }
    
    // MARK: - Generic Persistence
    private func save<T: Encodable>(_ object: T, to fileName: String) {
        lock.lock()
        defer { lock.unlock() }
        let url = cacheDirectoryUrl.appendingPathComponent(fileName)
        do {
            let data = try JSONEncoder().encode(object)
            try data.write(to: url, options: .atomic)
        } catch {
            print("OfflineCacheManager save error for \(fileName): \(error)")
        }
    }
    
    private func load<T: Decodable>(_ type: T.Type, from fileName: String) -> T? {
        lock.lock()
        defer { lock.unlock() }
        let url = cacheDirectoryUrl.appendingPathComponent(fileName)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(type, from: data)
        } catch {
            print("OfflineCacheManager load error for \(fileName): \(error)")
            return nil
        }
    }
    
    // MARK: - Subjects Cache
    func saveSubjects(_ subjects: [Subject]) {
        guard !subjects.isEmpty else { return }
        save(subjects, to: "cached_subjects.json")
    }
    
    func getCachedSubjects() -> [Subject] {
        return load([Subject].self, from: "cached_subjects.json") ?? []
    }
    
    // MARK: - Modules Cache (Per Subject)
    func saveModules(_ modules: [Module], for subjectId: String) {
        guard !modules.isEmpty else { return }
        let safeId = sanitizeFileName(subjectId)
        save(modules, to: "cached_modules_\(safeId).json")
    }
    
    func getCachedModules(for subjectId: String) -> [Module] {
        let safeId = sanitizeFileName(subjectId)
        return load([Module].self, from: "cached_modules_\(safeId).json") ?? []
    }
    
    // MARK: - Materials Cache (Per Subject)
    func saveMaterials(_ materials: [Material], for subjectId: String) {
        guard !materials.isEmpty else { return }
        let safeId = sanitizeFileName(subjectId)
        save(materials, to: "cached_materials_\(safeId).json")
    }
    
    func getCachedMaterials(for subjectId: String) -> [Material] {
        let safeId = sanitizeFileName(subjectId)
        return load([Material].self, from: "cached_materials_\(safeId).json") ?? []
    }
    
    // MARK: - Announcements Cache
    func saveAnnouncements(_ announcements: [Announcement], for section: String) {
        let safeSec = sanitizeFileName(section.isEmpty ? "all" : section)
        save(announcements, to: "cached_announcements_\(safeSec).json")
    }
    
    func getCachedAnnouncements(for section: String) -> [Announcement] {
        let safeSec = sanitizeFileName(section.isEmpty ? "all" : section)
        return load([Announcement].self, from: "cached_announcements_\(safeSec).json") ?? []
    }
}
