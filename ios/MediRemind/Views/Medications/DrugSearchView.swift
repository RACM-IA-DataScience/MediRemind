import SwiftData
import SwiftUI

/// Buscador en vivo contra la base de datos internacional OpenFDA (NDC).
/// Permite importar cualquier fármaco oficial al botiquín local con un toque.
/// Equivalente a `DrugSearchScreen.kt` en Android.
struct DrugSearchView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var query = ""
    @State private var results: [OnlineDrugItem] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var importedAlertName: String?

    var body: some View {
        VStack(spacing: 0) {
            // Barra de búsqueda superior
            HStack(spacing: 10) {
                TextField("Ej. Ibuprofen, Metformin, Losartan...", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.search)
                    .onSubmit { performSearch() }

                Button("Buscar") {
                    performSearch()
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primary)
                .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty || isLoading)
            }
            .padding(16)

            if isLoading {
                Spacer()
                ProgressView("Consultando base de datos FDA...")
                    .tint(AppColors.primary)
                Spacer()
            } else if let errorMessage {
                ContentUnavailableView(
                    "Sin resultados en OpenFDA",
                    systemImage: "wifi.exclamationmark",
                    description: Text(errorMessage)
                )
            } else if results.isEmpty {
                ContentUnavailableView(
                    "Catálogo Internacional FDA",
                    systemImage: "magnifyingglass.circle",
                    description: Text("Busca por nombre comercial o genérico en inglés (ej. Acetaminophen, Amoxicillin, Omeprazole) para importarlo a tu botiquín.")
                )
            } else {
                List(results) { drug in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(drug.brandName)
                                .font(.headline)
                            Spacer()
                            Text(drug.dosageForm)
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(AppColors.primary.opacity(0.12))
                                .foregroundStyle(AppColors.primary)
                                .clipShape(Capsule())
                        }

                        Text("Principio activo: \(drug.activeIngredients)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text("Vía: \(drug.route) • NDC: \(drug.productNdc)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)

                        Button {
                            importDrug(drug)
                        } label: {
                            Label("Importar a mi botiquín", systemImage: "plus.circle.fill")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppColors.accent)
                        .padding(.top, 4)
                    }
                    .padding(.vertical, 6)
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Catálogo OpenFDA")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Medicamento Importado", isPresented: Binding(
            get: { importedAlertName != nil },
            set: { if !$0 { importedAlertName = nil } }
        )) {
            Button("Aceptar", role: .cancel) { importedAlertName = nil }
        } message: {
            Text("\"\(importedAlertName ?? "")\" fue añadido a tu botiquín local. Ya puedes configurarle horarios de alarma.")
        }
    }

    private func performSearch() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let items = try await OpenFdaService.shared.searchDrugs(query: trimmed)
                results = items
                if items.isEmpty {
                    errorMessage = "No se encontraron coincidencias para \"\(trimmed)\"."
                }
            } catch {
                errorMessage = "No se pudo obtener respuesta de OpenFDA. Verifica tu conexión o intenta con el nombre genérico en inglés."
                results = []
            }
            isLoading = false
        }
    }

    private func importDrug(_ drug: OnlineDrugItem) {
        let med = Medication(
            name: drug.brandName,
            activeCompound: drug.genericName,
            presentation: drug.dosageForm,
            concentration: drug.activeIngredients,
            administrationRoute: drug.route,
            instructions: "Importado del registro oficial NDC de la FDA (\(drug.productNdc)).",
            currentStock: 30,
            unit: "piezas",
            colorHex: "#6D28D9",
            isCustom: false
        )
        modelContext.insert(med)
        try? modelContext.save()
        importedAlertName = drug.brandName
    }
}
