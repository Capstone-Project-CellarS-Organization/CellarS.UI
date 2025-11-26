//
//  ContentView.swift
//  CellarS.UI
//
//  Created by Astor Song on 2025-10-21.
//

import SwiftUI

//struct ContentView: View {
    //@StateObject private var auth = AuthStore()

    //var body: some View {
        //Group {
            //if auth.isAuthenticated {
                //NavigationTabView()
            //} else {
                //AuthContainerView()
            //}
        //}
        //.environmentObject(auth)
    //}
//}

struct ContentView: View {
    var body: some View {
        ReadingView()
    }
}


#Preview {
    ContentView()
}
