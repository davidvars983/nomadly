import Foundation
import MapKit
import Combine

@MainActor
final class RideMapViewModel: ObservableObject {

    // ── Map state ────────────────────────────────────────────
    @Published var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: -33.8688, longitude: 151.2093), // Sydney default
        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
    )
    @Published var isFollowingUser = true

    // ── Rider state ──────────────────────────────────────────
    @Published var riders: [RiderLocation] = []
    @Published var groupCenterCoordinate: CLLocationCoordinate2D?

    // ── Ride metadata ────────────────────────────────────────
    @Published var ride: Ride?
    @Published var isConnected = false
    @Published var elapsedSeconds: Int = 0

    // ── HUD ──────────────────────────────────────────────────
    @Published var mySpeedKmh: Double = 0
    @Published var distanceTravelledKm: Double = 0

    // ── Dependencies ─────────────────────────────────────────
    let locationService = LocationService.shared
    let realtimeService = RideRealtimeService()

    private var cancellables = Set<AnyCancellable>()
    private var timerTask: Task<Void, Never>?
    private var startLocation: CLLocation?
    private var lastLocation: CLLocation?
    private var totalDistanceMetres: Double = 0

    // MARK: - Start / Stop

    func startRide(_ ride: Ride, userId: UUID, displayName: String) async {
        self.ride = ride
        locationService.requestPermission()
        locationService.startTracking()

        // Wire speed from location service → HUD
        locationService.$speedKmh
            .assign(to: &$mySpeedKmh)

        // Update region when user moves (while following)
        locationService.$location
            .compactMap { $0 }
            .sink { [weak self] loc in
                guard let self else { return }
                self.updateDistance(newLocation: loc)
                if self.isFollowingUser {
                    self.region.center = loc.coordinate
                }
            }
            .store(in: &cancellables)

        // Mirror realtime riders → local array
        realtimeService.$riderLocations
            .map { dict in Array(dict.values).sorted { $0.displayName < $1.displayName } }
            .assign(to: &$riders)

        realtimeService.$riderLocations
            .map { dict -> CLLocationCoordinate2D? in
                let coords = dict.values.map { $0.coordinate }
                guard !coords.isEmpty else { return nil }
                let avgLat = coords.map(\.latitude).reduce(0, +) / Double(coords.count)
                let avgLng = coords.map(\.longitude).reduce(0, +) / Double(coords.count)
                return CLLocationCoordinate2D(latitude: avgLat, longitude: avgLng)
            }
            .assign(to: &$groupCenterCoordinate)

        realtimeService.$isConnected
            .assign(to: &$isConnected)

        await realtimeService.join(rideId: ride.id)
        realtimeService.startBroadcasting(
            rideId: ride.id,
            userId: userId,
            displayName: displayName,
            locationService: locationService
        )

        startTimer()
    }

    func endRide() async {
        timerTask?.cancel()
        realtimeService.stopBroadcasting()
        await realtimeService.leave()
        locationService.stopTracking()
        cancellables.removeAll()
    }

    // MARK: - Map controls

    func recenterOnUser() {
        guard let loc = locationService.location else { return }
        isFollowingUser = true
        region.center = loc.coordinate
    }

    func recenterOnGroup() {
        guard let center = groupCenterCoordinate else { return }
        isFollowingUser = false
        withAnimation { region.center = center }
    }

    func userDraggedMap() {
        isFollowingUser = false
    }

    // MARK: - Helpers

    private func startTimer() {
        elapsedSeconds = 0
        timerTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                elapsedSeconds += 1
            }
        }
    }

    private func updateDistance(newLocation: CLLocation) {
        if let last = lastLocation {
            totalDistanceMetres += newLocation.distance(from: last)
            distanceTravelledKm = totalDistanceMetres / 1000
        }
        lastLocation = newLocation
    }

    var formattedElapsed: String {
        let h = elapsedSeconds / 3600
        let m = (elapsedSeconds % 3600) / 60
        let s = elapsedSeconds % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%02d:%02d", m, s)
    }
}
