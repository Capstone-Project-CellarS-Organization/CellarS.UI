//
//  CellarS_UIApp.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

@main
struct CellarS_UIApp: App {
    @StateObject private var authStore = AuthStore()
    
    var body: some Scene {
        WindowGroup {
            //AuthContainerView()
                //.environmentObject(authStore)
                //.onOpenURL {url in
                    //Task{
                        //await authStore.handleHostedAuthCallback(url: url)
                    //}
                //}
            ReadingView()
                .environmentObject(authStore)
            
        }
    }
}
