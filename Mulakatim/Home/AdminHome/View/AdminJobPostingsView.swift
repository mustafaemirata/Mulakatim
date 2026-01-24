import SwiftUI
import FirebaseAuth

struct AdminJobPostingsView: View {
    @StateObject private var jobService = JobPostingService()
    @StateObject private var profileVM = ProfileViewModel()
    @ObservedObject var authVM: AuthViewModel
    @State private var showCreateJob = false
    @State private var showFixAlert = false
    
    private var hasWrongCompanyName: Bool {
        jobService.jobPostings.contains { $0.companyName == "Şirket" }
    }
    
    var body: some View {
        Group {
            if jobService.isLoading {
                ProgressView()
            } else if jobService.jobPostings.isEmpty {
                emptyState
            } else {
                jobList
            }
        }
        .task {
            guard let uid = authVM.userSession?.uid else { return }
            await jobService.fetchEmployerJobPostings(employerId: uid)
            try? await profileVM.fetchProfile(uid: uid)
        }
        .sheet(isPresented: $showCreateJob) {
            CreateJobPostingView(authVM: authVM) {
                Task {
                    guard let uid = authVM.userSession?.uid else { return }
                    await jobService.fetchEmployerJobPostings(employerId: uid)
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if hasWrongCompanyName {
                    Button {
                        showFixAlert = true
                    } label: {
                        Image(systemName: "wrench.and.screwdriver")
                            .foregroundStyle(.orange)
                    }
                }
                
                Button {
                    showCreateJob = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .alert("Şirket İsmi Düzelt", isPresented: $showFixAlert) {
            Button("Düzelt") {
                fixCompanyNames()
            }
            Button("İptal", role: .cancel) {}
        } message: {
            Text("Tüm ilanlarınızdaki şirket ismini '\(profileVM.currentUser?.fullName ?? "")' olarak güncellemek istiyor musunuz?")
        }
    }
    
    private func fixCompanyNames() {
        guard let uid = authVM.userSession?.uid,
              let companyName = profileVM.currentUser?.fullName,
              !companyName.isEmpty else { return }
        
        Task {
            await jobService.updateCompanyNameForAllPostings(employerId: uid, newCompanyName: companyName)
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "briefcase")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("Henüz ilan yok")
                .font(.headline)
                .foregroundStyle(.secondary)
            Button("İlan Oluştur") {
                showCreateJob = true
            }
            .buttonStyle(.borderedProminent)
        }
    }
    
    private var jobList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(jobService.jobPostings) { job in
                    AdminJobRow(job: job, jobService: jobService)
                }
            }
            .padding(16)
        }
    }
}

struct AdminJobRow: View {
    let job: JobPosting
    @ObservedObject var jobService: JobPostingService
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(job.title)
                        .font(.headline)
                    Text(job.department.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                
                Button {
                    Task {
                        await jobService.toggleJobPostingStatus(job)
                    }
                } label: {
                    Text(job.isActive ? "Aktif" : "Pasif")
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(job.isActive ? Color.green.opacity(0.1) : Color.gray.opacity(0.1))
                        .foregroundStyle(job.isActive ? .green : .gray)
                        .clipShape(Capsule())
                }
            }
            
            HStack(spacing: 16) {
                Label("\(job.requiredExperienceYears)+ yıl", systemImage: "clock")
                Label("\(job.requiredLanguages.count) dil", systemImage: "globe")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.03), radius: 3, y: 1)
    }
}

struct CreateJobPostingView: View {
    @ObservedObject var authVM: AuthViewModel
    let onCreated: () -> Void
    @Environment(\.dismiss) var dismiss
    @StateObject private var jobService = JobPostingService()
    @StateObject private var profileVM = ProfileViewModel()
    
    @State private var title = ""
    @State private var selectedDepartment: Department = .mobile
    @State private var requiredExperienceYears = 0
    @State private var requiredLanguages: [String] = []
    @State private var newLanguage = ""
    @State private var description = ""
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Pozisyon Bilgileri") {
                    TextField("Pozisyon Başlığı", text: $title)
                    
                    Picker("Departman", selection: $selectedDepartment) {
                        ForEach(Department.allCases, id: \.self) { dept in
                            Text(dept.rawValue).tag(dept)
                        }
                    }
                    
                    Stepper("Tecrübe: \(requiredExperienceYears) yıl", value: $requiredExperienceYears, in: 0...30)
                }
                
                Section("Dil Gereksinimleri") {
                    ForEach(requiredLanguages, id: \.self) { lang in
                        HStack {
                            Text(lang)
                            Spacer()
                            Button {
                                requiredLanguages.removeAll { $0 == lang }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                    
                    HStack {
                        TextField("Dil ekle", text: $newLanguage)
                        Button {
                            if !newLanguage.isEmpty {
                                requiredLanguages.append(newLanguage)
                                newLanguage = ""
                            }
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.blue)
                        }
                    }
                }
                
                Section("Açıklama") {
                    TextEditor(text: $description)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle("Yeni İlan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Oluştur") {
                        if title.isEmpty {
                            alertMessage = "Pozisyon başlığı gerekli"
                            showAlert = true
                        } else if description.isEmpty {
                            alertMessage = "Açıklama gerekli"
                            showAlert = true
                        } else {
                            createJob()
                        }
                    }
                    .disabled(jobService.isLoading)
                }
            }
            .alert("Uyarı", isPresented: $showAlert) {
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
            .task {
                if let uid = authVM.userSession?.uid {
                    try? await profileVM.fetchProfile(uid: uid)
                }
            }
        }
    }
    
    private func createJob() {
        guard let uid = authVM.userSession?.uid else { return }
        
        let companyName = profileVM.currentUser?.fullName ?? "Şirket"
        
        Task {
            await jobService.createJobPosting(
                employerId: uid,
                companyName: companyName,
                department: selectedDepartment,
                title: title,
                requiredExperienceYears: requiredExperienceYears,
                requiredLanguages: requiredLanguages,
                description: description
            )
            onCreated()
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        AdminJobPostingsView(authVM: AuthViewModel())
    }
}
