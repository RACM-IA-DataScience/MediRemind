import Foundation
import SwiftData
import UserNotifications

/// Gestor de notificaciones locales interactivas en iOS (`UNUserNotificationCenter`).
/// Reemplaza a `NotificationHelper`, `AlarmReceiver`, `NotificationActionReceiver` y `BootReceiver` de Android:
/// iOS conserva automáticamente las notificaciones programadas incluso tras reiniciar el iPhone.
@MainActor
final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let categoryIdentifier = "MEDICATION_REMINDER"
    static let actionTakeIdentifier = "ACTION_TAKE_DOSE"
    static let actionSnoozeIdentifier = "ACTION_SNOOZE_DOSE"

    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    /// Referencias inyectadas al iniciar la app para poder registrar tomas desde botones de notificación.
    var modelContainer: ModelContainer?
    weak var authManager: AuthManager?

    override init() {
        super.init()
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        registerCategories()
        Task { await refreshAuthorizationStatus() }
    }

    func requestAuthorization() async {
        let center = UNUserNotificationCenter.current()
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            // El estado se refleja en refreshAuthorizationStatus
        }
        await refreshAuthorizationStatus()
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    private func registerCategories() {
        let takeAction = UNNotificationAction(
            identifier: Self.actionTakeIdentifier,
            title: "Tomar ahora",
            options: []
        )
        let snoozeAction = UNNotificationAction(
            identifier: Self.actionSnoozeIdentifier,
            title: "Posponer 10 min",
            options: []
        )

        let category = UNNotificationCategory(
            identifier: Self.categoryIdentifier,
            actions: [takeAction, snoozeAction],
            intentIdentifiers: [],
            options: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    /// Programa recordatorios recurrentes semanales para una alarma activa.
    func scheduleReminder(_ reminder: Reminder) {
        cancelReminder(reminderId: reminder.id)
        guard reminder.isEnabled, let medication = reminder.medication else { return }

        let content = UNMutableNotificationContent()
        content.title = "Hora de tu medicamento: \(medication.name)"
        content.subtitle = "\(medication.activeCompound) • \(medication.concentration)"
        content.body = "Dosis: \(formatDosage(reminder.dosageAmount)) \(medication.unit). \(medication.instructions)"
        content.sound = reminder.soundEnabled ? .default : nil
        content.categoryIdentifier = Self.categoryIdentifier
        content.interruptionLevel = .timeSensitive
        content.userInfo = [
            "reminderId": reminder.id.uuidString,
            "medicationId": medication.id.uuidString,
            "medicationName": medication.name,
            "activeCompound": medication.activeCompound,
            "dosageAmount": reminder.dosageAmount,
            "snoozeMinutes": reminder.snoozeMinutes,
            "hour": reminder.hour,
            "minute": reminder.minute
        ]

        let weekdays = reminder.iosWeekdays
        if weekdays.count == 7 || weekdays.isEmpty {
            // Una sola notificación diaria recurrente (ahorra cupo del límite de 64 de iOS)
            var components = DateComponents()
            components.hour = reminder.hour
            components.minute = reminder.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(
                identifier: "reminder-\(reminder.id.uuidString)-daily",
                content: content,
                trigger: trigger
            )
            UNUserNotificationCenter.current().add(request)
        } else {
            for weekday in weekdays {
                var components = DateComponents()
                components.weekday = weekday
                components.hour = reminder.hour
                components.minute = reminder.minute
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                let request = UNNotificationRequest(
                    identifier: "reminder-\(reminder.id.uuidString)-day-\(weekday)",
                    content: content,
                    trigger: trigger
                )
                UNUserNotificationCenter.current().add(request)
            }
        }
    }

    func cancelReminder(reminderId: UUID) {
        let prefix = "reminder-\(reminderId.uuidString)"
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let idsToRemove = requests
                .map(\.identifier)
                .filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: idsToRemove)
        }
    }

    /// Programa una notificación puntual tras pulsar "Posponer".
    func scheduleSnooze(userInfo: [AnyHashable: Any], minutes: Int = 10) {
        let medName = (userInfo["medicationName"] as? String) ?? "Medicamento"
        let compound = (userInfo["activeCompound"] as? String) ?? ""

        let content = UNMutableNotificationContent()
        content.title = "Recordatorio pospuesto: \(medName)"
        content.body = compound.isEmpty ? "No olvides tomar tu dosis pendiente." : "\(compound) • Es hora de tomar tu dosis."
        content.sound = .default
        content.categoryIdentifier = Self.categoryIdentifier
        content.interruptionLevel = .timeSensitive
        content.userInfo = userInfo

        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(max(1, minutes) * 60),
            repeats: false
        )
        let request = UNNotificationRequest(
            identifier: "snooze-\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    /// Notificación contextual emitida cuando CoreLocation detecta entrada o salida de una geovalla.
    func showGeofenceNotification(placeName: String, isEntry: Bool) {
        let content = UNMutableNotificationContent()
        content.title = isEntry ? "Llegaste a \(placeName)" : "Saliste de \(placeName)"
        content.body = isEntry
            ? "Verifica si tienes medicamentos pendientes por tomar al llegar a \(placeName)."
            : "¿Llevas tus medicamentos contigo antes de alejarte de \(placeName)?"
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let request = UNNotificationRequest(
            identifier: "geofence-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func formatDosage(_ amount: Double) -> String {
        amount.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(amount)) : String(format: "%.1f", amount)
    }

    // MARK: - UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let actionId = response.actionIdentifier

        await MainActor.run {
            switch actionId {
            case Self.actionSnoozeIdentifier:
                let snoozeMinutes = (userInfo["snoozeMinutes"] as? Int) ?? 10
                self.scheduleSnooze(userInfo: userInfo, minutes: snoozeMinutes)

            case Self.actionTakeIdentifier:
                self.recordDoseFromNotification(userInfo: userInfo)

            default:
                break
            }
        }
    }

    private func recordDoseFromNotification(userInfo: [AnyHashable: Any]) {
        guard let container = modelContainer,
              let medIdStr = userInfo["medicationId"] as? String,
              let medId = UUID(uuidString: medIdStr) else { return }

        let context = container.mainContext
        let reminderId = (userInfo["reminderId"] as? String).flatMap(UUID.init)
        let medName = (userInfo["medicationName"] as? String) ?? "Medicamento"
        let compound = (userInfo["activeCompound"] as? String) ?? ""
        let dosage = (userInfo["dosageAmount"] as? Double) ?? 1.0
        let hour = userInfo["hour"] as? Int
        let minute = userInfo["minute"] as? Int

        var scheduledDate: Date?
        if let hour, let minute {
            var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
            comps.hour = hour
            comps.minute = minute
            scheduledDate = Calendar.current.date(from: comps)
        }

        // Descontar inventario
        let medFetch = FetchDescriptor<Medication>(predicate: #Predicate { $0.id == medId })
        if let medication = try? context.fetch(medFetch).first {
            medication.currentStock = max(0, medication.currentStock - max(1, Int(dosage)))
        }

        // Actualizar última acción del recordatorio
        if let reminderId {
            let remFetch = FetchDescriptor<Reminder>(predicate: #Predicate { $0.id == reminderId })
            if let reminder = try? context.fetch(remFetch).first {
                reminder.lastActionDate = Date()
            }
        }

        // Registrar historial encapsulado al usuario actual
        let history = DoseHistory(
            userId: authManager?.currentUserId ?? "guest_local",
            medicationId: medId,
            reminderId: reminderId,
            medicationName: medName,
            activeCompound: compound,
            dosageTaken: formatDosage(dosage),
            scheduledTime: scheduledDate,
            actionTime: Date(),
            status: "TAKEN",
            notes: "Confirmado desde notificación"
        )
        context.insert(history)
        try? context.save()
    }
}
