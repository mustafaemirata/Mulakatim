import Combine
import FirebaseStorage
import FirebaseFirestore
import Foundation

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var message: String?
    
    private let db = Firestore.firestore()
    private let storage = Storage.storage()
    
    func fetchProfile(uid: String) async throws {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection("users").document(uid).getDocument()
            self.currentUser = try snapshot.data(as: User.self)
        } catch {
            self.message = "Profil bilgisi çekilirken hata oldu: \(error.localizedDescription)"
            throw error
        }
    }
    
    func saveUserProfile(uid: String, fullName: String, department: Department?, title: String, bio: String, experienceYears: Int, languages: [String], workExperiences: [WorkExperience]) async {
        isLoading = true
        message = nil
        defer { isLoading = false }
        
        var data: [String: Any] = [
            "fullName": fullName,
            "title": title,
            "bio": bio,
            "experienceYears": experienceYears,
            "languages": languages,
            "updated": FieldValue.serverTimestamp()
        ]
        
        if let dept = department {
            data["department"] = dept.rawValue
        }
        
        let experiencesData = workExperiences.map { exp -> [String: Any] in
            return [
                "id": exp.id,
                "companyName": exp.companyName,
                "position": exp.position,
                "duration": exp.duration,
                "description": exp.description
            ]
        }
        data["workExperiences"] = experiencesData
        
        do {
            try await db.collection("users").document(uid).setData(data, merge: true)
            message = "Profil kaydedildi."
            currentUser?.fullName = fullName
            currentUser?.title = title
            currentUser?.bio = bio
            currentUser?.department = department
            currentUser?.experienceYears = experienceYears
            currentUser?.languages = languages
            currentUser?.workExperiences = workExperiences
        } catch {
            message = "Kayıt sırasında hata oldu: \(error.localizedDescription)"
        }
    }
    
    func saveProfile(uid: String, fullName: String, tittle: String, bio: String) async {
        isLoading = true
        message = nil
        defer { isLoading = false }
        
        let data: [String: Any] = [
            "fullName": fullName,
            "title": tittle,
            "bio": bio,
            "updated": FieldValue.serverTimestamp()
        ]
        
        do {
            try await db.collection("users").document(uid).setData(data, merge: true)
            message = "Kayıt işlemi tamamlandı."
            currentUser?.fullName = fullName
            currentUser?.title = tittle
            currentUser?.bio = bio
        } catch {
            message = "Kayıt sırasında bir hata oldu: \(error.localizedDescription)"
        }
    }
    
    func uploadProfileImage(uid: String, imageData: Data) async {
        isLoading = true
        message = nil
        defer { isLoading = false }
        
        let storageRef = storage.reference().child("profileImages/\(uid).jpg")
        
        do {
            let _ = try await storageRef.putDataAsync(imageData)
            let downloadURL = try await storageRef.downloadURL()
            
            try await db.collection("users").document(uid).setData([
                "profileImageURL": downloadURL.absoluteString
            ], merge: true)
            
            currentUser?.profileImageURL = downloadURL.absoluteString
            message = "Fotoğraf yüklendi."
        } catch {
            message = "Fotoğraf yüklenirken hata: \(error.localizedDescription)"
        }
    }
}
