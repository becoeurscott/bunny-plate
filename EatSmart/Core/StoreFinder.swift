import CoreLocation
import MapKit

/// A grocery store near the zip code. The one the person picks is saved in their profile.
struct GroceryStore: Codable, Hashable, Identifiable {
    var name: String
    var address: String
    /// From the middle of the zip code, not from the person.
    var meters: Double
    var id: String { name + "|" + address }
}

/// Finds grocery stores around a US zip code with Apple Maps. It never asks where the phone is,
/// and nothing goes to our server.
@MainActor
final class StoreFinder: ObservableObject {
    enum Problem: Error, Equatable {
        case zip, unknownZip, noStores, offline

        var message: String {
            switch self {
            case .zip: "A zip code has 5 numbers, for example 78701."
            case .unknownZip: "We can't find that zip code. Check the numbers and try again."
            case .noStores: "No grocery stores found near that zip code. Try one close by."
            case .offline: "We can't reach Apple Maps. Check your connection and try again."
            }
        }
    }

    typealias Search = (String) async throws -> [GroceryStore]

    @Published private(set) var stores: [GroceryStore] = []
    @Published private(set) var problem: Problem?
    @Published private(set) var searching = false
    /// The zip code the stores on screen belong to.
    @Published private(set) var found = ""
    private let search: Search

    init(search: @escaping Search = StoreFinder.appleMaps) { self.search = search }

    static func isZip(_ text: String) -> Bool { text.count == 5 && text.allSatisfy { ("0"..."9").contains($0) } }

    func look(near zip: String) async {
        guard !searching else { return }
        problem = nil
        stores = []
        found = ""
        guard Self.isZip(zip) else { problem = .zip; return }
        searching = true
        defer { searching = false }
        do {
            stores = Self.tidy(try await search(zip))
            if stores.isEmpty { problem = .noStores } else { found = zip }
        } catch { problem = error as? Problem ?? .offline }
    }

    /// Nearest first, each store once, 15 at most.
    static func tidy(_ all: [GroceryStore]) -> [GroceryStore] {
        var seen = Set<String>()
        return Array(all.sorted { $0.meters < $1.meters }.filter { seen.insert($0.id).inserted }.prefix(15))
    }

    /// 25 km around the middle of the zip code.
    nonisolated static let reach = 25_000.0

    nonisolated static func appleMaps(_ zip: String) async throws -> [GroceryStore] {
        let place: CLPlacemark?
        do { place = try await CLGeocoder().geocodeAddressString("\(zip), United States").first } catch let error as CLError {
            throw error.code == .geocodeFoundNoResult || error.code == .geocodeFoundPartialResult ? Problem.unknownZip : .offline
        }
        guard let place, place.isoCountryCode == "US", place.postalCode == zip, let middle = place.location else { throw Problem.unknownZip }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "grocery store"
        request.resultTypes = .pointOfInterest
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.foodMarket])
        request.region = MKCoordinateRegion(center: middle.coordinate, latitudinalMeters: 12_000, longitudinalMeters: 12_000)
        do {
            return try await MKLocalSearch(request: request).start().mapItems.compactMap { item in
                guard let name = item.name, let spot = item.placemark.location else { return nil }
                let meters = spot.distance(from: middle)
                guard meters <= reach else { return nil }
                let street = [item.placemark.subThoroughfare, item.placemark.thoroughfare].compactMap { $0 }.joined(separator: " ")
                return GroceryStore(name: name, address: [street, item.placemark.locality ?? ""].filter { !$0.isEmpty }.joined(separator: ", "), meters: meters)
            }
        } catch let error as MKError where error.code == .placemarkNotFound { return [] }
    }
}
