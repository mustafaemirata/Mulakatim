import Foundation

// ilan kategorileri
enum Department: String, Codable, CaseIterable, Hashable {
    case algorithmDev = "Algoritma Geliştirme"
    case mobile = "Mobil Geliştirme"
    case backend = "Backend"
    case frontend = "Frontend"
    case cybersecurity = "Siber Güvenlik"
    case dataScience = "Veri Bilimi"
    case devops = "DevOps"
    case qa = "Test/QA"
}

struct WorkExperience: Codable, Hashable, Identifiable {
    var id: String = UUID().uuidString
    var companyName: String
    var position: String
    var duration: String
    var description: String
}
