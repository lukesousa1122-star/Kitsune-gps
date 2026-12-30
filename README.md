# Kitsune GPS

Kitsune GPS is a new, independent location utility project with a responsive browser-based GPS workspace and a native iOS SwiftUI source project. It focuses on live location permission handling, interactive maps, coordinate validation, saved places and recent history.

**Important capability boundary:** the in-app preview only highlights a selected coordinate inside Kitsune GPS. It does not change iOS system-wide GPS or the location reported to other apps.

## Project structure

```text
Kitsune-GPS/
├── app/
│   └── ios/
│       ├── KitsuneGPS/              # Native SwiftUI source
│       └── project.yml              # XcodeGen project definition
├── branding/
│   └── kitsune-mark.svg             # Original Kitsune-inspired vector mark
├── docs/
│   ├── SOURCE_REVIEW.md             # Technical review of supplied ZIP
│   └── PLATFORM_STATUS.md
├── website/
│   ├── assets/logo.svg
│   ├── index.html
│   ├── styles.css
│   ├── app.js
│   ├── manifest.webmanifest
│   └── sw.js
└── README.md
```

## Requirements

### Website
- A modern browser with JavaScript enabled.
- Internet access for Leaflet, OpenStreetMap map tiles and Nominatim place search.
- A static HTTP server for reliable PWA/service-worker behaviour. Opening `index.html` directly from disk works for basic browsing, but service workers require HTTPS or localhost.

### Native iOS
- macOS with Xcode 15 or newer.
- iOS 17 SDK or newer.
- XcodeGen (optional, to generate the `.xcodeproj` from `app/ios/project.yml`).
- An Apple signing team for installation on a physical device.

## Run the website

From the repository root:

```bash
cd website
python3 -m http.server 8080
```

Open `http://localhost:8080`.

The web workspace includes:
- Interactive Leaflet map with OpenStreetMap tiles.
- Browser geolocation with permission/error handling and reported accuracy.
- Manual coordinate entry with latitude/longitude range validation.
- Nominatim place search.
- Saved places and recent history persisted in localStorage.
- Copy coordinates (requires a secure context / supported clipboard permission).
- In-app preview state; it only pulses the selected map marker.
- Clear selection, responsive navigation and PWA shell caching.

## Build the iOS app

From the repository root, on macOS:

```bash
brew install xcodegen
cd app/ios
xcodegen generate
open KitsuneGPS.xcodeproj
```

Select an iOS simulator or a connected device and build/run in Xcode. For a physical device, configure signing with your own Apple Developer team. No provisioning profile or signing identity is included.

Native iOS functionality includes:
- MapKit interactive map and map-point selection.
- On-demand Core Location permission and one-shot current-location request.
- Coordinate entry and validation.
- Local saved and recent places.
- Copy coordinates.
- In-app preview state.
- Map appearance preference stored locally.

The native app does not currently include place-name geocoding/search. The website search uses Nominatim. The native source has not been built with Xcode or tested on a device in this environment.

## External services and configuration

- **Map tiles:** `https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png` via Leaflet. Follow OpenStreetMap tile usage policy; do not bulk download or prefetch tiles.
- **Place search:** Nominatim public endpoint. It has a strict usage policy and is not suitable for high-volume production traffic. For a public commercial launch, configure a compliant hosted geocoding provider or your own service and update `website/app.js`.
- **iOS maps:** Apple MapKit; configure normal Apple developer signing for device distribution.
- No API keys are currently required by the demo endpoints, but external service terms, rate limits and availability apply.

## Privacy

The web app requests browser location only after the user presses **Use my location**. Saved and recent coordinates are stored in that browser's localStorage. The native app requests location only after the user taps **Use my location** and stores saved/recent coordinates in local UserDefaults. The website contacts OpenStreetMap tile and Nominatim services when maps/search are used. Do not treat this project as an offline or zero-network map.

## Pricing and support

The website displays the requested Free €0 and proposed Pro €4.99/month tiers as informational only. There is no checkout, subscription database, entitlement service or payment processor. No support backend or official support email has been invented.

## Testing performed for this source delivery

- JavaScript syntax checked with Node.js when available.
- Website structure and required element references checked with a local static validation script.
- ZIP archive integrity verified after packaging.
- The browser map/search/geolocation flows require a real browser and network permissions and have not been device-tested here.
- Native iOS compilation requires Xcode/macOS and has not been performed in this environment.

See `docs/SOURCE_REVIEW.md` for the supplied ZIP review and `docs/PLATFORM_STATUS.md` for truthful platform status.

## License and source reference

The supplied `ios-location-spoofer-main.zip` contains an AGPL-3.0 project. This Kitsune GPS implementation is independently written; no source files from that ZIP are copied into this project. The archive was reviewed for technical approaches and limitations only. If any future code is adapted from that AGPL-3.0 source, preserve its license, notices and corresponding-source obligations and obtain legal review before combining or distributing it. The Kitsune GPS source in this delivery is provided under the MIT License in `LICENSE`.

## Build a signed IPA with GitHub Actions (cloud Mac)

The repository includes `.github/workflows/ios-ipa.yml`. It runs on a GitHub-hosted macOS runner and exports an **Ad Hoc signed IPA**. It does not bypass Apple's signing requirements.

### Before running the workflow

1. Push this project to a private GitHub repository.
2. In the Apple Developer portal, register the iPhone UDIDs that should be able to install the Ad Hoc build.
3. Create an **Apple Distribution** certificate and export its private key as a password-protected `.p12` file.
4. Create an **Ad Hoc provisioning profile** for bundle identifier `app.kitsunegps.ios`, selecting the distribution certificate and registered devices.
5. In GitHub, open **Settings → Secrets and variables → Actions → New repository secret** and add:
   - `IOS_CERTIFICATE_BASE64`: Base64-encoded contents of the `.p12` file.
   - `IOS_CERTIFICATE_PASSWORD`: Password used when exporting the `.p12` file.
   - `IOS_PROVISION_PROFILE_BASE64`: Base64-encoded contents of the `.mobileprovision` file.
   - `APPLE_TEAM_ID`: Your 10-character Apple Developer Team ID.
6. Encode the two files on macOS with `base64 -i distribution.p12 | tr -d '\n'` and `base64 -i KitsuneGPS.mobileprovision | tr -d '\n'`; paste the resulting strings into the matching GitHub secrets. Never commit certificates, private keys, provisioning profiles, or secret values to the repository.
7. In GitHub, open **Actions → Build Kitsune GPS iOS IPA → Run workflow**.
8. When the run succeeds, open its summary and download the `KitsuneGPS-IPA` artifact. The IPA is available for 14 days.

### Signing notes and limitations

- An Apple Developer Program membership is generally required to create an Apple Distribution certificate and Ad Hoc provisioning profile.
- An Ad Hoc IPA installs only on devices registered in its provisioning profile. It is not a public App Store download.
- The workflow reads the provisioning profile name from the installed profile and uses it in `ExportOptions.plist` automatically.
- The workflow currently targets `app.kitsunegps.ios`. If you change the bundle identifier, update both `app/ios/project.yml` and the `IOS_BUNDLE_ID` value in the workflow, and regenerate the matching provisioning profile.
- GitHub Actions compiles the project, but this does not replace testing on a physical iPhone. The native app has not been device-tested as part of this source delivery.

## Branding and app icon

The Kitsune GPS icon uses the supplied black-and-white ghost artwork as provided. The source artwork is preserved at `branding/kitsune-app-icon-1024.png`; the iOS AppIcon asset catalog is at `app/ios/KitsuneGPS/Assets.xcassets/AppIcon.appiconset/`, and website/PWA icon sizes are in `website/assets/`. XcodeGen is configured to compile the `AppIcon` asset catalog.
