import SwiftUI

struct UserHomeView: View {
    @ObservedObject var viewModel: AuthViewModel
    
    var body: some View {
        TabView {
            NavigationStack {
                VStack(spacing: 20) {
                    VStack(spacing: 16) {
                        Text("Hoş Geldiniz")
                            .font(.title.weight(.bold))
                        
                        Text("İş arayın, başvurun ve mülakatlarınızı takip edin.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)
                    
                    Divider()
                        .padding(.horizontal, 40)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Başvurularım")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        UserApplicationsView(authVM: viewModel)
                            .frame(maxHeight: 180)
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Mülakatlarım")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        UserInterviewsView(authVM: viewModel)
                            .frame(maxHeight: 180)
                    }
                    
                    InterviewResultsView(authVM: viewModel)
                        .frame(maxHeight: 220)
                    
                    Spacer()
                }
                .navigationTitle("Ana Sayfa")
            }
            .tabItem {
                Label("Ana Sayfa", systemImage: "house")
            }
            
            UserSearchView(authVM: viewModel)
                .tabItem {
                    Label("İş Ara", systemImage: "magnifyingglass")
                }
            
            UserProfileView(authVM: viewModel)
                .tabItem {
                    Label("Profil", systemImage: "person")
                }
        }
    }
}

#Preview {
    UserHomeView(viewModel: AuthViewModel())
}
