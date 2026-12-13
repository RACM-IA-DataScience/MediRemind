import SwiftData
import SwiftUI

/// Listado de medicamentos en el botiquín local con búsqueda, semáforo de stock,
/// gestión rápida de horarios y acceso al catálogo en vivo de OpenFDA.
/// Equivalente a `MedicationListScreen.kt` en Android.
struct MedicationListView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager

    @Query(sort: \Medication.name) private var medications: [Medication]

    @State private var searchText = ""
    @State private var showAddSheet = false
    @State private var medicationToEdit: Medication?
    @State private var showDrugSearch = false

    private var filteredMedications: [Medication] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return medications }
        return medications.filter {
            $0.name.lowercased().contains(q) || $0.activeCompound.lowercased().contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // Tarjeta de acceso al catálogo internacional OpenFDA
                Section {
                    Button {
                        showDrugSearch = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "globe.americas.fill")
                                .font(.title2)
                                .foregroundStyle(AppColors.primary)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Buscar en Base de Datos OpenFDA")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(AppColors.primary)
                                Text("Importa fármacos oficiales con 1 toque")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(AppColors.primary)
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(AppColors.primary.opacity(0.08))
                }

                // Lista del botiquín
                Section("Mi Botiquín (\(filteredMedications.count))") {
                    if filteredMedications.isEmpty {
                        ContentUnavailableView(
                            "Sin coincidencias",
                            systemImage: "pills",
                            description: Text("No se encontraron medicamentos con ese criterio.")
                        )
                    } else {
                        ForEach(filteredMedications) { med in
                            MedicationCardRow(medication: med) {
                                medicationToEdit = med
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    deleteMedication(med)
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                                Button {
                                    medicationToEdit = med
                                } label: {
                                    Label("Editar", systemImage: "pencil")
                                }
                                .tint(AppColors.primary)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Buscar por nombre o compuesto")
            .navigationTitle("Medicamentos")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppColors.primary)
                    }
                    .accessibilityLabel("Agregar Medicamento")
                }
            }
            .navigationDestination(isPresented: $showDrugSearch) {
                DrugSearchView()
            }
            .sheet(isPresented: $showAddSheet) {
                AddEditMedicationView(medicationToEdit: nil)
            }
            .sheet(item: $medicationToEdit) { med in
                AddEditMedicationView(medicationToEdit: med)
            }
        }
    }

    private func deleteMedication(_ med: Medication) {
        for reminder in med.reminders {
            notificationManager.cancelReminder(reminderId: reminder.id)
        }
        modelContext.delete(med)
        try? modelContext.save()
    }
}

private struct MedicationCardRow: View {
    let medication: Medication
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Circle()
                        .fill(Color(hex: medication.colorHex))
                        .frame(width: 12, height: 12)
                        .padding(.top, 5)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(medication.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text("\(medication.activeCompound) • \(medication.concentration)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    // Semáforo de inventario
                    Text("\(medication.currentStock) \(medication.unit)")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background((medication.isLowStock ? AppColors.stockLow : AppColors.stockGood).opacity(0.15))
                        .foregroundStyle(medication.isLowStock ? AppColors.stockLow : AppColors.stockGood)
                        .clipShape(Capsule())
                }

                HStack(spacing: 8) {
                    Label(medication.presentation, systemImage: "capsule.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Text("•")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Label(medication.administrationRoute, systemImage: "cross.vial")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Spacer()

                    if !medication.reminders.isEmpty {
                        Label("\(medication.reminders.filter(\.isEnabled).count) alarmas", systemImage: "alarm.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppColors.primary)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
