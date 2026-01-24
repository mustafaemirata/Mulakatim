import SwiftUI
import FirebaseAuth

struct AdminApplicationsView: View {
    @StateObject private var appService = ApplicationService()
    @StateObject private var interviewService = InterviewService()
    @ObservedObject var authVM: AuthViewModel
    
    @State private var selectedApplication: Application?
    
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
            guard let uid = authVM.userSession?.uid else { return }
            await appService.fetchAllEmployerApplications(employerId: uid)
        }
        .sheet(item: $selectedApplication) { app in
            ScheduleInterviewView(
                application: app,
                authVM: authVM,
                interviewService: interviewService
            ) {
                Task {
                    guard let uid = authVM.userSession?.uid else { return }
                    await appService.fetchAllEmployerApplications(employerId: uid)
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("Henüz başvuru yok")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }
    
    private var applicationList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(appService.applications) { app in
                    AdminApplicationRow(
                        application: app,
                        onSchedule: {
                            selectedApplication = app
                        },
                        onReject: {
                            Task {
                                await appService.updateApplicationStatus(app, newStatus: .rejected)
                                guard let uid = authVM.userSession?.uid else { return }
                                await appService.fetchAllEmployerApplications(employerId: uid)
                            }
                        }
                    )
                }
            }
            .padding(16)
        }
    }
}

struct AdminApplicationRow: View {
    let application: Application
    let onSchedule: () -> Void
    let onReject: () -> Void
    
    var statusColor: Color {
        switch application.status {
        case .pending: return .orange
        case .reviewed: return .blue
        case .interviewScheduled: return .green
        case .rejected: return .red
        case .accepted: return .green
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(application.candidateName)
                        .font(.headline)
                    Text(application.candidateEmail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(application.status.rawValue)
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor.opacity(0.1))
                    .foregroundStyle(statusColor)
                    .clipShape(Capsule())
            }
            
            Text(application.appliedAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption)
                .foregroundStyle(.secondary)
            
            if application.status == .pending || application.status == .reviewed {
                HStack(spacing: 12) {
                    Button {
                        onSchedule()
                    } label: {
                        Label("Mülakat Planla", systemImage: "calendar.badge.plus")
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.blue)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    
                    Button {
                        onReject()
                    } label: {
                        Label("Reddet", systemImage: "xmark")
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.red.opacity(0.1))
                            .foregroundStyle(.red)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.03), radius: 3, y: 1)
    }
}

struct ScheduleInterviewView: View {
    let application: Application
    @ObservedObject var authVM: AuthViewModel
    @ObservedObject var interviewService: InterviewService
    let onScheduled: () -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var scheduledDate = Date()
    @State private var notes = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Aday Bilgileri") {
                    LabeledContent("Ad", value: application.candidateName)
                    LabeledContent("E-posta", value: application.candidateEmail)
                }
                
                Section("Mülakat Zamanı") {
                    DatePicker("Tarih ve Saat", selection: $scheduledDate, in: Date()...)
                }
                
                Section("Notlar") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Mülakat Planla")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Planla") {
                        scheduleInterview()
                    }
                    .disabled(interviewService.isLoading)
                }
            }
        }
    }
    
    private func scheduleInterview() {
        guard let uid = authVM.userSession?.uid else { return }
        
        Task {
            let success = await interviewService.scheduleInterview(
                application: application,
                jobPostingId: application.jobPostingId,
                employerId: uid,
                scheduledAt: scheduledDate,
                notes: notes.isEmpty ? nil : notes
            )
            
            if success {
                onScheduled()
                dismiss()
            }
        }
    }
}

#Preview {
    NavigationStack {
        AdminApplicationsView(authVM: AuthViewModel())
    }
}
