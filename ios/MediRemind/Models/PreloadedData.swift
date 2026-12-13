import Foundation
import SwiftData

/// Catálogo precargado de 16 fármacos esenciales y lugares predeterminados (Casa y Trabajo).
/// Equivalente a `PreloadedMedications.kt` y `DatabaseCallback` de Android.
enum PreloadedData {
    @MainActor
    static func seedIfNeeded(in context: ModelContext) {
        let medDescriptor = FetchDescriptor<Medication>()
        let existingMedsCount = (try? context.fetchCount(medDescriptor)) ?? 0

        if existingMedsCount == 0 {
            for med in initialMedications() {
                context.insert(med)
            }
        }

        let placeDescriptor = FetchDescriptor<SavedPlace>()
        let existingPlacesCount = (try? context.fetchCount(placeDescriptor)) ?? 0

        if existingPlacesCount == 0 {
            context.insert(
                SavedPlace(
                    name: "Casa",
                    address: "Mi Hogar (Ubicación de descanso)",
                    latitude: 19.432608,
                    longitude: -99.133209,
                    radiusMeters: 150.0,
                    notifyOnEntry: true,
                    notifyOnExit: false,
                    isEnabled: true
                )
            )
            context.insert(
                SavedPlace(
                    name: "Trabajo",
                    address: "Oficina / Trabajo",
                    latitude: 19.427025,
                    longitude: -99.167665,
                    radiusMeters: 200.0,
                    notifyOnEntry: false,
                    notifyOnExit: true,
                    isEnabled: true
                )
            )
        }

        try? context.save()
    }

    /// Datos de demostración usados únicamente cuando se toman capturas automáticas en CI (`--screenshot-screen`).
    @MainActor
    static func seedDemoPreviewData(in context: ModelContext) {
        let meds = (try? context.fetch(FetchDescriptor<Medication>(sortBy: [SortDescriptor(\.name)]))) ?? []
        guard let firstMed = meds.first(where: { $0.name.contains("Paracetamol") }) ?? meds.first,
              let secondMed = meds.first(where: { $0.name.contains("Ibuprofeno") }) ?? meds.dropFirst().first,
              let thirdMed = meds.first(where: { $0.name.contains("Metformina") }) ?? meds.last else { return }

        // Simular un medicamento con inventario bajo para mostrar el banner de alerta en Inicio
        if let azitro = meds.first(where: { $0.name.contains("Azitromicina") }) {
            azitro.currentStock = 3
        }

        let rem1 = Reminder(medication: firstMed, hour: 8, minute: 0, dosageAmount: 1.0, isEnabled: true, lastActionDate: Date())
        let rem2 = Reminder(medication: secondMed, hour: 14, minute: 0, dosageAmount: 1.0, isEnabled: true)
        let rem3 = Reminder(medication: thirdMed, hour: 21, minute: 0, dosageAmount: 1.0, isEnabled: true)
        context.insert(rem1)
        context.insert(rem2)
        context.insert(rem3)

        let now = Date()
        let h1 = DoseHistory(
            userId: "guest_local",
            medicationId: firstMed.id,
            reminderId: rem1.id,
            medicationName: firstMed.name,
            activeCompound: firstMed.activeCompound,
            dosageTaken: "1",
            scheduledTime: now.addingTimeInterval(-3600),
            actionTime: now.addingTimeInterval(-3540),
            status: "TAKEN",
            notes: "Tomada después del desayuno"
        )
        let h2 = DoseHistory(
            userId: "guest_local",
            medicationId: secondMed.id,
            reminderId: rem2.id,
            medicationName: secondMed.name,
            activeCompound: secondMed.activeCompound,
            dosageTaken: "1",
            scheduledTime: now.addingTimeInterval(-86400),
            actionTime: now.addingTimeInterval(-86400 + 25 * 60),
            status: "TAKEN",
            notes: "Tomada en la oficina"
        )
        let h3 = DoseHistory(
            userId: "guest_local",
            medicationId: thirdMed.id,
            reminderId: rem3.id,
            medicationName: thirdMed.name,
            activeCompound: thirdMed.activeCompound,
            dosageTaken: "0",
            scheduledTime: now.addingTimeInterval(-172800),
            actionTime: now.addingTimeInterval(-172800),
            status: "SKIPPED",
            notes: "Olvidada durante viaje"
        )
        context.insert(h1)
        context.insert(h2)
        context.insert(h3)
        try? context.save()
    }

    static func initialMedications() -> [Medication] {
        [
            // --- ANALGÉSICOS Y ANTIINFLAMATORIOS ---
            Medication(
                name: "Paracetamol (Tempra / Tylenol)",
                activeCompound: "Paracetamol (Acetaminofén)",
                presentation: "Tabletas",
                concentration: "500 mg",
                administrationRoute: "Oral",
                instructions: "Tomar con o sin alimentos. No superar 3g al día. Evitar bebidas alcohólicas.",
                currentStock: 20,
                unit: "pastillas",
                colorHex: "#2E7D32"
            ),
            Medication(
                name: "Ibuprofeno (Motrin / Advil)",
                activeCompound: "Ibuprofeno",
                presentation: "Cápsulas de gel",
                concentration: "400 mg",
                administrationRoute: "Oral",
                instructions: "Tomar estrictamente después de los alimentos o con leche para evitar irritación gástrica.",
                currentStock: 15,
                unit: "cápsulas",
                colorHex: "#E65100"
            ),
            Medication(
                name: "Naproxeno Sódico (Flanax)",
                activeCompound: "Naproxeno",
                presentation: "Tabletas",
                concentration: "550 mg",
                administrationRoute: "Oral",
                instructions: "Tomar cada 12 horas con suficiente agua tras ingerir alimentos.",
                currentStock: 12,
                unit: "pastillas",
                colorHex: "#0277BD"
            ),
            Medication(
                name: "Aspirina Protect",
                activeCompound: "Ácido Acetilsalicílico",
                presentation: "Tabletas con capa entérica",
                concentration: "100 mg",
                administrationRoute: "Oral",
                instructions: "Tomar preferentemente a la misma hora del día, con medio vaso de agua.",
                currentStock: 30,
                unit: "pastillas",
                colorHex: "#C2185B"
            ),

            // --- ANTIBIÓTICOS ---
            Medication(
                name: "Amoxicilina con Ácido Clavulánico (Augmentin)",
                activeCompound: "Amoxicilina / Ácido Clavulánico",
                presentation: "Tabletas",
                concentration: "875 mg / 125 mg",
                administrationRoute: "Oral",
                instructions: "Tomar al inicio de una comida. Completar los días prescritos por el médico aunque no haya síntomas.",
                currentStock: 14,
                unit: "pastillas",
                colorHex: "#6A1B9A"
            ),
            Medication(
                name: "Azitromicina (Zithromax)",
                activeCompound: "Azitromicina",
                presentation: "Tabletas",
                concentration: "500 mg",
                administrationRoute: "Oral",
                instructions: "Tomar 1 hora antes de las comidas o 2 horas después.",
                currentStock: 6,
                unit: "pastillas",
                colorHex: "#1565C0"
            ),
            Medication(
                name: "Ciprofloxacino",
                activeCompound: "Ciprofloxacino",
                presentation: "Tabletas",
                concentration: "500 mg",
                administrationRoute: "Oral",
                instructions: "Beber abundante agua durante el tratamiento. Evitar tomarlo simultáneamente con lácteos.",
                currentStock: 10,
                unit: "pastillas",
                colorHex: "#00838F"
            ),

            // --- SALUD CARDIOVASCULAR Y METABÓLICA ---
            Medication(
                name: "Losartán Potásico (Cozaar)",
                activeCompound: "Losartán",
                presentation: "Comprimidos recubiertos",
                concentration: "50 mg",
                administrationRoute: "Oral",
                instructions: "Tomar en ayunas o con alimentos, siempre a la misma hora para control de presión arterial.",
                currentStock: 30,
                unit: "pastillas",
                colorHex: "#AD1457"
            ),
            Medication(
                name: "Amlodipino (Norvasc)",
                activeCompound: "Besilato de Amlodipino",
                presentation: "Tabletas",
                concentration: "5 mg",
                administrationRoute: "Oral",
                instructions: "Monitorear presión arterial y no suspender bruscamente sin indicación médica.",
                currentStock: 30,
                unit: "pastillas",
                colorHex: "#283593"
            ),
            Medication(
                name: "Metformina (Glucophage)",
                activeCompound: "Clorhidrato de Metformina",
                presentation: "Tabletas de liberación prolongada",
                concentration: "850 mg",
                administrationRoute: "Oral",
                instructions: "Tomar durante o inmediatamente después del desayuno o la cena.",
                currentStock: 40,
                unit: "pastillas",
                colorHex: "#00695C"
            ),
            Medication(
                name: "Atorvastatina (Lipitor)",
                activeCompound: "Atorvastatina Cálcica",
                presentation: "Tabletas",
                concentration: "20 mg",
                administrationRoute: "Oral",
                instructions: "Tomar una vez al día por la noche antes de dormir.",
                currentStock: 28,
                unit: "pastillas",
                colorHex: "#4527A0"
            ),

            // --- SISTEMA GASTROINTESTINAL ---
            Medication(
                name: "Omeprazol (Losec)",
                activeCompound: "Omeprazol",
                presentation: "Cápsulas con microgránulos",
                concentration: "20 mg",
                administrationRoute: "Oral",
                instructions: "Tomar 30 minutos antes del desayuno con medio vaso de agua. Tragar entera sin masticar.",
                currentStock: 28,
                unit: "cápsulas",
                colorHex: "#37474F"
            ),
            Medication(
                name: "Pantoprazol",
                activeCompound: "Pantoprazol Magnésico",
                presentation: "Tabletas con capa entérica",
                concentration: "40 mg",
                administrationRoute: "Oral",
                instructions: "Ingerir por la mañana en ayunas sin triturar ni masticar.",
                currentStock: 14,
                unit: "pastillas",
                colorHex: "#4E342E"
            ),

            // --- SISTEMA RESPIRATORIO Y ALERGIAS ---
            Medication(
                name: "Salbutamol (Ventolin)",
                activeCompound: "Sulfato de Salbutamol",
                presentation: "Aerosol para inhalación",
                concentration: "100 mcg / disparo",
                administrationRoute: "Inhalatoria",
                instructions: "Agitar el inhalador antes de cada uso. Enjuagar la boca con agua tras la inhalación.",
                currentStock: 200,
                unit: "disparos",
                colorHex: "#0097A7"
            ),
            Medication(
                name: "Loratadina",
                activeCompound: "Loratadina",
                presentation: "Jarabe / Solución oral",
                concentration: "100 mg / 100 ml",
                administrationRoute: "Oral",
                instructions: "Medir con vaso dosificador. No produce somnolencia significativa.",
                currentStock: 120,
                unit: "ml",
                colorHex: "#558B2F"
            ),
            Medication(
                name: "Cetirizina (Zyrtec)",
                activeCompound: "Diclorhidrato de Cetirizina",
                presentation: "Tabletas",
                concentration: "10 mg",
                administrationRoute: "Oral",
                instructions: "Tomar una dosis única diaria preferentemente por la noche si causa somnolencia leve.",
                currentStock: 10,
                unit: "pastillas",
                colorHex: "#827717"
            )
        ]
    }
}
