import SwiftData
import SwiftUI

/// Pantalla principal (Dashboard): adherencia semanal, alertas de stock, accesos rápidos y tomas del día.
/// Equivalente a `HomeScreen.kt` en Android.
struct HomeView: View {
    @Binding var selectedTab: MainTab

    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var authManager: AuthManager

    @Query(sort: \Medication.name) private var medications: [Medication]
    @Query private var allReminders: [Reminder]
    @Query(sort: \DoseHistory.actionTime, order: .reverse) private var allHistory: [DoseHistory]

    @State private var showRecordDoseSheet = false
    @State private var selectedReminderForSheet: Reminder?
    @State private var showAddMedicationSheet = false
    @State private var showDrugSearch = false
    @State private var showPlaces = false

    private var userHistory: [DoseHistory] {
        allHistory.filter { $0.userId == authManager.currentUserId }
    }

    private var stats: AdherenceStats {
        AdherenceStats.compute(from: userHistory, days: 7)
    }

    private var lowStockMeds: [Medication] {
        medications.filter(\.isLowStock)
    }

    private var activeReminders: [Reminder] {
        allReminders
            .filter { $0.isEnabled && $0.medication != nil }
            .sorted { ($0.hour, $0.minute) < ($1.hour, $1.minute) }
    }

    private var formattedTodayDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "EEEE, d 'de' MMMM"
        let raw = formatter.string(from: Date())
        return raw.prefix(1).uppercased() + raw.dropFirst()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // 1. Tarjeta de adherencia semanal (Púrpura Real + Verde Esmeralda)
                    AdherenceCardView(stats: stats)

                    // 2. Alerta de stock bajo (si aplica)
                    if !lowStockMeds.isEmpty {
                        LowStockBannerView(count: lowStockMeds.count) {
                            selectedTab = .pharmacies
                        }
                    }

                    // 3. Accesos rápidos
                    QuickActionsStripView(
                        onRecordDose: {
                            selectedReminderForSheet = nil
                            showRecordDoseSheet = true
                        },
                        onAddMedication: { showAddMedicationSheet = true },
                        onDrugDatabase: { showDrugSearch = true },
                        onPharmacies: { selectedTab = .pharmacies },
                        onPlaces: { showPlaces = true }
                    )

                    // 4. Sección de recordatorios del día
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Tus Tomas Programadas")
                                .font(.headline)
                            Spacer()
                            Text("\(activeReminders.count) activas")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppColors.primary)
                        }

                        if activeReminders.isEmpty {
                            EmptyRemindersCardView {
                                showAddMedicationSheet = true
                            }
                        } else {
                            ForEach(activeReminders) { reminder in
                                ReminderRowCardView(
                                    reminder: reminder,
                                    onTakeNow: { recordTakenNow(reminder) },
                                    onPickTime: {
                                        selectedReminderForSheet = reminder
                                        showRecordDoseSheet = true
                                    },
                                    onSkip: { recordSkipped(reminder) }
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .navigationTitle("Hola, \(authManager.currentUser?.displayName ?? "Usuario")")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(formattedTodayDate)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        authManager.signOut()
                    } label: {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundStyle(.red)
                    }
                    .accessibilityLabel("Cerrar Sesión")
                }
            }
            .navigationDestination(isPresented: $showDrugSearch) {
                DrugSearchView()
            }
            .navigationDestination(isPresented: $showPlaces) {
                PlacesView()
            }
            .sheet(isPresented: $showRecordDoseSheet) {
                RecordDoseSheet(
                    initialReminder: selectedReminderForSheet,
                    medications: medications
                )
            }
            .sheet(isPresented: $showAddMedicationSheet) {
                AddEditMedicationView(medicationToEdit: nil)
            }
        }
    }

    private func recordTakenNow(_ reminder: Reminder) {
        guard let med = reminder.medication else { return }
        let amount = max(1, Int(reminder.dosageAmount))
        med.currentStock = max(0, med.currentStock - amount)
        reminder.lastActionDate = Date()

        let dosageText = reminder.dosageAmount.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(reminder.dosageAmount))
            : String(format: "%.1f", reminder.dosageAmount)

        let entry = DoseHistory(
            userId: authManager.currentUserId,
            medicationId: med.id,
            reminderId: reminder.id,
            medicationName: med.name,
            activeCompound: med.activeCompound,
            dosageTaken: dosageText,
            scheduledTime: reminder.scheduledTodayDate,
            actionTime: Date(),
            status: "TAKEN",
            notes: ""
        )
        modelContext.insert(entry)
        try? modelContext.save()
    }

    private func recordSkipped(_ reminder: Reminder) {
        guard let med = reminder.medication else { return }
        reminder.lastActionDate = Date()

        let entry = DoseHistory(
            userId: authManager.currentUserId,
            medicationId: med.id,
            reminderId: reminder.id,
            medicationName: med.name,
            activeCompound: med.activeCompound,
            dosageTaken: "0",
            scheduledTime: reminder.scheduledTodayDate,
            actionTime: Date(),
            status: "SKIPPED",
            notes: "Omitida desde inicio"
        )
        modelContext.insert(entry)
        try? modelContext.save()
    }
}

private struct AdherenceCardView: View {
    let stats: AdherenceStats

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Adherencia Semanal")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))

                Text("\(stats.percentage)%")
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text(
                    stats.totalCount > 0
                        ? "\(stats.takenCount) de \(stats.totalCount) dosis tomadas (últimos 7 días)"
                        : "Sin registros recientes. ¡Empieza hoy!"
                )
                .font(.caption)
                .foregroundStyle(.white.opacity(0.85))
            }

            Spacer()

            ZStack {
                Circle()
                    .stroke(.white.opacity(0.25), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: Double(stats.percentage) / 100.0)
                    .stroke(AppColors.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "heart.text.square.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
            }
            .frame(width: 66, height: 66)
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: AppColors.primary.opacity(0.25), radius: 8, y: 4)
    }
}

private struct LowStockBannerView: View {
    let count: Int
    let onFindPharmacies: () -> Unit

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title3)
                .foregroundStyle(AppColors.stockLow)

            VStack(alignment: .leading, spacing: 2) {
                Text("Inventario bajo (\(count))")
                    .font(.subheadline.bold())
                    .foregroundStyle(AppColors.stockLow)
                Text("Algunos medicamentos están por agotarse.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Farmacias", action: onFindPharmacies)
                .font(.caption.bold())
                .buttonStyle(.borderedProminent)
                .tint(AppColors.stockLow)
        }
        .padding(14)
        .background(AppColors.stockLow.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct QuickActionsStripView: View {
    let onRecordDose: () -> Unit
    let onAddMedication: () -> Unit
    let onDrugDatabase: () -> Unit
    let onPharmacies: () -> Unit
    let onPlaces: () -> Unit

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                QuickActionButton(title: "Registrar Toma", icon: "checkmark.circle.fill", isHighlighted: true, action: onRecordDose)
                QuickActionButton(title: "Añadir Medicina", icon: "plus.circle.fill", isHighlighted: false, action: onAddMedication)
                QuickActionButton(title: "Catálogo FDA", icon: "magnifyingglass.circle.fill", isHighlighted: false, action: onDrugDatabase)
                QuickActionButton(title: "Farmacias", icon: "map.fill", isHighlighted: false, action: onPharmacies)
                QuickActionButton(title: "Geovallas", icon: "location.viewfinder", isHighlighted: false, action: onPlaces)
            }
        }
    }
}

private struct QuickActionButton: View {
    let title: String
    let icon: String
    let isHighlighted: Bool
    let action: () -> Unit

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(isHighlighted ? AppColors.primary : AppColors.accent)
                Text(title)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(isHighlighted ? AppColors.primary : .primary)
                    .lineLimit(1)
            }
            .frame(width: 96, height: 68)
            .background(isHighlighted ? AppColors.primary.opacity(0.12) : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}

private struct ReminderRowCardView: View {
    let reminder: Reminder
    let onTakeNow: () -> Unit
    let onPickTime: () -> Unit
    let onSkip: () -> Unit

    var body: some View {
        let med = reminder.medication
        let isPastDue = reminder.isPastDueToday

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(reminder.formattedTime)
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(isPastDue ? AppColors.pillPending : AppColors.primary)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())

                Spacer()

                if reminder.wasAttendedToday {
                    Label("Atendida hoy", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppColors.accent)
                } else if isPastDue {
                    Text("Retrasada")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppColors.pillPending)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(med?.name ?? "Medicamento")
                    .font(.headline)
                Text("\(med?.activeCompound ?? "") • \(med?.concentration ?? "")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Button(action: onTakeNow) {
                    Label("Tomar", systemImage: "checkmark")
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.accent)

                Button(action: onPickTime) {
                    Label("Poner Hora", systemImage: "clock")
                        .font(.caption.bold())
                }
                .buttonStyle(.bordered)
                .tint(AppColors.primary)

                Button(action: onSkip) {
                    Image(systemName: "xmark")
                        .font(.caption.bold())
                }
                .buttonStyle(.bordered)
                .tint(AppColors.pillSkipped)
                .accessibilityLabel("Omitir dosis")
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct EmptyRemindersCardView: View {
    let onAdd: () -> Unit

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "alarm")
                .font(.system(size: 38))
                .foregroundStyle(AppColors.primary.opacity(0.6))

            Text("No tienes alarmas programadas")
                .font(.subheadline.bold())

            Text("Agrega un medicamento y configura un horario para recibir notificaciones precisas.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Configurar Medicamento", action: onAdd)
                .buttonStyle(.borderedProminent)
                .tint(AppColors.primary)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
