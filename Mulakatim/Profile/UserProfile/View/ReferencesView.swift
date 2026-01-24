import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct ReferencesView: View {
    @ObservedObject var authVM: AuthViewModel
    @State private var references: [Reference] = []
    @State private var isLoading = true
    @State private var showAddReference = false
    @State private var editingReference: Reference?
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView()
                } else if references.isEmpty {
                    emptyState
                } else {
                    referencesList
                }
            }
            .navigationTitle("Referanslarım")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddReference = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .task {
                await loadReferences()
            }
            .sheet(isPresented: $showAddReference) {
                AddReferenceSheet(authVM: authVM) {
                    Task { await loadReferences() }
                }
            }
            .sheet(item: $editingReference) { reference in
                EditReferenceSheet(authVM: authVM, reference: reference) {
                    Task { await loadReferences() }
                }
            }
        }
    }
    
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2.wave.2")
                .font(.system(size: 50))
                .foregroundStyle(.secondary)
            Text("Referans eklenmemiş")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Profesyonel referanslarınızı ekleyin")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Button {
                showAddReference = true
            } label: {
                Label("Referans Ekle", systemImage: "plus")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
        }
    }
    
    private var referencesList: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(references) { reference in
                    ReferenceCard(reference: reference) {
                        editingReference = reference
                    } onDelete: {
                        deleteReference(reference)
                    }
                }
            }
            .padding(16)
        }
    }
    
    private func loadReferences() async {
        guard let uid = authVM.userSession?.uid else { return }
        
        let db = Firestore.firestore()
        do {
            let doc = try await db.collection("users").document(uid).getDocument()
            if let data = doc.data(), let refs = data["references"] as? [[String: Any]] {
                references = refs.compactMap { dict -> Reference? in
                    guard let id = dict["id"] as? String,
                          let name = dict["name"] as? String,
                          let title = dict["title"] as? String,
                          let company = dict["company"] as? String,
                          let relationship = dict["relationship"] as? String else { return nil }
                    
                    return Reference(
                        id: id,
                        name: name,
                        title: title,
                        company: company,
                        email: dict["email"] as? String,
                        phone: dict["phone"] as? String,
                        relationship: relationship
                    )
                }
            }
        } catch {
            print("Error loading references: \(error)")
        }
        isLoading = false
    }
    
    private func deleteReference(_ reference: Reference) {
        guard let uid = authVM.userSession?.uid else { return }
        
        Task {
            let db = Firestore.firestore()
            let refData: [String: Any] = [
                "id": reference.id,
                "name": reference.name,
                "title": reference.title,
                "company": reference.company,
                "email": reference.email ?? "",
                "phone": reference.phone ?? "",
                "relationship": reference.relationship
            ]
            
            try? await db.collection("users").document(uid).updateData([
                "references": FieldValue.arrayRemove([refData])
            ])
            
            await loadReferences()
        }
    }
}

struct ReferenceCard: View {
    let reference: Reference
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "person.crop.circle.fill")
                    .font(.title)
                    .foregroundStyle(.blue)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(reference.name)
                        .font(.headline)
                    Text(reference.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                Menu {
                    Button {
                        onEdit()
                    } label: {
                        Label("Düzenle", systemImage: "pencil")
                    }
                    
                    Button(role: .destructive) {
                        onDelete()
                    } label: {
                        Label("Sil", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            
            Divider()
            
            HStack {
                Image(systemName: "building.2")
                    .foregroundStyle(.secondary)
                    .frame(width: 20)
                Text(reference.company)
                    .font(.subheadline)
            }
            
            HStack {
                Image(systemName: "person.2")
                    .foregroundStyle(.secondary)
                    .frame(width: 20)
                Text(reference.relationship)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            if let email = reference.email, !email.isEmpty {
                HStack {
                    Image(systemName: "envelope")
                        .foregroundStyle(.secondary)
                        .frame(width: 20)
                    Text(email)
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
            }
            
            if let phone = reference.phone, !phone.isEmpty {
                HStack {
                    Image(systemName: "phone")
                        .foregroundStyle(.secondary)
                        .frame(width: 20)
                    Text(phone)
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
            }
        }
        .padding(16)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}

struct AddReferenceSheet: View {
    @ObservedObject var authVM: AuthViewModel
    let onSave: () -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var name = ""
    @State private var title = ""
    @State private var company = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var relationship = ""
    @State private var isSaving = false
    
    let relationships = ["Eski Yönetici", "Eski Meslektaş", "İş Ortağı", "Mentor", "Müşteri", "Diğer"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Kişi Bilgileri") {
                    TextField("Ad Soyad", text: $name)
                    TextField("Pozisyon", text: $title)
                    TextField("Şirket", text: $company)
                }
                
                Section("İletişim") {
                    TextField("E-posta", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Telefon", text: $phone)
                        .keyboardType(.phonePad)
                }
                
                Section("İlişki") {
                    Picker("İlişki Türü", selection: $relationship) {
                        Text("Seçiniz").tag("")
                        ForEach(relationships, id: \.self) { rel in
                            Text(rel).tag(rel)
                        }
                    }
                }
            }
            .navigationTitle("Referans Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        saveReference()
                    }
                    .disabled(name.isEmpty || title.isEmpty || company.isEmpty || relationship.isEmpty || isSaving)
                }
            }
        }
    }
    
    private func saveReference() {
        guard let uid = authVM.userSession?.uid else { return }
        isSaving = true
        
        Task {
            let db = Firestore.firestore()
            let refData: [String: Any] = [
                "id": UUID().uuidString,
                "name": name,
                "title": title,
                "company": company,
                "email": email,
                "phone": phone,
                "relationship": relationship
            ]
            
            try? await db.collection("users").document(uid).updateData([
                "references": FieldValue.arrayUnion([refData])
            ])
            
            onSave()
            dismiss()
        }
    }
}

struct EditReferenceSheet: View {
    @ObservedObject var authVM: AuthViewModel
    let reference: Reference
    let onSave: () -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var name: String
    @State private var title: String
    @State private var company: String
    @State private var email: String
    @State private var phone: String
    @State private var relationship: String
    @State private var isSaving = false
    
    let relationships = ["Eski Yönetici", "Eski Meslektaş", "İş Ortağı", "Mentor", "Müşteri", "Diğer"]
    
    init(authVM: AuthViewModel, reference: Reference, onSave: @escaping () -> Void) {
        self.authVM = authVM
        self.reference = reference
        self.onSave = onSave
        _name = State(initialValue: reference.name)
        _title = State(initialValue: reference.title)
        _company = State(initialValue: reference.company)
        _email = State(initialValue: reference.email ?? "")
        _phone = State(initialValue: reference.phone ?? "")
        _relationship = State(initialValue: reference.relationship)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Kişi Bilgileri") {
                    TextField("Ad Soyad", text: $name)
                    TextField("Pozisyon", text: $title)
                    TextField("Şirket", text: $company)
                }
                
                Section("İletişim") {
                    TextField("E-posta", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Telefon", text: $phone)
                        .keyboardType(.phonePad)
                }
                
                Section("İlişki") {
                    Picker("İlişki Türü", selection: $relationship) {
                        ForEach(relationships, id: \.self) { rel in
                            Text(rel).tag(rel)
                        }
                    }
                }
            }
            .navigationTitle("Referans Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        updateReference()
                    }
                    .disabled(name.isEmpty || title.isEmpty || company.isEmpty || isSaving)
                }
            }
        }
    }
    
    private func updateReference() {
        guard let uid = authVM.userSession?.uid else { return }
        isSaving = true
        
        Task {
            let db = Firestore.firestore()
            // değer güncelleme ilkelmleri
            let oldData: [String: Any] = [
                "id": reference.id,
                "name": reference.name,
                "title": reference.title,
                "company": reference.company,
                "email": reference.email ?? "",
                "phone": reference.phone ?? "",
                "relationship": reference.relationship
            ]
            
            try? await db.collection("users").document(uid).updateData([
                "references": FieldValue.arrayRemove([oldData])
            ])
            
            // yerine geçecek veriler
            let newData: [String: Any] = [
                "id": reference.id,
                "name": name,
                "title": title,
                "company": company,
                "email": email,
                "phone": phone,
                "relationship": relationship
            ]
            
            try? await db.collection("users").document(uid).updateData([
                "references": FieldValue.arrayUnion([newData])
            ])
            
            onSave()
            dismiss()
        }
    }
}

#Preview {
    ReferencesView(authVM: AuthViewModel())
}
