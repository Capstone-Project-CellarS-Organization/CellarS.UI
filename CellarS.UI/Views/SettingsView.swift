//
//  SettingsView.swift
//  CellarS.UI
//
//  Created by Ayat Al-Azzawi on 2025-10-26.
//

//import SwiftUI

/*struct SettingsView: View {
    
 //for now this is empty because it has not been discussed but the implementation I am thinking of going for should contain:
    /*
     1.)Payment Information/ subscription plan
     2.)an option to disable or delete the account
     3.)account summary?
     4.)preferences for text fonts etc.
     5.)notifications enabling/ disabling

     */
}*/

import SwiftUI

struct SettingsView: View {
    @State private var selection = 0
    
    var body: some View {
        ZStack {
            Color(hex: 0xB7F9F5)
                .edgesIgnoringSafeArea(.top)
            
            VStack {
                ScrollView {
                    
                    // Appearance
                    VStack {
                        Text("Appearance")
                            .font(.title2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        Picker(selection: $selection, label: Text("Appearance")) {
                            Text("Automatic").tag(0)
                            Text("Light").tag(1)
                            Text("Dark").tag(2)
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding()
                    
                    // Text size
                    VStack {
                        Text("Text Size")
                            .font(.title2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        Slider(value: .constant(25), in: 1...100) {
                            
                        } minimumValueLabel: {
                            Text("T")
                        } maximumValueLabel: {
                            Text("T")
                                .font(.title)
                        }
                    }
                    .padding()
                    
                    // Other settings
                    VStack {
                        Text("Other settings")
                            .font(.title2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        VStack {
                            
                            Button(action: {
                                
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "wallet.bifold")
                                        .font(.headline)
                                    Text("My Payment")
                                        .font(.headline)
                                }
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            
                            Button(action: {
                                
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "square.and.arrow.down")
                                        .font(.headline)
                                    Text("My Download")
                                        .font(.headline)
                                }
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            
                            Button(action: {
                                
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "text.page.badge.magnifyingglass")
                                        .font(.headline)
                                    Text("Reader's Guide")
                                        .font(.headline)
                                }
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            
                            Button(action: {
                                
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "questionmark.circle.dashed")
                                        .font(.headline)
                                    Text("Frequently Asked Questions")
                                        .font(.headline)
                                }
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            
                            Button(action: {
                                
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "icloud.and.arrow.up")
                                        .font(.headline)
                                    Text("Cloud Sync")
                                        .font(.headline)
                                }
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            
                            Button(action: {
                                
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "rectangle.portrait.and.arrow.right")
                                        .font(.headline)
                                    Text("Log Out")
                                        .font(.headline)
                                }
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                        }
                    }
                    .padding()
                }
            }
            .padding(25)
        }
    }
}

#Preview {
    SettingsView()
}
