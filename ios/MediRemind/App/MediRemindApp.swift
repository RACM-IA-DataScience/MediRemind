import SwiftData
import SwiftUI

/// Punto de entrada principal de MediRemind para iOS.
/// Equivalente a `MediRemindApp.kt` + `MainActivity.kt` en Android.
@main
struct MediRemindApp: App {
    let modelContainer: ModelContainer

    @StateObject private var authManager = AuthManager()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var locationManager = LocationManager()

    init() {
        let schema = Schema([
            Medication.self,
            Reminder.self,
            DoseHistory.self,
            SavedPlace.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            self.modelContainer = container
            PreloadedData.seedIfNeeded(in: container.mainContext)
        } catch {
            fatalError("No se pudo inicializar SwiftData para MediRemind: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authManager)
                .environmentObject(notificationManager)
                .environmentObject(locationManager)
                .tint(AppColors.primary)
                .onAppear {
                    notificationManager.modelContainer = modelContainer
                    notificationManager.authManager = authManager
                    locationManager.notificationManager = notificationManager
                }
        }
        .modelContainer(modelContainer)
    }
}
