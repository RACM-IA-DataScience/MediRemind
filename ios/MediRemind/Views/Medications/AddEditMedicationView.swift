import SwiftData
import SwiftUI

/// Formulario para crear o editar un medicamento y configurar su alarma diaria.
/// Equivalente a `AddEditMedicationScreen.kt` en Android.
struct AddEditMedicationView: View {
    let medicationToEdit: Medication?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var notificationManager: NotificationManager

    @State private var name = ""
    @State private var activeCompound = ""
    @State private var presentation = "Tabletas"
    @State private var concentration = ""
    @State private var administrationRoute = "Oral"
    @State private var instructions = ""
    @State private var currentStock = 30
    @State private var unit = "pastillas"
    @State private var lowStockThreshold = 5
    @State private var colorHex = "#6D28D9"

    // Configuración opcional de nueva alarma al guardar
    @State private var addNewReminder = false
    @State private var reminderTime = Date()
    @State private var reminderDosageText = "1"

    private let presentations = ["Tabletas", "Cápsulas", "Jarabe", "Gotas", "Inhalador", "Inyectable", "Crema"]
    private let routes = ["Oral", "Inhalatoria", "Tópica", "Sublingual", "Oftálmica", "Intramuscular"]
    private let colorPalette = ["#6D28D9", "#10B981", "#2E7D32", "#0277BD", "#E65100", "#C2185B"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Información Clínica") {
                    TextField("Nombre comercial (ej. Tempra)", text: $name)
                    TextField("Principio activo (ej. Paracetamol)", text: $activeCompound)
                    TextField("Concentración (ej. 500 mg)", text: $concentration)

                    Picker("Presentación", selection: $presentation) {
                        ForEach(presentations, id: \.self) { Text($0) }
                    }

                    Picker("Vía de administración", selection: $administrationRoute) {
                        ForEach(routes, id: \.self) { Text($0) }
                    }

                    TextField("Indicaciones (ej. Tomar después de comer)", text: $instructions, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Inventario y Alertas de Stock") {
                    Stepper("Cantidad actual: \(currentStock)", value: $currentStock, in: 0...500)
                    TextField("Unidad (pastillas, ml, disparos)", text: $unit)
                    Stepper("Avisar cuando queden: \(lowStockThreshold)", value: $lowStockThreshold, in: 1...50)

                    HStack {
                        Text("Color distintivo")
                        Spacer()
                        ForEach(colorPalette, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex))
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary, lineWidth: colorHex == hex ? 2.5 : 0)
                                        .padding(-3)
                                )
                                .onTapGesture { colorHex = hex }
                        }
                    }
                }

                if let existing = medicationToEdit, !existing.reminders.isEmpty {
                    Section("Horarios Configurados") {
                        ForEach(existing.reminders) { reminder in
                            HStack {
                                Image(systemName: "alarm.fill")
                                    .foregroundStyle(AppColors.primary)
                                Text(reminder.formattedTime)
                                    .font(.subheadline.bold())
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { reminder.isEnabled },
                                    set: { newVal in
                                        reminder.isEnabled = newVal
                                        if newVal {
                                            notificationManager.scheduleReminder(reminder)
                                        } else {
                                            notificationManager.cancelReminder(reminderId: reminder.id)
                                        }
                                        try? modelContext.save()
                                    }
                                ))
                                .labelsHidden()
                                .tint(AppColors.accent)
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    notificationManager.cancelReminder(reminderId: reminder.id)
                                    modelContext.delete(reminder)
                                    try? modelContext.save()
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                Section("Programar Alarma Diaria") {
                    Toggle("Añadir recordatorio de toma", isOn: $addNewReminder)
                        .tint(AppColors.accent)

                    if addNewReminder {
                        DatePicker("Hora de la alarma", selection: $reminderTime, displayedComponents: .hourAndMinute)
                        HStack {
                            Text("Dosis por toma")
                            Spacer()
                            TextField("1", text: $reminderDosageText)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 70)
                            Text(unit)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle(medicationToEdit == nil ? "Nueva Medicina" : "Editar Medicina")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { save() }
                        .fontWeight(.bold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: populateIfEditing)
        }
    }

    private func populateIfEditing() {
        guard let med = medicationToEdit else {
            addNewReminder = true
            return
        }
        name = med.name
        activeCompound = med.activeCompound
        presentation = med.presentation
        concentration = med.concentration
        administrationRoute = med.administrationRoute
        instructions = med.instructions
        currentStock = med.currentStock
        unit = med.unit
        lowStockThreshold = med.lowStockThreshold
        colorHex = med.colorHex
        addNewReminder = med.reminders.isEmpty
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCompound = activeCompound.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetMed: Medication

        if let existing = medicationToEdit {
            existing.name = trimmedName
            existing.activeCompound = trimmedCompound.isEmpty ? trimmedName : trimmedCompound
            existing.presentation = presentation
            existing.concentration = concentration.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.administrationRoute = administrationRoute
            existing.instructions = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
            existing.currentStock = currentStock
            existing.unit = unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "piezas" : unit
            existing.lowStockThreshold = lowStockThreshold
            existing.colorHex = colorHex
            targetMed = existing
        } else {
            let created = Medication(
                name: trimmedName,
                activeCompound: trimmedCompound.isEmpty ? trimmedName : trimmedCompound,
                presentation: presentation,
                concentration: concentration.trimmingCharacters(in: .whitespacesAndNewlines),
                administrationRoute: administrationRoute,
                instructions: instructions.trimmingCharacters(in: .whitespacesAndNewlines),
                currentStock: currentStock,
                unit: unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "piezas" : unit,
                lowStockThreshold: lowStockThreshold,
                colorHex: colorHex,
                isCustom: true
            )
            modelContext.insert(created)
            targetMed = created
        }

        if addNewReminder {
            let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
            let dosage = Double(reminderDosageText.replacingOccurrences(of: ",", with: ".")) ?? 1.0
            let reminder = Reminder(
                medication: targetMed,
                hour: comps.hour ?? 8,
                minute: comps.minute ?? 0,
                dosageAmount: max(0.5, dosage),
                isEnabled: true
            )
            modelContext.insert(reminder)
            notificationManager.scheduleReminder(reminder)
        }

        try? modelContext.save()
        dismiss()
    }
}
