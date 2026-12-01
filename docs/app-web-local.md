# App AgeCare en navegador local

## Ajuste visual de vitales — 30nov2026, posterior

Usuario pide el estilo anterior de la app. SimulatedVitalsCard ahora es resumen visible Últimos vitales, filas con icono/lectura y enlace Ver salud, sin acordeón. En familiar aparece separado de la tarjeta de vínculo, con ancho completo; adulto comparte mismo widget. Ver salud abre SimulatedHealthScreen con nombre de esa ficha y tarjetas de las mismas tres lecturas. Conserva Datos simulados, seed por patient_id y aviso de origen no dispositivo; sin gráficos inventados, diagnóstico, cambios de API, datos o analítica. Esta vista sustituye las instrucciones previas de desplegar Signos vitales. 8pruebas Flutter correctas: resumen/detalle, consistencia y tamaños320/1000px. Análisis sin errores/advertencias (solo deprecaciones informativas) y build web correcto, servido en8080.

## Vitales visuales simulados autorizados — 30nov2026

Usuario solicita ver signos vitales de ejemplo para su adulto mayor en la presentación. SimulatedVitalsCard añadido al Inicio del familiar (por ficha devuelta por localCareProvider) y al espacio del adulto (por membresía propia). Tarjeta desplegable Signos vitales/Datos simulados: ritmo cardíaco, oxígeno y temperatura, sin diagnósticos, umbrales, alertas ni prescripciones. Valores visuales estables derivados del patient_id; misma ficha conserva lecturas entre cuentas/recargas, sin usar pacientes del repositorio mock anterior. Solo USE_MOCKS; aviso visible de simulación y origen no dispositivo. No se guardan en API ni crean actividad, mediciones, cambios de analítica o registros clínicos; sin migración, Neon, envío ni modificaciones de datos. Sustituye únicamente la decisión anterior de no mostrar vitales simulados en las cuentas locales; no acredita integración de wearable. Abrir Inicio y desplegar Signos vitales en la ficha. Validación:8pruebas Flutter correctas (320/1000px, estabilidad por ficha, espacio del adulto y regresión de cuentas); análisis dirigido sin errores/advertencias, solo deprecaciones informativas de Material. Build web correcto y servidor8080 disponible. No se inició sesión con credenciales del usuario durante la comprobación.

## Habilitar la cuenta del adulto mayor

Con la API y la app locales encendidas, el familiar abre Inicio → ficha → Habilitar acceso, escribe el correo del adulto y confirma. El destinatario abre el correo en este mismo computador, establece su contraseña y pulsa Ir a iniciar sesión. El enlace vence a las48horas y sirve una sola vez. La ficha y su familiar se conservan; la cuenta del adulto es independiente y no recibe automáticamente un plan. Para actualizar la app compilada usar el lanzador con -Rebuild. La configuración local incluye el trabajador exclusivo de invitaciones; no es necesario encender los correos de otros módulos.

Preparada el 25 de noviembre de 2026 para presentar la consola y la app sin abrir el emulador Android. Es el mismo proyecto Flutter compilado para web; no es otra interfaz React ni un despliegue público.

## Abrir

1. Inicia Docker Desktop.
2. Desde la carpeta del backend, prepara la API con la configuración de comprobación:

   ```powershell
   docker compose -f docker-compose.yml -f docker-compose.web-preview.yml up -d --build api
   ```

   Conserva los datos. No ejecuta seed ni bootstrap y deja apagados los correos y Gemini. Los procesos analíticos acordados están activos y utilizan el escenario unificado existente. Añade los orígenes locales de la app a CORS, conservando localhost5173/3000. No modifica `.env` ni Neon. Usa ambos archivos al volver a levantar la API para conservar esta configuración.

3. Desde la carpeta Flutter, ejecuta:

   ```powershell
   .\scripts\abrir-app-web-local.ps1
   ```

4. Entra a **http://localhost:8080** en Brave, Chrome o Edge. Puedes cerrar la terminal: el servidor continúa en segundo plano. La consola administrativa sigue en **http://localhost:5173**.
5. En la app, utiliza los datos de demostración precargados. Ve a **Más → Juegos**, **Más → Noticias y entretenimiento**, o **Más → Marketplace de cuidado → Productos**.

Si modificas Dart o necesitas regenerar la versión del navegador:

```powershell
.\scripts\abrir-app-web-local.ps1 -Rebuild
```

Después de reiniciar el computador, vuelve a ejecutar el lanzador. Si prefieres mantener el servidor en la terminal y detenerlo con Ctrl+C, usa `-Foreground`. Si el puerto8080 ya está ocupado por la app, el lanzador lo reutiliza; no cierra otro proceso automáticamente. Los registros del modo en segundo plano quedan en `outputs/mobile-web.stdout.log` y `outputs/mobile-web.stderr.log` del workspace. Se puede redimensionar la ventana del navegador para mostrar una vista parecida a un teléfono.

Si la API está apagada o falta CORS, el lanzador muestra una advertencia y permite abrir la app. Juegos, noticias y productos necesitarán la API y la configuración del paso2 para cargar.

## Qué está conectado

Para las cuentas creadas desde la app local, Inicio muestra el círculo propio. **Agregar adulto mayor** pide solo su nombre y guarda su ficha sin cuenta de acceso, con la relación **Familiar**. Se ve también en Adultos mayores y en los vínculos de la cuenta dentro de la consola. No se crea otro usuario ni otra suscripción. Estas cuentas tienen navegación Inicio/Mi plan/Más; los módulos clínicos no forman parte de esta integración básica.

Juegos activos, productos publicados y contenido publicado se consultan en la API administrativa local, sin tokens administrativos y con las rutas existentes. Usa Actualizar en cada pantalla después de modificar la consola. Los juegos se abren en otra pestaña y se revalidan antes de abrir.

Desde el26nov2026, el lanzador también activa `CONNECT_LOCAL_ACCOUNTS`: Crear cuenta guarda el registro en el directorio local y Más→Mi plan permite elegir una tarifa de Configuración y registrar una suscripción/cobro de ejemplo, sin dinero real. El acceso precargado continúa disponible para recorrer catálogos; para guardar un plan hay que crear una cuenta nueva. La migración local0024 ya está aplicada. El resto de módulos conserva sus fuentes de demostración; no se integraron identidades móviles de producción ni nuevas funciones clínicas, compras, archivos, cámara o sensores. Ver la guía del backend `docs/cuentas-app-local.md` para alcance, persistencia y comprobación.

La versión web no inicializa el plugin de notificaciones nativas ni Firebase; Android conserva su comportamiento. No se presenta la versión del navegador como equivalente a las capacidades de un teléfono. El audio de noticias conserva reproducción de archivos publicados; no genera TTS adicional. Su reproducción específica en web queda por comprobar, aunque el contenido textual fue verificado.

## Preparación y comprobación

SDK local Flutter3.50.1, Node.js y dependencias Flutter ya resueltas en este equipo. El servidor estático Node no requiere paquetes nuevos y escucha solo en127.0.0.1:8080. La compilación utiliza USE_MOCKS=true, CONNECT_ADMIN_CATALOGS=true y CATALOG_API_BASE_URL=http://localhost:8000. CanvasKit se sirve localmente con --no-web-resources-cdn. No afirmar funcionamiento completo sin Internet: enlaces de proveedores, imágenes externas y servicios ajenos pueden necesitar conexión.

Build web correcto, análisis dirigido del arranque sin errores y seis pruebas existentes de catálogos/juegos correctas. HTTP200 para app/CanvasKit y CORS aceptado desde localhost8080. Revisión visual en navegador integrado: login precargado, pantalla de inicio, Más, catálogo de juegos, Sudoku en pestaña nueva, feed publicado y producto Andador/OrtoChile/64990CLP. Se cerró la pestaña del juego y se dejó la app abierta en Productos. No se crearon ni modificaron registros de negocio para esta comprobación. El primer contenido publicado contiene texto de prueba anterior; se conservó para la revisión de coherencia solicitada para otro momento.

No hay nueva migración ni cambios en la API pública. `build/web` es generado y está ignorado por Git; se vuelve a compilar localmente. No subir el SDK Flutter ni la carpeta de compilación al repositorio.
