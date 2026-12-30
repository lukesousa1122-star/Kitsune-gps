import Foundation
import CoreLocation

struct Place: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var latitude: Double
    var longitude: Double
}

@MainActor
final class LocationStore: ObservableObject {
    @Published var selected: CLLocationCoordinate2D?
    @Published var status = "Location permission not requested"
    @Published var saved: [Place] = []
    @Published var recent: [Place] = []
    @Published var isPreviewing = false

    private let defaults = UserDefaults.standard
    private let savedKey = "kitsune.saved.v1"
    private let recentKey = "kitsune.recent.v1"

    init() {
        saved = decode([Place].self, key: savedKey) ?? []
        recent = decode([Place].self, key: recentKey) ?? []
        if let place = decode(Place.self, key: "kitsune.selected.v1") {
            selected = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
        }
    }

    var coordinateText: String {
        guard let c = selected else { return "—" }
        return String(format: "%.6f, %.6f", c.latitude, c.longitude)
    }

    func set(latitude: Double, longitude: Double, name: String = "Selected location") {
        guard latitude.isFinite, longitude.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude) else { return }
        selected = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let p = Place(name: name, latitude: latitude, longitude: longitude)
        defaults.set(try? JSONEncoder().encode(p), forKey: "kitsune.selected.v1")
        recent.removeAll { abs($0.latitude-latitude) < 0.000001 && abs($0.longitude-longitude) < 0.000001 }
        recent.insert(p, at: 0)
        recent = Array(recent.prefix(8))
        persist(recent, key: recentKey)
        status = "Point selected"
    }

    func clear() {
        selected = nil
        isPreviewing = false
        defaults.removeObject(forKey: "kitsune.selected.v1")
        status = "Selection cleared"
    }

    func togglePreview() {
        guard selected != nil else { status = "Select coordinates first"; return }
        isPreviewing.toggle()
        status = isPreviewing ? "In-app preview active · system GPS unchanged" : "In-app preview stopped"
    }

    func addSaved(name: String) {
        guard let c = selected, !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        saved.insert(Place(name: name, latitude: c.latitude, longitude: c.longitude), at: 0)
        persist(saved, key: savedKey)
    }

    func removeSaved(_ place: Place) {
        saved.removeAll { $0.id == place.id }
        persist(saved, key: savedKey)
    }

    private func decode<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    private func persist<T: Encodable>(_ value: T, key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }
}
