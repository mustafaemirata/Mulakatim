import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct InterviewHistoryView: View {
    @ObservedObject var authVM: AuthViewModel
    @State private var interviewHistory: [InterviewHistoryItem] = []
    @State private var isLoading = true
    @State private var selectedInterview: InterviewHistoryItem?
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                } else if interviewHistory.isEmpty {
                    emptyState
                } else {
                    historyList
                }
            }
            .navigationTitle("Mülakat Geçmişi")
            .task {
                await loadHistory()
            }
            .sheet(item: $selectedInterview) { interview in
                InterviewDetailSheet(interview: interview)
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("Mülakat geçmişi yok")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Katıldığınız mülakatlar burada görünecek")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
    
    private var historyList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(interviewHistory) { interview in
                    InterviewHistoryCard(interview: interview) {
                        selectedInterview = interview
                    }
                }
            }
            .padding(16)
        }
    }
    
    private func loadHistory() async {
        guard let uid = authVM.userSession?.uid else { return }
        
        let db = Firestore.firestore()
        do {
            let doc = try await db.collection("users").document(uid).getDocument()
            if let data = doc.data(), let history = data["interviewHistory"] as? [[String: Any]] {
                interviewHistory = history.compactMap { dict -> InterviewHistoryItem? in
                    guard let id = dict["id"] as? String,
                          let jobTitle = dict["jobTitle"] as? String,
                          let companyName = dict["companyName"] as? String,
                          let timestamp = dict["interviewDate"] as? Timestamp,
                          let statusRaw = dict["status"] as? String else { return nil }
                    
                    let status = InterviewHistoryStatus(rawValue: statusRaw) ?? .completed
                    let score = dict["score"] as? Double
                    let notes = dict["notes"] as? String
                    
                    var questions: [InterviewQuestionAnswer]?
                    if let questionsData = dict["questions"] as? [[String: Any]] {
                        questions = questionsData.compactMap { qDict -> InterviewQuestionAnswer? in
                            guard let qId = qDict["id"] as? String,
                                  let category = qDict["category"] as? String,
                                  let question = qDict["question"] as? String,
                                  let answer = qDict["answer"] as? String else { return nil }
                            return InterviewQuestionAnswer(id: qId, category: category, question: question, answer: answer)
                        }
                    }
                    
                    return InterviewHistoryItem(
                        id: id,
                        jobTitle: jobTitle,
                        companyName: companyName,
                        interviewDate: timestamp.dateValue(),
                        status: status,
                        score: score,
                        questions: questions,
                        notes: notes
                    )
                }
            }
        } catch {
            print("Error loading interview history: \(error)")
        }
        isLoading = false
    }
}

struct InterviewHistoryCard: View {
    let interview: InterviewHistoryItem
    let onTap: () -> Void
    
    var statusColor: Color {
        switch interview.status {
        case .hired: return .green
        case .rejected: return .red
        case .completed: return .blue
        case .pending: return .orange
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(interview.jobTitle)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(interview.companyName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    if let score = interview.score {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(String(format: "%.1f", score))
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.blue)
                            Text("/10")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                HStack {
                    Label(interview.interviewDate.formatted(date: .abbreviated, time: .omitted), systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    Text(interview.status.rawValue)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(statusColor.opacity(0.1))
                        .foregroundStyle(statusColor)
                        .clipShape(Capsule())
                }
                
                if let questions = interview.questions, !questions.isEmpty {
                    HStack {
                        Image(systemName: "questionmark.circle")
                            .foregroundStyle(.purple)
                        Text("\(questions.count) soru cevaplanmış")
                            .font(.caption)
                            .foregroundStyle(.purple)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(16)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct InterviewDetailSheet: View {
    let interview: InterviewHistoryItem
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    
                    if let questions = interview.questions, !questions.isEmpty {
                        questionsSection(questions)
                    }
                    
                    if let notes = interview.notes, !notes.isEmpty {
                        notesSection(notes)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Mülakat Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
        }
    }
    
    private var headerCard: some View {
        VStack(spacing: 12) {
            Text(interview.jobTitle)
                .font(.title2.weight(.bold))
            
            Text(interview.companyName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            if let score = interview.score {
                HStack {
                    Text("Puan:")
                        .foregroundStyle(.secondary)
                    Text(String(format: "%.1f/10", score))
                        .font(.headline)
                        .foregroundStyle(.blue)
                }
            }
            
            Text(interview.status.rawValue)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(statusColor.opacity(0.1))
                .foregroundStyle(statusColor)
                .clipShape(Capsule())
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private var statusColor: Color {
        switch interview.status {
        case .hired: return .green
        case .rejected: return .red
        case .completed: return .blue
        case .pending: return .orange
        }
    }
    
    private func questionsSection(_ questions: [InterviewQuestionAnswer]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sorular ve Cevaplar")
                .font(.headline)
            
            ForEach(questions) { qa in
                VStack(alignment: .leading, spacing: 8) {
                    if !qa.category.isEmpty {
                        Text(qa.category)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(.orange.opacity(0.1))
                            .foregroundStyle(.orange)
                            .clipShape(Capsule())
                    }
                    
                    Text(qa.question)
                        .font(.subheadline.weight(.medium))
                    
                    Text(qa.answer)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .padding(12)
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private func notesSection(_ notes: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Değerlendirme Notları", systemImage: "note.text")
                .font(.headline)
            
            Text(notes)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    InterviewHistoryView(authVM: AuthViewModel())
}
