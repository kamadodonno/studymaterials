import Foundation

struct Module: Codable {
    let id: String
    let subjectId: String
    let name: String
    let description: String
    let order: Int
    let materialCount: Int
}
