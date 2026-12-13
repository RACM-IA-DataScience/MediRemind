import SwiftUI

/// Radar GPS de farmacias cercanas ordenadas por distancia métrica (Haversine) con apertura en Apple Maps.
/// Equivalente a `PharmaciesScreen.kt` en Android.
struct PharmaciesView: View {
    @EnvironmentObject private var locationManager: LocationManager
    @State private var showPlaces = false

    var body: some View {
        NavigationStack {
            List {
                // Tarjeta de cabecera GPS
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "location.north.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                            Text("Radar GPS de Farmacias")
                                .font(.headline)
                                .foregroundStyle(.white)
                            Spacer()
                            if locationManager.isLoadingLocation {
                                ProgressView().tint(.white)
                            }
                        }

                        Text("Encuentra farmacias cercanas a tu posición actual para resurtir tus medicamentos antes de quedarte sin inventario.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.9))

                        HStack(spacing: 10) {
                            Button {
                                locationManager.fetchCurrentLocation()
                            } label: {
                                Label("Actualizar GPS", systemImage: "arrow.clockwise")
                                    .font(.caption.bold())
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AppColors.accent)

                            Button {
                                locationManager.openNearbyPharmaciesInMaps()
                            } label: {
                                Label("Abrir Mapas", systemImage: "map")
                                    .font(.caption.bold())
                            }
                            .buttonStyle(.bordered)
                            .tint(.white)
                        }
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(
                        LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }

                Section("Farmacias Cercanas (\(locationManager.nearbyPharmacies.count))") {
                    ForEach(locationManager.nearbyPharmacies) { pharmacy in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(pharmacy.name)
                                        .font(.subheadline.bold())
                                    Text(pharmacy.address)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(LocationManager.formatDistance(pharmacy.distanceMeters))
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(AppColors.primary.opacity(0.12))
                                    .foregroundStyle(AppColors.primary)
                                    .clipShape(Capsule())
                            }

                            HStack {
                                if pharmacy.isOpen24Hours {
                                    Label("Abierto 24 h", systemImage: "clock.badge.checkmark")
                                        .font(.caption2.bold())
                                        .foregroundStyle(AppColors.accent)
                                } else {
                                    Label("Horario regular", systemImage: "clock")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                Button {
                                    locationManager.openInMaps(pharmacy: pharmacy)
                                } label: {
                                    Label("Cómo llegar", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                                        .font(.caption.bold())
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(AppColors.primary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Farmacias")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showPlaces = true
                    } label: {
                        Label("Geovallas", systemImage: "location.viewfinder")
                    }
                }
            }
            .navigationDestination(isPresented: $showPlaces) {
                PlacesView()
            }
            .onAppear {
                if !ScreenshotMode.isActive && locationManager.currentLocation == nil {
                    locationManager.fetchCurrentLocation()
                }
            }
        }
    }
}
