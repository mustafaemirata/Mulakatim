import Foundation
import Combine
import FirebaseFirestore

@MainActor
class ApplicationService: ObservableObject {
    @Published var applications: [Application] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    private let collection = "applications"
    
    func applyToJob(jobPostingId: String, candidateId: String, candidateName: String, candidateEmail: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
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
                .order(by: "appliedAt", descending: true)
                .getDocuments()
            
            applications = snapshot.documents.compactMap { try? $0.data(as: Application.self) }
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
                .order(by: "appliedAt", descending: true)
                .getDocuments()
            
            applications = snapshot.documents.compactMap { try? $0.data(as: Application.self) }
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
            print("Found \(jobIds.count) job postings for employer: \(employerId)")
            
            guard !jobIds.isEmpty else {
                applications = []
                return
            }
            
            let appSnapshot = try await db.collection(collection)
                .whereField("jobPostingId", in: jobIds)
                .getDocuments()
            
            print("Found \(appSnapshot.documents.count) applications")
            let apps = appSnapshot.documents.compactMap { try? $0.data(as: Application.self) }
            applications = apps.sorted { $0.appliedAt > $1.appliedAt }
        } catch {
            errorMessage = error.localizedDescription
            print("fetchAllEmployerApplications error: \(error)")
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
