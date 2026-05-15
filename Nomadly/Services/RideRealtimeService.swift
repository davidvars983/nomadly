import Foundation
import Supabase

// Broadcasts the current user's location and streams all riders' locations
// for a given ride using Supabase Realtime.
@MainActor
final class RideRealtimeService: ObservableObject {
    @Published private(set) var riderLocations: [UUID: RiderLocation] = [:]
    @Published private(set) var isConnected = false

    private var channel: RealtimeChannelV2?
    private var broadcastTask: Task<Void, Never>?
    private var currentRideId: UUID?

    // MARK: - Join / Leave

    func join(rideId: UUID) async {
        currentRideId = rideId

        // Fetch existing locations first so the map isn't empty on join
        await fetchInitialLocations(rideId: rideId)

        let ch = supabase.realtimeV2.channel("ride-\(rideId)")

        // Subscribe to all postgres changes on rider_locations for this ride
        let changes = ch.postgresChange(
            AnyAction.self,
            schema: "public",
            table: "rider_locations",
            filter: "ride_id=eq.\(rideId.uuidString.lowercased())"
        )

        await ch.subscribe { [weak self] state, _ in
            Task { @MainActor in
                self?.isConnected = (state == .subscribed)
            }
        }

        channel = ch

        // Process incoming realtime events
        Task {
            for await action in changes {
                await handleRealtimeAction(action)
            }
        }
    }

    func leave() async {
        broadcastTask?.cancel()
        broadcastTask = nil
        if let ch = channel {
            await ch.unsubscribe()
        }
        channel = nil
        riderLocations = [:]
        isConnected = false
        currentRideId = nil
    }

    // MARK: - Broadcasting own location

    func startBroadcasting(
        rideId: UUID,
        userId: UUID,
        displayName: String,
        locationService: LocationService
    ) {
        broadcastTask?.cancel()
        broadcastTask = Task {
            while !Task.isCancelled {
                guard let loc = locationService.location else {
                    try? await Task.sleep(for: .seconds(3))
                    continue
                }

                let payload: [String: AnyJSON] = [
                    "ride_id":      .string(rideId.uuidString.lowercased()),
                    "user_id":      .string(userId.uuidString.lowercased()),
                    "display_name": .string(displayName),
                    "lat":          .double(loc.coordinate.latitude),
                    "lng":          .double(loc.coordinate.longitude),
                    "heading":      .double(locationService.heading?.trueHeading ?? 0),
                    "speed_kmh":    .double(locationService.speedKmh),
                    "updated_at":   .string(ISO8601DateFormatter().string(from: Date()))
                ]

                do {
                    try await supabase
                        .from("rider_locations")
                        .upsert(payload)
                        .execute()
                } catch {
                    // Non-fatal: location update will retry next cycle
                }

                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    func stopBroadcasting() {
        broadcastTask?.cancel()
        broadcastTask = nil
    }

    // MARK: - Private helpers

    private func fetchInitialLocations(rideId: UUID) async {
        do {
            let locations: [RiderLocation] = try await supabase
                .from("rider_locations")
                .select()
                .eq("ride_id", value: rideId.uuidString.lowercased())
                .execute()
                .value
            for loc in locations {
                riderLocations[loc.userId] = loc
            }
        } catch {
            // Map starts empty; realtime will fill it in
        }
    }

    private func handleRealtimeAction(_ action: AnyAction) async {
        switch action {
        case .insert(let row):
            if let loc = try? row.decodeRecord(as: RiderLocation.self, decoder: .init()) {
                riderLocations[loc.userId] = loc
            }
        case .update(let row):
            if let loc = try? row.decodeRecord(as: RiderLocation.self, decoder: .init()) {
                riderLocations[loc.userId] = loc
            }
        case .delete(let row):
            if let loc = try? row.decodeOldRecord(as: RiderLocation.self, decoder: .init()) {
                riderLocations.removeValue(forKey: loc.userId)
            }
        default:
            break
        }
    }
}
