//
//  AccountViewMinimal.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-10-26.
//shows current logged in users info and provides a little logout button that resets authentication

import SwiftUI

struct AccountViewMinimal: View {
    @EnvironmentObject var auth: AuthStore
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                /*
                 if let u = auth.role { //check if someone is currently signed in
                 VStack(spacing: 4) {
                 Text(u.name).font(.title3).bold() //show their name
                 Text(u.email).font(.subheadline).foregroundStyle(.secondary) //show their email
                 Text(u.role.rawValue).font(.caption) //show theor role
                 }
                 } else {
                 Text("Not signed in").foregroundStyle(.secondary)
                 }
                 
                 Button("Logout") {  //logout button, will throw you back into sign in page since contentView is listening for auth.isAuthenticated
                 auth.isAuthenticated = false
                 auth.currentUser = nil
                 }
                 .buttonStyle(.bordered)
                 
                 Spacer()
                 }
                 .padding()
                 .navigationTitle("Account")
                 */
            }
        }
    }
}
