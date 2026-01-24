import Foundation

// sorulacka olan soruların fonksiyonu
struct InterviewQuestions {
    static func getQuestions(for department: Department) -> [InterviewQuestion] {
        switch department {
        case .algorithmDev:
            return [
                InterviewQuestion(text: "Big O notasyonunu nasıl açıkladı? Zaman ve alan karmaşıklığını ayırt edebildi mi?", category: "Temel Bilgi"),
                InterviewQuestion(text: "Binary Search algoritmasını anlatırken adımları doğru sıraladı mı? Örnek verebildi mi?", category: "Algoritma"),
                InterviewQuestion(text: "Verilen probleme yaklaşımı nasıldı? Optimize çözüm sunabildi mi?", category: "Problem Çözme"),
                InterviewQuestion(text: "Graph yapılarını (DFS/BFS) ne kadar iyi bildiğini gösterdi? Kullanım senaryolarını açıklayabildi mi?", category: "Veri Yapıları"),
                InterviewQuestion(text: "Dynamic Programming konseptini anladığını gösterdi mi? Pratik örnek verebildi mi?", category: "İleri Düzey"),
                InterviewQuestion(text: "Hash tablosu ve collision çözümlerini nasıl anlattı? Teknik detaylara hakim miydi?", category: "Veri Yapıları"),
                InterviewQuestion(text: "Genel algoritma bilgisi ve problem çözme yaklaşımı hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
            
        case .mobile:
            return [
                InterviewQuestion(text: "iOS yaşam döngüsünü anlatırken detaylara hakim miydi? AppDelegate/SceneDelegate farkını bildi mi?", category: "iOS Temelleri"),
                InterviewQuestion(text: "SwiftUI ve UIKit karşılaştırmasını nasıl yaptı? Tercih sebeplerini mantıklı açıkladı mı?", category: "Framework"),
                InterviewQuestion(text: "Memory leak konusunda tecrübesi var mı? Tespit ve çözüm yöntemlerini bildi mi?", category: "Performans"),
                InterviewQuestion(text: "MVVM pattern'ı açıklarken pratik deneyim gösterdi mi? Örnek projelerden bahsetti mi?", category: "Mimari"),
                InterviewQuestion(text: "Veritabanı çözümlerini (Core Data/Realm) ne kadar bildiğini gösterdi?", category: "Veritabanı"),
                InterviewQuestion(text: "Push notification implementasyonunu anlatabildi mi? Deneyimi var mı?", category: "iOS Servisleri"),
                InterviewQuestion(text: "Genel mobil geliştirme bilgisi ve iletişim tarzı hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
            
        case .backend:
            return [
                InterviewQuestion(text: "REST API tasarımını anlatırken best practice'lere hakim miydi?", category: "API Tasarımı"),
                InterviewQuestion(text: "Database indexing mantığını ne kadar iyi açıkladı? Performans etkisini bildi mi?", category: "Veritabanı"),
                InterviewQuestion(text: "Microservices vs Monolithic karşılaştırmasını nasıl yaptı? Tecrübesi var mı?", category: "Mimari"),
                InterviewQuestion(text: "Authentication/Authorization farkını ve JWT'yi ne kadar iyi anlattı?", category: "Güvenlik"),
                InterviewQuestion(text: "Transaction ve ACID prensiplerini açıklarken detaylara hakim miydi?", category: "Veritabanı"),
                InterviewQuestion(text: "Caching stratejilerini (Redis/Memcached) bildiğini gösterdi mi?", category: "Performans"),
                InterviewQuestion(text: "Genel backend bilgisi ve problem çözme yaklaşımı hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
            
        case .frontend:
            return [
                InterviewQuestion(text: "Virtual DOM konseptini ne kadar iyi açıkladı? Avantajlarını bildi mi?", category: "Framework"),
                InterviewQuestion(text: "CSS layout (Flexbox/Grid) konusunda pratik bilgisi var mı?", category: "CSS"),
                InterviewQuestion(text: "JavaScript async yapılarını (Promise/async-await) ne kadar iyi anlattı?", category: "JavaScript"),
                InterviewQuestion(text: "Web accessibility konusunda farkındalığı var mı? Örnekler verebildi mi?", category: "Erişilebilirlik"),
                InterviewQuestion(text: "State management araçlarını (Redux/Context) kullanım deneyimi nasıl?", category: "State Yönetimi"),
                InterviewQuestion(text: "Responsive design yaklaşımını ne kadar iyi açıkladı?", category: "Tasarım"),
                InterviewQuestion(text: "Genel frontend bilgisi ve UI/UX anlayışı hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
            
        case .cybersecurity:
            return [
                InterviewQuestion(text: "OWASP Top 10 açıkları hakkında ne kadar bilgili? Örnekler verebildi mi?", category: "Temel Bilgi"),
                InterviewQuestion(text: "SQL Injection'ı ve korunma yöntemlerini detaylı anlatabildi mi?", category: "Web Güvenliği"),
                InterviewQuestion(text: "XSS türlerini ve önleme tekniklerini ne kadar iyi bildiğini gösterdi?", category: "Web Güvenliği"),
                InterviewQuestion(text: "Penetration testing sürecini anlatırken tecrübe gösterdi mi?", category: "Güvenlik Testi"),
                InterviewQuestion(text: "Şifreleme yöntemlerini (at rest/in transit) ne kadar iyi açıkladı?", category: "Kriptografi"),
                InterviewQuestion(text: "Zero Trust modeli hakkında bilgisi var mı? Açıklaması yeterli miydi?", category: "Güvenlik Mimarisi"),
                InterviewQuestion(text: "Genel güvenlik bilgisi ve analitik düşünce hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
            
        case .dataScience:
            return [
                InterviewQuestion(text: "Supervised/Unsupervised learning farkını ne kadar iyi açıkladı?", category: "ML Temelleri"),
                InterviewQuestion(text: "Overfitting problemini ve çözümlerini anlatırken detaylara hakim miydi?", category: "Model Eğitimi"),
                InterviewQuestion(text: "Feature engineering sürecini pratik örneklerle açıklayabildi mi?", category: "Veri Hazırlama"),
                InterviewQuestion(text: "Cross-validation metodolojisini ne kadar iyi bildiğini gösterdi?", category: "Model Değerlendirme"),
                InterviewQuestion(text: "Ensemble metodlarını (Random Forest/Gradient Boosting) ne kadar iyi anlattı?", category: "Algoritmalar"),
                InterviewQuestion(text: "A/B testing ve istatistiksel analiz konusunda tecrübesi var mı?", category: "İstatistik"),
                InterviewQuestion(text: "Genel veri bilimi yaklaşımı ve analiz becerisi hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
            
        case .devops:
            return [
                InterviewQuestion(text: "CI/CD pipeline kurulumunu detaylı anlatabildi mi? Hangi araçları kullandı?", category: "Otomasyon"),
                InterviewQuestion(text: "Docker ve Kubernetes farkını ve kullanım senaryolarını ne kadar iyi açıkladı?", category: "Konteynerizasyon"),
                InterviewQuestion(text: "Infrastructure as Code deneyimini (Terraform/CloudFormation) gösterdi mi?", category: "IaC"),
                InterviewQuestion(text: "Monitoring ve logging stratejilerini anlatırken tecrübe gösterdi mi?", category: "İzleme"),
                InterviewQuestion(text: "Deployment stratejilerini (Blue-Green/Canary) ne kadar iyi bildiğini gösterdi?", category: "Deployment"),
                InterviewQuestion(text: "Disaster recovery planlaması konusunda bilgisi var mı?", category: "Yedekleme"),
                InterviewQuestion(text: "Genel DevOps yaklaşımı ve otomasyon becerisi hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
            
        case .qa:
            return [
                InterviewQuestion(text: "Test türlerini (Unit/Integration/E2E) ne kadar iyi ayırt edebildi?", category: "Test Türleri"),
                InterviewQuestion(text: "Test automation framework'leri hakkında pratik deneyimi var mı?", category: "Otomasyon"),
                InterviewQuestion(text: "Bug severity ve priority kavramlarını doğru açıkladı mı?", category: "Bug Yönetimi"),
                InterviewQuestion(text: "Regression testing stratejisini nasıl uyguladığını anlattı mı?", category: "Test Stratejisi"),
                InterviewQuestion(text: "Performance testing araçlarını ve yaklaşımını açıklayabildi mi?", category: "Performans"),
                InterviewQuestion(text: "Test case yazım sürecini ve best practice'leri bildiğini gösterdi mi?", category: "Test Tasarımı"),
                InterviewQuestion(text: "Genel QA yaklaşımı ve detaycılık seviyesi hakkında notlarınız:", category: "Genel Değerlendirme")
            ]
        }
    }
}

struct InterviewQuestion: Identifiable, Codable, Hashable {
    var id: String = UUID().uuidString
    var text: String
    var category: String
    var answer: String = ""
}

struct InterviewAnswers: Codable {
    var questions: [InterviewQuestion]
    var caseStudyImageURL: String?
    var additionalNotes: String?
}
