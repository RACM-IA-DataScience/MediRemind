import Foundation
import SwiftData

/// Registro de auditoría y adherencia por usuario (`userId`).
/// Registra tanto la hora programada como la hora real en que se tomó el medicamento.
/// Equivalente a `DoseHistoryEntity.kt` en Android.
@Model
final class DoseHistory {
    @Attribute(.unique) var id: UUID
    var userId: String
    var medicationId: UUID
    var reminderId: UUID?
    var medicationName: String
    var activeCompound: String
    var dosageTaken: String
    var scheduledTime: Date?
    var actionTime: Date
    /// `"TAKEN"`, `"SKIPPED"` o `"SNOOZED"`
    var status: String
    var notes: String

    init(
        id: UUID = UUID(),
        userId: String = "guest_local",
        medicationId: UUID,
        reminderId: UUID? = nil,
        medicationName: String,
        activeCompound: String,
        dosageTaken: String,
        scheduledTime: Date? = nil,
        actionTime: Date = Date(),
        status: String,
        notes: String = ""
    ) {
        self.id = id
        self.userId = userId
        self.medicationId = medicationId
        self.reminderId = reminderId
        self.medicationName = medicationName
        self.activeCompound = activeCompound
        self.dosageTaken = dosageTaken
        self.scheduledTime = scheduledTime
        self.actionTime = actionTime
        self.status = status
        self.notes = notes
    }

    var delayFormatted: String? {
        guard status == "TAKEN" else { return nil }
        guard let scheduledTime else { return "Toma fuera de horario" }

        let diffMinutes = Int(actionTime.timeIntervalSince(scheduledTime) / 60.0)
        if diffMinutes > 10 {
            let hours = diffMinutes / 60
            let mins = diffMinutes % 60
            return hours > 0 ? "+\(hours)h \(mins)m de retraso" : "+\(mins)m de retraso"
        } else if diffMinutes < -10 {
            return "\(-diffMinutes)m antes"
        } else {
            return "A tiempo"
        }
    }

    var isDelayed: Bool {
        guard status == "TAKEN", let scheduledTime else { return false }
        let diffMinutes = Int(actionTime.timeIntervalSince(scheduledTime) / 60.0)
        return diffMinutes > 15
    }

    var formattedScheduledTime: String {
        guard let scheduledTime else { return "Sin hora programada" }
        return DoseHistory.timeFormatter.string(from: scheduledTime)
    }

    var formattedActionTime: String {
        DoseHistory.dateTimeFormatter.string(from: actionTime)
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "hh:mm a"
        return formatter
    }()

    private static let dateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_MX")
        formatter.dateFormat = "dd/MM/yyyy • hh:mm a"
        return formatter
    }()
}

struct AdherenceStats {
    let takenCount: Int
    let skippedCount: Int
    let totalCount: Int
    let percentage: Int

    static func compute(from history: [DoseHistory], days: Int = 7) -> AdherenceStats {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date.distantPast
        let recent = history.filter { $0.actionTime >= cutoff }
        let taken = recent.filter { $0.status == "TAKEN" }.count
        let skipped = recent.filter { $0.status == "SKIPPED" }.count
        let total = taken + skipped
        let pct = total > 0 ? Int((Double(taken) / Double(total)) * 100.0) : 100
        return AdherenceStats(takenCount: taken, skippedCount: skipped, totalCount: total, percentage: pct)
    }
}
