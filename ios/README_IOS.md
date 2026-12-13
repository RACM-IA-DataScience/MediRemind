# 🍎 MediRemind para iOS (Swift + SwiftUI + SwiftData)

Esta carpeta contiene la adaptación **100% nativa para iPhone y iPad** de **MediRemind**, conservando intacta la aplicación original de Android en la raíz del repositorio.

---

## 📋 Requisitos

- **iOS 17.0 o superior** (usa `SwiftUI` + `SwiftData` + `CoreLocation` + `UserNotifications` + `AuthenticationServices`).
- **macOS con Xcode 15.4 o superior** para compilar, abrir el Simulador de iPhone o instalar en un dispositivo físico.
- **Sin dependencias externas:** Todo el proyecto utiliza frameworks oficiales de Apple (cero problemas de CocoaPods o paquetes rotos).

---

## 🚀 Cómo abrir y ejecutar en una Mac (Xcode)

El proyecto usa [`project.yml`](project.yml) (**XcodeGen**) para generar un proyecto `.xcodeproj` limpio automáticamente:

```bash
# 1. Instalar XcodeGen (solo la primera vez)
brew install xcodegen

# 2. Entrar a la carpeta ios/ y generar MediRemind.xcodeproj
cd ios
xcodegen generate

# 3. Abrir en Xcode
open MediRemind.xcodeproj
```

Dentro de Xcode:
1. Selecciona un simulador (ej. **iPhone 16**).
2. Presiona **Cmd + R** (▶ Run).
3. En la pantalla de bienvenida puedes probar **Cuenta de Ejemplo** o **Modo Invitado (Offline)** sin necesidad de una cuenta de pago de Apple Developer.
   - *(Para habilitar **Sign in with Apple** en un iPhone físico, agrega la capacidad `Sign in with Apple` en **Signing & Capabilities** con tu equipo de Apple Developer).*

---

## 🪟 Cómo validar que compila desde Windows (sin tener Mac)

Este repositorio incluye el flujo automático [`.github/workflows/ios-build.yml`](../.github/workflows/ios-build.yml):
1. Sube tus cambios a **GitHub** (`git push`).
2. Entra a la pestaña **Actions** en tu repositorio de GitHub.
3. Ejecuta el flujo **iOS Build Check** (corre gratis en un servidor `macos-15` en la nube con Xcode).
4. GitHub generará `MediRemind.xcodeproj` y compilará toda la app de iOS para confirmar que no hay ningún error.

---

## 🧠 Mapa de Aprendizaje: Android (Kotlin) vs. iOS (Swift)

Como estás aprendiendo a programar, esta tabla te permite comparar lado a lado el mismo proyecto en ambos sistemas:

| Funcionalidad | Android (`app/`) | iOS (`ios/MediRemind/`) |
| :--- | :--- | :--- |
| **Entrada principal** | `MediRemindApp.kt` + `MainActivity.kt` | `App/MediRemindApp.swift` |
| **Paleta Púrpura/Esmeralda** | `ui/theme/Color.kt` + `Theme.kt` | `Theme/AppTheme.swift` |
| **Base de datos local** | Room SQLite (`entities/`, `dao/`, `AppDatabase.kt`) | SwiftData (`Models/*.swift`) |
| **Catálogo precargado (16 fármacos)** | `PreloadedMedications.kt` | `Models/PreloadedData.swift` |
| **API OpenFDA** | Retrofit (`OpenFdaApiService.kt`) | `URLSession` (`Services/OpenFdaService.swift`) |
| **Autenticación y multiusuario** | Credential Manager + SharedPreferences (`AuthRepository.kt`) | Sign in with Apple + UserDefaults (`Services/AuthManager.swift`) |
| **Alarmas y botones interactivos** | `AlarmManager` + `AlarmReceiver` + `BootReceiver` + `NotificationActionReceiver` | `UNUserNotificationCenter` (`Services/NotificationManager.swift`) |
| **GPS, Farmacias y Geovallas** | `FusedLocationProvider` + `GeofenceManager` | `CoreLocation` + `MapKit` (`Services/LocationManager.swift`) |
| **Navegación inferior** | `NavGraph.kt` + `Screen.kt` | `Views/RootView.swift` (`TabView`) |
| **Pantallas** | `ui/screens/*` (Jetpack Compose) | `Views/*` (SwiftUI) |
