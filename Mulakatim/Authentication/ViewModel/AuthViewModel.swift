//
//  AuthManager.swift
//  Mulakatim
//
//  Created by Mustafa Emir Ata on 21.01.2026.
//

import Foundation
import SwiftUI
import FirebaseAuth
import Combine
import FirebaseFirestore


enum Role{
    case admin,user
}



class AuthViewModel:ObservableObject{
    // giriş başarılı mı olacak kontrol mekanizması kuruldu
    @Published var isAuthenticated = false
    // kullanıcının aktif rolü
    @Published var cRole: Role? = nil
    @Published var message: String?=nil
    
    private var db = Firestore.firestore()
    
    func login(email:String,password:String,selectedRole:Role){
        Auth.auth().signIn(withEmail: email,password: password){
            result,error in
            if let error = error{
                self.message=error.localizedDescription
                return
            }
            
            guard let uid = result?.user.uid else {
                self.message = "Kullanıcı bilgisi alınamadı."
                return
            }
            
            // Giriş başarılı olduktan sonra rolü doğrula
            self.verifyRole(uid: uid, selectedRole: selectedRole)
        }
    }
    
    func logout() throws {
        try Auth.auth().signOut()
        self.isAuthenticated = false
        self.cRole = nil
    }
    
    func verifyRole(uid:String,selectedRole:Role){
        db.collection("users").document(uid).getDocument{
            document,error in
            if let document=document, document.exists{
                let data=document.data()
                let roleDb=data!["role"] as? String ?? ""
                
                // roller eşleşiyor mu?
                if(selectedRole == .admin && roleDb == "admin") ||
                    (selectedRole == .user && roleDb == "user"){
                    self.cRole=selectedRole
                    // atama yap ve doğrulamayı tamamla
                    self.isAuthenticated=true
                }
                // doğrulama olmadıysa
                else{
                    do{
                        try Auth.auth().signOut()
                        self.message="Girdiğiniz e-posta doğrulanamadı."
                    }catch let signOutError{
                        self.message="Çıkışta hata oldu. \(signOutError.localizedDescription)"
                        
                    }
                }
            }else{
                self.message = "Kayıt bulunamadı."
            }
        }
    }
    
}
