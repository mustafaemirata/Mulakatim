import Foundation
import FirebaseFirestore

struct CandidateEvaluation: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var interviewId: String
    var jobPostingId: String
    var candidateId: String
    var candidateName: String
    var technicalScore: Int
    var communicationScore: Int
    var problemSolvingScore: Int
    var teamworkScore: Int
    var overallScore: Int
    var notes: String?
    var evaluatedAt: Date
    var isHired: Bool?
    var hiredAt: Date?
    
    enum CodingKeys: String, CodingKey {
        case id
        case interviewId
        case jobPostingId
        case candidateId
        case candidateName
        case technicalScore
        case communicationScore
        case problemSolvingScore
        case teamworkScore
        case overallScore
        case notes
        case evaluatedAt
        case isHired
        case hiredAt
    }
    
    var averageScore: Double {
        Double(technicalScore + communicationScore + problemSolvingScore + teamworkScore + overallScore) / 5.0
    }
}
