import SwiftUI

/// Pantalla de presentación principal previa al inicio de sesión o acceso a la app.
/// Muestra el logotipo oficial, el nombre MediRemind, el botón "Continuar" y la autoría de desarrollo.
/// Equivalente a `SplashScreen.kt` en Android.
struct SplashView: View {
    let onContinue: () -> Void

    @State private var isAppearing = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack {
                Spacer()

                // Bloque central: Ícono y nombre de la app
                VStack(spacing: 18) {
                    Image("AppLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .stroke(.white.opacity(0.3), lineWidth: 2)
                        )
                        .shadow(color: .black.opacity(0.28), radius: 14, y: 6)

                    Text("MediRemind")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Capsule()
                        .fill(AppColors.accent)
                        .frame(width: 56, height: 4)
                }
                .opacity(isAppearing ? 1.0 : 0.0)
                .scaleEffect(isAppearing ? 1.0 : 0.88)

                Spacer()

                // Botón "Continuar" + Leyenda inferior de autoría
                VStack(spacing: 24) {
                    Button(action: onContinue) {
                        HStack(spacing: 8) {
                            Text("Continuar")
                                .font(.headline.bold())
                            Image(systemName: "arrow.right")
                                .font(.headline.bold())
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(AppColors.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.22), radius: 8, y: 4)
                    }

                    VStack(spacing: 4) {
                        Text("Developed by:")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.75))

                        Text("Roberto Alejandro Chagra Martinez")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)

                        Text("RACM AI & Data Science")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(AppColors.accent)
                            .tracking(0.4)
                    }
                }
                .opacity(isAppearing ? 1.0 : 0.0)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 28)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.65)) {
                isAppearing = true
            }
        }
    }
}
