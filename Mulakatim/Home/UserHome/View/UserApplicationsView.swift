import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct UserApplicationsView: View {
    @StateObject private var appService = ApplicationService()
    @ObservedObject var authVM: AuthViewModel
    @State private var jobTitles: [String: String] = [:]
    
    var body: some View {
        Group {
            if appService.isLoading {
                ProgressView()
            } else if appService.applications.isEmpty {
                emptyState
            } else {
                applicationList
            }
        }
        .task {
            await loadData()
        }
    }
    
    private func loadData() async {
        guard let uid = authVM.userSession?.uid else { return }
        await appService.fetchCandidateApplications(candidateId: uid)
        
        let db = Firestore.firestore()
        for app in appService.applications {
            if jobTitles[app.jobPostingId] == nil {
                if let doc = try? await db.collection("jobPostings").document(app.jobPostingId).getDocument(),
                   let job = try? doc.data(as: JobPosting.self) {
                    jobTitles[app.jobPostingId] = job.title
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("Henüz başvuru yapmadınız")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("İş Ara sekmesinden ilanlara başvurun")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
    
    private var applicationList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(appService.applications) { app in
                    ApplicationRow(
                        application: app,
                        jobTitle: jobTitles[app.jobPostingId]
                    )
                }
            }
            .padding(16)
        }
    }
}

struct ApplicationRow: View {
    let application: Application
    var jobTitle: String?
    
    var statusColor: Color {
        switch application.status {
        case .pending: return .orange
        case .reviewed: return .blue
        case .interviewScheduled: return .green
        case .rejected: return .red
        case .accepted: return .green
        }
    }
    
    var statusIcon: String {
        switch application.status {
        case .pending: return "clock.fill"
        case .reviewed: return "eye.fill"
        case .interviewScheduled: return "calendar.badge.checkmark"
        case .rejected: return "xmark.circle.fill"
        case .accepted: return "checkmark.circle.fill"
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(jobTitle ?? "İş İlanı")
                        .font(.headline)
                    
                    Label(application.appliedAt.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: statusIcon)
                        .font(.caption)
                    Text(application.status.rawValue)
                        .font(.caption.weight(.medium))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(statusColor.opacity(0.1))
                .foregroundStyle(statusColor)
                .clipShape(Capsule())
            }
            
            if application.status == .interviewScheduled {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.blue)
                    Text("Mülakat planlandı! Mülakatlarım sekmesini kontrol edin.")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.blue.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            if application.status == .accepted {
                HStack(spacing: 6) {
                    Image(systemName: "party.popper.fill")
                        .foregroundStyle(.green)
                    Text("Tebrikler! Başvurunuz kabul edildi.")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.green.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}

struct UserInterviewsView: View {
    @StateObject private var interviewService = InterviewService()
    @StateObject private var jobService = JobPostingService()
    @ObservedObject var authVM: AuthViewModel
    @State private var jobTitles: [String: String] = [:]
    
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
            await loadData()
        }
    }
    
    private func loadData() async {
        guard let uid = authVM.userSession?.uid else { return }
        await interviewService.fetchCandidateInterviews(candidateId: uid)
        
        let db = Firestore.firestore()
        for interview in interviewService.interviews {
            if jobTitles[interview.jobPostingId] == nil {
                if let doc = try? await db.collection("jobPostings").document(interview.jobPostingId).getDocument(),
                   let job = try? doc.data(as: JobPosting.self) {
                    jobTitles[interview.jobPostingId] = job.title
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
                    InterviewRow(
                        interview: interview,
                        jobTitle: jobTitles[interview.jobPostingId]
                    )
                }
            }
            .padding(16)
        }
    }
}

struct InterviewRow: View {
    let interview: Interview
    var jobTitle: String?
    
    var statusColor: Color {
        switch interview.status {
        case .scheduled: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(jobTitle ?? "Mülakat")
                        .font(.headline)
                    
                    Label(interview.scheduledAt.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Text(interview.status.rawValue)
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(0.1))
                    .foregroundStyle(statusColor)
                    .clipShape(Capsule())
            }
            
            if let notes = interview.notes, !notes.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notlar")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            if interview.status == .scheduled {
                HStack(spacing: 6) {
                    Image(systemName: "clock.fill")
                        .foregroundStyle(.blue)
                    Text("Yaklaşan mülakat - Hazır olun!")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.blue)
                }
            }
        }
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}

#Preview {
    NavigationStack {
        UserApplicationsView(authVM: AuthViewModel())
    }
}
