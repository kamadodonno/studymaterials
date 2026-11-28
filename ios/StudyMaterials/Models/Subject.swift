import Foundation

struct Subject: Codable {
    let id: String
    let name: String
    let code: String
    let departmentId: String
    let academicYearId: String
    let moduleCount: Int
    let materialCount: Int
    let order: Int
}
