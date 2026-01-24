import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct AIReportView: View {
    @ObservedObject var authVM: AuthViewModel
    @StateObject private var geminiService = GeminiService()
    @StateObject private var interviewService = InterviewService()
    @StateObject private var jobService = JobPostingService()
    @StateObject private var appService = ApplicationService()
    @State private var candidateProfiles: [String: User] = [:]
    @State private var candidateCVURLs: [String: String] = [:]
    @State private var isDataLoaded = false
    @State private var selectedJobPosting: JobPosting?
    @State private var jobEvaluations: [CandidateEvaluation] = []
    @State private var selectedCandidateId: String?
    @State private var showHireConfirmation = false
    @State private var selectedEvalForPreview: CandidateEvaluation?
    @State private var selectedCandidateForProfile: User?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    
                    if !isDataLoaded || jobService.isLoading {
                        loadingState
                    } else if jobService.jobPostings.isEmpty {
                        emptyJobsState
                    } else {
                        jobPostingsList
                        
                        if selectedJobPosting != nil {
                            if jobEvaluations.isEmpty {
                                emptyEvaluationsState
                            } else {
                                candidateSummary
                                
                                if geminiService.isLoading {
                                    generatingState
                                } else if let report = geminiService.generatedReport {
                                    reportContent(report)
                                    candidateSelectionSection
                                } else {
                                    generateButton
                                }
                                
                                if let error = geminiService.errorMessage {
                                    errorCard(error)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("AI Rapor")
            .task {
                await loadData()
            }
            .alert("İşe Alım Onayı", isPresented: $showHireConfirmation) {
                Button("İptal", role: .cancel) {}
                Button("Onayla") {
                    completeHiring()
                }
            } message: {
                if let id = selectedCandidateId,
                   let eval = jobEvaluations.first(where: { $0.candidateId == id }) {
                    Text("\(candidateProfiles[eval.candidateId]?.fullName ?? eval.candidateName) işe alınsın mı?")
                }
            }
            .sheet(item: $selectedEvalForPreview) { eval in
                CandidateAnswersPreview(
                    evaluation: eval,
                    candidateName: candidateProfiles[eval.candidateId]?.fullName ?? eval.candidateName
                )
            }
            .sheet(item: $selectedCandidateForProfile) { user in
                CandidateProfileSheet(candidate: user)
            }
        }
    }
    
    private var headerCard: some View {
        HStack {
            Image(systemName: "sparkles")
                .font(.title)
                .foregroundStyle(.purple)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("AI Analiz")
                    .font(.headline)
                Text("İş ilanına göre adayları karşılaştırın")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            if geminiService.generatedReport != nil {
                Button {
                    geminiService.generatedReport = nil
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.title3)
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private var loadingState: some View {
        ProgressView()
            .padding(40)
    }
    
    private var emptyJobsState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("Henüz iş ilanı yok")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
    }
    
    private var emptyEvaluationsState: some View {
        VStack(spacing: 12) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("Bu ilan için değerlendirilmiş aday yok")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var jobPostingsList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("İş İlanları")
                .font(.subheadline.weight(.semibold))
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(jobService.jobPostings) { job in
                        Button {
                            selectJobPosting(job)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(job.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(selectedJobPosting?.id == job.id ? .white : .primary)
                                Text(job.department.rawValue)
                                    .font(.caption2)
                                    .foregroundStyle(selectedJobPosting?.id == job.id ? .white.opacity(0.8) : .secondary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(selectedJobPosting?.id == job.id ? .blue : Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var candidateSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Adaylar")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("Profil için dokunun")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            ForEach(jobEvaluations) { eval in
                HStack {
                    // Profile button
                    Button {
                        if let profile = candidateProfiles[eval.candidateId] {
                            selectedCandidateForProfile = profile
                        }
                    } label: {
                        if let profile = candidateProfiles[eval.candidateId],
                           let imageURL = profile.profileImageURL,
                           let url = URL(string: imageURL) {
                            AsyncImage(url: url) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Circle().fill(.gray.opacity(0.3))
                            }
                            .frame(width: 40, height: 40)
                            .clipShape(Circle())
                        } else {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.blue)
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(candidateProfiles[eval.candidateId]?.fullName ?? eval.candidateName)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        
                        if let profile = candidateProfiles[eval.candidateId] {
                            Text(profile.title ?? profile.department?.rawValue ?? "")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    // Answers preview button
                    Button {
                        selectedEvalForPreview = eval
                    } label: {
                        Image(systemName: "doc.text")
                            .font(.caption)
                            .foregroundStyle(.purple)
                    }
                    
                    Text(String(format: "%.1f", eval.averageScore))
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(scoreColor(eval.averageScore).opacity(0.1))
                        .foregroundStyle(scoreColor(eval.averageScore))
                        .clipShape(Capsule())
                }
                .padding(12)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var generatingState: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Analiz ediliyor...")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(30)
        .frame(maxWidth: .infinity)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private var generateButton: some View {
        VStack(spacing: 12) {
            // Quick stats before generating
            if !jobEvaluations.isEmpty {
                quickStatsCard
            }
            
            Button {
                generateReport()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text("Analiz Oluştur")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(.blue)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
    
    private var quickStatsCard: some View {
        let sortedEvals = jobEvaluations.sorted { $0.averageScore > $1.averageScore }
        let topCandidate = sortedEvals.first
        let avgScore = jobEvaluations.reduce(0.0) { $0 + $1.averageScore } / Double(jobEvaluations.count)
        
        return VStack(spacing: 12) {
            HStack {
                Image(systemName: "chart.bar.fill")
                    .foregroundStyle(.blue)
                Text("Hızlı Özet")
                    .font(.subheadline.weight(.semibold))
                Spacer()
            }
            
            HStack(spacing: 16) {
                // Candidate count
                VStack(spacing: 4) {
                    Text("\(jobEvaluations.count)")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.blue)
                    Text("Aday")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                
                Divider().frame(height: 40)
                
                // Average score
                VStack(spacing: 4) {
                    Text(String(format: "%.1f", avgScore))
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.orange)
                    Text("Ortalama")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                
                Divider().frame(height: 40)
                
                // Top score
                VStack(spacing: 4) {
                    Text(String(format: "%.1f", topCandidate?.averageScore ?? 0))
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.green)
                    Text("En Yüksek")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            
            // Best candidate recommendation
            if let top = topCandidate {
                HStack {
                    Image(systemName: "star.circle.fill")
                        .foregroundStyle(.yellow)
                    Text("Öne Çıkan:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(candidateProfiles[top.candidateId]?.fullName ?? top.candidateName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(String(format: "%.1f", top.averageScore))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.green)
                }
                .padding(10)
                .background(.green.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func reportContent(_ report: AIAnalysisReport) -> some View {
        VStack(spacing: 12) {
            ForEach(report.sections) { section in
                ReportCard(section: section)
            }
        }
    }
    
    private var candidateSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("İşe Al")
                .font(.subheadline.weight(.semibold))
            
            ForEach(jobEvaluations) { eval in
                Button {
                    if selectedCandidateId == eval.candidateId {
                        selectedCandidateId = nil
                    } else {
                        selectedCandidateId = eval.candidateId
                    }
                } label: {
                    HStack {
                        Text(candidateProfiles[eval.candidateId]?.fullName ?? eval.candidateName)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        
                        Spacer()
                        
                        if selectedCandidateId == eval.candidateId {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        } else {
                            Image(systemName: "circle")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(12)
                    .background(selectedCandidateId == eval.candidateId ? .green.opacity(0.1) : Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
            
            Button {
                if selectedCandidateId != nil {
                    showHireConfirmation = true
                }
            } label: {
                Text("Tamamla")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(selectedCandidateId != nil ? .green : .gray)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(selectedCandidateId == nil)
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func errorCard(_ error: String) -> some View {
        Text(error)
            .font(.caption)
            .foregroundStyle(.red)
            .padding(12)
            .frame(maxWidth: .infinity)
            .background(.red.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
    
    private func scoreColor(_ score: Double) -> Color {
        if score >= 8 { return .green }
        else if score >= 6 { return .blue }
        else if score >= 4 { return .orange }
        else { return .red }
    }
    
    private func loadData() async {
        guard let uid = authVM.userSession?.uid else { return }
        await jobService.fetchEmployerJobPostings(employerId: uid)
        isDataLoaded = true
    }
    
    private func selectJobPosting(_ job: JobPosting) {
        selectedJobPosting = job
        geminiService.generatedReport = nil
        selectedCandidateId = nil
        candidateCVURLs = [:]
        
        Task {
            guard let jobId = job.id else { return }
            jobEvaluations = await interviewService.fetchEvaluationsByJobPosting(jobPostingId: jobId)
            
            await appService.fetchJobApplications(jobPostingId: jobId)
            for app in appService.applications {
                if let cvURL = app.cvURL {
                    candidateCVURLs[app.candidateId] = cvURL
                }
            }
            
            for eval in jobEvaluations {
                if candidateProfiles[eval.candidateId] == nil {
                    await fetchCandidateProfile(candidateId: eval.candidateId)
                }
            }
        }
    }
    
    private func fetchCandidateProfile(candidateId: String) async {
        let db = Firestore.firestore()
        do {
            let doc = try await db.collection("users").document(candidateId).getDocument()
            guard let data = doc.data() else { return }
            
            // First try automatic decoding
            var user = try? doc.data(as: User.self)
            
            // If user is nil, create manually
            if user == nil {
                user = User(
                    id: candidateId,
                    fullName: data["fullName"] as? String,
                    email: data["email"] as? String ?? "",
                    role: Role(rawValue: data["role"] as? String ?? "user") ?? .user,
                    department: Department(rawValue: data["department"] as? String ?? ""),
                    title: data["title"] as? String,
                    bio: data["bio"] as? String,
                    experienceYears: data["experienceYears"] as? Int,
                    profileImageURL: data["profileImageURL"] as? String
                )
            }
            
            // Manually parse references if not already loaded
            if user?.references == nil || user?.references?.isEmpty == true {
                if let refsData = data["references"] as? [[String: Any]] {
                    user?.references = refsData.compactMap { dict -> Reference? in
                        guard let id = dict["id"] as? String,
                              let name = dict["name"] as? String,
                              let title = dict["title"] as? String,
                              let company = dict["company"] as? String,
                              let relationship = dict["relationship"] as? String else { return nil }
                        return Reference(
                            id: id,
                            name: name,
                            title: title,
                            company: company,
                            email: dict["email"] as? String,
                            phone: dict["phone"] as? String,
                            relationship: relationship
                        )
                    }
                }
            }
            
            // Manually parse interview history if not already loaded
            if user?.interviewHistory == nil || user?.interviewHistory?.isEmpty == true {
                if let historyData = data["interviewHistory"] as? [[String: Any]] {
                    user?.interviewHistory = historyData.compactMap { dict -> InterviewHistoryItem? in
                        guard let id = dict["id"] as? String,
                              let jobTitle = dict["jobTitle"] as? String,
                              let companyName = dict["companyName"] as? String,
                              let timestamp = dict["interviewDate"] as? Timestamp,
                              let statusRaw = dict["status"] as? String else { return nil }
                        
                        return InterviewHistoryItem(
                            id: id,
                            jobTitle: jobTitle,
                            companyName: companyName,
                            interviewDate: timestamp.dateValue(),
                            status: InterviewHistoryStatus(rawValue: statusRaw) ?? .completed,
                            score: dict["score"] as? Double,
                            notes: dict["notes"] as? String
                        )
                    }
                }
            }
            
            // Manually parse work experiences if not already loaded
            if user?.workExperiences == nil || user?.workExperiences?.isEmpty == true {
                if let expData = data["workExperiences"] as? [[String: Any]] {
                    user?.workExperiences = expData.compactMap { dict -> WorkExperience? in
                        guard let companyName = dict["companyName"] as? String,
                              let position = dict["position"] as? String else { return nil }
                        return WorkExperience(
                            id: dict["id"] as? String ?? UUID().uuidString,
                            companyName: companyName,
                            position: position,
                            duration: dict["duration"] as? String ?? "",
                            description: dict["description"] as? String ?? ""
                        )
                    }
                }
            }
            
            // Parse languages if not loaded
            if user?.languages == nil {
                user?.languages = data["languages"] as? [String]
            }
            
            if let finalUser = user {
                candidateProfiles[candidateId] = finalUser
            }
        } catch {
            print("Error fetching candidate profile: \(error)")
        }
    }
    
    private func generateReport() {
        guard let job = selectedJobPosting else { return }
        var candidateDataList: [CandidateReportData] = []
        
        for eval in jobEvaluations {
            let profile = candidateProfiles[eval.candidateId]
            
            var workExpSummary = ""
            if let experiences = profile?.workExperiences, !experiences.isEmpty {
                workExpSummary = experiences.prefix(2).map { "\($0.position)" }.joined(separator: ", ")
            }
            
            let data = CandidateReportData(
                name: profile?.fullName ?? eval.candidateName,
                technicalScore: eval.technicalScore,
                communicationScore: eval.communicationScore,
                problemSolvingScore: eval.problemSolvingScore,
                teamworkScore: eval.teamworkScore,
                overallScore: eval.overallScore,
                averageScore: eval.averageScore,
                department: profile?.department?.rawValue ?? job.department.rawValue,
                title: profile?.title,
                experienceYears: profile?.experienceYears,
                languages: profile?.languages,
                workExperienceSummary: workExpSummary,
                evaluationNotes: eval.notes,
                cvURL: candidateCVURLs[eval.candidateId]
            )
            
            candidateDataList.append(data)
        }
        
        Task {
            await geminiService.generateCandidateReport(candidates: candidateDataList)
        }
    }
    
    private func completeHiring() {
        guard let candidateId = selectedCandidateId,
              let job = selectedJobPosting else { return }
        
        Task {
            let db = Firestore.firestore()
            
            var hiredEval: CandidateEvaluation?
            
            if let eval = jobEvaluations.first(where: { $0.candidateId == candidateId }),
               let evalId = eval.id {
                hiredEval = eval
                
                try? await db.collection("evaluations").document(evalId).updateData([
                    "isHired": true,
                    "hiredAt": Timestamp()
                ])
            }
            
            for eval in jobEvaluations where eval.candidateId != candidateId {
                if let evalId = eval.id {
                    try? await db.collection("evaluations").document(evalId).updateData([
                        "isHired": false
                    ])
                }
            }
            
            let appSnapshot = try? await db.collection("applications")
                .whereField("candidateId", isEqualTo: candidateId)
                .whereField("jobPostingId", isEqualTo: job.id ?? "")
                .getDocuments()
            
            if let docs = appSnapshot?.documents {
                for doc in docs {
                    try? await doc.reference.updateData(["status": "Kabul Edildi"])
                }
            }
            
            // Add to candidate's work experience
            let newWorkExp: [String: Any] = [
                "id": UUID().uuidString,
                "companyName": job.companyName,
                "position": job.title,
                "duration": "Yeni Başlangıç",
                "description": "Bu pozisyona Mülakatım uygulaması üzerinden işe alındı."
            ]
            
            try? await db.collection("users").document(candidateId).updateData([
                "workExperiences": FieldValue.arrayUnion([newWorkExp])
            ])
            
            // Add to interview history
            if let eval = hiredEval {
                var questionsData: [[String: Any]] = []
                
                if let notes = eval.notes {
                    let lines = notes.components(separatedBy: "\n")
                    var currentQuestion = ""
                    var currentCategory = ""
                    
                    for line in lines {
                        let trimmed = line.trimmingCharacters(in: .whitespaces)
                        if trimmed.hasPrefix("[") && trimmed.contains("]") {
                            currentCategory = trimmed.replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: "")
                        } else if trimmed.contains("?") && !trimmed.hasPrefix("Cevap") {
                            currentQuestion = trimmed
                        } else if trimmed.hasPrefix("Cevap:") {
                            let answer = trimmed.replacingOccurrences(of: "Cevap:", with: "").trimmingCharacters(in: .whitespaces)
                            if !currentQuestion.isEmpty && !answer.isEmpty {
                                questionsData.append([
                                    "id": UUID().uuidString,
                                    "category": currentCategory,
                                    "question": currentQuestion,
                                    "answer": answer
                                ])
                            }
                        }
                    }
                }
                
                let interviewHistoryItem: [String: Any] = [
                    "id": UUID().uuidString,
                    "jobTitle": job.title,
                    "companyName": job.companyName,
                    "interviewDate": Timestamp(date: eval.evaluatedAt),
                    "status": "İşe Alındı",
                    "score": eval.averageScore,
                    "questions": questionsData,
                    "notes": eval.notes ?? ""
                ]
                
                try? await db.collection("users").document(candidateId).updateData([
                    "interviewHistory": FieldValue.arrayUnion([interviewHistoryItem])
                ])
            }
            
            // Create notification
            let notification: [String: Any] = [
                "userId": candidateId,
                "title": "İşe Alındınız!",
                "message": "Tebrikler! \(job.title) pozisyonu için \(job.companyName) şirketine işe alındınız.",
                "type": "hired",
                "createdAt": Timestamp(),
                "isRead": false
            ]
            try? await db.collection("notifications").addDocument(data: notification)
            
            selectedCandidateId = nil
            selectJobPosting(job)
        }
    }
}

// MARK: - Candidate Profile Sheet

struct CandidateProfileSheet: View {
    let candidate: User
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    profileHeader
                    
                    if let dept = candidate.department {
                        infoRow("Departman", value: dept.rawValue, icon: "building.2")
                    }
                    
                    if let title = candidate.title {
                        infoRow("Pozisyon", value: title, icon: "briefcase")
                    }
                    
                    if let exp = candidate.experienceYears {
                        infoRow("Tecrübe", value: "\(exp) yıl", icon: "clock")
                    }
                    
                    if let bio = candidate.bio, !bio.isEmpty {
                        bioSection(bio)
                    }
                    
                    if let languages = candidate.languages, !languages.isEmpty {
                        languagesSection(languages)
                    }
                    
                    if let experiences = candidate.workExperiences, !experiences.isEmpty {
                        workExperienceSection(experiences)
                    }
                    
                    if let interviews = candidate.interviewHistory, !interviews.isEmpty {
                        interviewHistorySection(interviews)
                    }
                    
                    if let references = candidate.references, !references.isEmpty {
                        referencesSection(references)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Aday Profili")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
    
    private var profileHeader: some View {
        VStack(spacing: 12) {
            if let imageURL = candidate.profileImageURL, let url = URL(string: imageURL) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Circle().fill(.gray.opacity(0.3))
                }
                .frame(width: 80, height: 80)
                .clipShape(Circle())
            } else {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.blue)
            }
            
            Text(candidate.fullName ?? "İsimsiz")
                .font(.title2.weight(.bold))
            
            if let title = candidate.title {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private func infoRow(_ title: String, value: String, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 30)
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func bioSection(_ bio: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Hakkında", systemImage: "text.alignleft")
                .font(.subheadline.weight(.semibold))
            Text(bio)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func languagesSection(_ languages: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Diller", systemImage: "globe")
                .font(.subheadline.weight(.semibold))
            
            FlowLayout(spacing: 6) {
                ForEach(languages, id: \.self) { lang in
                    Text(lang)
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func workExperienceSection(_ experiences: [WorkExperience]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("İş Geçmişi", systemImage: "briefcase.fill")
                .font(.subheadline.weight(.semibold))
            
            ForEach(experiences) { exp in
                VStack(alignment: .leading, spacing: 4) {
                    Text(exp.position)
                        .font(.subheadline.weight(.medium))
                    Text("\(exp.companyName) • \(exp.duration)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !exp.description.isEmpty {
                        Text(exp.description)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func interviewHistorySection(_ history: [InterviewHistoryItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Mülakat Geçmişi", systemImage: "clock.arrow.circlepath")
                .font(.subheadline.weight(.semibold))
            
            ForEach(history) { item in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.jobTitle)
                            .font(.subheadline.weight(.medium))
                        Text(item.companyName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        if let score = item.score {
                            Text(String(format: "%.1f", score))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.blue)
                        }
                        Text(item.status.rawValue)
                            .font(.caption2)
                            .foregroundStyle(item.status == .hired ? .green : .secondary)
                    }
                }
                .padding(10)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func referencesSection(_ references: [Reference]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Referanslar", systemImage: "person.2.wave.2")
                .font(.subheadline.weight(.semibold))
            
            ForEach(references) { ref in
                VStack(alignment: .leading, spacing: 4) {
                    Text(ref.name)
                        .font(.subheadline.weight(.medium))
                    Text("\(ref.title) - \(ref.company)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(ref.relationship)
                        .font(.caption2)
                        .foregroundStyle(.blue)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// MARK: - Candidate Answers Preview

struct CandidateAnswersPreview: View {
    let evaluation: CandidateEvaluation
    let candidateName: String
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 12) {
                        Text(candidateName)
                            .font(.title3.weight(.bold))
                        
                        HStack(spacing: 20) {
                            scoreItem("Teknik", score: evaluation.technicalScore)
                            scoreItem("İletişim", score: evaluation.communicationScore)
                            scoreItem("Problem", score: evaluation.problemSolvingScore)
                            scoreItem("Takım", score: evaluation.teamworkScore)
                        }
                        
                        Text("Ortalama: \(String(format: "%.1f", evaluation.averageScore))")
                            .font(.headline)
                            .foregroundStyle(.blue)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    
                    if let notes = evaluation.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Mülakat Cevapları")
                                .font(.headline)
                            
                            parseAndDisplayAnswers(notes)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Aday Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
    
    private func scoreItem(_ title: String, score: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(score)")
                .font(.title2.weight(.bold))
                .foregroundStyle(scoreColor(score))
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
    
    private func scoreColor(_ score: Int) -> Color {
        if score >= 8 { return .green }
        else if score >= 6 { return .blue }
        else if score >= 4 { return .orange }
        else { return .red }
    }
    
    @ViewBuilder
    private func parseAndDisplayAnswers(_ notes: String) -> some View {
        let lines = notes.components(separatedBy: "\n")
        
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                
                if trimmed.hasPrefix("[") && trimmed.contains("]") {
                    Text(trimmed.replacingOccurrences(of: "[", with: "").replacingOccurrences(of: "]", with: ""))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                        .padding(.top, 8)
                } else if trimmed.hasPrefix("Cevap:") {
                    Text(trimmed.replacingOccurrences(of: "Cevap:", with: "").trimmingCharacters(in: .whitespaces))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.leading, 8)
                } else if !trimmed.isEmpty && !trimmed.contains("MÜLAKAT SORULARI") {
                    Text(trimmed)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct ReportCard: View {
    let section: AIReportSection
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(section.color)
                    .frame(width: 8, height: 8)
                
                Text(section.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(section.color)
            }
            
            Text(section.content)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    AIReportView(authVM: AuthViewModel())
}
