import SwiftUI

struct AdminProfileView: View {
    var body: some View {
        AccountLogoutView(roleTitle: "Administrator")
    }
}

#Preview {
    AdminProfileView()
        .environmentObject(AuthStore())
}
