import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthStore
    @Binding var showSignUp: Bool
    
    var body: some View {
        ZStack {
            Color(hex: 0xF3F1EE)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Logo + title
                VStack(spacing: 12) {
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 300, height: 300)
                    
                    Text("Welcome to CellarS")
                        .font(.title.bold())
                    
                    Text("Sign in to continue exploring your library, track your reading, and discover new books.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .padding(.top, 40)
                
                Spacer()
                
                // Log in button
                Button {
                    auth.startLoginHostedUI()
                } label: {
                    Text("Log In")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(15)
                }
                .padding(.horizontal, 24)
                
                // Sign up link
                HStack(spacing: 4) {
                    Text("Don't have an account?")
                        .foregroundColor(.secondary)
                    Button("Click here") {
                        showSignUp = true
                    }
                }
                .font(.subheadline)
                
                Spacer()
            }
        }
    }
}

#Preview {
    @Previewable @State var showSignUp = false
    LoginView(showSignUp: $showSignUp)
        .environmentObject(AuthStore())
}
