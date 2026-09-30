import SwiftUI

struct AccountViewMinimal: View {
    @EnvironmentObject private var auth: AuthStore

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text(auth.name ?? "Account")
                    .font(.title3.bold())

                Text(auth.email ?? "")
                    .foregroundStyle(.secondary)

                Text(auth.role.rawValue)
                    .font(.caption)

                Button("Log out") {
                    Task {
                        await auth.logout()
                    }
                }
                .buttonStyle(.bordered)

                Spacer()
            }
            .padding()
            .navigationTitle("Account")
        }
    }
}
