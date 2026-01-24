import Foundation
import FirebaseFirestore

// post class
struct JobPosting: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var employerId: String
    var companyName: String
    var department: Department
    var title: String
    var requiredExperienceYears: Int
    var requiredLanguages: [String]
    var description: String
    var isActive: Bool
    var createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case employerId
        case companyName
        case department
        case title
        case requiredExperienceYears
        case requiredLanguages
        case description
        case isActive
        case createdAt
    }
}
