import SwiftData
import SwiftUI

/// Gestión de zonas geolocalizadas (Geovallas / `CLCircularRegion`) para Casa, Trabajo, etc.
/// Equivalente a `PlacesScreen.kt` en Android.
struct PlacesView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var locationManager: LocationManager

    @Query(sort: \SavedPlace.name) private var places: [SavedPlace]

    @State private var showAddSheet = false
    @State private var newPlaceName = "Mi Casa"
    @State private var notifyOnEntry = true
    @State private var radiusMeters: Double = 150.0

    var body: some View {
        List {
            Section {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "info.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.primary)

                    Text("Las alertas por geovalla usan CoreLocation en segundo plano para recordarte tus medicamentos automáticamente al llegar a Casa o a tu Trabajo.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
                .listRowBackground(AppColors.primary.opacity(0.08))
            }

            Section("Tus Zonas Configuradas (\(places.count))") {
                if places.isEmpty {
                    ContentUnavailableView(
                        "Sin geovallas registradas",
                        systemImage: "mappin.slash",
                        description: Text("Añade tu Casa u Oficina para activar recordatorios contextuales.")
                    )
                } else {
                    ForEach(places) { place in
                        HStack(spacing: 12) {
                            Image(systemName: place.name.lowercased().contains("casa") ? "house.fill" : "building.2.fill")
                                .font(.title3)
                                .foregroundStyle(place.isEnabled ? AppColors.primary : .secondary)
                                .frame(width: 30)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(place.name)
                                    .font(.subheadline.bold())
                                Text(place.address)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("Radio: \(Int(place.radiusMeters))m • \(place.notifyOnEntry ? "Al llegar" : "Al salir")")
                                    .font(.caption2)
                                    .foregroundStyle(AppColors.accent)
                            }

                            Spacer()

                            Toggle("", isOn: Binding(
                                get: { place.isEnabled },
                                set: { enabled in
                                    place.isEnabled = enabled
                                    if enabled {
                                        locationManager.requestAlwaysPermissionForGeofences()
                                        locationManager.registerGeofence(for: place)
                                    } else {
                                        locationManager.removeGeofence(for: place)
                                    }
                                    try? modelContext.save()
                                }
                            ))
                            .labelsHidden()
                            .tint(AppColors.accent)
                        }
                        .padding(.vertical, 4)
                        .swipeActions {
                            Button(role: .destructive) {
                                locationManager.removeGeofence(for: place)
                                modelContext.delete(place)
                                try? modelContext.save()
                            } label: {
                                Label("Eliminar", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Geovallas y Lugares")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppColors.primary)
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            NavigationStack {
                Form {
                    Section("Nueva Zona GPS") {
                        TextField("Nombre del lugar (ej. Casa, Oficina)", text: $newPlaceName)
                        Toggle("Alertar al llegar (Entrada)", isOn: $notifyOnEntry)
                            .tint(AppColors.accent)
                        VStack(alignment: .leading) {
                            Text("Radio de cobertura: \(Int(radiusMeters)) metros")
                                .font(.subheadline)
                            Slider(value: $radiusMeters, in: 100...500, step: 50)
                                .tint(AppColors.primary)
                        }
                    }

                    Section {
                        Text("Se guardará tu posición GPS actual para activar el monitoreo perimetral con CoreLocation.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("Registrar Zona")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showAddSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Guardar") { addNewPlace() }
                            .fontWeight(.bold)
                            .disabled(newPlaceName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func addNewPlace() {
        let coord = locationManager.currentLocation?.coordinate ?? LocationManager.fallbackCoordinate
        let place = SavedPlace(
            name: newPlaceName.trimmingCharacters(in: .whitespacesAndNewlines),
            address: "Coordenadas fijadas por GPS",
            latitude: coord.latitude,
            longitude: coord.longitude,
            radiusMeters: radiusMeters,
            notifyOnEntry: notifyOnEntry,
            notifyOnExit: !notifyOnEntry,
            isEnabled: true
        )
        modelContext.insert(place)
        try? modelContext.save()
        locationManager.requestAlwaysPermissionForGeofences()
        locationManager.registerGeofence(for: place)
        showAddSheet = false
    }
}
