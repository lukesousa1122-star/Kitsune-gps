import SwiftUI
import MapKit
import CoreLocation
import UIKit

struct MainView: View {
    @StateObject private var store = LocationStore()
    @StateObject private var device = DeviceLocationManager()
    @State private var camera: MapCameraPosition = .region(
        MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 51.1657, longitude: 10.4515),
                           span: MKCoordinateSpan(latitudeDelta: 12, longitudeDelta: 12)))
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var search = ""
    @State private var errorText: String?
    @State private var showSave = false
    @State private var saveName = ""
    @AppStorage("kitsune.mapStyle") private var mapStyle = "standard"
    private var mapAppearance: MapStyle { mapStyle == "satellite" ? .imagery : (mapStyle == "hybrid" ? .hybrid : .standard) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    mapCard
                    searchCard
                    statusCard
                    coordinateCard
                    actionsCard
                    savedCard
                    recentCard
                    Text("Kitsune GPS preview changes only this app's selected map point. It does not change the device's system-wide GPS location.")
                        .font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 4)
                }.padding()
            }
            .background(Color(red: 0.035, green: 0.055, blue: 0.10))
            .navigationTitle("Kitsune GPS")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { NavigationLink("Settings") { SettingsView() } } }
            .preferredColorScheme(.dark)
            .onChange(of: device.coordinate) { _, value in
                guard let c = value else { return }
                store.set(latitude: c.latitude, longitude: c.longitude, name: "Current device location")
                moveMap(to: c)
            }
            .alert("Save location", isPresented: $showSave) {
                TextField("Location name", text: $saveName)
                Button("Save") { store.addSaved(name: saveName); saveName = "" }
                Button("Cancel", role: .cancel) { saveName = "" }
            }
            .alert("Input error", isPresented: Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })) {
                Button("OK", role: .cancel) { errorText = nil }
            } message: { Text(errorText ?? "") }
        }
    }

    private var mapCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { Label("MAP EXPLORER", systemImage: "map").font(.caption.bold()); Spacer(); Text("Open Apple Maps").font(.caption).foregroundStyle(.cyan) }
            MapReader { proxy in
            Map(position: $camera) {
                if let c = store.selected { Marker("Selected location", coordinate: c).tint(.purple) }
                if let c = device.coordinate { Annotation("You", coordinate: c) { Image(systemName: "location.fill").foregroundStyle(.cyan).padding(7).background(.black.opacity(0.75), in: Circle()) } }
            }.mapStyle(mapAppearance).frame(height: 310).clipShape(RoundedRectangle(cornerRadius: 18))
                .onTapGesture { point in
                    if let coordinate = proxy.convert(point, from: .local) {
                        store.set(latitude: coordinate.latitude, longitude: coordinate.longitude, name: "Map selection")
                    }
                }
            }
        }.padding(14).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22))
    }


    private var searchCard: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search a place or address", text: $search)
                .submitLabel(.search)
                .onSubmit { searchPlaces() }
            Button("Search") { searchPlaces() }.font(.subheadline.bold()).foregroundStyle(.cyan)
        }
        .padding(13)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    private func searchPlaces() {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { errorText = "Enter a place or address to search."; return }
        Task {
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = query
            do {
                let response = try await MKLocalSearch(request: request).start()
                guard let item = response.mapItems.first else { errorText = "No matching place found."; return }
                let c = item.placemark.coordinate
                let name = item.name ?? query
                store.set(latitude: c.latitude, longitude: c.longitude, name: name)
                moveMap(to: c)
            } catch {
                errorText = "Place search failed: \(error.localizedDescription)"
            }
        }
    }

    private var statusCard: some View {
        HStack(spacing: 10) {
            Circle().fill(store.isPreviewing ? .cyan : .green).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 3) { Text(store.isPreviewing ? "IN-APP PREVIEW" : "LOCATION STATUS").font(.caption2.bold()).foregroundStyle(.secondary); Text(store.isPreviewing ? "Preview active · system GPS unchanged" : device.message).font(.subheadline) }
            Spacer()
        }.padding(14).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
    }

    private var coordinateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("COORDINATES").font(.caption.bold()).foregroundStyle(.secondary)
            Text(store.coordinateText).font(.system(.title3, design: .monospaced, weight: .semibold))
            HStack {
                Button { UIPasteboard.general.string = store.coordinateText } label: { Label("Copy", systemImage: "doc.on.doc") }
                Spacer()
                Button("Save place") { guard store.selected != nil else { errorText = "Select a location first."; return }; showSave = true }
            }.buttonStyle(.bordered)
            HStack {
                TextField("Latitude", text: $latitude).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder)
                TextField("Longitude", text: $longitude).keyboardType(.numbersAndPunctuation).textFieldStyle(.roundedBorder)
            }
            Button("Set coordinates") {
                guard let lat = Double(latitude), let lon = Double(longitude),
                      lat.isFinite, lon.isFinite, (-90...90).contains(lat), (-180...180).contains(lon) else {
                    errorText = "Latitude must be −90…90 and longitude −180…180."; return
                }
                store.set(latitude: lat, longitude: lon, name: "Manual coordinates")
                moveMap(to: CLLocationCoordinate2D(latitude: lat, longitude: lon))
            }.buttonStyle(.borderedProminent).tint(Color(red: 0.48, green: 0.36, blue: 0.95)).frame(maxWidth: .infinity)
        }.padding(16).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18))
    }

    private var actionsCard: some View {
        VStack(spacing: 9) {
            Button { device.requestLocation() } label: { Label("Use my location", systemImage: "location.fill").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
            Button { store.togglePreview() } label: { Label(store.isPreviewing ? "Stop in-app preview" : "Start in-app preview", systemImage: store.isPreviewing ? "stop.fill" : "play.fill").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent).tint(.cyan)
            Button(role: .destructive) { store.clear() } label: { Label("Clear selection", systemImage: "xmark.circle").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
        }
    }

    private var savedCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("SAVED PLACES").font(.caption.bold()).foregroundStyle(.secondary)
            if store.saved.isEmpty { Text("No saved places yet.").foregroundStyle(.secondary).font(.footnote) }
            ForEach(store.saved) { p in
                placeRow(p, removable: true)
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(15).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("RECENT LOCATIONS").font(.caption.bold()).foregroundStyle(.secondary)
            if store.recent.isEmpty { Text("No recent locations.").foregroundStyle(.secondary).font(.footnote) }
            ForEach(store.recent) { p in placeRow(p, removable: false) }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(15).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }

    private func placeRow(_ p: Place, removable: Bool) -> some View {
        HStack {
            Button { store.set(latitude: p.latitude, longitude: p.longitude, name: p.name); moveMap(to: CLLocationCoordinate2D(latitude: p.latitude, longitude: p.longitude)) } label: {
                VStack(alignment: .leading) { Text(p.name).foregroundStyle(.primary); Text(String(format: "%.5f, %.5f",p.latitude,p.longitude)).font(.caption2.monospaced()).foregroundStyle(.secondary) }
            }
            Spacer()
            if removable { Button(role: .destructive) { store.removeSaved(p) } label: { Image(systemName: "trash") } }
        }.padding(.vertical, 3)
    }

    private func moveMap(to c: CLLocationCoordinate2D) {
        withAnimation { camera = .region(MKCoordinateRegion(center: c, span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04))) }
    }
}

private struct SettingsView: View {
    @AppStorage("kitsune.mapStyle") private var mapStyle = "standard"
    var body: some View {
        Form {
            Section("Preferences") {
                Picker("Map appearance", selection: $mapStyle) {
                    Text("Standard").tag("standard")
                    Text("Satellite").tag("satellite")
                    Text("Hybrid").tag("hybrid")
                }
            }
            Section("About location preview") {
                Text("Kitsune GPS only selects and previews coordinates inside this app. iOS does not provide ordinary apps with a public API to change system-wide GPS location.")
            }
            Section("Privacy") {
                Text("Location permission is requested only when you tap Use my location. Saved and recent places are stored locally on this device.")
            }
        }.navigationTitle("Settings").preferredColorScheme(.dark)
    }
}
