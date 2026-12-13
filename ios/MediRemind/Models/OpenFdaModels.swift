import Foundation

/// DTOs tolerantes a nulos para decodificar la API pública de OpenFDA (`drug/ndc.json`).
struct OpenFdaResponse: Decodable {
    let results: [OpenFdaDrugDto]?
}

struct OpenFdaDrugDto: Decodable {
    let brandName: String?
    let brandNameBase: String?
    let genericName: String?
    let dosageForm: String?
    let route: [String]?
    let activeIngredients: [ActiveIngredientDto]?
    let substanceName: [String]?
    let productNdc: String?

    enum CodingKeys: String, CodingKey {
        case brandName = "brand_name"
        case brandNameBase = "brand_name_base"
        case genericName = "generic_name"
        case dosageForm = "dosage_form"
        case route
        case activeIngredients = "active_ingredients"
        case substanceName = "substance_name"
        case productNdc = "product_ndc"
    }

    func toOnlineDrugItem() -> OnlineDrugItem {
        let brand = brandName ?? brandNameBase ?? "Sin nombre comercial"
        let generic = genericName ?? substanceName?.first ?? "Compuesto no especificado"
        let rawForm = dosageForm?.replacingOccurrences(of: "_", with: " ").lowercased() ?? "No especificada"
        let formattedForm = rawForm.prefix(1).uppercased() + rawForm.dropFirst()
        let routeStr = route?.joined(separator: ", ") ?? "Oral"

        let ingredients = activeIngredients?
            .map { "\($0.name ?? "") \($0.strength ?? "")".trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")

        return OnlineDrugItem(
            brandName: brand,
            genericName: generic,
            dosageForm: formattedForm,
            route: routeStr,
            activeIngredients: (ingredients?.isEmpty == false) ? ingredients! : generic,
            productNdc: productNdc ?? UUID().uuidString
        )
    }
}

struct ActiveIngredientDto: Decodable {
    let name: String?
    let strength: String?
}

/// Modelo limpio listo para mostrarse en la interfaz de búsqueda de fármacos.
struct OnlineDrugItem: Identifiable, Hashable {
    var id: String { "\(productNdc)-\(brandName)" }
    let brandName: String
    let genericName: String
    let dosageForm: String
    let route: String
    let activeIngredients: String
    let productNdc: String
}
