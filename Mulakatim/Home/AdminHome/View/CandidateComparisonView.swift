import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct CandidateComparisonView: View {
    @ObservedObject var authVM: AuthViewModel
    @StateObject private var interviewService = InterviewService()
    @State private var candidateProfiles: [String: User] = [:]
    
    var body: some View {
        NavigationStack {
            Group {
                if interviewService.isLoading {
                    ProgressView()
                } else if interviewService.evaluations.isEmpty {
                    emptyState
                } else {
                    comparisonList
                }
            }
            .navigationTitle("Aday Karşılaştırma")
            .task {
                await loadData()
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.doc.horizontal")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("Değerlendirilmiş aday yok")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Mülakatları tamamlayıp adayları puanlayın")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
    
    private var comparisonList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                summaryCard
                
                ForEach(interviewService.evaluations.sorted { $0.averageScore > $1.averageScore }) { eval in
                    CandidateScoreCard(
                        evaluation: eval,
                        profile: candidateProfiles[eval.candidateId]
                    )
                }
            }
            .padding(16)
        }
    }
    
    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Değerlendirme Özeti")
                .font(.headline)
            
            HStack(spacing: 20) {
                summaryItem(
                    icon: "person.3.fill",
                    value: "\(interviewService.evaluations.count)",
                    label: "Aday"
                )
                
                summaryItem(
                    icon: "star.fill",
                    value: String(format: "%.1f", topAverageScore),
                    label: "En Yüksek"
                )
                
                summaryItem(
                    icon: "chart.line.uptrend.xyaxis",
                    value: String(format: "%.1f", overallAverage),
                    label: "Ortalama"
                )
            }
        }
        .padding(16)
        .background(.blue.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private func summaryItem(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
            Text(value)
                .font(.title3.weight(.bold))
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var topAverageScore: Double {
        interviewService.evaluations.map { $0.averageScore }.max() ?? 0
    }
    
    private var overallAverage: Double {
        guard !interviewService.evaluations.isEmpty else { return 0 }
        let total = interviewService.evaluations.reduce(0.0) { $0 + $1.averageScore }
        return total / Double(interviewService.evaluations.count)
    }
    
    private func loadData() async {
        guard let uid = authVM.userSession?.uid else { return }
        await interviewService.fetchAllEvaluations(employerId: uid)
        
        for eval in interviewService.evaluations {
            if candidateProfiles[eval.candidateId] == nil {
                await fetchCandidateProfile(candidateId: eval.candidateId)
            }
        }
    }
    
    private func fetchCandidateProfile(candidateId: String) async {
        let db = Firestore.firestore()
        do {
            let doc = try await db.collection("users").document(candidateId).getDocument()
            if let user = try? doc.data(as: User.self) {
                candidateProfiles[candidateId] = user
            }
        } catch {}
    }
}

struct CandidateScoreCard: View {
    let evaluation: CandidateEvaluation
    let profile: User?
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection
            
            if isExpanded {
                Divider()
                    .padding(.vertical, 12)
                
                detailSection
                
                if let profile = profile {
                    Divider()
                        .padding(.vertical, 12)
                    profileSection(profile)
                }
                
                if let notes = evaluation.notes, !notes.isEmpty {
                    Divider()
                        .padding(.vertical, 12)
                    notesSection(notes)
                }
            }
        }
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        .onTapGesture {
            withAnimation(.spring(response: 0.3)) {
                isExpanded.toggle()
            }
        }
    }
    
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(profile?.fullName ?? evaluation.candidateName)
                    .font(.headline)
                Text("Değerlendirme: \(evaluation.evaluatedAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                    Text(String(format: "%.1f", evaluation.averageScore))
                        .font(.title3.weight(.bold))
                }
                
                scoreRankBadge
            }
        }
    }
    
    private var scoreRankBadge: some View {
        let score = evaluation.averageScore
        let (color, text): (Color, String) = {
            if score >= 8 { return (.green, "Mükemmel") }
            else if score >= 6 { return (.blue, "İyi") }
            else if score >= 4 { return (.orange, "Orta") }
            else { return (.red, "Düşük") }
        }()
        
        return Text(text)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
    
    private var detailSection: some View {
        VStack(spacing: 10) {
            scoreBar("Teknik Bilgi", score: evaluation.technicalScore)
            scoreBar("İletişim", score: evaluation.communicationScore)
            scoreBar("Problem Çözme", score: evaluation.problemSolvingScore)
            scoreBar("Takım Çalışması", score: evaluation.teamworkScore)
            scoreBar("Genel İzlenim", score: evaluation.overallScore)
        }
    }
    
    private func scoreBar(_ title: String, score: Int) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .frame(width: 100, alignment: .leading)
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(scoreColor(score))
                        .frame(width: geo.size.width * CGFloat(score) / 10, height: 8)
                }
            }
            .frame(height: 8)
            
            Text("\(score)")
                .font(.caption.weight(.bold))
                .frame(width: 20)
        }
    }
    
    private func scoreColor(_ score: Int) -> Color {
        if score >= 8 { return .green }
        else if score >= 6 { return .blue }
        else if score >= 4 { return .orange }
        else { return .red }
    }
    
    private func profileSection(_ profile: User) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Aday Profili")
                .font(.subheadline.weight(.semibold))
            
            if let dept = profile.department {
                profileRow("Departman", value: dept.rawValue)
            }
            
            if let title = profile.title, !title.isEmpty {
                profileRow("Pozisyon", value: title)
            }
            
            if let exp = profile.experienceYears {
                profileRow("Tecrübe", value: "\(exp) yıl")
            }
            
            if let langs = profile.languages, !langs.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Diller")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    FlowLayout(spacing: 6) {
                        ForEach(langs, id: \.self) { lang in
                            Text(lang)
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.blue.opacity(0.1))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                        }
                    }
                }
            }
            
            if let experiences = profile.workExperiences, !experiences.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("İş Tecrübesi")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    ForEach(experiences.prefix(2)) { exp in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(.blue)
                                .frame(width: 6, height: 6)
                                .padding(.top, 5)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exp.position)
                                    .font(.caption.weight(.medium))
                                Text("\(exp.companyName) • \(exp.duration)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }
    
    private func profileRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.medium))
        }
    }
    
    private func notesSection(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Değerlendirme Notları", systemImage: "note.text")
                .font(.subheadline.weight(.semibold))
            
            Text(notes)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    CandidateComparisonView(authVM: AuthViewModel())
}
