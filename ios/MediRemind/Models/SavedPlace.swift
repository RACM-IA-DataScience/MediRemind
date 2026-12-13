import Foundation
import SwiftData

/// Representa un lugar de interés para alertas geolocalizadas por geovalla (Casa, Trabajo, etc.).
/// Equivalente a `SavedPlaceEntity.kt` en Android.
@Model
final class SavedPlace {
    @Attribute(.unique) var id: UUID
    var name: String
    var address: String
    var latitude: Double
    var longitude: Double
    var radiusMeters: Double
    var notifyOnEntry: Bool
    var notifyOnExit: Bool
    var isEnabled: Bool

    init(
        id: UUID = UUID(),
        name: String,
        address: String = "",
        latitude: Double,
        longitude: Double,
        radiusMeters: Double = 150.0,
        notifyOnEntry: Bool = true,
        notifyOnExit: Bool = false,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.address = address
        self.latitude = latitude
        self.longitude = longitude
        self.radiusMeters = radiusMeters
        self.notifyOnEntry = notifyOnEntry
        self.notifyOnExit = notifyOnExit
        self.isEnabled = isEnabled
    }
}
