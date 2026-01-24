import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct AdminInterviewsView: View {
    @StateObject private var interviewService = InterviewService()
    @ObservedObject var authVM: AuthViewModel
    
    @State private var selectedInterview: Interview?
    
    var body: some View {
        Group {
            if interviewService.isLoading {
                ProgressView()
            } else if interviewService.interviews.isEmpty {
                emptyState
            } else {
                interviewList
            }
        }
        .task {
            guard let uid = authVM.userSession?.uid else { return }
            await interviewService.fetchEmployerInterviews(employerId: uid)
        }
        .sheet(item: $selectedInterview) { interview in
            CandidateEvaluationView(
                interview: interview,
                interviewService: interviewService
            ) {
                Task {
                    guard let uid = authVM.userSession?.uid else { return }
                    await interviewService.fetchEmployerInterviews(employerId: uid)
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("Planlanan mülakat yok")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }
    
    private var interviewList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(interviewService.interviews) { interview in
                    AdminInterviewRow(
                        interview: interview,
                        onEvaluate: {
                            selectedInterview = interview
                        }
                    )
                }
            }
            .padding(16)
        }
    }
}

struct AdminInterviewRow: View {
    let interview: Interview
    let onEvaluate: () -> Void
    
    var statusColor: Color {
        switch interview.status {
        case .scheduled: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(interview.candidateName)
                        .font(.headline)
                    Label(interview.scheduledAt.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(interview.status.rawValue)
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.1))
                    .foregroundStyle(statusColor)
                    .clipShape(Capsule())
            }
            
            if let notes = interview.notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            if interview.status == .scheduled {
                Button {
                    onEvaluate()
                } label: {
                    Label("Değerlendir", systemImage: "star")
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.orange)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.03), radius: 3, y: 1)
    }
}

struct CandidateEvaluationView: View {
    let interview: Interview
    @ObservedObject var interviewService: InterviewService
    let onEvaluated: () -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var questions: [InterviewQuestion] = []
    @State private var technicalScore = 5
    @State private var communicationScore = 5
    @State private var problemSolvingScore = 5
    @State private var teamworkScore = 5
    @State private var overallScore = 5
    @State private var notes = ""
    @State private var caseStudyImage: UIImage?
    @State private var showImagePicker = false
    @State private var currentPage = 0
    @State private var candidateProfileImageURL: String?
    @State private var candidateName: String = ""
    @State private var jobDepartment: Department = .mobile
    
    var body: some View {
        NavigationStack {
            TabView(selection: $currentPage) {
                questionsPage
                    .tag(0)
                
                scoringPage
                    .tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .navigationTitle("Detaylı Değerlendirme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if currentPage == 1 {
                        Button("Kaydet") {
                            saveEvaluation()
                        }
                        .disabled(interviewService.isLoading)
                    }
                }
            }
            .onAppear {
                loadQuestions()
                fetchCandidateProfile()
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $caseStudyImage)
            }
        }
    }
    
    private var questionsPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerCard
                
                ForEach($questions) { $question in
                    questionCard(question: $question)
                }
                
                caseStudySection
                
                Button {
                    withAnimation {
                        currentPage = 1
                    }
                } label: {
                    HStack {
                        Text("Puanlamaya Geç")
                        Image(systemName: "chevron.right")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                Spacer(minLength: 50)
            }
            .padding(16)
        }
    }
    
    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if let imageURL = candidateProfileImageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Image(systemName: "person.circle.fill")
                            .font(.title)
                            .foregroundStyle(.blue)
                    }
                    .frame(width: 50, height: 50)
                    .clipShape(Circle())
                } else {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(.blue)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(candidateName.isEmpty ? interview.candidateName : candidateName)
                        .font(.headline)
                    Text("Mülakat Soruları")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Text("Aşağıdaki soruları adaya sorun ve cevaplarını kaydedin.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [.blue.opacity(0.1), .cyan.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private func questionCard(question: Binding<InterviewQuestion>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(question.wrappedValue.category)
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.orange.opacity(0.1))
                    .foregroundStyle(.orange)
                    .clipShape(Capsule())
                
                Spacer()
            }
            
            Text(question.wrappedValue.text)
                .font(.subheadline.weight(.medium))
            
            TextEditor(text: question.answer)
                .frame(minHeight: 80)
                .padding(8)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color(.systemGray4), lineWidth: 1)
                )
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
    }
    
    private var caseStudySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "photo.fill")
                    .foregroundStyle(.purple)
                Text("Case Study / Çalışma Fotoğrafı")
                    .font(.headline)
            }
            
            if let image = caseStudyImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                
                Button("Fotoğrafı Değiştir") {
                    showImagePicker = true
                }
                .font(.caption)
            } else {
                Button {
                    showImagePicker = true
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: "camera.fill")
                            .font(.title2)
                        Text("Fotoğraf Ekle")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
                    .background(Color(.systemGray6))
                    .foregroundStyle(.secondary)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
    }
    
    private var scoringPage: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: "person.circle.fill")
                        .foregroundStyle(.blue)
                    Text(interview.candidateName)
                        .font(.headline)
                }
            }
            
            Section("Puanlama (1-10)") {
                scoreRow("Teknik Bilgi", score: $technicalScore, icon: "brain.head.profile")
                scoreRow("İletişim", score: $communicationScore, icon: "bubble.left.and.bubble.right")
                scoreRow("Problem Çözme", score: $problemSolvingScore, icon: "puzzlepiece")
                scoreRow("Takım Çalışması", score: $teamworkScore, icon: "person.3")
                scoreRow("Genel İzlenim", score: $overallScore, icon: "star")
            }
            
            Section("Ortalama") {
                HStack {
                    Image(systemName: "chart.bar.fill")
                        .foregroundStyle(.blue)
                    Text("Ortalama Puan")
                    Spacer()
                    Text(String(format: "%.1f", averageScore))
                        .font(.title2.weight(.bold))
                        .foregroundStyle(scoreColor)
                }
            }
            
            Section("Genel Notlar") {
                TextEditor(text: $notes)
                    .frame(minHeight: 80)
            }
            
            Section {
                answeredQuestionsInfo
            }
        }
    }
    
    private var answeredQuestionsInfo: some View {
        let answered = questions.filter { !$0.answer.isEmpty }.count
        return HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text("\(answered)/\(questions.count) soru cevaplandı")
                .font(.subheadline)
            Spacer()
            if caseStudyImage != nil {
                Label("Fotoğraf eklendi", systemImage: "photo.fill")
                    .font(.caption)
                    .foregroundStyle(.purple)
            }
        }
    }
    
    private var averageScore: Double {
        Double(technicalScore + communicationScore + problemSolvingScore + teamworkScore + overallScore) / 5.0
    }
    
    private var scoreColor: Color {
        if averageScore >= 8 { return .green }
        else if averageScore >= 6 { return .blue }
        else if averageScore >= 4 { return .orange }
        else { return .red }
    }
    
    private func scoreRow(_ title: String, score: Binding<Int>, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
            Text(title)
            Spacer()
            Stepper("\(score.wrappedValue)", value: score, in: 1...10)
                .fixedSize()
        }
    }
    
    private func loadQuestions() {
        Task {
            let db = Firestore.firestore()
            do {
                let doc = try await db.collection("jobPostings").document(interview.jobPostingId).getDocument()
                if let data = doc.data(), let deptRaw = data["department"] as? String,
                   let dept = Department(rawValue: deptRaw) {
                    jobDepartment = dept
                    questions = InterviewQuestions.getQuestions(for: dept)
                } else {
                    questions = InterviewQuestions.getQuestions(for: .mobile)
                }
            } catch {
                questions = InterviewQuestions.getQuestions(for: .mobile)
            }
        }
    }
    
    private func fetchCandidateProfile() {
        Task {
            let db = Firestore.firestore()
            do {
                let doc = try await db.collection("users").document(interview.candidateId).getDocument()
                if let data = doc.data() {
                    if let imageURL = data["profileImageURL"] as? String {
                        candidateProfileImageURL = imageURL
                    }
                    if let name = data["fullName"] as? String {
                        candidateName = name
                    }
                }
            } catch {
                print("Error fetching candidate profile: \(error)")
            }
        }
    }
    
    private func saveEvaluation() {
        guard let interviewId = interview.id else { return }
        
        let answersJson = questions.map { q in
            ["question": q.text, "category": q.category, "answer": q.answer]
        }
        
        var combinedNotes = notes
        if !answersJson.isEmpty {
            combinedNotes += "\n\n--- MÜLAKAT SORULARI ---\n"
            for q in questions where !q.answer.isEmpty {
                combinedNotes += "\n[\(q.category)] \(q.text)\nCevap: \(q.answer)\n"
            }
        }
        
        Task {
            let success = await interviewService.saveEvaluation(
                interviewId: interviewId,
                jobPostingId: interview.jobPostingId,
                candidateId: interview.candidateId,
                candidateName: interview.candidateName,
                technicalScore: technicalScore,
                communicationScore: communicationScore,
                problemSolvingScore: problemSolvingScore,
                teamworkScore: teamworkScore,
                overallScore: overallScore,
                notes: combinedNotes.isEmpty ? nil : combinedNotes
            )
            
            if success {
                onEvaluated()
                dismiss()
            }
        }
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.image = image
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        AdminInterviewsView(authVM: AuthViewModel())
    }
}
