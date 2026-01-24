//
//  MainView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//
import SwiftUI



struct MainView: View {
    @StateObject var vm = AuthViewModel()

    // vm içindeki isAuthenticated değişincce yönlendirmeleri yap
    var body: some View {
        Group {
            if vm.isAuthenticated {
                if vm.cRole == .user {
                    UserHomeView(viewModel: vm)
                } else if vm.cRole == .admin {
                    AdminHomeView(viewModel: vm)
                }
            } else {
                LoginView(vm: vm)
            }
        }
    }
}


#Preview {
    MainView()
}
