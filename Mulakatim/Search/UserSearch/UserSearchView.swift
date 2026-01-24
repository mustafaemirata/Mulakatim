import SwiftUI
import FirebaseAuth
internal import UniformTypeIdentifiers


struct UserSearchView: View {
    @StateObject private var jobService = JobPostingService()
    @StateObject private var appService = ApplicationService()
    @ObservedObject var authVM: AuthViewModel
    
    @State private var selectedDepartment: Department?
    @State private var selectedJob: JobPosting?
    @State private var showJobDetail = false
    
    var filteredJobs: [JobPosting] {
        if let dept = selectedDepartment {
            return jobService.jobPostings.filter { $0.department == dept }
        }
        return jobService.jobPostings
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                departmentFilter
                
                if jobService.isLoading {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else if filteredJobs.isEmpty {
                    emptyState
                } else {
                    jobList
                }
            }
            .navigationTitle("İş Ara")
            .task {
                await jobService.fetchActiveJobPostings()
            }
            .sheet(item: $selectedJob) { job in
                JobDetailView(job: job, authVM: authVM, appService: appService)
            }
        }
    }
    
    private var departmentFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "Tümü", isSelected: selectedDepartment == nil) {
                    selectedDepartment = nil
                }
                
                ForEach(Department.allCases, id: \.self) { dept in
                    FilterChip(title: dept.rawValue, isSelected: selectedDepartment == dept) {
                        selectedDepartment = dept
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(.ultraThinMaterial)
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "briefcase")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("Açık ilan bulunamadı")
                .font(.headline)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
    
    private var jobList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(filteredJobs) { job in
                    JobCard(job: job) {
                        selectedJob = job
                    }
                }
            }
            .padding(16)
        }
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
    }
}

struct JobCard: View {
    let job: JobPosting
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(job.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(job.companyName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.secondary)
                }
                
                HStack(spacing: 12) {
                    Label(job.department.rawValue, systemImage: "building.2")
                    Label("\(job.requiredExperienceYears)+ yıl", systemImage: "clock")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                
                if !job.requiredLanguages.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(job.requiredLanguages.prefix(3), id: \.self) { lang in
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
            .padding(14)
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct JobDetailView: View {
    let job: JobPosting
    @ObservedObject var authVM: AuthViewModel
    @ObservedObject var appService: ApplicationService
    @StateObject private var profileVM = ProfileViewModel()
    @Environment(\.dismiss) var dismiss
    
    @State private var hasApplied = false
    @State private var showAlert = false
    @State private var alertMessage = ""
    @State private var showDocumentPicker = false
    @State private var selectedCVData: Data?
    @State private var selectedCVName: String?
    @State private var isUploading = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerSection
                    Divider()
                    requirementsSection
                    Divider()
                    descriptionSection
                    Divider()
                    cvUploadSection
                    Spacer(minLength: 80)
                }
                .padding(16)
            }
            .navigationTitle("İş Detayı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kapat") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                applyButton
            }
            .task {
                if let uid = authVM.userSession?.uid {
                    try? await profileVM.fetchProfile(uid: uid)
                    await checkIfApplied()
                }
            }
            .alert("Başvuru", isPresented: $showAlert) {
                Button("Tamam") {}
            } message: {
                Text(alertMessage)
            }
            .sheet(isPresented: $showDocumentPicker) {
                DocumentPicker(selectedData: $selectedCVData, selectedName: $selectedCVName)
            }
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(job.title)
                .font(.title2.weight(.bold))
            Text(job.companyName)
                .font(.headline)
                .foregroundStyle(.secondary)
            
            HStack(spacing: 12) {
                Label(job.department.rawValue, systemImage: "building.2")
                Spacer()
                Text(job.isActive ? "Aktif" : "Pasif")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(job.isActive ? .green.opacity(0.1) : .red.opacity(0.1))
                    .foregroundStyle(job.isActive ? .green : .red)
                    .clipShape(Capsule())
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
    }
    
    private var requirementsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gereksinimler")
                .font(.headline)
            
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundStyle(.blue)
                Text("\(job.requiredExperienceYears)+ yıl deneyim")
            }
            .font(.subheadline)
            
            if !job.requiredLanguages.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Dil Bilgisi:")
                        .font(.subheadline.weight(.medium))
                    FlowLayout(spacing: 8) {
                        ForEach(job.requiredLanguages, id: \.self) { lang in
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
            }
        }
    }
    
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("İş Açıklaması")
                .font(.headline)
            Text(job.description)
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
    
    private var cvUploadSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("CV Yükle")
                    .font(.headline)
                Text("(Zorunlu)")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            
            Button {
                showDocumentPicker = true
            } label: {
                HStack {
                    Image(systemName: selectedCVData != nil ? "doc.fill" : "doc.badge.plus")
                        .font(.title2)
                        .foregroundStyle(selectedCVData != nil ? .green : .blue)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedCVName ?? "PDF Dosyası Seç")
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Text(selectedCVData != nil ? "Dosya seçildi" : "CV'nizi PDF formatında yükleyin")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    if selectedCVData != nil {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .disabled(hasApplied)
        }
    }
    
    private var applyButton: some View {
        Button {
            applyToJob()
        } label: {
            HStack {
                if isUploading {
                    ProgressView()
                        .tint(.white)
                }
                Text(hasApplied ? "Başvuruldu" : (isUploading ? "Yükleniyor..." : "Başvur"))
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(hasApplied ? Color.gray : (selectedCVData == nil ? Color.gray.opacity(0.5) : Color.blue))
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(hasApplied || appService.isLoading || isUploading || selectedCVData == nil)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
    
    private func checkIfApplied() async {
        guard let uid = authVM.userSession?.uid, let jobId = job.id else { return }
        await appService.fetchCandidateApplications(candidateId: uid)
        hasApplied = appService.applications.contains { $0.jobPostingId == jobId }
    }
    
    private func applyToJob() {
        guard let uid = authVM.userSession?.uid,
              let email = authVM.userSession?.email,
              let jobId = job.id,
              let cvData = selectedCVData else { return }
        
        let candidateName = profileVM.currentUser?.fullName ?? "İsimsiz"
        
        Task {
            isUploading = true
            
            guard let cvURL = await appService.uploadCV(data: cvData, candidateId: uid) else {
                isUploading = false
                alertMessage = appService.errorMessage ?? "CV yüklenemedi"
                showAlert = true
                return
            }
            
            let success = await appService.applyToJob(
                jobPostingId: jobId,
                candidateId: uid,
                candidateName: candidateName,
                candidateEmail: email,
                cvURL: cvURL
            )
            
            isUploading = false
            
            if success {
                hasApplied = true
                alertMessage = "Başvurunuz alındı!"
            } else {
                alertMessage = appService.errorMessage ?? "Bir hata oluştu"
            }
            showAlert = true
        }
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    @Binding var selectedData: Data?
    @Binding var selectedName: String?
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf])
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPicker
        
        init(_ parent: DocumentPicker) {
            self.parent = parent
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            
            do {
                parent.selectedData = try Data(contentsOf: url)
                parent.selectedName = url.lastPathComponent
            } catch {
                print("Error reading PDF: \(error)")
            }
            
            parent.dismiss()
        }
        
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.dismiss()
        }
    }
}

#Preview {
    UserSearchView(authVM: AuthViewModel())
}
