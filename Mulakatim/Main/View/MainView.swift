//
//  MainView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//
import SwiftUI

struct MainView: View {
    @StateObject var viewModel = AuthViewModel()    
    @State private var showLogin = false
    @State private var targetRole: Role = .user
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if viewModel.isAuthenticated {
                    // daha önce oturum açıldıysa yönelndrimeleri yap
                    if viewModel.cRole == .admin {
                        AdminHomeView(viewModel: viewModel)
                    } else {
                        UserHomeView(viewModel: viewModel)
                    }
                } else {
                    // nil değer geldiyse seçim göster
                    VStack(spacing: 30) {
                        Image(systemName: "person.badge.shield.checkmark")
                            .font(.system(size: 80))
                            .foregroundStyle(.blue)
                        
                        Text("Mülakatım")
                            .font(.largeTitle).bold()
                        
                        Text("Devam etmek için giriş tipini seçiniz")
                            .foregroundStyle(.secondary)
                        
                        VStack(spacing: 15) {
                            Button {
                                targetRole = .admin
                                showLogin = true
                            } label: {
                                Label("Admin Olarak Giriş", systemImage: "lock.shield")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            
                            Button {
                                targetRole = .user
                                showLogin = true
                            } label: {
                                Label("Aday Olarak Giriş", systemImage: "person.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding()
            .onChange(of: viewModel.isAuthenticated) { oldValue, newValue in
                if newValue {
                    showLogin = false
                }
            }
            .sheet(isPresented: $showLogin) {
                switch targetRole {
                case .admin:
                    AdminLoginView(viewModel: viewModel)
                case .user:
                    UserLoginView(vm: viewModel)
                }
            }
        }
    }
}

#Preview {
    MainView()
}
