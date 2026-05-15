import SwiftUI

@main
struct NomadlyApp: App {
    var body: some Scene {
        WindowGroup {
            RideListView()
                .preferredColorScheme(.dark)
        }
    }
}
