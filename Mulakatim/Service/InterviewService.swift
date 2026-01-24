import Foundation
import Combine
import FirebaseFirestore

@MainActor
class InterviewService: ObservableObject {
    @Published var interviews: [Interview] = []
    @Published var evaluations: [CandidateEvaluation] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    private let interviewCollection = "interviews"
    private let evaluationCollection = "evaluations"
    
    func scheduleInterview(application: Application, jobPostingId: String, employerId: String, scheduledAt: Date, notes: String?) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        let interview = Interview(
            applicationId: application.id ?? "",
            jobPostingId: jobPostingId,
            candidateId: application.candidateId,
            candidateName: application.candidateName,
            employerId: employerId,
            scheduledAt: scheduledAt,
            notes: notes,
            status: .scheduled
        )
        
        do {
            try db.collection(interviewCollection).addDocument(from: interview)
            
            if let appId = application.id {
                try await db.collection("applications").document(appId).updateData([
                    "status": ApplicationStatus.interviewScheduled.rawValue
                ])
            }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    func fetchCandidateInterviews(candidateId: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection(interviewCollection)
                .whereField("candidateId", isEqualTo: candidateId)
                .getDocuments()
            
            let results = snapshot.documents.compactMap { try? $0.data(as: Interview.self) }
            interviews = results.sorted { $0.scheduledAt < $1.scheduledAt }
            print("Found \(interviews.count) interviews for candidate \(candidateId)")
        } catch {
            errorMessage = error.localizedDescription
            print("fetchCandidateInterviews error: \(error)")
        }
    }
    
    func fetchEmployerInterviews(employerId: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection(interviewCollection)
                .whereField("employerId", isEqualTo: employerId)
                .getDocuments()
            
            let results = snapshot.documents.compactMap { try? $0.data(as: Interview.self) }
            interviews = results.sorted { $0.scheduledAt < $1.scheduledAt }
            print("Found \(interviews.count) interviews for employer")
        } catch {
            errorMessage = error.localizedDescription
            print("fetchEmployerInterviews error: \(error)")
        }
    }
    
    func updateInterviewStatus(_ interview: Interview, newStatus: InterviewStatus) async {
        guard let id = interview.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            try await db.collection(interviewCollection).document(id).updateData([
                "status": newStatus.rawValue
            ])
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func saveEvaluation(interviewId: String, jobPostingId: String, candidateId: String, candidateName: String, technicalScore: Int, communicationScore: Int, problemSolvingScore: Int, teamworkScore: Int, overallScore: Int, notes: String?) async -> Bool {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        let evaluation = CandidateEvaluation(
            interviewId: interviewId,
            jobPostingId: jobPostingId,
            candidateId: candidateId,
            candidateName: candidateName,
            technicalScore: technicalScore,
            communicationScore: communicationScore,
            problemSolvingScore: problemSolvingScore,
            teamworkScore: teamworkScore,
            overallScore: overallScore,
            notes: notes,
            evaluatedAt: Date()
        )
        
        do {
            try db.collection(evaluationCollection).addDocument(from: evaluation)
            
            try await db.collection(interviewCollection).document(interviewId).updateData([
                "status": InterviewStatus.completed.rawValue
            ])
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    func fetchEvaluation(interviewId: String) async -> CandidateEvaluation? {
        do {
            let snapshot = try await db.collection(evaluationCollection)
                .whereField("interviewId", isEqualTo: interviewId)
                .getDocuments()
            
            return snapshot.documents.first.flatMap { try? $0.data(as: CandidateEvaluation.self) }
        } catch {
            return nil
        }
    }
    
    func fetchAllEvaluations(employerId: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            let interviewSnapshot = try await db.collection(interviewCollection)
                .whereField("employerId", isEqualTo: employerId)
                .getDocuments()
            
            let interviewIds = interviewSnapshot.documents.compactMap { $0.documentID }
            
            guard !interviewIds.isEmpty else {
                evaluations = []
                return
            }
            
            let evalSnapshot = try await db.collection(evaluationCollection)
                .whereField("interviewId", in: interviewIds)
                .getDocuments()
            
            evaluations = evalSnapshot.documents.compactMap { try? $0.data(as: CandidateEvaluation.self) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func fetchEvaluationsByJobPosting(jobPostingId: String) async -> [CandidateEvaluation] {
        do {
            let snapshot = try await db.collection(evaluationCollection)
                .whereField("jobPostingId", isEqualTo: jobPostingId)
                .getDocuments()
            
            return snapshot.documents.compactMap { try? $0.data(as: CandidateEvaluation.self) }
        } catch {
            return []
        }
    }
}
