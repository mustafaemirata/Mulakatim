import Foundation
import FirebaseFirestore

enum ApplicationStatus: String, Codable, CaseIterable {
    case pending = "Beklemede"
    case reviewed = "İncelendi"
    case interviewScheduled = "Mülakat Planlandı"
    case rejected = "Reddedildi"
    case accepted = "Kabul Edildi"
}

struct Application: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var jobPostingId: String
    var candidateId: String
    var candidateName: String
    var candidateEmail: String
    var cvURL: String?
    var status: ApplicationStatus
    var appliedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case jobPostingId
        case candidateId
        case candidateName
        case candidateEmail
        case cvURL
        case status
        case appliedAt
    }
}
