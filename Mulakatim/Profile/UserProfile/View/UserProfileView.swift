//
//  UserProfileView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 23.01.2026.
//

import SwiftUI
import PhotosUI

struct UserProfileView: View {
    @StateObject var profileVM = ProfileViewModel()
    @ObservedObject var authVM: AuthViewModel
    
    @State private var selectedItem: PhotosPickerItem? = nil
    
    var body: some View {
        NavigationView {
            Form {
                // 1. Bölüm: Profil Fotoğrafı ve Temel Bilgiler
                Section("Profil Fotoğrafı") {
                    HStack {
                        Spacer()
                        VStack {
                            if let url = profileVM.currentUser?.profileImageURL {
                                // AsyncImage kullanılabilir
                                Image(systemName: "person.circle.fill")
                                    .resizable().frame(width: 80, height: 80)
                            } else {
                                PhotosPicker(selection: $selectedItem, matching: .images) {
                                    Image(systemName: "camera.circle.fill")
                                        .resizable().frame(width: 80, height: 80)
                                        .foregroundStyle(.blue)
                                }
                            }
                            Text("Değiştir").font(.caption).foregroundColor(.blue)
                        }
                        Spacer()
                    }
                }
                
                Section("Kişisel Bilgiler") {
                    TextField("Tam Ad", text: Binding($profileVM.currentUser?.fullName, replacingNilWith: ""))
                    TextField("Ünvan (Örn: iOS Developer)", text: Binding($profileVM.currentUser?.title, replacingNilWith: ""))
                    TextEditor(text: Binding($profileVM.currentUser?.bio, replacingNilWith: "Kendinden bahset..."))
                        .frame(height: 100)
                }
                
                Section("Deneyim ve Eğitim") {
                    Stepper("Yaş: \(profileVM.currentUser?.age ?? 20)", value: Binding($profileVM.currentUser?.age, replacingNilWith: 20), in: 18...65)
                    Stepper("Deneyim (Yıl): \(profileVM.currentUser?.experienceYears ?? 0)", value: Binding($profileVM.currentUser?.experienceYears, replacingNilWith: 0), in: 0...40)
                    TextField("Eğitim", text: Binding($profileVM.currentUser?.education, replacingNilWith: ""))
                }
                
                Section("Sosyal Linkler") {
                    LabeledContent("GitHub", content: { TextField("URL", text: Binding($profileVM.currentUser?.githubURL, replacingNilWith: "")) })
                    LabeledContent("LinkedIn", content: { TextField("URL", text: Binding($profileVM.currentUser?.linkedinURL, replacingNilWith: "")) })
                }
                
                Section("Dosyalar") {
                    Button(action: { /* PDF Seçici Aç */ }) {
                        Label(profileVM.currentUser?.resumeFileName ?? "CV Yükle (PDF)", systemImage: "doc.badge.plus")
                    }
                }
                
                if let msg = profileVM.message {
                    Text(msg).font(.caption).foregroundColor(.secondary)
                }
            }
            .navigationTitle("Profilim")
            .toolbar {
                Button("Kaydet") {
                    Task { await profileVM.updateProfile() }
                }
                .disabled(profileVM.isLoading)
            }
            .task {
                if let uid = authVM.userSession?.uid {
                    await profileVM.fetchProfile(uid: uid)
                }
            }
        }
    }
}

// Nil değerleri güvenle bağlamak için yardımcı extension
extension Binding {
    init(_ source: Binding<Value?>, replacingNilWith defaultValue: Value) {
        self.init(
            get: { source.wrappedValue ?? defaultValue },
            set: { source.wrappedValue = $0 }
        )
    }
}

#Preview {
    UserProfileView(viewModel: AuthViewModel())
}
