import SwiftData
import SwiftUI

/// Hoja modal para registrar una toma indicando la hora real de ingesta y calculando el retraso automáticamente.
/// Equivalente a `RecordDoseDialog.kt` en Android.
struct RecordDoseSheet: View {
    let initialReminder: Reminder?
    let medications: [Medication]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var authManager: AuthManager

    @State private var selectedMedicationId: UUID?
    @State private var actualTime: Date = Date()
    @State private var dosageText: String = "1"
    @State private var notes: String = ""

    private var selectedMedication: Medication? {
        if let med = initialReminder?.medication {
            return med
        }
        return medications.first { $0.id == selectedMedicationId } ?? medications.first
    }

    private var scheduledDate: Date? {
        initialReminder?.scheduledTodayDate
    }

    private var delayMinutes: Int? {
        guard let scheduledDate else { return nil }
        return Int(actualTime.timeIntervalSince(scheduledDate) / 60.0)
    }

    private var delaySummary: (text: String, color: Color) {
        guard let mins = delayMinutes else {
            return ("Toma manual fuera de horario", AppColors.primary)
        }
        if mins > 10 {
            let h = mins / 60
            let m = mins % 60
            let label = h > 0 ? "+\(h)h \(m)m de retraso" : "+\(m)m de retraso"
            return (label, AppColors.pillPending)
        } else if mins < -10 {
            return ("\(-mins)m antes de la alarma", AppColors.primary)
        } else {
            return ("A tiempo", AppColors.accent)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Medicamento") {
                    if let med = initialReminder?.medication {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(med.name).font(.headline)
                            Text("\(med.activeCompound) • \(med.concentration)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else if medications.isEmpty {
                        Text("Primero registra al menos un medicamento en tu botiquín.")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("Seleccionar fármaco", selection: $selectedMedicationId) {
                            ForEach(medications) { med in
                                Text("\(med.name) (\(med.concentration))")
                                    .tag(Optional(med.id))
                            }
                        }
                    }
                }

                Section("Registro de Hora Real") {
                    if let scheduledDate {
                        HStack {
                            Text("Hora programada")
                            Spacer()
                            Text(scheduledDate, style: .time)
                                .foregroundStyle(.secondary)
                        }
                    }

                    DatePicker("Hora real de toma", selection: $actualTime, displayedComponents: .hourAndMinute)

                    HStack {
                        Text("Estado de puntualidad")
                        Spacer()
                        Text(delaySummary.text)
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(delaySummary.color.opacity(0.15))
                            .foregroundStyle(delaySummary.color)
                            .clipShape(Capsule())
                    }
                }

                Section("Dosis y Notas") {
                    HStack {
                        Text("Cantidad")
                        Spacer()
                        TextField("1", text: $dosageText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text(selectedMedication?.unit ?? "dosis")
                            .foregroundStyle(.secondary)
                    }

                    TextField("Notas opcionales (ej. tomada después de comer)", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle(initialReminder != nil ? "Registrar Toma" : "Toma Manual")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { saveDose() }
                        .fontWeight(.bold)
                        .disabled(selectedMedication == nil)
                }
            }
            .onAppear {
                if let initialReminder {
                    selectedMedicationId = initialReminder.medication?.id
                    dosageText = initialReminder.dosageAmount.truncatingRemainder(dividingBy: 1) == 0
                        ? String(Int(initialReminder.dosageAmount))
                        : String(format: "%.1f", initialReminder.dosageAmount)
                } else {
                    selectedMedicationId = medications.first?.id
                }
            }
        }
    }

    private func saveDose() {
        guard let med = selectedMedication else { return }
        let dosageValue = Double(dosageText.replacingOccurrences(of: ",", with: ".")) ?? 1.0
        let decrementAmount = max(1, Int(dosageValue))
        med.currentStock = max(0, med.currentStock - decrementAmount)

        if let initialReminder {
            initialReminder.lastActionDate = actualTime
        }

        let entry = DoseHistory(
            userId: authManager.currentUserId,
            medicationId: med.id,
            reminderId: initialReminder?.id,
            medicationName: med.name,
            activeCompound: med.activeCompound,
            dosageTaken: dosageText.isEmpty ? "1" : dosageText,
            scheduledTime: scheduledDate,
            actionTime: actualTime,
            status: "TAKEN",
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        modelContext.insert(entry)
        try? modelContext.save()
        dismiss()
    }
}
