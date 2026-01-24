import Foundation
import FirebaseFirestore

// durum kontrolleri
enum InterviewStatus: String, Codable, CaseIterable {
    case scheduled = "Planlandı"
    case completed = "Tamamlandı"
    case cancelled = "İptal Edildi"
}

struct Interview: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var applicationId: String
    var jobPostingId: String
    var candidateId: String
    var candidateName: String
    var employerId: String
    var scheduledAt: Date
    var notes: String?
    var status: InterviewStatus
    
    // erişme belirteçtleri
    enum CodingKeys: String, CodingKey {
        case id
        case applicationId
        case jobPostingId
        case candidateId
        case candidateName
        case employerId
        case scheduledAt
        case notes
        case status
    }
}
