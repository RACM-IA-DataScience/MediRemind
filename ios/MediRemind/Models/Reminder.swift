import Foundation
import SwiftData

/// Define un recordatorio periódico para la toma de un medicamento.
/// Equivalente a `ReminderEntity.kt` en Android.
@Model
final class Reminder {
    @Attribute(.unique) var id: UUID
    var medication: Medication?
    var hour: Int
    var minute: Int
    /// Días activos separados por coma (1 = Lunes ... 7 = Domingo).
    var daysOfWeek: String
    var dosageAmount: Double
    var isEnabled: Bool
    var snoozeMinutes: Int
    var soundEnabled: Bool
    var lastActionDate: Date?

    init(
        id: UUID = UUID(),
        medication: Medication? = nil,
        hour: Int,
        minute: Int,
        daysOfWeek: String = "1,2,3,4,5,6,7",
        dosageAmount: Double = 1.0,
        isEnabled: Bool = true,
        snoozeMinutes: Int = 10,
        soundEnabled: Bool = true,
        lastActionDate: Date? = nil
    ) {
        self.id = id
        self.medication = medication
        self.hour = hour
        self.minute = minute
        self.daysOfWeek = daysOfWeek
        self.dosageAmount = dosageAmount
        self.isEnabled = isEnabled
        self.snoozeMinutes = snoozeMinutes
        self.soundEnabled = soundEnabled
        self.lastActionDate = lastActionDate
    }

    var formattedTime: String {
        let amPm = hour >= 12 ? "PM" : "AM"
        let h12 = (hour % 12 == 0) ? 12 : (hour % 12)
        return String(format: "%d:%02d %@", h12, minute, amPm)
    }

    var scheduledTodayDate: Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: Date())
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? Date()
    }

    var isPastDueToday: Bool {
        scheduledTodayDate < Date() && !wasAttendedToday
    }

    var wasAttendedToday: Bool {
        guard let lastActionDate else { return false }
        return Calendar.current.isDateInToday(lastActionDate)
    }

    /// Devuelve la lista de días en formato iOS (`1 = Domingo, 2 = Lunes ... 7 = Sábado`).
    var iosWeekdays: [Int] {
        daysOfWeek
            .split(separator: ",")
            .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            .filter { (1...7).contains($0) }
            .map { ($0 % 7) + 1 }
    }
}
