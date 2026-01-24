import Foundation
import Combine
import SwiftUI

// yapay zeka api bağlantıları ve istek gönderme
@MainActor
class GeminiService: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var generatedReport: AIAnalysisReport?
    
    private let apiKey = APIConfig.geminiAPIKey
    private let apiURL = APIConfig.geminiAPIURL
    
    func generateCandidateReport(candidates: [CandidateReportData]) async {
        isLoading = true
        errorMessage = nil
        generatedReport = nil
        defer { isLoading = false }
        
        let prompt = buildPrompt(candidates: candidates)
        
        guard let url = URL(string: "\(apiURL)?key=\(apiKey)") else {
            errorMessage = "Geçersiz URL"
            return
        }
        
        let requestBody: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ],
            "generationConfig": [
                "temperature": 0.7,
                "maxOutputTokens": 2048
            ]
        ]
        
        guard let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            errorMessage = "JSON oluşturulamadı"
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                errorMessage = "Geçersiz yanıt"
                return
            }
            
            if httpResponse.statusCode != 200 {
                if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = errorJson["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    errorMessage = message
                } else {
                    errorMessage = "API hatası: \(httpResponse.statusCode)"
                }
                return
            }
            
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let candidatesArray = json["candidates"] as? [[String: Any]],
               let firstCandidate = candidatesArray.first,
               let content = firstCandidate["content"] as? [String: Any],
               let parts = content["parts"] as? [[String: Any]],
               let firstPart = parts.first,
               let text = firstPart["text"] as? String {
                generatedReport = parseAIResponse(text, candidates: candidates)
            } else {
                errorMessage = "Yanıt ayrıştırılamadı"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func buildPrompt(candidates: [CandidateReportData]) -> String {
        var prompt = """
        Sen deneyimli bir İK uzmanı ve teknik değerlendirmecisun. Aşağıdaki adayları mülakat cevaplarına, puanlarına ve CV bilgilerine göre detaylı analiz et.
        
        ÖNEMLI KURALLAR:
        - Markdown işareti KULLANMA (*, #, |, -, [, ], {, } YASAK)
        - Tablo YAPMA
        - Her bölüm için 3-5 cümle yaz
        - Adayların isimlerini kullan
        - Teknik cevapları karşılaştır
        - CV bilgilerini değerlendir
        
        Şu 7 bölümü yaz:
        
        CV ANALIZI:
        (Her adayın CV'sini değerlendir. Tecrübeleri pozisyona uygun mu? Kariyer gelişimi mantıklı mı? Eksik veya dikkat çekici noktalar neler?)
        
        TEKNIK KARSILASTIRMA:
        (Adayların teknik bilgi seviyelerini cevaplarına göre karşılaştır. Kim daha derin bilgiye sahip? Hangi konularda güçlü/zayıflar?)
        
        ILETISIM VE SUNUM:
        (Adayların iletişim becerilerini karşılaştır. Cevaplarını nasıl açıkladılar? Profesyonel dil kullandılar mı?)
        
        AVANTAJLAR:
        (Her aday için en güçlü 2-3 avantaj, isim belirterek)
        
        DEZAVANTAJLAR:
        (Her aday için geliştirilmesi gereken 2-3 alan, isim belirterek)
        
        KARARLASTIRMA FAKTÖRLERI:
        (İşe alım kararında hangi faktörler belirleyici olmalı? Adaylar arası kritik farklar neler?)
        
        SONUC VE TAVSIYE:
        (Somut tavsiye ver. Kim işe alınmalı ve neden? Alternatif senaryolar varsa belirt.)
        
        === ADAY VERİLERİ ===
        
        """
        
        for (index, candidate) in candidates.enumerated() {
            prompt += """
            
            --- ADAY \(index + 1): \(candidate.name) ---
            
            PUANLAR:
            Teknik Bilgi: \(candidate.technicalScore)/10
            İletişim: \(candidate.communicationScore)/10
            Problem Çözme: \(candidate.problemSolvingScore)/10
            Takım Çalışması: \(candidate.teamworkScore)/10
            Genel İzlenim: \(candidate.overallScore)/10
            ORTALAMA: \(String(format: "%.1f", candidate.averageScore))/10
            
            PROFİL BİLGİLERİ:
            Tecrübe: \(candidate.experienceYears ?? 0) yıl
            Departman: \(candidate.department ?? "Belirtilmemiş")
            Pozisyon: \(candidate.title ?? "Belirtilmemiş")
            
            İŞ TECRÜBESİ (CV'den):
            \(candidate.workExperienceSummary.isEmpty ? "CV bilgisi yok" : candidate.workExperienceSummary)
            
            CV DURUMU: \(candidate.cvURL != nil ? "CV yüklendi ve mevcut" : "CV yüklenmemiş")
            
            MÜLAKAT CEVAPLARI VE NOTLAR:
            \(candidate.evaluationNotes ?? "Mülakat notu yok")
            
            """
        }
        
        prompt += """
        
        --- ANALİZ YÖNERGELERI ---
        Yukarıdaki mülakat cevaplarını ve CV bilgilerini dikkatli analiz et:
        1. CV'deki tecrübeleri pozisyon gereksinimleriyle karşılaştır
        2. Teknik soruların cevaplarındaki derinliği karşılaştır
        3. Problem çözme yaklaşımlarını değerlendir
        4. İletişim kalitesini karşılaştır
        5. Somut örnekler veren adayları not et
        6. Eksik veya yüzeysel cevapları belirt
        """
        
        return prompt
    }
    
    private func parseAIResponse(_ text: String, candidates: [CandidateReportData]) -> AIAnalysisReport {
        var sections: [AIReportSection] = []
        
        let cleanText = text
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "|", with: "")
            .replacingOccurrences(of: "---", with: "")
            .replacingOccurrences(of: "--", with: "")
            .replacingOccurrences(of: "[", with: "")
            .replacingOccurrences(of: "]", with: "")
            .replacingOccurrences(of: "{", with: "")
            .replacingOccurrences(of: "}", with: "")
        
        let patterns: [(String, String, Color)] = [
            ("CV ANALIZI", "CV Analizi", .indigo),
            ("CV ANALİZİ", "CV Analizi", .indigo),
            ("TEKNIK KARSILASTIRMA", "Teknik Karşılaştırma", .purple),
            ("TEKNİK KARŞILAŞTIRMA", "Teknik Karşılaştırma", .purple),
            ("ILETISIM VE SUNUM", "İletişim ve Sunum", .blue),
            ("İLETİŞİM VE SUNUM", "İletişim ve Sunum", .blue),
            ("AVANTAJLAR", "Avantajlar", .green),
            ("DEZAVANTAJLAR", "Dezavantajlar", .orange),
            ("KARARLASTIRMA FAKTÖRLERI", "Karar Faktörleri", .pink),
            ("KARAR FAKTÖRLERI", "Karar Faktörleri", .pink),
            ("SONUC VE TAVSIYE", "Sonuç ve Tavsiye", .cyan),
            ("SONUÇ VE TAVSİYE", "Sonuç ve Tavsiye", .cyan),
            ("GENEL DEGERLENDIRME", "Genel Değerlendirme", .blue),
            ("GUCLU YONLER", "Güçlü Yönler", .green),
            ("GELISIM ALANLARI", "Gelişim Alanları", .orange),
            ("TAVSIYE", "Tavsiye", .purple)
        ]
        
        let lines = cleanText.components(separatedBy: "\n")
        var currentTitle = ""
        var currentColor = Color.blue
        var currentContent: [String] = []
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            
            var foundHeader = false
            for (pattern, title, color) in patterns {
                if trimmed.uppercased().contains(pattern) {
                    if !currentTitle.isEmpty && !currentContent.isEmpty {
                        let content = currentContent.joined(separator: " ").trimmingCharacters(in: .whitespaces)
                        sections.append(AIReportSection(title: currentTitle, content: content, color: currentColor))
                    }
                    currentTitle = title
                    currentColor = color
                    currentContent = []
                    foundHeader = true
                    break
                }
            }
            
            if !foundHeader && !currentTitle.isEmpty {
                let cleanLine = trimmed.replacingOccurrences(of: ":", with: "")
                if !cleanLine.isEmpty && cleanLine.count > 3 {
                    currentContent.append(cleanLine)
                }
            }
        }
        
        if !currentTitle.isEmpty && !currentContent.isEmpty {
            let content = currentContent.joined(separator: " ").trimmingCharacters(in: .whitespaces)
            sections.append(AIReportSection(title: currentTitle, content: content, color: currentColor))
        }
        
        if sections.isEmpty {
            sections.append(AIReportSection(
                title: "Analiz",
                content: cleanText.prefix(800).description,
                color: .blue
            ))
        }
        
        return AIAnalysisReport(
            sections: sections,
            candidates: candidates.map { CandidateSummary(name: $0.name, score: $0.averageScore) }
        )
    }
}

struct AIAnalysisReport {
    var sections: [AIReportSection]
    var candidates: [CandidateSummary]
}

struct AIReportSection: Identifiable {
    let id = UUID()
    var title: String
    var content: String
    var color: Color
}

struct CandidateSummary {
    var name: String
    var score: Double
}

struct CandidateReportData {
    let name: String
    let technicalScore: Int
    let communicationScore: Int
    let problemSolvingScore: Int
    let teamworkScore: Int
    let overallScore: Int
    let averageScore: Double
    let department: String?
    let title: String?
    let experienceYears: Int?
    let languages: [String]?
    let workExperienceSummary: String
    let evaluationNotes: String?
    let cvURL: String?
}

