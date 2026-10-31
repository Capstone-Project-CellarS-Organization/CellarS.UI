import SwiftUI

struct PublisherProfileView: View {
    var body: some View {
        AccountLogoutView(roleTitle: "Publisher")
    }
}

#Preview {
    PublisherProfileView()
        .environmentObject(AuthStore())
}
