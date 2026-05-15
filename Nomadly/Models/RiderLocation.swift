import Foundation
import CoreLocation
import MapKit

struct RiderLocation: Identifiable, Codable, Equatable {
    let rideId: UUID
    let userId: UUID
    var displayName: String
    var lat: Double
    var lng: Double
    var heading: Double?
    var speedKmh: Double?
    var updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case rideId      = "ride_id"
        case userId      = "user_id"
        case displayName = "display_name"
        case lat, lng, heading
        case speedKmh    = "speed_kmh"
        case updatedAt   = "updated_at"
    }

    var id: UUID { userId }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }

    var isStale: Bool {
        Date().timeIntervalSince(updatedAt) > 30
    }
}

// MapKit annotation wrapper
final class RiderAnnotation: NSObject, MKAnnotation {
    let rider: RiderLocation

    @objc dynamic var coordinate: CLLocationCoordinate2D
    var title: String? { rider.displayName }
    var subtitle: String? {
        guard let kmh = rider.speedKmh else { return nil }
        return String(format: "%.0f km/h", kmh)
    }

    init(rider: RiderLocation) {
        self.rider = rider
        self.coordinate = rider.coordinate
    }

    func update(from updated: RiderLocation) {
        coordinate = updated.coordinate
    }
}
