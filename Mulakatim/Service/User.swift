import Foundation

struct User: Identifiable, Codable, Hashable {
    let id: String
    var fullName: String?
    var email: String
    var role: Role
    var department: Department?
    var title: String?
    var bio: String?
    var skills: [String]?
    var age: Int?
    var education: String?
    var experienceYears: Int?
    var workExperiences: [WorkExperience]?
    var languages: [String]?
    var preferredTitles: [String]?
    var companyName: String?
    var githubURL: String?
    var linkedinURL: String?
    var portfolioURL: String?
    var profileImageURL: String?
    var resumePDFURL: String?
    var resumeFileName: String?
    var interviewHistory: [InterviewHistoryItem]?
    var references: [Reference]?
    
    enum CodingKeys: String, CodingKey {
        case id = "uid"
        case fullName
        case email
        case role
        case department
        case title
        case bio
        case skills
        case age
        case education
        case experienceYears
        case workExperiences
        case languages
        case preferredTitles
        case companyName
        case githubURL
        case linkedinURL
        case portfolioURL
        case profileImageURL
        case resumePDFURL
        case resumeFileName
        case interviewHistory
        case references
    }
}

// MARK: - Interview History Item

struct InterviewHistoryItem: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var jobTitle: String
    var companyName: String
    var interviewDate: Date
    var status: InterviewHistoryStatus
    var score: Double?
    var questions: [InterviewQuestionAnswer]?
    var notes: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case jobTitle
        case companyName
        case interviewDate
        case status
        case score
        case questions
        case notes
    }
}

enum InterviewHistoryStatus: String, Codable, Hashable {
    case completed = "Tamamlandı"
    case hired = "İşe Alındı"
    case rejected = "Kabul Edilmedi"
    case pending = "Beklemede"
}

struct InterviewQuestionAnswer: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var category: String
    var question: String
    var answer: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case category
        case question
        case answer
    }
}

// MARK: - Reference

struct Reference: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var name: String
    var title: String
    var company: String
    var email: String?
    var phone: String?
    var relationship: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case title
        case company
        case email
        case phone
        case relationship
    }
}
