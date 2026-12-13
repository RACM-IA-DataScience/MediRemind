import SwiftData
import SwiftUI

/// Historial cronológico de tomas y métricas de adherencia filtradas por usuario activo (`userId`).
/// Permite eliminar registros erróneos con la opción de devolver la dosis al inventario del botiquín.
/// Equivalente a `HistoryScreen.kt` en Android.
struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var authManager: AuthManager

    @Query(sort: \DoseHistory.actionTime, order: .reverse) private var allHistory: [DoseHistory]
    @Query private var medications: [Medication]

    @State private var historyToDelete: DoseHistory?
    @State private var restoreStock = true

    private var userHistory: [DoseHistory] {
        allHistory.filter { $0.userId == authManager.currentUserId }
    }

    private var stats: AdherenceStats {
        AdherenceStats.compute(from: userHistory, days: 7)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                // Resumen de estadísticas
                HStack {
                    MetricColumn(label: "Tomadas", value: "\(stats.takenCount)", color: AppColors.pillTaken)
                    Divider().frame(height: 38)
                    MetricColumn(label: "Omitidas", value: "\(stats.skippedCount)", color: AppColors.pillSkipped)
                    Divider().frame(height: 38)
                    MetricColumn(label: "Efectividad", value: "\(stats.percentage)%", color: AppColors.primary)
                }
                .padding(16)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 8)

                if userHistory.isEmpty {
                    ContentUnavailableView(
                        "Sin registros aún",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Aún no hay tomas registradas para \(authManager.currentUser?.displayName ?? "este usuario").")
                    )
                } else {
                    List {
                        Section("Registro Detallado de Dosis") {
                            ForEach(userHistory) { item in
                                HistoryRowView(item: item) {
                                    historyToDelete = item
                                    restoreStock = (item.status == "TAKEN")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Historial y Adherencia")
            .sheet(item: $historyToDelete) { item in
                DeleteHistoryConfirmationSheet(
                    item: item,
                    restoreStock: $restoreStock,
                    onConfirm: {
                        deleteEntry(item, restore: restoreStock)
                        historyToDelete = nil
                    },
                    onCancel: {
                        historyToDelete = nil
                    }
                )
                .presentationDetents([.medium])
            }
        }
    }

    private func deleteEntry(_ item: DoseHistory, restore: Bool) {
        if restore && item.status == "TAKEN" {
            let amount = max(1, Int(Double(item.dosageTaken) ?? 1.0))
            if let med = medications.first(where: { $0.id == item.medicationId }) {
                med.currentStock += amount
            }
        }
        modelContext.delete(item)
        try? modelContext.save()
    }
}

private struct MetricColumn: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct HistoryRowView: View {
    let item: DoseHistory
    let onDeleteTapped: () -> Unit

    var body: some View {
        let isTaken = item.status == "TAKEN"
        let statusColor = isTaken ? (item.isDelayed ? AppColors.pillPending : AppColors.accent) : AppColors.pillSkipped

        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isTaken ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.title3)
                .foregroundStyle(statusColor)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.medicationName)
                    .font(.subheadline.bold())

                Text(item.activeCompound)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Text(item.formattedActionTime)
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    if let delay = item.delayFormatted {
                        Text(delay)
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(statusColor.opacity(0.15))
                            .foregroundStyle(statusColor)
                            .clipShape(Capsule())
                    }
                }

                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .italic()
                }
            }

            Spacer()

            Button(role: .destructive, action: onDeleteTapped) {
                Image(systemName: "trash")
                    .font(.subheadline)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 4)
    }
}

private struct DeleteHistoryConfirmationSheet: View {
    let item: DoseHistory
    @Binding var restoreStock: Bool
    let onConfirm: () -> Unit
    let onCancel: () -> Unit

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("¿Deseas eliminar el registro de **\(item.medicationName)** del \(item.formattedActionTime)?")
                        .font(.subheadline)
                }

                if item.status == "TAKEN" {
                    Section("Inventario") {
                        Toggle("Devolver \(item.dosageTaken) dosis al botiquín", isOn: $restoreStock)
                            .tint(AppColors.accent)
                    }
                }
            }
            .navigationTitle("Eliminar Toma")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar", action: onCancel)
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Eliminar", role: .destructive, action: onConfirm)
                }
            }
        }
    }
}
