import SwiftUI
import MapKit

// Floating rider marker shown on the live map
struct RiderMarkerView: View {
    let rider: RiderLocation
    let isCurrentUser: Bool

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                Circle()
                    .fill(isCurrentUser ? Color.accent : Color.riderBlue)
                    .frame(width: 36, height: 36)
                    .shadow(color: .black.opacity(0.25), radius: 4, y: 2)

                // Heading arrow (only if we have a valid heading)
                if let heading = rider.heading, heading >= 0 {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(heading))
                } else {
                    Image(systemName: "figure.outdoor.cycle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }

            // Name tag
            Text(rider.displayName)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(
                    Capsule().fill(isCurrentUser ? Color.accent : Color.riderBlue)
                )
                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
        }
        .opacity(rider.isStale ? 0.4 : 1)
        .animation(.easeInOut(duration: 0.3), value: rider.isStale)
    }
}

// Pale triangle pointing at the group centre
struct GroupCenterMarkerView: View {
    var body: some View {
        Image(systemName: "person.3.fill")
            .font(.system(size: 20))
            .foregroundStyle(Color.accent)
            .padding(8)
            .background(.ultraThinMaterial, in: Circle())
            .shadow(radius: 4)
    }
}

extension Color {
    static let accent     = Color("AccentColor")           // defined in Assets
    static let riderBlue  = Color(red: 0.18, green: 0.53, blue: 0.95)
    static let midnight   = Color(red: 0.06, green: 0.07, blue: 0.12)
}
