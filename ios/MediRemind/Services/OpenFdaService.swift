import Foundation

/// Cliente HTTP nativo con `URLSession` para consultar la API pública de OpenFDA (`drug/ndc.json`).
/// Equivalente a `OpenFdaApiService.kt` (Retrofit) en Android.
actor OpenFdaService {
    static let shared = OpenFdaService()

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 15
        self.session = URLSession(configuration: config)
    }

    func searchDrugs(query: String, limit: Int = 15) async throws -> [OnlineDrugItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        // Intento 1: búsqueda exacta por generic_name o brand_name
        let primaryQuery = "generic_name:\"\(trimmed)\"+brand_name:\"\(trimmed)\""
        if let results = try? await executeSearch(searchExpression: primaryQuery, limit: limit), !results.isEmpty {
            return results
        }

        // Intento 2 (fallback): búsqueda abierta con comodín
        let fallbackQuery = "(generic_name:\(trimmed)* OR brand_name:\(trimmed)*)"
        return try await executeSearch(searchExpression: fallbackQuery, limit: limit)
    }

    private func executeSearch(searchExpression: String, limit: Int) async throws -> [OnlineDrugItem] {
        var components = URLComponents(string: "https://api.fda.gov/drug/ndc.json")
        components?.queryItems = [
            URLQueryItem(name: "search", value: searchExpression),
            URLQueryItem(name: "limit", value: String(limit))
        ]

        guard let url = components?.url else {
            throw URLError(.badURL)
        }

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(OpenFdaResponse.self, from: data)
        return decoded.results?.map { $0.toOnlineDrugItem() } ?? []
    }
}
