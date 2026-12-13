import AuthenticationServices
import SwiftUI

/// Pantalla de bienvenida e inicio de sesión (Sign in with Apple, Cuenta de Ejemplo y Modo Invitado).
/// Equivalente a `LoginScreen.kt` en Android.
struct LoginView: View {
    @EnvironmentObject private var authManager: AuthManager
    @Environment(\.colorScheme) private var colorScheme

    @State private var showMockSheet = false
    @State private var mockName = "Roberto González"
    @State private var mockEmail = "roberto.paciente@icloud.com"

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer(minLength: 28)

                // Logotipo oficial de MediRemind
                Image("AppLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: AppColors.primary.opacity(0.25), radius: 10, y: 4)

                VStack(spacing: 8) {
                    Text("MediRemind")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppColors.primary)

                    Text("Tu asistente inteligente de salud y recordatorio de medicamentos")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                }

                // Tarjeta de beneficios clave
                VStack(alignment: .leading, spacing: 14) {
                    FeatureRow(
                        icon: "bell.badge.fill",
                        text: "Alarmas y recordatorios precisos para cada dosis"
                    )
                    FeatureRow(
                        icon: "pills.circle.fill",
                        text: "Base de datos médica de compuestos y presentaciones (OpenFDA)"
                    )
                    FeatureRow(
                        icon: "location.circle.fill",
                        text: "Alertas geolocalizadas y radar de farmacias con GPS"
                    )
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(spacing: 12) {
                    // Botón oficial nativo: Iniciar Sesión con Apple
                    SignInWithAppleButton(.signIn) { request in
                        request.requestedScopes = [.fullName, .email]
                    } onCompletion: { result in
                        authManager.handleAppleSignIn(result: result)
                    }
                    .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    // Botón secundario: cuenta de ejemplo para probar en Simulador
                    Button {
                        showMockSheet = true
                    } label: {
                        Label("Probar con Cuenta de Ejemplo", systemImage: "person.crop.circle.badge.checkmark")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                    }
                    .buttonStyle(.bordered)
                    .tint(AppColors.primary)

                    // Modo Invitado 100% offline
                    Button {
                        authManager.signInAsGuest()
                    } label: {
                        Text("Continuar como Invitado (Modo Offline)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }

                if let error = authManager.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
        }
        .sheet(isPresented: $showMockSheet) {
            NavigationStack {
                Form {
                    Section("Personalizar cuenta de prueba") {
                        TextField("Nombre completo", text: $mockName)
                        TextField("Correo electrónico", text: $mockEmail)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                    }
                    Section {
                        Text("El historial de dosis se encapsula por cuenta, igual que en la versión de Android.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("Cuenta de Ejemplo")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showMockSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Entrar") {
                            authManager.signInMockAccount(name: mockName, email: mockEmail)
                            showMockSheet = false
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}

private struct FeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(AppColors.accent)
                .frame(width: 28)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }
}
