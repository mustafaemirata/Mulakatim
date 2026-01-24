import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct InterviewResultsView: View {
    @ObservedObject var authVM: AuthViewModel
    @State private var results: [InterviewResult] = []
    @State private var isLoading = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sonuçlanan Mülakatlar")
                .font(.headline)
                .padding(.horizontal)
            
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 100)
            } else if results.isEmpty {
                emptyState
            } else {
                resultsList
            }
        }
        .task {
            await loadResults()
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.seal")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("Sonuçlanan mülakat yok")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
    
    private var resultsList: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(results) { result in
                    InterviewResultCard(result: result)
                }
            }
            .padding(.horizontal)
        }
    }
    
    private func loadResults() async {
        guard let uid = authVM.userSession?.uid else { return }
        
        let db = Firestore.firestore()
        
        do {
            let snapshot = try await db.collection("evaluations")
                .whereField("candidateId", isEqualTo: uid)
                .getDocuments()
            
            var loadedResults: [InterviewResult] = []
            
            for doc in snapshot.documents {
                let data = doc.data()
                
                let isHired = data["isHired"] as? Bool
                let technicalScore = data["technicalScore"] as? Int ?? 0
                let communicationScore = data["communicationScore"] as? Int ?? 0
                let problemSolvingScore = data["problemSolvingScore"] as? Int ?? 0
                let teamworkScore = data["teamworkScore"] as? Int ?? 0
                let overallScore = data["overallScore"] as? Int ?? 0
                let notes = data["notes"] as? String
                let evaluatedAt = (data["evaluatedAt"] as? Timestamp)?.dateValue() ?? Date()
                
                let averageScore = Double(technicalScore + communicationScore + problemSolvingScore + teamworkScore + overallScore) / 5.0
                
                // Get job title if available
                var jobTitle: String?
                if let interviewId = data["interviewId"] as? String {
                    let interviewDoc = try? await db.collection("interviews").document(interviewId).getDocument()
                    if let interviewData = interviewDoc?.data(),
                       let jobPostingId = interviewData["jobPostingId"] as? String {
                        let jobDoc = try? await db.collection("jobPostings").document(jobPostingId).getDocument()
                        jobTitle = jobDoc?.data()?["title"] as? String
                    }
                }
                
                let result = InterviewResult(
                    id: doc.documentID,
                    jobTitle: jobTitle ?? "İş Pozisyonu",
                    averageScore: averageScore,
                    technicalScore: technicalScore,
                    communicationScore: communicationScore,
                    problemSolvingScore: problemSolvingScore,
                    teamworkScore: teamworkScore,
                    overallScore: overallScore,
                    notes: notes,
                    isHired: isHired,
                    evaluatedAt: evaluatedAt
                )
                
                loadedResults.append(result)
            }
            
            results = loadedResults.sorted { $0.evaluatedAt > $1.evaluatedAt }
            isLoading = false
            
        } catch {
            print("Error loading results: \(error)")
            isLoading = false
        }
    }
}

struct InterviewResult: Identifiable {
    let id: String
    let jobTitle: String
    let averageScore: Double
    let technicalScore: Int
    let communicationScore: Int
    let problemSolvingScore: Int
    let teamworkScore: Int
    let overallScore: Int
    let notes: String?
    let isHired: Bool?
    let evaluatedAt: Date
}

struct InterviewResultCard: View {
    let result: InterviewResult
    @State private var showDetail = false
    
    var statusInfo: (text: String, color: Color, icon: String) {
        if let isHired = result.isHired {
            if isHired {
                return ("İşe Alındınız!", .green, "checkmark.seal.fill")
            } else {
                return ("Kabul Edilmedi", .red, "xmark.seal.fill")
            }
        } else {
            return ("Değerlendiriliyor", .orange, "clock.fill")
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(result.jobTitle)
                        .font(.subheadline.weight(.semibold))
                    
                    Text(result.evaluatedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text(String(format: "%.1f", result.averageScore))
                        .font(.title2.weight(.bold))
                        .foregroundStyle(scoreColor)
                    Text("/10")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            Divider()
            
            HStack(spacing: 4) {
                Image(systemName: statusInfo.icon)
                Text(statusInfo.text)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(statusInfo.color)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(statusInfo.color.opacity(0.1))
            .clipShape(Capsule())
            
            if result.isHired == true {
                HStack(spacing: 6) {
                    Image(systemName: "party.popper.fill")
                    Text("Tebrikler!")
                }
                .font(.caption)
                .foregroundStyle(.green)
            }
            
            Button {
                showDetail = true
            } label: {
                Text("Detayları Gör")
                    .font(.caption.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(.blue.opacity(0.1))
                    .foregroundStyle(.blue)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .frame(width: 220)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        .sheet(isPresented: $showDetail) {
            InterviewResultDetailView(result: result)
        }
    }
    
    var scoreColor: Color {
        if result.averageScore >= 8 { return .green }
        else if result.averageScore >= 6 { return .blue }
        else if result.averageScore >= 4 { return .orange }
        else { return .red }
    }
}

struct InterviewResultDetailView: View {
    let result: InterviewResult
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    statusHeader
                    scoreCard
                    
                    if let notes = result.notes, !notes.isEmpty {
                        notesCard(notes)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Mülakat Sonucu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
    
    private var statusHeader: some View {
        VStack(spacing: 16) {
            if result.isHired == true {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.green)
                
                Text("Tebrikler!")
                    .font(.title.weight(.bold))
                
                Text("Bu pozisyon için işe alındınız!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
            } else if result.isHired == false {
                Image(systemName: "xmark.seal.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.red)
                
                Text("Sonuç: Kabul Edilmedi")
                    .font(.title2.weight(.bold))
                
                Text("Bu pozisyon için başka bir aday seçildi.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
            } else {
                Image(systemName: "clock.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.orange)
                
                Text("Değerlendirme Devam Ediyor")
                    .font(.title2.weight(.bold))
                
                Text("Sonuçlar açıklandığında bildirim alacaksınız.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
    
    private var scoreCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Puanlarınız")
                    .font(.headline)
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("Ortalama")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.1f", result.averageScore))
                        .font(.title.weight(.bold))
                        .foregroundStyle(.blue)
                }
            }
            
            Divider()
            
            scoreRow("Teknik Bilgi", score: result.technicalScore, icon: "brain.head.profile")
            scoreRow("İletişim", score: result.communicationScore, icon: "bubble.left.and.bubble.right")
            scoreRow("Problem Çözme", score: result.problemSolvingScore, icon: "puzzlepiece")
            scoreRow("Takım Çalışması", score: result.teamworkScore, icon: "person.3")
            scoreRow("Genel İzlenim", score: result.overallScore, icon: "star")
        }
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private func scoreRow(_ title: String, score: Int, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 24)
            
            Text(title)
                .font(.subheadline)
            
            Spacer()
            
            Text("\(score)/10")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(scoreColor(score))
        }
    }
    
    private func scoreColor(_ score: Int) -> Color {
        if score >= 8 { return .green }
        else if score >= 6 { return .blue }
        else if score >= 4 { return .orange }
        else { return .red }
    }
    
    private func notesCard(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "note.text")
                    .foregroundStyle(.purple)
                Text("Değerlendirme Notları")
                    .font(.headline)
            }
            
            Divider()
            
            Text(notes)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    InterviewResultsView(authVM: AuthViewModel())
}
