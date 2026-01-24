import Foundation
import Combine
import FirebaseFirestore

// job paylaşma fonksiyon vağlnıtları
@MainActor
class JobPostingService: ObservableObject {
    @Published var jobPostings: [JobPosting] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    private let collection = "jobPostings"
    
    func createJobPosting(employerId: String, companyName: String, department: Department, title: String, requiredExperienceYears: Int, requiredLanguages: [String], description: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        let posting = JobPosting(
            employerId: employerId,
            companyName: companyName,
            department: department,
            title: title,
            requiredExperienceYears: requiredExperienceYears,
            requiredLanguages: requiredLanguages,
            description: description,
            isActive: true,
            createdAt: Date()
        )
        
        do {
            try db.collection(collection).addDocument(from: posting)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func fetchActiveJobPostings() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection(collection)
                .whereField("isActive", isEqualTo: true)
                .getDocuments()
            
            let postings = snapshot.documents.compactMap { try? $0.data(as: JobPosting.self) }
            jobPostings = postings.sorted { $0.createdAt > $1.createdAt }
        } catch {
            errorMessage = error.localizedDescription
            print("fetchActiveJobPostings error: \(error)")
        }
    }
    
    func fetchEmployerJobPostings(employerId: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection(collection)
                .whereField("employerId", isEqualTo: employerId)
                .getDocuments()
            
            let postings = snapshot.documents.compactMap { try? $0.data(as: JobPosting.self) }
            jobPostings = postings.sorted { $0.createdAt > $1.createdAt }
        } catch {
            errorMessage = error.localizedDescription
            print("fetchEmployerJobPostings error: \(error)")
        }
    }
    
    func updateJobPosting(_ posting: JobPosting) async {
        guard let id = posting.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            try db.collection(collection).document(id).setData(from: posting)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func toggleJobPostingStatus(_ posting: JobPosting) async {
        guard let id = posting.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            try await db.collection(collection).document(id).updateData([
                "isActive": !posting.isActive
            ])
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func deleteJobPosting(_ posting: JobPosting) async {
        guard let id = posting.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            try await db.collection(collection).document(id).delete()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func updateCompanyNameForAllPostings(employerId: String, newCompanyName: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection(collection)
                .whereField("employerId", isEqualTo: employerId)
                .getDocuments()
            
            for doc in snapshot.documents {
                try await db.collection(collection).document(doc.documentID).updateData([
                    "companyName": newCompanyName
                ])
            }
            
            await fetchEmployerJobPostings(employerId: employerId)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

