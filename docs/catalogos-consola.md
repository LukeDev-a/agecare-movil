# Catálogos conectados con la consola

## Cuidadoras del marketplace conectadas — 29nov2026

Usuario autoriza conectar perfiles existentes; creación de cuentas y postulación quedan pendientes. GET marketplace/caregivers reutilizado con catalog_reader: anónimo solo approved y proyección CaregiverPublicOut (id/nombre/zona/especialidades/idiomas/certificaciones/resumen de valoraciones). Sin correo, nota/motivo interno, responsable ni fecha de revisión; búsqueda pública no permite inferir correo. Authorization presente mantiene autenticación/permisos sin fallback. caregiver_id permite revalidar detalle por la misma ruta; suspendidos/pendientes no se entregan. Cache no-store; filtros de especialidad antes de paginación y orden estable. PATCH y notas conservan autorización administrativa.

Flutter CONNECT_ADMIN_CATALOGS consulta listado/detalle por CatalogClient sin token admin, filtros zona/especialidad y Actualizar catálogo/perfil. No reutiliza cuidadoras mock ni inventa foto, biografía, experiencia, tarifa o comentarios. Contactar/Dejar reseña se ocultan en modo conectado porque aún no están integrados. Promedio/cantidad de reseñas y verificación se leen del backend.37pruebas backend públicas/permisos/verificación y7Flutter correctas. Análisis dirigido sin errores (avisos/deprecaciones previos). API local reconstruida; consulta públicaHTTP200 con una aprobada y CORS8080, nueve campos públicos exactos. Sin cambio de perfiles/datos, migración nueva, Neon, envío ni cuentas de cuidadoras. Build web correcto. Navegador verificó Más→Marketplace→Cuidadoras y detalle de María Torres, coincidente con API local, sin contactar/reseñar ni modificar perfiles. La propagación a la app requiere volver a consultar/Actualizar, no push.

## Alcance

Integración autorizada el 19 de noviembre de 2026: juegos activos, productos publicados y contenido publicado con revisión vigente. Reutiliza las rutas existentes, sin crear endpoints ni incorporar tokens administrativos en Flutter. Salud, medicación, fotos, chat, cuidadoras y pagos mantienen sus fuentes anteriores.

## Configuración

```powershell
flutter run --dart-define=USE_MOCKS=true --dart-define=CONNECT_ADMIN_CATALOGS=true --dart-define=CATALOG_API_BASE_URL=http://10.0.2.2:8000
```

`10.0.2.2` corresponde al computador visto desde el emulador Android. En un teléfono se utiliza la dirección local del computador, con ambos dispositivos en la misma red y acceso de desarrollo configurado. Para Render utilizar su raíz HTTPS sin agregar `/api/v1/admin`. El servidor necesita estos cambios de lectura pública desplegados.

`USE_MOCKS=true` mantiene la autenticación de demostración y los módulos ajenos a esta integración. `CONNECT_ADMIN_CATALOGS=true` conecta solo los tres catálogos. Sin esa opción se conserva el comportamiento anterior. Un fallo muestra error y reintento, sin reemplazar la respuesta por ejemplos locales. Las direcciones de compilación son públicas; no deben contener credenciales.

La copia recibida no incluía proyectos Android/iOS. Se generó Android para desarrollo y emulador, conservando `lib`. Usa minSdk28 por el SDK Spike existente y su repositorio Maven oficial. El identificador com.example.agecare_app y la firma de depuración son de desarrollo. iOS y la configuración de distribución quedan pendientes del equipo móvil. Se resolvieron restricciones previas de dependencias (intl, web_socket_channel y record) y se generó pubspec.lock. El SDK Flutter3.50.1/Dart3.14 descargado en `outputs/toolchains/flutter` es una herramienta local, no parte de la aplicación entregable.

## Volver a abrir el entorno local

En Android Studio, abrir Device Manager y ejecutar `medium_phone`. Con la API local disponible en el puerto8000, ejecutar `scripts/abrir-catalogos-local.ps1` desde PowerShell. El script comprueba el servidor y el emulador y utiliza Flutter del workspace, sin modificar el PATH global. Desde Más se abren Juegos, Noticias y entretenimiento, y Marketplace > Productos. El inicio de demostración existente trae sus campos precargados; no representa una cuenta móvil real conectada al directorio.

La revisión del 20nov2026 inició la API mediante `outputs/mobile-compose-override.yml` del workspace, que desactiva seeds, bootstrap, correos, Gemini y actualización sintética mientras se comprueba la lectura. El `.env` no se modificó. Para probar generación de contenido o recuperar los workers habituales, revisar esa configuración antes de levantar la API en su modo normal. Esta revisión no envía correos ni genera audios nuevos.

## Evidencia local del 20nov2026

Seis pruebas Flutter aprobadas, análisis sin errores de compilación y APK debug x64 instalado. En el emulador se comprobaron el catálogo real de14juegos y apertura deSudoku, el productoAndador plegable con asiento/OrtoChile/$64990CLP y seispublicaciones. El audio de una noticia se recibió200 y reprodujo medianteNuPlayer, con renderer no pausado y avance de decodificación; luego se detuvo. Capturas `outputs/agecare-juegos.png`, `agecare-sudoku.png`, `agecare-productos.png`, `agecare-noticias.png` y `agecare-noticia-audio.png` en el workspace. No se modificaron los registros para la captura ni se publicó en Render/Vercel/Neon. El feed conserva un texto de prueba del usuario; preparar el contenido definitivo de presentación es una tarea separada.

## Rutas reutilizadas

| Consulta | Ruta | Consulta sin sesión administrativa |
|---|---|---|
| Juegos | GET `/api/v1/admin/games-apps/active?item_type=game` | Activos no eliminados y dirección de apertura |
| Productos | GET `/api/v1/admin/marketplace/products?status=published` | Solo publicados, precio CLP, proveedor y enlace |
| Contenido | GET `/api/v1/admin/content/feed` | Publicado, aprobado, procedencia vigente y créditos |
| Audio | GET `/api/v1/admin/content/items/{id}/audio` | Solo audio vigente de contenido todavía publicado y aprobado |

`CatalogClient` usa un cliente separado sin almacenamiento de tokens ni refresh. Recorre las páginas; `has_more` permite continuar el feed aunque una página no contenga elementos con revisión vigente. Solicitudes con Authorization mantienen los permisos administrativos y rechazan credenciales inválidas, sin convertirse en anónimas.

## Uso y demostración

Desde Más se abren Juegos y Noticias y entretenimiento. El inicio del adulto mayor añade Juegos y Productos cuando se activa la conexión. Juegos vuelve a comprobar disponibilidad antes de abrir el navegador del dispositivo. Productos diferencia precio ausente de cero y permite abrir el sitio HTTPS del proveedor, sin ejecutar compras. Para ti reproduce el archivo ya generado por la consola; no solicita un TTS nuevo. Sin audio, el texto sigue disponible para leer. Fuente, autoría, licencia y cambios se conservan cuando están registrados.

Las vistas consultan al abrir y mediante Actualizar o refresco manual. No existe sincronización por eventos ni garantía offline. Un retiro requiere refrescar una lista ya cargada; el servidor también bloquea el audio retirado y los recursos locales de juegos desactivados.

En la combinación de catálogos conectados y sesión mock, las ayudas que narran etiquetas no solicitan el endpoint TTS móvil no integrado. La accesibilidad por etiquetas se conserva y Escuchar en una publicación reproduce siempre su archivo existente.

Comprobación: activar/desactivar un juego y revisar lista y apertura; crear un producto en borrador, publicarlo y archivarlo; publicar una noticia aprobada, leer/reproducir y retirarla. En los tres casos comprobar los mismos identificadores y valores en consola y app. Registrar versión, entorno y capturas. Las pruebas aisladas no sustituyen la validación en dispositivo.
