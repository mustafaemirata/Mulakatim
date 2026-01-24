import SwiftUI
import PhotosUI
import FirebaseAuth

struct UserProfileView: View {
    @StateObject private var profileVM = ProfileViewModel()
    @ObservedObject var authVM: AuthViewModel
    
    @State private var fullName: String = ""
    @State private var selectedDepartment: Department?
    @State private var title: String = ""
    @State private var bio: String = ""
    @State private var experienceYears: Int = 0
    @State private var languages: [String] = []
    @State private var newLanguage: String = ""
    @State private var workExperiences: [WorkExperience] = []
    @State private var showAddExperience = false
    
    @State private var selectedItem: PhotosPickerItem? = nil
    @State private var profileImage: UIImage? = nil
    @State private var didFillOnce = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    profileHeader
                    departmentCard
                    infoCard
                    languagesCard
                    experiencesCard
                    navigationCards
                    
                    if let msg = profileVM.message {
                        Text(msg)
                            .font(.footnote)
                            .foregroundStyle(msg.contains("hata") ? .red : .green)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Profilim")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        authVM.logout()
                    } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.red)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kaydet") {
                        saveProfile()
                    }
                    .disabled(profileVM.isLoading)
                }
            }
            .task {
                await loadProfile()
            }
            .sheet(isPresented: $showAddExperience) {
                AddExperienceSheet(workExperiences: $workExperiences)
            }
            .onChange(of: selectedItem) { newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self) {
                        if let uiImage = UIImage(data: data) {
                            profileImage = uiImage
                            if let uid = authVM.userSession?.uid,
                               let jpegData = uiImage.jpegData(compressionQuality: 0.7) {
                                await profileVM.uploadProfileImage(uid: uid, imageData: jpegData)
                            }
                        }
                    }
                }
            }
        }
    }
    
    private var profileHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 92, height: 92)
                
                if let profileImage = profileImage {
                    Image(uiImage: profileImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 92, height: 92)
                        .clipShape(Circle())
                } else if let urlString = profileVM.currentUser?.profileImageURL,
                          let url = URL(string: urlString) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 92, height: 92)
                                .clipShape(Circle())
                        default:
                            Image(systemName: "person.crop.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 92, height: 92)
                                .foregroundStyle(.blue)
                        }
                    }
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 92, height: 92)
                        .foregroundStyle(.blue)
                }
                
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        PhotosPicker(selection: $selectedItem, matching: .images) {
                            Image(systemName: "camera.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(9)
                                .background(.black.opacity(0.75))
                                .clipShape(Circle())
                        }
                    }
                }
                .frame(width: 106, height: 106)
            }
            
            Text(fullName.isEmpty ? "İsimsiz" : fullName)
                .font(.headline)
            
            Text(title.isEmpty ? "Pozisyon" : title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
    }
    
    private var departmentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Departman")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            
            Picker("Departman Seçin", selection: $selectedDepartment) {
                Text("Seçiniz").tag(nil as Department?)
                ForEach(Department.allCases, id: \.self) { dept in
                    Text(dept.rawValue).tag(dept as Department?)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
    }
    
    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Kişisel Bilgiler")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            
            fieldView("Tam Ad", text: $fullName, placeholder: "Örn: Mustafa Emir Ata")
            fieldView("Pozisyon", text: $title, placeholder: "Örn: iOS Developer")
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Tecrübe Yılı")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Stepper("\(experienceYears) Yıl", value: $experienceYears, in: 0...50)
                    .padding(12)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text("Hakkımda")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                TextEditor(text: $bio)
                    .frame(minHeight: 80)
                    .padding(10)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.black.opacity(0.06)))
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
    }
    
    private var languagesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bildiğim Diller")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            
            FlowLayout(spacing: 8) {
                ForEach(languages, id: \.self) { lang in
                    HStack(spacing: 4) {
                        Text(lang)
                            .font(.caption)
                        Button {
                            languages.removeAll { $0 == lang }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.blue.opacity(0.1))
                    .foregroundStyle(.blue)
                    .clipShape(Capsule())
                }
            }
            
            HStack {
                TextField("Dil ekle", text: $newLanguage)
                    .textFieldStyle(.plain)
                    .padding(12)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                
                Button {
                    if !newLanguage.isEmpty {
                        languages.append(newLanguage)
                        newLanguage = ""
                    }
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.blue)
                }
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
    }
    
    private var experiencesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("İş Tecrübeleri")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Button {
                    showAddExperience = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.blue)
                }
            }
            
            if workExperiences.isEmpty {
                Text("Henüz tecrübe eklenmedi")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ForEach(workExperiences) { exp in
                    ExperienceRow(experience: exp) {
                        workExperiences.removeAll { $0.id == exp.id }
                    }
                }
            }
        }
        .padding(14)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
    }
    
    private var navigationCards: some View {
        VStack(spacing: 10) {
            NavigationLink {
                InterviewHistoryView(authVM: authVM)
            } label: {
                HStack {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.title2)
                        .foregroundStyle(.purple)
                        .frame(width: 40)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mülakat Geçmişi")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Text("Katıldığınız mülakatlar ve cevaplarınız")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
            }
            .buttonStyle(.plain)
            
            NavigationLink {
                ReferencesView(authVM: authVM)
            } label: {
                HStack {
                    Image(systemName: "person.2.wave.2")
                        .font(.title2)
                        .foregroundStyle(.blue)
                        .frame(width: 40)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Referanslarım")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Text("Profesyonel referanslarınızı ekleyin")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.black.opacity(0.06)))
            }
            .buttonStyle(.plain)
        }
    }
    
    private func fieldView(_ titleText: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(titleText)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            TextField(placeholder, text: text)
                .textFieldStyle(.plain)
                .padding(12)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.black.opacity(0.06)))
        }
    }
    
    private func loadProfile() async {
        guard let uid = authVM.userSession?.uid else { return }
        do {
            try await profileVM.fetchProfile(uid: uid)
            fillDraftIfNeeded()
        } catch {}
    }
    
    private func fillDraftIfNeeded() {
        guard didFillOnce == false else { return }
        guard let u = profileVM.currentUser else { return }
        
        fullName = u.fullName ?? ""
        title = u.title ?? ""
        bio = u.bio ?? ""
        selectedDepartment = u.department
        experienceYears = u.experienceYears ?? 0
        languages = u.languages ?? []
        workExperiences = u.workExperiences ?? []
        
        didFillOnce = true
    }
    
    private func saveProfile() {
        guard let uid = authVM.userSession?.uid else { return }
        Task {
            await profileVM.saveUserProfile(
                uid: uid,
                fullName: fullName,
                department: selectedDepartment,
                title: title,
                bio: bio,
                experienceYears: experienceYears,
                languages: languages,
                workExperiences: workExperiences
            )
        }
    }
}

struct ExperienceRow: View {
    let experience: WorkExperience
    let onDelete: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(experience.position)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            Text(experience.companyName)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(experience.duration)
                .font(.caption2)
                .foregroundStyle(.secondary)
            if !experience.description.isEmpty {
                Text(experience.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(10)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct AddExperienceSheet: View {
    @Environment(\.dismiss) var dismiss
    @Binding var workExperiences: [WorkExperience]
    
    @State private var companyName = ""
    @State private var position = ""
    @State private var duration = ""
    @State private var description = ""
    
    var body: some View {
        NavigationStack {
            Form {
                TextField("Şirket Adı", text: $companyName)
                TextField("Pozisyon", text: $position)
                TextField("Süre (örn: 2020-2022)", text: $duration)
                TextField("Kısa Açıklama", text: $description)
            }
            .navigationTitle("Tecrübe Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ekle") {
                        let exp = WorkExperience(
                            companyName: companyName,
                            position: position,
                            duration: duration,
                            description: description
                        )
                        workExperiences.append(exp)
                        dismiss()
                    }
                    .disabled(companyName.isEmpty || position.isEmpty)
                }
            }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: .unspecified)
        }
    }
    
    private func arrangeSubviews(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var frames: [CGRect] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth && currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }
            frames.append(CGRect(x: currentX, y: currentY, width: size.width, height: size.height))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
        }
        
        return (CGSize(width: maxWidth, height: currentY + lineHeight), frames)
    }
}

#Preview {
    UserProfileView(authVM: AuthViewModel())
}
