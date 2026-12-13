import SwiftData
import SwiftUI

enum MainTab: Hashable {
    case home
    case medications
    case pharmacies
    case history
}

/// Navegación raíz con barra de pestañas inferior y guardia de autenticación.
/// Equivalente a `NavGraph.kt` + `Screen.kt` en Android.
struct RootView: View {
    @EnvironmentObject private var authManager: AuthManager
    @EnvironmentObject private var notificationManager: NotificationManager
    @EnvironmentObject private var locationManager: LocationManager

    @Query private var savedPlaces: [SavedPlace]
    @State private var selectedTab: MainTab = .home

    var body: some View {
        Group {
            if authManager.currentUser == nil {
                LoginView()
            } else {
                TabView(selection: $selectedTab) {
                    HomeView(selectedTab: $selectedTab)
                        .tabItem {
                            Label("Inicio", systemImage: "house.fill")
                        }
                        .tag(MainTab.home)

                    MedicationListView()
                        .tabItem {
                            Label("Medicinas", systemImage: "pills.fill")
                        }
                        .tag(MainTab.medications)

                    PharmaciesView()
                        .tabItem {
                            Label("Farmacias", systemImage: "cross.case.fill")
                        }
                        .tag(MainTab.pharmacies)

                    HistoryView()
                        .tabItem {
                            Label("Historial", systemImage: "calendar.badge.clock")
                        }
                        .tag(MainTab.history)
                }
                .tint(AppColors.primary)
                .task {
                    await notificationManager.requestAuthorization()
                    locationManager.syncGeofences(for: savedPlaces)
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: authManager.currentUser)
    }
}
