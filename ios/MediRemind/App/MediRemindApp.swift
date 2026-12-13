import SwiftData
import SwiftUI

/// Detecta el argumento `--screenshot-screen <pantalla>` usado para generar capturas limpias en CI.
enum ScreenshotMode {
    static var requestedScreen: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let idx = args.firstIndex(of: "--screenshot-screen"),
              args.indices.contains(idx + 1) else {
            return nil
        }
        return args[idx + 1].lowercased()
    }

    static var isActive: Bool {
        requestedScreen != nil
    }
}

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
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: ScreenshotMode.isActive
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            self.modelContainer = container
            PreloadedData.seedIfNeeded(in: container.mainContext)
            if ScreenshotMode.isActive {
                PreloadedData.seedDemoPreviewData(in: container.mainContext)
            }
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
