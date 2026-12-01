# App móvil — guía para agentes

- Cuidado30nov2026: solicitudes locales implementadas (0027), ver docs/solicitudes-cuidado-local.md del backend. Solo Familiar responsable envía, solo titular del perfil acepta/rechaza; aceptación añade caregiver/noowner a misma ficha y conserva roles previos. No sobrescribir membresías, inferir vínculos por correo ni entregar datos de invitación a no propietarios. Clasificación analítica mutable solo en identidades manuales sin actividad sintética. Neon sigue0025, no desplegar sin migraciones separadas.

- Cuidadoras30nov2026: flujo local de postulación/archivos y revisión manual implementado, ver backend/docs/cuidadoras-app-local.md.0026, documentos cifrados/privados solo Admin-Editor, verificación por archivo con versión/motivo/confirmación y aprobación separada. No volver a afirmar verificación solo externa. No enlazar perfiles precargados por correo ni crear cuenta/plan/paciente al postular. Neon sigue0025; migrar por separado antes de publicar. Mantener clave estable, permisos y archivos fuera del catálogo/auditoría.

- Vitales30nov2026: usuario autoriza ejemplos visuales por ficha en Inicio familiar/espacio adulto. SimulatedVitalsCard solo USE_MOCKS, siempre Datos simulados y aviso; mismo patient_id genera mismas lecturas. No persistir en API, analítica o clínica ni atribuir a wearable. Supera prohibición previa de mostrar esos ejemplos únicamente para esta vista.

- Cuidadoras29nov2026: GET marketplace/caregivers admite lectura pública solo approved con CaregiverPublicOut, sin correo/notas/motivos/revisor; Authorization presente conserva permisos. Detalle reutiliza filtro caregiver_id, especialidad antes de paginación. Flutter CONNECT_ADMIN_CATALOGS usa datos de consola, revalida al actualizar, sin contacto/reseñas simuladas. Creación de cuentas/postulación sigue pendiente; sin nueva migración. Ver docs/catalogos-moviles.md del backend.

- Ampliación27nov2026: invitación local a ficha existente ya implementada en0025. Habilitar acceso crea cuenta independiente solo al aceptar enlace48h; mantiene paciente y Familiar/owner, sin plan heredado ni cobro. Worker exclusivo app_preview_invitations, correo general apagado. Preservar cifrado, token solo hash, validación de propietario, uso único y límites de reenvío. No enlazar correos existentes ni exponer este recorrido en producción. Ver guía backend/docs/cuentas-app-local.md; supera notas anteriores de invitaciones pendientes.

Proyecto Flutter/Dart. Lee [docs/CONTEXTO-TECNICO.md](docs/CONTEXTO-TECNICO.md) y las guías del workspace antes de modificarlo.

- Círculo local26nov2026: LocalCareScreen/LocalAddAdultScreen muestran/crean AppPatient sin cuenta y vínculo solo Familiar, mediante app-preview/patients autenticado. No usar PatientsRepositoryMock ni datos clínicos falsos para esas fichas; MainShell local ofrece Inicio/MiPlan/Más. request_id se conserva ante reintentos; al guardar se recargan círculo y membresías. Invitaciones a fichas existentes no implementadas. No ampliar formulario a parentescos/credenciales/clínica sin petición.

- Desde26nov2026, CONNECT_LOCAL_ACCOUNTS+USE_MOCKS conecta registro/login y MiPlan al contrato local app-preview; conserva loginmock para catálogos. No reutilizar ApiClient/tokensadmin ni llamar a tienda/IAP en este modo. Tarifas vienen del backend, confirmación no ejecuta dinero real y beneficios no definidos no se inventan. Cuentas nuevas no heredan pacientes de mocks; perfiles de cuidado/invitaciones no están integrados. Guía backend/docs/cuentas-app-local.md y contexto móvil.

- Web local autorizada25nov2026 para presentación sin emulador: guía docs/app-web-local.md, scripts/abrir-app-web-local.ps1 y servidor Node8080. Mismo alcance de catálogos/mocks; no presentar servicios nativos como integrados en navegador. Build web con renderer local; conservar Android y no versionar build/SDK. PushService omite inicialización nativa solo en web.

- Integración autorizada19nov2026: CONNECT_ADMIN_CATALOGS conecta solo juegos, productos y noticias publicados con rutas existentes; CATALOG_API_BASE_URL es raíz pública independiente, sin tokens admin. Mantener USE_MOCKS para módulos no integrados y no presentar login demo como identidad móvil real. Ver docs/catalogos-consola.md. Android de desarrollo añadido para emulador, con SDK Spike existente/minSdk28 y repositorio oficial; no sustituye configuración de firma/paquete del equipo móvil.

- Mantén `lib/core` para infraestructura y `lib/features/<modulo>/{domain,data,application,presentation}` para funcionalidades. Estado Riverpod; navegación go_router; HTTP mediante ApiClient/Dio.
- `USE_MOCKS` es true por defecto. Revisa la selección de repositorios HTTP/Mock antes de atribuir datos o acciones a una API real.
- No confundir roles móviles familiar/cuidadora/adulto mayor con roles administrativos. No reutilizar tokens admin ni exponer `/admin/settings` a pacientes.
- Verifica contratos de la API móvil: el backend local revisado registra `/api/v1/admin`, mientras este cliente espera `/api/v1/auth`, `/users` y `/patients`. La compatibilidad no está acreditada.
- Una revisión no autoriza correcciones de código. Preserva configuraciones y datos. No leas secretos, archivos Firebase privados ni credenciales; no copies datos personales a documentación.
- No fijes tiempos clínicos ni modifiques prescripciones por intuición. Documenta límites e integraciones pendientes.
- No supongas programación real porque exista `scheduleDoseReminder`: actualmente muestra inmediatamente y no utiliza `when`.
- No publiques compras ni registres dispositivos reales durante análisis. Precios de tienda y configuración administrativa son fuentes diferentes.
- Conserva hallazgos, evidencias y pendientes en esta guía/contexto y en la fase correspondiente. No marques tareas Listo sin validación.

Para futuros cambios autorizados, comprobar disponibilidad del SDK y ejecutar `flutter analyze` y las pruebas pertinentes; builds requieren configuración nativa. En esta revisión no se ejecutó Flutter ni se validaron servicios reales.

- Médicos30nov2026: Más→Mi perfil de médico recoge registro profesional/documentos; Marketplace→Médicos consulta aprobados. Solicitudes de cuidado sirve también al vínculo médico: aceptación añade doctor/noowner al mismo paciente y conserva Familiar. No crear historia clínica, agenda ni pagos. Revisión manual solo Admin; ver backend/docs/medicos-app-local.md. Reutiliza rutas existentes, un perfil profesional por cuenta; local0028, Neon0025.

- Soporte app30nov2026: Más→Ayuda y soporte consume solo tickets propios y respuestas públicas por LocalAccountClient.support; rutas existentes /api/v1/admin/support, con token móvil propio, nunca JWTadmin. Creación con confirmación/request_id estable, canalApp e identidad del servidor. Canal Correo solo si registrado y vinculado por personal. Respuestas posteriores del usuario integradas: composer conserva borrador/request_id ante error, salta a última página pública y bloquea ticket cerrado. Sin adjuntos, push o email automático. Privacidad en servidor, no filtrar notas solo en Flutter. Guía backend/docs/soporte-app-local.md; local0028 sin migración nueva.
