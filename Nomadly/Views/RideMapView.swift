import SwiftUI
import MapKit

struct RideMapView: View {
    let ride: Ride
    let userId: UUID
    let displayName: String

    @StateObject private var vm = RideMapViewModel()
    @State private var showEndConfirm = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .top) {
            // ── Map ──────────────────────────────────────────
            Map(coordinateRegion: $vm.region,
                showsUserLocation: true,
                userTrackingMode: .constant(vm.isFollowingUser ? .follow : .none),
                annotationItems: vm.riders) { rider in
                    MapAnnotation(coordinate: rider.coordinate) {
                        RiderMarkerView(rider: rider, isCurrentUser: rider.userId == userId)
                    }
            }
            .ignoresSafeArea()
            .gesture(DragGesture().onChanged { _ in vm.userDraggedMap() })

            // ── HUD overlay ──────────────────────────────────
            RideHUDView(vm: vm) {
                showEndConfirm = true
            }

            // ── Floating controls ────────────────────────────
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(spacing: 10) {
                        MapFAB(icon: "location.fill", help: "My location") {
                            vm.recenterOnUser()
                        }
                        MapFAB(icon: "person.3.fill", help: "Group centre") {
                            vm.recenterOnGroup()
                        }
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 90) // above the stat strip
                }
            }
        }
        .navigationBarHidden(true)
        .task {
            await vm.startRide(ride, userId: userId, displayName: displayName)
        }
        .confirmationDialog("End this ride?", isPresented: $showEndConfirm, titleVisibility: .visible) {
            Button("End Ride", role: .destructive) {
                Task {
                    await vm.endRide()
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// Simple floating action button
private struct MapFAB: View {
    let icon: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.accent)
                .frame(width: 44, height: 44)
                .background(.ultraThickMaterial, in: Circle())
                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        }
        .accessibilityLabel(help)
    }
}
