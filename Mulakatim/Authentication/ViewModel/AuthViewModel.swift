import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import Combine


// seçerken admin mi user mı kontrol sınıfı
enum Role: String,Codable,Hashable {
    case admin, user
}


@MainActor
final class AuthViewModel: ObservableObject {
    @Published var userSession: FirebaseAuth.User?
    @Published var cRole: Role? = nil
    @Published var message: String? = nil
    
    // oturum açılmış öı kontrol et
    var isAuthenticated: Bool {
        return userSession != nil && cRole != nil
    }

    private let usersRef = Firestore.firestore().collection("users")

    init() {
        // başlatıldğında durumu al
        self.userSession = Auth.auth().currentUser
        if userSession != nil {
            Task { await fetchUserRole() }
        }
    }

    func login(email: String, password: String, selectedRole: Role) async {
        message = nil
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            
            // Rol Kontrolünü yap
            let snapshot = try await usersRef.document(result.user.uid).getDocument()
            guard let data = snapshot.data(),
                  let roleString = data["role"] as? String,
                  let role = Role(rawValue: roleString),
                  role == selectedRole else {
                try Auth.auth().signOut()
                throw NSError(domain: "", code: 0, userInfo: [NSLocalizedDescriptionKey: "Rol eşleşmiyor veya bulunamadı."])
            }
            
            self.cRole = role
            self.userSession = result.user
        } catch {
            self.message = error.localizedDescription
        }
    }

    func register(email: String, password: String) async {
        message = nil
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            
            let userData: [String: Any] = [
                "uid": result.user.uid,
                "email": email,
                "role": Role.user.rawValue,
                "createdAt": FieldValue.serverTimestamp()
            ]
            
            try await usersRef.document(result.user.uid).setData(userData)
            
            self.cRole = .user
            self.userSession = result.user
        } catch {
            self.message = error.localizedDescription
        }
    }

    private func fetchUserRole() async {
        guard let uid = userSession?.uid else { return }
        do {
            let snapshot = try await usersRef.document(uid).getDocument()
            if let roleString = snapshot.data()?["role"] as? String {
                self.cRole = Role(rawValue: roleString)
            }
        } catch {
            print("Rol çekilirken hata: \(error.localizedDescription)")
        }
    }

//çıkış
    func logout() {
        try? Auth.auth().signOut()
        self.userSession = nil
        self.cRole = nil
    }
}
