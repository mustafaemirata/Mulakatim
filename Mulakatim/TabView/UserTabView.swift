//
//  UserTabView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 23.01.2026.
//

import SwiftUI

struct UserTabView: View {
    @ObservedObject var viewModel: AuthViewModel
    @State private var selectedTab: Tab = .home

    enum Tab { case home, search, profile }

    var body: some View {
        TabView(selection: $selectedTab) {

            UserHomeView(viewModel: AuthViewModel())
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(Tab.home)

            UserSearchView(authVM: AuthViewModel())
                .tabItem { Label("Search", systemImage: "magnifyingglass") }
                .tag(Tab.search)

            UserProfileView(authVM: viewModel)
                           .tabItem { Label("Profil", systemImage: "person.fill") }
                           .tag(Tab.profile)
        }
    }
}

#Preview {
    UserTabView(viewModel: AuthViewModel())
}
