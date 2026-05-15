import Foundation
import CoreLocation

struct Ride: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    let createdBy: UUID
    var status: RideStatus
    var meetLat: Double?
    var meetLng: Double?
    var meetAddress: String?
    var scheduledAt: Date?
    var maxRiders: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id, name, status
        case createdBy    = "created_by"
        case meetLat      = "meet_lat"
        case meetLng      = "meet_lng"
        case meetAddress  = "meet_address"
        case scheduledAt  = "scheduled_at"
        case maxRiders    = "max_riders"
        case createdAt    = "created_at"
    }

    var meetCoordinate: CLLocationCoordinate2D? {
        guard let lat = meetLat, let lng = meetLng else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
}

enum RideStatus: String, Codable {
    case waiting, active, ended
}
