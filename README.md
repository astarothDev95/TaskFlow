# TaskFlow

Aplicación Flutter para organizar tareas académicas.

## TaskFlow

**Problema:** un estudiante necesita organizar actividades académicas y saber
cuáles faltan, sin perder de vista su avance diario.

**Usuario objetivo:** estudiante que planifica entregas semanales y quiere una
lista sencilla con tareas pendientes y completadas.

TaskFlow permite consultar tareas desde una API, ver el detalle de cada una,
crear, editar, eliminar y cambiar su estado, buscar y filtrar por texto o
estado, y guardar preferencias locales (nombre mostrado y tema). El flujo
esencial (lista, detalle, validación del formulario y error con `Reintentar`)
se comprobó en un dispositivo físico con el APK release. Además, el 2026-12-16
se verificaron manualmente en el dispositivo las operaciones CRUD: crear una
tarea mostró `Tarea creada` y la insertó al inicio (pendientes de 12 a 13),
editar una tarea precargada mostró `Tarea actualizada` y el detalle reflejó el
nuevo título, y eliminar una tarea mostró el diálogo `¿Eliminar esta tarea?`
con `Cancelar`/`Eliminar`, `Tarea eliminada` y pendientes de vuelta a 12.

## Alcance

### Historias de usuario y criterios de aceptación

1. Como estudiante, quiero listar mis tareas para ver qué debo hacer.
   Criterio: la lista muestra tarjetas con título, prioridad y estado, además
   del panel de resumen.
2. Como estudiante, quiero abrir una tarea para leer su descripción.
   Criterio: al tocar una tarjeta aparece el detalle de la tarea elegida.
3. Como estudiante, quiero crear una tarea para registrar un pendiente.
   Criterio: el formulario valida y guarda una tarea visible en la lista.
4. Como estudiante, quiero editar una tarea para corregir sus datos.
   Criterio: los cambios guardados aparecen en lista y detalle.
5. Como estudiante, quiero eliminar una tarea terminada para limpiar la lista.
   Criterio: después de confirmar, la tarea desaparece de la lista.
6. Como estudiante, quiero buscar y filtrar tareas para concentrarme en lo que
   falta. Criterio: los filtros se combinan y se restauran al reiniciar.
7. Como estudiante, quiero un nombre y un tema persistentes. Criterio: la
   pantalla Configuración guarda ambos y se aplican desde el inicio.

### Modelo de datos

`Task` (`lib/features/tasks/domain/task.dart`): `id` (entero único), `title`
(texto), `description` (texto, vacía por defecto), `priority` (`Alta`, `Media`
o `Baja`; `Media` por defecto), `completed` (verdadero/falso, `false` por
defecto) y `userId` (entero que identifica al usuario de prueba, `1` por
defecto). `Task.fromJson` acepta `isCompleted` como alias de `completed` y
`Task.copyWith` permite crear copias editadas.

### Pantallas y rutas

- **Lista** (`/`): saludo con el nombre, panel de resumen, controles de
  búsqueda/filtro, tarjetas de tareas, botón para actualizar y engranaje de
  configuración. Incluye estados de carga, vacío, error y reintento.
- **Detalle** (`/task/:id`): título, descripción, prioridad, estado, usuario y
  acciones para cambiar estado, editar, eliminar o volver al listado. Un id
  inexistente muestra `Tarea no encontrada` y permite volver.
- **Formulario** (`/new` para crear y `/task/:id/edit` para editar): campos de
  título, descripción, prioridad y fecha límite opcional; se reutiliza la
  misma pantalla para ambas rutas.
- **Configuración** (`/settings`): nombre mostrado y selector de tema.

### Requisitos no funcionales

La navegación usa textos comprensibles; un id inexistente muestra un mensaje en
vez de cerrar la app; los errores de red se traducen a mensajes en español; no
se guardan secretos en el proyecto.

## Requisitos

- Flutter SDK (el proyecto declara `sdk: ^3.13.7` en `pubspec.yaml`).
- Android SDK y un emulador o teléfono Android conectado para `flutter run`.
- Conexión a internet para consultar JSONPlaceholder.
- No se necesita ninguna clave, token ni archivo `.env`: la API es pública.

Dependencias principales de `pubspec.yaml`: `dio`, `go_router`, `provider` y
`shared_preferences`. Dependencias de desarrollo: `flutter_test`, `flutter_lints`
y `mocktail`.

## Instalación

Desde la raíz del repositorio (donde está `pubspec.yaml`):

```bash
flutter pub get
flutter run
```

`flutter run` requiere un emulador o dispositivo Android disponible; en esta
entrega la aplicación se instaló y abrió en un teléfono físico con el APK
release. La aplicación arranca en la pantalla de lista (`/`) y consulta la API
al iniciar.

## APK

El APK release se compila localmente con:

```bash
flutter build apk --release
```

El archivo generado queda en `build/app/outputs/flutter-apk/app-release.apk`
(51,6 MB / 54.100.585 bytes). Ese APK **no está comprometido en Git** (la
carpeta `build/` está ignorada): el estudiante lo comparte por separado. Se
instaló y abrió en un dispositivo físico Android (Samsung SM-S938B, Android
17), donde se observó el flujo esencial: lista cargada desde la API, detalle,
validación del formulario y error de carga con `Reintentar`. También se
verificaron manualmente crear, editar y eliminar tarea (ver Operaciones CRUD).

## Arquitectura

TaskFlow sigue el patrón **View → ViewModel → Repository → TaskApiService →
API** y organiza el código por funcionalidades.

```text
View (lib/features/tasks/view/, lib/core/settings_screen.dart)
  ↓ lee y llama al ViewModel con context.watch / context.read
ViewModel (lib/features/tasks/viewmodel/task_list_viewmodel.dart)
  ↓ expone estado y operaciones
Repository (lib/features/tasks/data/task_repository.dart)
  ↓ traduce errores y centraliza las operaciones
TaskApiService (lib/features/tasks/data/task_api_service.dart)
  ↓ dio sobre HTTPS
API JSONPlaceholder (https://jsonplaceholder.typicode.com)
```

**Dónde empezar:**

- `lib/main.dart`: punto de entrada; crea `SharedPreferencesAsync`,
  `UserPreferencesController` y configura `MultiProvider` con
  `Provider<UserPreferences>`, `ChangeNotifierProvider<UserPreferencesController>`,
  `Provider<TaskApiService>`, `Provider<TaskRepository>`,
  `ChangeNotifierProvider<TaskListViewModel>` (llama a `restoreFilters()` y
  `load()` al crear la instancia).
- `lib/app/taskflow_app.dart`: `TaskFlowApp` y las rutas de `go_router`
  (`/`, `/new`, `/task/:id`, `/task/:id/edit`, `/settings`), además del tema
  claro/oscuro.

**Archivos y responsabilidades:**

- `lib/app/taskflow_app.dart`: aplicación, rutas y selector de tema.
- `lib/core/app_theme.dart`: temas visuales compartidos (`appTheme` claro y
  `darkAppTheme` oscuro).
- `lib/core/task_failure.dart`: excepción de dominio `TaskFailure` con
  `message` y `kind` (`network`, `timeout`, `server`, `parse`).
- `lib/core/user_preferences.dart`: interfaz `UserPreferences` y su
  implementación `SharedPreferencesUserPreferences` sobre
  `SharedPreferencesAsync`.
- `lib/core/user_preferences_controller.dart`: `UserPreferencesController`
  (`ChangeNotifier`) con el nombre mostrado y el tema elegidos.
- `lib/core/settings_screen.dart`: pantalla de configuración (`/settings`).
- `lib/features/tasks/domain/task.dart`: modelo `Task` y `Task.fromJson`.
- `lib/features/tasks/data/task_api_service.dart`: llamadas HTTP con `dio`,
  URL base, `TaskApiService.userId = 2` y timeouts de 10 segundos.
- `lib/features/tasks/data/task_repository.dart`: `getTasks`, `createTask`,
  `updateTask`, `deleteTask`; mapea fallos de Dio y formato a `TaskFailure`,
  registra el detalle técnico con `debugPrint` y omite escrituras de ids
  mayores que `TaskRepository.maxRemoteTodoId` (200).
- `lib/features/tasks/viewmodel/task_list_viewmodel.dart`:
  `TaskListViewModel` (`ChangeNotifier`) con el estado de la lista
  (`TaskListStatus`: `loading`, `loaded`, `empty`, `error`), la lista completa
  `tasks`, la lista filtrada `visibleTasks`, el panel de resumen, la búsqueda,
  el filtro de estado, las operaciones CRUD, el cambio de estado y el bloqueo
  de envíos simultáneos (`isSaving`).
- `lib/features/tasks/view/`: `task_list_screen.dart`, `task_detail_screen.dart`,
  `task_form_screen.dart`, `task_search_controls.dart`, `task_summary_panel.dart`
  y `task_card.dart`.
- `test/`: pruebas unitarias y de widgets; `test/support/test_app.dart`
  contiene el arnés compartido (`pumpSampleApp`).

La lista, el detalle y el formulario comparten la misma instancia de
`TaskListViewModel`, por lo que cualquier cambio se refleja en todas las
pantallas.

## API y limitaciones

TaskFlow usa JSONPlaceholder por HTTPS (API pública de pruebas):

- **URL base:** `https://jsonplaceholder.typicode.com`
- **Endpoints usados:**
  - `GET /todos?userId=2` — lista de tareas del usuario.
  - `POST /todos` — crear tarea.
  - `PATCH /todos/:id` — actualizar título y estado `completed`.
  - `DELETE /todos/:id` — eliminar tarea.
- **Parámetro `userId`:** `TaskApiService.userId` vale `2`; las peticiones de
  listado envían `?userId=2` y las tareas creadas usan ese mismo usuario. No
  existe llamada `GET /todos/:id`: el detalle se resuelve con la lista ya
  cargada en el ViewModel.
- **Campos JSON que llegan en el listado:** `userId`, `id`, `title` y
  `completed`.
- **Campos que envía TaskFlow:**
  - `POST`: `title`, `description`, `priority`, `completed` y `userId`.
  - `PATCH`: `title` y `completed`.
  - `DELETE`: sin cuerpo.
  - `Task.fromJson` acepta `isCompleted` como alias de `completed`; los valores
    por defecto son `description: ''`, `priority: 'Media'`, `completed: false`
    y `userId: 1` cuando faltan o tienen tipo inválido. JSONPlaceholder no
    devuelve descripción ni prioridad.
- **Timeouts:** `connectTimeout` y `receiveTimeout` de 10 segundos.

**Limitaciones importantes:**

- **JSONPlaceholder simula las escrituras.** Acepta `POST`, `PATCH` y `DELETE`
  y responde como si guardara, pero **no persiste los cambios de forma
  permanente**: una consulta posterior devuelve los datos originales. Por eso,
  tras una respuesta correcta, la lista del `TaskListViewModel` es la fuente
  local de verdad mientras la app sigue abierta. Al recargar desde el servidor
  (botón `Actualizar tareas`, deslizar hacia abajo o reiniciar la app),
  ediciones, eliminaciones y tareas creadas localmente desaparecen o vuelven al
  estado del servidor.
- **Ids locales:** las tareas creadas localmente reciben un id local
  (`máximo actual + 1`) y se registran en `_localTaskIds`. Sus ediciones, cambios
  de estado y eliminaciones se resuelven solo en la lista local sin enviar la
  escritura a la API. Además, cualquier id mayor que 200 —fuera del rango 1..200
  que sirve JSONPlaceholder— se considera solo local y tampoco se envía al
  servidor. Como el nuevo id se calcula como `máximo actual + 1`, si la lista
  cargada tiene ids bajos el id local puede quedar dentro de 1..200; en ese caso
  lo que evita escrituras erróneas es `_localTaskIds`, no el rango del id.
- La descripción y la prioridad no se persisten en JSONPlaceholder: se
  conservan solo en la lista local (el `PATCH` solo envía `title` y
  `completed`).
- La fecha límite del formulario es opcional y se muestra en el formulario,
  pero no forma parte del modelo `Task`, no se envía a la API y no se guarda en
  la lista.
- No hay autenticación, sesión real ni credenciales: las preferencias locales
  no son secretos.

## Operaciones CRUD

- **Crear** (`POST /todos`): el formulario `/new` valida y llama a
  `TaskListViewModel.addTask()`; la nueva tarea se inserta al inicio de la lista
  con el id local descrito arriba y se muestra el `SnackBar` `Tarea creada`.
- **Leer**: la lista carga con `GET /todos?userId=2`; tocar una tarjeta navega
  a `/task/:id`, que busca la tarea en el ViewModel compartido.
- **Editar** (`PATCH /todos/:id`): se reutiliza el formulario en
  `/task/:id/edit`, precargado y con las mismas validaciones que crear; el
  detalle ofrece `Editar tarea` y al guardar se muestra `Tarea actualizada`.
- **Cambiar estado** (`PATCH /todos/:id`): el botón de la tarjeta o del detalle
  invoca `toggle()`, que actualiza `completed`, el panel de resumen y la lista.
- **Eliminar** (`DELETE /todos/:id`): el detalle pide confirmación con el
  diálogo `¿Eliminar esta tarea?` (`Cancelar`/`Eliminar`) y muestra
  `Tarea eliminada` al terminar.
- Todas las operaciones muestran su `SnackBar` de éxito o error solo después de
  `await`; si la API falla, la lista y el detalle no cambian. Mientras hay una
  operación en curso, `isSaving` deshabilita `Guardar` y evita envíos
  duplicados.

## Formulario y validaciones

La pantalla de formulario (`/new` y `/task/:id/edit`) usa un `Form` con
`GlobalKey<FormState>` y controladores liberados en `dispose()`. Antes de
guardar se valida:

- **Título**: obligatorio (`El título es obligatorio`), mínimo 3 caracteres
  (`Mínimo 3 caracteres`) y máximo 80 (`Máximo 80 caracteres`).
- **Descripción**: opcional, con máximo 200 caracteres
  (`Máximo 200 caracteres`).
- **Prioridad**: selector con `Alta`, `Media` (valor inicial) y `Baja`.
- **Fecha límite**: opcional mediante `showDatePicker`; se muestra en el
  formulario con formato `dd/MM/aaaa`, no es obligatoria para guardar y no se
  envía a la API ni se guarda en el modelo `Task`.

El título y la descripción se recortan con `trim()` antes de enviarlos,
conservando el mismo valor en el ViewModel y en el cuerpo de la petición.
Mientras se guarda, el botón `Guardar` muestra un indicador y queda
deshabilitado; `Cancelar` vuelve a la pantalla anterior sin guardar ni mostrar
mensajes. Un id inexistente en `/task/:id/edit` muestra `Tarea no encontrada`
con `Volver al listado`.

## Manejo de errores y resiliencia

`lib/core/task_failure.dart` define `TaskFailure`, una excepción de dominio con
`message` (texto en español para la interfaz) y `kind` (`network`, `timeout`,
`server`, `parse`). `TaskRepository` envuelve todas sus operaciones (`getTasks`,
`createTask`, `updateTask`, `deleteTask`) y traduce los fallos de Dio y de
formato:

- `DioExceptionType.connectionTimeout`, `receiveTimeout` o `sendTimeout` →
  `TaskFailureKind.timeout` con `El servidor tardó demasiado.`
- `DioException` con `response.statusCode` → `TaskFailureKind.server` con
  `La API respondió con HTTP <código>.`
- otros `DioException` (sin conexión o sin respuesta) →
  `TaskFailureKind.network` con `Revisa tu conexión a internet.`
- `FormatException` o datos JSON con forma inválida →
  `TaskFailureKind.parse` con `La API devolvió datos inesperados.`

`TaskApiService` configura `connectTimeout` y `receiveTimeout` de 10 segundos.
El detalle técnico (la `DioException` original o el error de formato) se
registra en consola con `debugPrint` desde el repositorio antes de lanzar
`TaskFailure`; la interfaz solo muestra `failure.message` y nunca
`error.toString()`. En `TaskListViewModel`, `on TaskFailure` se evalúa antes
que el `catch` genérico: las operaciones convierten el fallo en un mensaje
comprensible y conservan la lista y el estado cuando crear, editar o eliminar
falla; los errores inesperados mantienen los mensajes genéricos
(`No se pudieron cargar las tareas`, `No se pudo crear la tarea`,
`No se pudo actualizar la tarea`, `No se pudo eliminar la tarea`) y también se
registran en consola. La lista muestra el error de carga con el botón
`Reintentar`, que vuelve a cargar las tareas sin reiniciar la aplicación.

## Estados de la lista

La lista remota distingue cuatro estados y permite recuperarse sin reiniciar
la aplicación:

- **Carga**: la petición sigue pendiente; se muestra un
  `CircularProgressIndicator` y el botón `Actualizar tareas` de la barra queda
  deshabilitado. Lo cubre `test/widget_test.dart` con una petición pendiente
  (`Completer`).
- **Éxito**: con internet y `TaskApiService.userId = 2`, la API responde con
  tareas y se dibuja una tarjeta por tarea junto al panel de resumen. Se
  provoca con la carga normal de la aplicación; las pruebas usan una API falsa.
- **Vacío**: la petición terminó correctamente con cero tareas; se muestra
  `No hay tareas` y el botón `Actualizar`. Para provocarlo manualmente, cambia
  temporalmente `TaskApiService.userId` a un valor sin tareas (por ejemplo
  `9999`), reinicia la app y restaura el valor `2` al terminar. En pruebas se
  usa una respuesta vacía `[]`.
- **Error**: la petición falla por red, servidor o formato; se muestra el
  mensaje comprensible de `TaskFailure` (`Revisa tu conexión a internet.`,
  `El servidor tardó demasiado.`, `La API respondió con HTTP 500.` o
  `La API devolvió datos inesperados.`) o `No se pudieron cargar las tareas`
  ante un error inesperado, junto con el botón `Reintentar`; la consola registra
  el detalle técnico (`Error al cargar tareas: ...`). Se provoca desactivando
  la red del emulador y pulsando actualizar; en pruebas se usa un adaptador
  falso de Dio o se lanza una excepción desde la API o el repositorio falso.
- **Reintento**: tras un error, al reactivar la red y pulsar `Reintentar` la
  lista vuelve sin reiniciar la app; lo cubre
  `tapping Reintentar reloads tasks after an error`.
- **Actualizar**: el botón de la barra `Actualizar tareas` o el gesto de
  deslizar hacia abajo vuelven a leer el servidor; una marca local de
  completada o una tarea creada localmente pueden desaparecer al recargar
  (ver API y limitaciones). Lo cubren las pruebas de actualización de
  `test/widget_test.dart`.

Los estados del ViewModel se prueban con un repositorio falso en
`test/task_list_viewmodel_test.dart`: `loading`, `loaded`, `empty`, `error`,
reintento, bloqueo de cargas simultáneas y registro del detalle técnico.

## Preferencias locales

TaskFlow recuerda el nombre mostrado y el tema entre cierres de la aplicación.
Estos datos son **preferencias locales del dispositivo**, no una sesión
autenticada: no se guardan contraseñas, tokens ni credenciales. Se usa
`shared_preferences` con su API asíncrona `SharedPreferencesAsync` y claves
pequeñas y no sensibles:

- `user_name`: nombre mostrado en el saludo de la lista y en Configuración.
  Valor inicial `Estudiante` si todavía no hay nada guardado.
- `theme_mode`: tema elegido (`system`, `light` o `dark`). Valor inicial
  `system`; cualquier valor desconocido vuelve a `system`.
- `task_filter_query`: último texto de búsqueda (vacío por defecto).
- `task_filter_status`: último filtro de estado (`all`, `pending` o
  `completed`; `all` si falta o es desconocido).

La pantalla **Configuración** (`/settings`) se abre con el botón de engranaje
(`Configuración`) de la barra superior de la lista. El campo `Tu nombre` se
precarga con el nombre guardado; al pulsar `Guardar` se recortan los espacios,
se guarda el nombre y el tema, se muestra `Nombre guardado` y el saludo y el
tema de la aplicación se actualizan. Si el nombre queda vacío no se guarda nada
ni se muestra confirmación. El selector `Tema` permite elegir `Sistema`, `Claro`
u `Oscuro`.

Al arrancar, `main()` espera la lectura asíncrona de las preferencias antes de
llamar a `runApp`, de modo que el nombre y el tema guardados se aplican desde
la primera pantalla. `UserPreferences` es una abstracción inyectada por
Provider; `SharedPreferencesUserPreferences` la implementa y
`UserPreferencesController` expone los valores a la interfaz.

## Búsqueda, filtros y accesibilidad

La lista de tareas mantiene en el `TaskListViewModel` la lista completa `tasks`
y deriva `visibleTasks` sin modificar los datos del repositorio ni los
contadores del panel de resumen (`Tareas pendientes` y `Completadas hoy: X de
5`).

- **Búsqueda**: el campo `Buscar por título o descripción` filtra por título o
  descripción sin distinguir mayúsculas y recorta los espacios escritos.
- **Filtro de estado**: los chips `Todas`, `Pendientes` y `Completadas`
  muestran solo las tareas que cumplen el estado elegido.
- **Búsqueda y estado combinados**: se aplican a la vez sobre la lista
  original.
- **Sin resultados**: cuando hay tareas cargadas pero los filtros no coinciden
  con ninguna se muestra `No hay resultados para estos filtros.`, distinto del
  estado vacío de la API (`No hay tareas` con el botón `Actualizar`) y del
  estado de error (`Reintentar`).
- **Limpiar filtros**: el botón `Limpiar filtros` borra el texto visible del
  campo y restablece el estado a `Todas`.
- **Último filtro guardado**: la búsqueda (`task_filter_query`) y el estado
  (`task_filter_status`) se guardan en `shared_preferences`; al arrancar, la
  lista restaura el último filtro usado.

Accesibilidad básica:

- Los botones que solo muestran icono tienen etiqueta o `tooltip`: la barra
  superior conserva `Actualizar tareas` y `Configuración`, y el botón de estado
  de cada `TaskCard` usa `Marcar como completada` o `Marcar como pendiente`.
- Los controles de filtrado y los botones de icono tienen áreas táctiles de al
  menos 48 dp.
- El estado no depende solo del color: cada tarea combina icono distinto y
  etiqueta accesible.
- La lista con el panel, los controles y las tarjetas es desplazable, de modo
  que a escalas grandes de texto no se produce desbordamiento.

## Pruebas

La suite usa `flutter_test` y `mocktail` (dependencia de desarrollo). Ninguna
prueba consulta internet: los servicios de API se sustituyen con fakes en
memoria o mocks, y los errores de Dio se simulan con un adaptador HTTP falso.
En el estado actual hay **174 pruebas** repartidas en 15 archivos de prueba más
el arnés compartido `test/support/test_app.dart`.

Comprobaciones de calidad:

```bash
dart format lib test
flutter analyze
flutter test
```

`flutter analyze` termina sin incidencias y `flutter test` ejecuta las 174
pruebas con éxito. Para medir cobertura de forma puntual se puede ejecutar
`flutter test --coverage`; el directorio `coverage/` está ignorado por Git y no
debe versionarse.

Qué cubre la suite:

- `test/task_test.dart`: conversión JSON de `Task`, alias `isCompleted`,
  valores por defecto y `copyWith`.
- `test/task_api_service_test.dart`: peticiones `GET`, `POST`, `PATCH` y
  `DELETE` contra un adaptador falso de Dio.
- `test/task_list_viewmodel_test.dart` y `test/task_summary_test.dart`:
  estados de carga, vacío, éxito, error y reintento; contadores de tareas
  pendientes y `Completadas hoy: X de 5`.
- `test/task_create_test.dart`, `test/task_crud_test.dart`,
  `test/task_detail_test.dart` y `test/task_card_test.dart`: validaciones del
  formulario, creación, edición, cambio de estado, eliminación con confirmación,
  fecha límite opcional y navegación al detalle.
- `test/widget_test.dart`: carga de la lista, estados vacío y error,
  `Reintentar`, actualización desde la barra superior y deslizamiento.
- `test/error_handling_test.dart`: traducción de fallos de Dio a `TaskFailure`,
  mensajes en la interfaz, registro técnico y bloqueo de envíos duplicados.
- `test/mock_unit_test.dart`: pruebas unitarias con mocks de `TaskRepository` y
  `TaskApiService` (mocktail) para el modelo, el ViewModel y el repositorio,
  comprobando mensajes exactos, listas y contadores intactos ante fallos y
  llamadas verificadas una sola vez.
- `test/essential_flow_test.dart`: flujo esencial de widgets a través de la
  interfaz pública (cargar lista, abrir detalle, crear con validación, editar,
  eliminar con confirmación y error con `Reintentar`).
- `test/user_preferences_test.dart` y `test/settings_screen_test.dart`:
  valores iniciales, lectura, guardado con `trim()`, los tres temas, valor
  desconocido, persistencia entre reinicios y rechazo de nombre vacío.
- `test/task_search_filter_test.dart`: búsqueda por mayúsculas/minúsculas,
  título y descripción, filtro de estado, combinación, limpieza, persistencia
  entre reinicios, mensaje sin resultados, separación del estado vacío y de
  error, etiquetas accesibles, áreas táctiles de 48 dp y renderizado con texto
  a escala 2x.

## Capturas

Las cuatro capturas reales están en `docs/capturas/` (ver
`docs/capturas/README.md`), tomadas con el APK release en un dispositivo físico
Android; la de error, con el internet del teléfono desactivado:

- `docs/capturas/01-lista.png` — lista cargada desde la API con panel de
  resumen (`Tareas pendientes: 12`, `Completadas hoy: 0 de 5`),
  búsqueda/filtros y tarjetas con título, prioridad y estado.
- `docs/capturas/02-detalle.png` — pantalla `Detalle de tarea` con título,
  prioridad, estado, usuario y acciones disponibles.
- `docs/capturas/03-formulario.png` — pantalla `Nueva tarea` mostrando la
  validación `El título es obligatorio`.
- `docs/capturas/04-error.png` — error de carga `El servidor tardó demasiado.`
  con el botón `Reintentar`.

La presentación escrita está en `docs/entrega-final.md`, que enlaza estas
cuatro capturas.

## Estado de la lista de verificación

Lista de verificación de la sesión 15 aplicada al código real:

| Comprobación | Estado | Evidencia |
| --- | --- | --- |
| La app inicia y consulta la API | Cumplido | En el teléfono físico, con el APK release, se abrió la app y se mostró la lista cargada desde la API (`docs/capturas/01-lista.png`); `main.dart` crea el ViewModel y llama a `load()`; `TaskApiService.fetchTasks` hace `GET /todos?userId=2`; pruebas de API y lista con adapter falso. |
| Lista y detalle muestran la tarea correcta | Cumplido | `test/widget_test.dart`, `test/task_detail_test.dart`, `test/essential_flow_test.dart` |
| Crear, editar y eliminar muestran éxito o error | Cumplido | En el dispositivo físico con el APK release se verificó manualmente: crear mostró `Tarea creada` y pendientes pasó de 12 a 13; editar mostró `Tarea actualizada` y el detalle reflejó el nuevo título; eliminar mostró el diálogo `¿Eliminar esta tarea?` con `Cancelar`/`Eliminar`, `Tarea eliminada` y pendientes volvió a 12. También `test/task_create_test.dart`, `test/task_crud_test.dart`, `test/error_handling_test.dart` |
| Reintentar recupera una carga fallida | Cumplido | `test/widget_test.dart` (`tapping Reintentar reloads tasks after an error`) y `test/essential_flow_test.dart` |
| Filtros y preferencias funcionan | Cumplido | `test/task_search_filter_test.dart`, `test/user_preferences_test.dart`, `test/settings_screen_test.dart` |
| `flutter analyze` y `flutter test` terminan bien | Cumplido | `flutter analyze` sin incidencias; `flutter test` con 174 pruebas aprobadas |
| APK release | Compilado localmente (sí) | `flutter build apk --release` termina con código 0 y genera `build/app/outputs/flutter-apk/app-release.apk` (51,6 MB / 54.100.585 bytes, no versionado) |
| APK instalado y abierto en dispositivo | Sí | Instalado y abierto en un dispositivo físico Samsung SM-S938B (Android 17); se observó el flujo esencial (lista, detalle, validación del formulario y error + `Reintentar`) y, el 2026-12-16, crear, editar y eliminar tarea manualmente |
| Capturas en la entrega | Sí | Cuatro capturas reales en `docs/capturas/` (`01-lista.png`, `02-detalle.png`, `03-formulario.png`, `04-error.png`), enlazadas en `docs/entrega-final.md` |
