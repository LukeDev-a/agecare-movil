# AgeCare — App Flutter (v1)

Suite de cuidado de adultos mayores para tres roles: **familiar**, **cuidadora** y **adulto mayor**. Implementa el alcance funcional v1 del Plan de Desarrollo: monitoreo de salud con wearables (Spike API), medicamentos y adherencia, alertas/SOS, comunicación (chat + asistente IA), vista accesible del adulto mayor, jornada de la cuidadora con freemium, marketplace, expediente y ajustes.

## Cómo ejecutar

Modo demo (sin backend, datos mock en memoria) — ideal para revisar UI y flujos:

```bash
flutter pub get
flutter run --dart-define=USE_MOCKS=true
```

Contra el backend real (FastAPI, Especificación de Endpoints v1) y Spike real:

```bash
flutter run \
  --dart-define=USE_MOCKS=false \
  --dart-define=API_BASE_URL=https://api-dev.agecare.app \
  --dart-define=SPIKE_APP_ID=1234
```

Usuario demo (modo mock): `demo@agecare.app` / `agecare123`.

## Arquitectura

- **Estado**: `flutter_riverpod` (FutureProvider para lecturas, Notifier para estado global como auth y paciente seleccionado).
- **Navegación**: `go_router` con gating de sesión y rutas de detalle. El shell principal (`MainShell`) muestra navegación inferior según el rol; el adulto mayor tiene una experiencia de mosaico a pantalla completa.
- **Red**: `dio` encapsulado en `ApiClient`, que agrega el prefijo `/api/v1`, el bearer token y renueva el access token con el refresh token ante un 401.
- **Datos**: cada feature tiene `domain/` (modelos), `data/` (repositorio con implementación `...Http` y `...Mock`, seleccionadas por `AppConfig.useMocks`), `application/` (providers) y `presentation/` (pantallas).
- **Diseño**: Material 3, tokens en `core/theme/app_theme.dart` (paleta calma + semáforo de bienestar).

Estructura:

```
lib/
  app.dart, main.dart
  core/            config · network(api_client, upload_service) · notifications · speech · wearable · router · theme · widgets · storage
  features/
    auth · patients · home · health · wearable · medications · alerts · comms
    caregiver · elder · marketplace · documents · profile · premium · shell
```

## Wearables (Spike SDK v3)

`core/wearable/wearable_service.dart` integra `spike_flutter_sdk` (SpikeSDKV3). Flujo:

1. La app pide credenciales firmadas al backend (`POST /patients/{id}/wearable`).
2. `SpikeSDKV3.createConnection(applicationId, signature, endUserId)`.
3. Solicita permisos de **Apple HealthKit** / **Android Health Connect** y dispara un backfill; Spike entrega los datos estandarizados al backend (webhook → ingesta batch en `/vitals/batch`), donde se calcula el semáforo.
4. Habilita `enableBackgroundDelivery` para sincronización continua. Proveedores de terceros (Garmin, Whoop) por OAuth con `getIntegrationInitUrl`.

> El SDK exporta un símbolo `Provider` que colisiona con Riverpod; por eso se importa `as spike`.

## Notificaciones

`core/notifications/push_service.dart`: alarmas locales de medicación (`flutter_local_notifications`) y push remoto por FCM (`firebase_messaging`); el token se reenvía al backend (`POST /users/me/devices`) para registrarlo en **Azure Notification Hubs**. En modo mock el registro remoto se omite.

## Pasos de configuración nativa (pendientes de plataforma)

Estos pasos no son código Dart; se realizan al preparar los builds de tienda:

- **iOS**: capacidades de HealthKit y notificaciones; `NSHealthShareUsageDescription`, `NSMicrophoneUsageDescription`, `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`.
- **Android**: permisos de Health Connect, `POST_NOTIFICATIONS`, `RECORD_AUDIO`, `ACCESS_FINE_LOCATION`, `CAMERA`; `minSdk` acorde a Health Connect.
- **Firebase**: `GoogleService-Info.plist` / `google-services.json` para FCM (fuente del token para Notification Hubs).
- **Spike**: `SPIKE_APP_ID` y credenciales firmadas emitidas por el backend.
- **IAP** (Premium de la cuidadora): producto `agecare_premium_monthly` en App Store Connect / Google Play Console.

## Notas

- La app se posiciona como herramienta de **coordinación de cuidado**, no como dispositivo médico (ver disclaimers de tienda del plan).
- El asistente IA (EP-09) y el marketplace/entretenimiento son candidatos de la línea de corte del plan; están implementados pero pueden ir detrás de feature flag.
- No hay toolchain de Flutter en el entorno de generación, por lo que conviene correr `flutter analyze` y `flutter pub get` localmente antes del primer build.
