import Foundation
import SwiftData

/// Modelo persistente de medicamento en SwiftData.
/// Equivalente a `MedicationEntity.kt` (Room) en Android.
@Model
final class Medication {
    @Attribute(.unique) var id: UUID
    var name: String
    var activeCompound: String
    var presentation: String
    var concentration: String
    var administrationRoute: String
    var instructions: String
    var currentStock: Int
    var unit: String
    var lowStockThreshold: Int
    var colorHex: String
    var isCustom: Bool
    var createdAt: Date

    /// Relación 1-a-N con borrado en cascada: al borrar una medicina se eliminan sus alarmas.
    @Relationship(deleteRule: .cascade, inverse: \Reminder.medication)
    var reminders: [Reminder] = []

    init(
        id: UUID = UUID(),
        name: String,
        activeCompound: String,
        presentation: String = "Tabletas",
        concentration: String = "",
        administrationRoute: String = "Oral",
        instructions: String = "",
        currentStock: Int = 30,
        unit: String = "piezas",
        lowStockThreshold: Int = 5,
        colorHex: String = "#6D28D9",
        isCustom: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.activeCompound = activeCompound
        self.presentation = presentation
        self.concentration = concentration
        self.administrationRoute = administrationRoute
        self.instructions = instructions
        self.currentStock = currentStock
        self.unit = unit
        self.lowStockThreshold = lowStockThreshold
        self.colorHex = colorHex
        self.isCustom = isCustom
        self.createdAt = createdAt
    }

    var isLowStock: Bool {
        currentStock <= lowStockThreshold
    }
}
