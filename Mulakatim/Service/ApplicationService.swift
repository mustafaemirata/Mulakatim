import Foundation
import Combine
import FirebaseFirestore
import FirebaseStorage

@MainActor
class ApplicationService: ObservableObject {
    @Published var applications: [Application] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var uploadProgress: Double = 0
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    private let collection = "applications"
    
    func uploadCV(data: Data, candidateId: String) async -> String? {
        let ref = storage.reference().child("cvs/\(candidateId)/\(UUID().uuidString).pdf")
        
        do {
            _ = try await ref.putDataAsync(data)
            let url = try await ref.downloadURL()
            return url.absoluteString
        } catch {
            errorMessage = "CV yüklenemedi: \(error.localizedDescription)"
            return nil
        }
    }
    
    func applyToJob(jobPostingId: String, candidateId: String, candidateName: String, candidateEmail: String, cvURL: String?) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        guard let cvURL = cvURL, !cvURL.isEmpty else {
            errorMessage = "CV yüklemek zorunludur."
            return false
        }
        
        let existingCheck = try? await db.collection(collection)
            .whereField("jobPostingId", isEqualTo: jobPostingId)
            .whereField("candidateId", isEqualTo: candidateId)
            .getDocuments()
        
        if let docs = existingCheck, !docs.isEmpty {
            errorMessage = "Bu ilana zaten başvurdunuz."
            return false
        }
        
        let application = Application(
            jobPostingId: jobPostingId,
            candidateId: candidateId,
            candidateName: candidateName,
            candidateEmail: candidateEmail,
            cvURL: cvURL,
            status: .pending,
            appliedAt: Date()
        )
        
        do {
            try db.collection(collection).addDocument(from: application)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    func fetchCandidateApplications(candidateId: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection(collection)
                .whereField("candidateId", isEqualTo: candidateId)
                .getDocuments()
            
            let apps = snapshot.documents.compactMap { try? $0.data(as: Application.self) }
            applications = apps.sorted { $0.appliedAt > $1.appliedAt }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func fetchJobApplications(jobPostingId: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection(collection)
                .whereField("jobPostingId", isEqualTo: jobPostingId)
                .getDocuments()
            
            let apps = snapshot.documents.compactMap { try? $0.data(as: Application.self) }
            applications = apps.sorted { $0.appliedAt > $1.appliedAt }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func fetchAllEmployerApplications(employerId: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let jobSnapshot = try await db.collection("jobPostings")
                .whereField("employerId", isEqualTo: employerId)
                .getDocuments()
            
            let jobIds = jobSnapshot.documents.compactMap { $0.documentID }
            
            guard !jobIds.isEmpty else {
                applications = []
                return
            }
            
            let appSnapshot = try await db.collection(collection)
                .whereField("jobPostingId", in: jobIds)
                .getDocuments()
            
            let apps = appSnapshot.documents.compactMap { try? $0.data(as: Application.self) }
            applications = apps.sorted { $0.appliedAt > $1.appliedAt }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func updateApplicationStatus(_ application: Application, newStatus: ApplicationStatus) async {
        guard let id = application.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            try await db.collection(collection).document(id).updateData([
                "status": newStatus.rawValue
            ])
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
