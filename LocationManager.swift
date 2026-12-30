import Foundation
import CoreLocation

@MainActor
final class DeviceLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var coordinate: CLLocationCoordinate2D?
    @Published var message = "Location permission not requested"
    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func requestLocation() {
        guard CLLocationManager.locationServicesEnabled() else {
            message = "Location Services are disabled in Settings"
            return
        }
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied:
            message = "Location permission denied. Enable it in Settings."
        case .restricted:
            message = "Location access is restricted on this device."
        @unknown default:
            message = "Unknown location permission state"
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            message = "Getting current location…"
            manager.requestLocation()
        case .denied:
            message = "Location permission denied"
        case .restricted:
            message = "Location access restricted"
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        coordinate = location.coordinate
        message = "Location found · ±\(Int(location.horizontalAccuracy)) m"
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        message = "Location error: \(error.localizedDescription)"
    }
}
