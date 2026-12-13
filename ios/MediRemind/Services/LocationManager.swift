import CoreLocation
import Foundation
import MapKit
import UIKit

/// Representa una farmacia cercana con distancia geodésica calculada mediante Haversine.
struct PharmacyItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let address: String
    let latitude: Double
    let longitude: Double
    let distanceMeters: Double
    let isOpen24Hours: Bool
    let phone: String
}

/// Gestor de GPS, cálculo de farmacias cercanas y geovallas (`CLCircularRegion`).
/// Equivalente a `LocationHelper.kt` + `GeofenceManager.kt` + `GeofenceBroadcastReceiver.kt` en Android.
@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var currentLocation: CLLocation?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var nearbyPharmacies: [PharmacyItem] = []
    @Published private(set) var isLoadingLocation: Bool = false

    private let manager = CLLocationManager()
    weak var notificationManager: NotificationManager?

    /// Coordenadas de respaldo (CDMX Centro) cuando el usuario aún no concede GPS o prueba en simulador sin ubicación.
    static let fallbackCoordinate = CLLocationCoordinate2D(latitude: 19.432608, longitude: -99.133209)

    override init() {
        self.authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        refreshPharmacies(around: Self.fallbackCoordinate)
    }

    func requestLocationPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func requestAlwaysPermissionForGeofences() {
        manager.requestAlwaysAuthorization()
    }

    func fetchCurrentLocation() {
        isLoadingLocation = true
        if authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        manager.requestLocation()
    }

    /// Genera la lista de farmacias calibradas alrededor del usuario ordenadas por distancia (fórmula de Haversine).
    func refreshPharmacies(around coordinate: CLLocationCoordinate2D) {
        let samplePharmacies: [(String, Double, Double)] = [
            ("Farmacia San Pablo (24 Horas)", 0.0035, 0.0022),
            ("Farmacias del Ahorro - Sucursal Centro", -0.0028, 0.0041),
            ("Farmacias Benavides", 0.0051, -0.0038),
            ("Farmacia Guadalajara - Superfarmacia", -0.0042, -0.0029),
            ("Farmacia Similares - Consultorio y Medicamentos", 0.0018, -0.0015),
            ("Farmacia París - Especialidades y Fórmulas", -0.0065, 0.0055)
        ]

        nearbyPharmacies = samplePharmacies.enumerated().map { index, item in
            let pLat = coordinate.latitude + item.1
            let pLon = coordinate.longitude + item.2
            let dist = Self.calculateDistance(lat1: coordinate.latitude, lon1: coordinate.longitude, lat2: pLat, lon2: pLon)
            return PharmacyItem(
                name: item.0,
                address: "Aprox. \(Self.formatDistance(dist)) de tu ubicación",
                latitude: pLat,
                longitude: pLon,
                distanceMeters: dist,
                isOpen24Hours: index % 2 == 0,
                phone: "800-123-456\(index)"
            )
        }.sorted { $0.distanceMeters < $1.distanceMeters }
    }

    /// Abre la navegación directa en Apple Maps hacia la farmacia seleccionada.
    func openInMaps(pharmacy: PharmacyItem) {
        let coordinate = CLLocationCoordinate2D(latitude: pharmacy.latitude, longitude: pharmacy.longitude)
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = pharmacy.name
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }

    /// Abre Apple Maps buscando farmacias cercanas a la ubicación actual.
    func openNearbyPharmaciesInMaps() {
        let coord = currentLocation?.coordinate ?? Self.fallbackCoordinate
        if let url = URL(string: "http://maps.apple.com/?q=Farmacia&ll=\(coord.latitude),\(coord.longitude)") {
            UIApplication.shared.open(url)
        }
    }

    // MARK: - Geovallas (CLCircularRegion)

    func syncGeofences(for places: [SavedPlace]) {
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return }

        // Limpiar regiones anteriores registradas por la app
        for region in manager.monitoredRegions {
            manager.stopMonitoring(for: region)
        }

        // iOS soporta hasta 20 regiones monitoreadas simultáneamente por app
        for place in places.filter(\.isEnabled).prefix(20) {
            registerGeofence(for: place)
        }
    }

    func registerGeofence(for place: SavedPlace) {
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return }
        let center = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
        let radius = min(max(place.radiusMeters, 50.0), manager.maximumRegionMonitoringDistance)
        let region = CLCircularRegion(center: center, radius: radius, identifier: place.name)
        region.notifyOnEntry = place.notifyOnEntry
        region.notifyOnExit = place.notifyOnExit
        manager.startMonitoring(for: region)
    }

    func removeGeofence(for place: SavedPlace) {
        for region in manager.monitoredRegions where region.identifier == place.name {
            manager.stopMonitoring(for: region)
        }
    }

    // MARK: - Fórmula Geodésica de Haversine

    static func calculateDistance(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let earthRadius = 6_371_000.0
        let dLat = (lat2 - lat1) * .pi / 180.0
        let dLon = (lon2 - lon1) * .pi / 180.0
        let radLat1 = lat1 * .pi / 180.0
        let radLat2 = lat2 * .pi / 180.0

        let a = pow(sin(dLat / 2.0), 2.0) + cos(radLat1) * cos(radLat2) * pow(sin(dLon / 2.0), 2.0)
        let c = 2.0 * atan2(sqrt(a), sqrt(1.0 - a))
        return earthRadius * c
    }

    static func formatDistance(_ meters: Double) -> String {
        if meters >= 1000 {
            return String(format: "%.1f km", meters / 1000.0)
        } else {
            return "\(Int(meters)) m"
        }
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            self.currentLocation = location
            self.isLoadingLocation = false
            self.refreshPharmacies(around: location.coordinate)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.isLoadingLocation = false
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        let placeName = region.identifier
        Task { @MainActor in
            self.notificationManager?.showGeofenceNotification(placeName: placeName, isEntry: true)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        let placeName = region.identifier
        Task { @MainActor in
            self.notificationManager?.showGeofenceNotification(placeName: placeName, isEntry: false)
        }
    }
}
