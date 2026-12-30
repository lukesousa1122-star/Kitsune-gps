# Supplied ZIP — technical review

Reviewed archive: `ios-location-spoofer-main.zip` (60 archive entries). The original archive was read in place and was not modified or copied into Kitsune GPS.

## Structure observed

- `App/`: SwiftUI screens, coordinate conversion, setup and state management.
- `Tunnel/`: Network Extension packet-tunnel provider and shared configuration.
- `GoSpoofer/`: Go implementation, C bridge headers/module map and build script.
- `Resources/`: app metadata, entitlements and icon asset catalog.
- `location-spoofer.xcodeproj/` and `project.yml`: Xcode project/build configuration.
- `.github/workflows/` and `github/`: CI/build workflows.
- `README.md`, `HACKS.md`, `CLAUDE.md`, `LICENSE`: documentation and license.

## Relevant technical ideas observed

- SwiftUI + MapKit provide a native map and location-selection interface.
- Core Location one-shot location requests and authorization callbacks are useful patterns.
- Coordinates are represented as latitude/longitude pairs and validated before use.
- Saved places and recents can be persisted locally with Codable and UserDefaults.
- Explicit state enums and status/error text help avoid misleading UI state.
- The supplied app uses a Network Extension Packet Tunnel and a local proxy/Go bridge for its specialised location interception design.

Kitsune GPS independently implements the generally applicable map, permission, coordinate, persistence and state patterns. It does not include the packet-tunnel interception implementation.

## Risks, constraints and issues to account for

1. **System-wide spoofing is not a normal public iOS capability.** The source project relies on Network Extension packet-tunnel entitlements, a local proxy, certificate setup/trust and manipulation of network responses. This is substantially different from setting a location in an ordinary app. Kitsune GPS therefore does not promise system-wide location changes.
2. **Privileged capabilities and signing:** the source declares packet-tunnel and app-group entitlements, uses extension targets, and documents a paid Apple developer account requirement for its build path. Those entitlements are not automatically available to a new app and are not included in Kitsune GPS.
3. **Operational complexity:** the source README describes certificate installation/trust and restarting Location Services. This is fragile and adds user trust/security implications.
4. **Known limitation documented by source:** the README notes a VPN switching/reconnection issue and an Apple TestFlight rejection note. Those are source-author claims, not independently verified findings.
5. **Dependencies:** the source project references SwiftNIO, swift-log, Go/gomobile and a compiled Go bridge. This dependency chain is unnecessary for Kitsune GPS's honest in-app map utility and was not carried over.
6. **Coordinate conversion:** the source contains GCJ-02/WGS-84 conversion routines for China-specific coordinate handling. Kitsune GPS uses native map/provider coordinates directly and does not apply an unneeded global conversion.

## License handling

The supplied archive's `LICENSE` is GNU Affero General Public License version 3 (AGPL-3.0). No code from that archive was copied into Kitsune GPS. If future development adapts its code, review and satisfy AGPL-3.0 requirements, preserve notices and provide corresponding source as required. This note is a technical summary, not legal advice.

## Scope of review

The archive file tree and key app/tunnel/build/documentation sources were inspected. This review is not a security audit or an independent validation of the upstream project's claims.
