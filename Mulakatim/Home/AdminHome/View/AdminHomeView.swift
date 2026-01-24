import SwiftUI

struct AdminHomeView: View {
    @ObservedObject var viewModel: AuthViewModel
    
    var body: some View {
        TabView {
            NavigationStack {
                VStack(spacing: 20) {
                    headerSection
                    
                    Divider()
                        .padding(.horizontal, 40)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("İlanlarım")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        AdminJobPostingsView(authVM: viewModel)
                            .frame(maxHeight: 250)
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Başvurular")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        AdminApplicationsView(authVM: viewModel)
                            .frame(maxHeight: 250)
                    }
                    
                    Spacer()
                }
                .navigationTitle("Ana Sayfa")
                .toolbar {
                    Button {
                        viewModel.logout()
                    } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .tabItem {
                Label("Ana Sayfa", systemImage: "house")
            }
            
            NavigationStack {
                AdminInterviewsView(authVM: viewModel)
                    .navigationTitle("Mülakatlar")
            }
            .tabItem {
                Label("Mülakatlar", systemImage: "calendar")
            }
            
            CandidateComparisonView(authVM: viewModel)
                .tabItem {
                    Label("Karşılaştır", systemImage: "chart.bar.doc.horizontal")
                }
            
            AIReportView(authVM: viewModel)
                .tabItem {
                    Label("AI Rapor", systemImage: "sparkles")
                }
            
            AdminProfileView(authVM: viewModel)
                .tabItem {
                    Label("Profil", systemImage: "person")
                }
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "building.2.fill")
                .font(.system(size: 50))
                .foregroundStyle(.blue)
            
            Text("İşveren Paneli")
                .font(.title.weight(.bold))
            
            Text("İlanlarınızı yönetin, başvuruları inceleyin ve mülakatları planlayın.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.top, 30)
    }
}

#Preview {
    AdminHomeView(viewModel: AuthViewModel())
}
