//
//  LoginView.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//
import SwiftUI

struct LoginView: View {
    @ObservedObject var vm: AuthViewModel
    
    @State private var email = ""
    @State private var password = ""
    @State private var selectedRole: Role = .user
    
    var body: some View {
        NavigationStack { 
            VStack(spacing: 20) {
                // Logo ve Başlık
                Image(systemName: "person.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)
                
                Text(selectedRole == .admin ? "Yönetici Girişi" : "Aday Girişi")
                    .font(.title).bold()
                
                // Rol Seçici
                Picker("Giriş Türü", selection: $selectedRole) {
                    Text("Aday").tag(Role.user)
                    Text("Yönetici").tag(Role.admin)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                // Giriş Alanları
                VStack(alignment: .leading, spacing: 12) {
                    TextField("E-posta Adresiniz", text: $email)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.emailAddress)
                        .loginFieldStyle(icon: "envelope.fill")
                    
                    SecureField("Şifreniz", text: $password)
                        .loginFieldStyle(icon: "lock.fill")
                }
                .padding(.horizontal)
                
                // Hata Mesajı
                if let errorMessage = vm.message {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                // Giriş Butonu
                Button {
                    Task{
                        await  vm.login(email: email, password: password, selectedRole: selectedRole)
                    }
                   
                } label: {
                    Text("Giriş Yap")
                        .frame(maxWidth: .infinity)
                        .bold()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
                
                // Kayıt Ol Yönlendirmesi (Sadece adaylar için)
                if selectedRole == .user {
                    HStack {
                        Text("Bir hesabın yok mu?")
                            .foregroundColor(.secondary)
                        
                        NavigationLink {
                            RegisterView(vm: vm) // RegisterView'a gider
                        } label: {
                            Text("Kayıt Ol")
                                .bold()
                                .foregroundColor(.blue)
                        }
                    }
                    .font(.subheadline)
                    .padding(.top, 10)
                }
                
                Spacer()
            }
            .padding(.top, 40)
        }
    }
}

#Preview {
    LoginView(vm: AuthViewModel())
}
