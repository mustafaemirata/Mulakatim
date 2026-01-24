import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct AdminProfileView: View {
    @ObservedObject var authVM: AuthViewModel
    @State private var companyName = ""
    @State private var companyDescription = ""
    @State private var contactEmail = ""
    @State private var isSaving = false
    @State private var message: String?
    
    private let db = Firestore.firestore()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    companyCard
                    contactCard
                    
                    if let msg = message {
                        Text(msg)
                            .font(.footnote)
                            .foregroundStyle(msg.contains("hata") ? .red : .green)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Şirket Profili")
            .toolbar {
                Button("Kaydet") {
                    saveProfile()
                }
                .disabled(isSaving)
            }
            .task {
                await loadProfile()
            }
        }
    }
    
    private var companyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Şirket Bilgileri")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Şirket Adı")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Örn: ABC Teknoloji", text: $companyName)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Şirket Açıklaması")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: $companyDescription)
                    .frame(minHeight: 100)
                    .padding(10)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private var contactCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("İletişim")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 6) {
                Text("İletişim E-postası")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("ornek@sirket.com", text: $contactEmail)
                    .textFieldStyle(.plain)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .autocapitalization(.none)
                    .padding(12)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
    
    private func loadProfile() async {
        guard let uid = authVM.userSession?.uid else { return }
        do {
            let snapshot = try await db.collection("users").document(uid).getDocument()
            if let data = snapshot.data() {
                companyName = data["companyName"] as? String ?? ""
                companyDescription = data["bio"] as? String ?? ""
                contactEmail = data["email"] as? String ?? ""
            }
        } catch {}
    }
    
    private func saveProfile() {
        guard let uid = authVM.userSession?.uid else { return }
        isSaving = true
        message = nil
        
        let data: [String: Any] = [
            "companyName": companyName,
            "bio": companyDescription,
            "email": contactEmail,
            "updated": FieldValue.serverTimestamp()
        ]
        
        Task {
            do {
                try await db.collection("users").document(uid).setData(data, merge: true)
                message = "Profil kaydedildi."
            } catch {
                message = "Kayıt hatası: \(error.localizedDescription)"
            }
            isSaving = false
        }
    }
}

#Preview {
    AdminProfileView(authVM: AuthViewModel())
}
