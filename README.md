# TaskFlow

Aplicación Flutter para organizar tareas académicas.

## Alcance de TaskFlow

Problema: necesito organizar actividades académicas y saber cuáles faltan.
Usuario objetivo: estudiante que planifica entregas semanales.

### Historias de usuario y criterios de aceptación

1. Como estudiante, quiero listar mis tareas para ver qué debo hacer.
   Criterio: la lista muestra título, prioridad y estado de cada tarea.
2. Como estudiante, quiero abrir una tarea para leer su descripción.
   Criterio: al tocar una tarjeta aparece el detalle de la tarea elegida.
3. Como estudiante, quiero crear una tarea para registrar un pendiente.
   Criterio: el formulario guarda una tarea válida y la lista la muestra.
4. Como estudiante, quiero editar una tarea para corregir sus datos.
   Criterio: los cambios guardados aparecen en lista y detalle.
5. Como estudiante, quiero eliminar una tarea terminada para limpiar la lista.
   Criterio: después de confirmar, la tarea desaparece de la lista.

### Modelo de datos

Task: id (entero único), title (texto), description (texto),
priority (Alta, Media o Baja), completed (verdadero/falso),
userId (entero que identifica al usuario de prueba).

### Pantallas previstas

Lista: tarjetas de tareas y acción para crear.
Detalle: información completa y acciones para cambiar estado, editar y eliminar.
Formulario: campos de título, descripción y prioridad; se reutiliza para
crear (`/new`) y editar (`/task/:id/edit`).

### Requisitos no funcionales

La navegación debe tener textos comprensibles.
Un id inexistente debe mostrar un mensaje en vez de cerrar la app.

### Contrato de API que necesitaremos

GET /tasks        listar tareas
GET /tasks/:id    consultar detalle
POST /tasks       crear tarea
PATCH /tasks/:id  actualizar tarea
DELETE /tasks/:id eliminar tarea

La API concreta se elegirá después. Estas rutas son requisitos, no
direcciones de un servidor ya conectado.

## API de tareas

TaskFlow usa JSONPlaceholder por HTTPS:

- URL base: `https://jsonplaceholder.typicode.com`
- Endpoint de listado: `GET https://jsonplaceholder.typicode.com/todos?userId=2`
- Parámetro `userId`: filtra las tareas del usuario elegido. El valor
  configurado en `TaskApiService.userId` es `2`; las tareas creadas también
  usan ese usuario.
- Campos JSON que llegan: `userId`, `id`, `title` y `completed`.
- `Task.fromJson` asigna `id` a `id`, `title` a `title`, `completed` a
  `completed` y `userId` a `userId`. También acepta `isCompleted` como alias
  de `completed`.
- Valores que completa TaskFlow por defecto: `description` queda vacía (`''`),
  `priority` queda en `Media`, `completed` queda en `false` si no es booleano
  y `userId` queda en `1` si no llega. JSONPlaceholder no envía descripción ni
  prioridad.
- La carga sigue la cadena `main.dart` → `TaskListViewModel.load()` →
  `TaskRepository.getTasks()` → `TaskApiService.fetchTasks()` (Dio) →
  `Task.fromJson` → `notifyListeners()`. La consola registra
  `GET /todos?userId=2 → HTTP 200` cuando la respuesta llega correctamente.
- Al crear una tarea, el envío sigue la cadena `TaskFormScreen` →
  `TaskListViewModel.addTask()` → `TaskRepository.createTask()` →
  `TaskApiService.createTask()` (POST a `/todos`). El cuerpo JSON incluye
  `title`, `description`, `priority`, `completed` y `userId`.

## Operaciones CRUD (sesión 10)

JSONPlaceholder simula las escrituras: acepta `POST`, `PATCH` y `DELETE` y
responde como si guardara, pero una consulta posterior devuelve los datos
originales. Por eso, tras una respuesta correcta, la lista del
`TaskListViewModel` es la fuente local de verdad y refleja el cambio en la
lista, el detalle y el panel de resumen.

- `POST /todos`: crea una tarea con `title`, `description`, `priority`,
  `completed` y `userId`; descripción y prioridad quedan locales.
- `PATCH /todos/:id`: guarda el título editado y el estado `completed`
  (`title` y `completed`); la descripción y la prioridad editadas se
  conservan en la lista local. Marcar o desmarcar una tarea como completada
  también usa este `PATCH`.
- `DELETE /todos/:id`: elimina la tarea después de confirmar el diálogo
  `¿Eliminar esta tarea?` (`Cancelar`/`Eliminar`).
- Editar reutiliza el formulario en `/task/:id/edit`, precargado y con las
  mismas validaciones que crear; el detalle ofrece `Editar tarea` y
  `Eliminar tarea`.
- Todas las operaciones muestran un `SnackBar` de éxito o error solo después
  de `await`; si la API falla, la lista y el detalle no cambian.
- Las tareas creadas localmente reciben un id local que no existe en el
  servidor; para ellas, editar, cambiar el estado o eliminar se resuelve en
  la lista local sin enviar la escritura a la API (también se omiten ids
  mayores que 200). Así funcionan sin error aunque JSONPlaceholder no las
  conozca, y desaparecen al recargar la lista desde el servidor.

## Manejo de errores y resiliencia (sesión 11)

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
`error.toString()`. En `TaskListViewModel`, `on TaskFailure` se evalúa antes que
el `catch` genérico: las operaciones convierten el fallo en un mensaje
comprensible y conservan la lista y el estado cuando crear, editar o eliminar
falla; los errores inesperados mantienen los mensajes genéricos y también se
registran en consola. `isSaving` deshabilita `Guardar` mientras hay una petición
en curso y evita envíos duplicados si se intenta crear, actualizar o eliminar
otra vez mientras la primera operación sigue pendiente. La lista muestra el
error con el botón `Reintentar`, que vuelve a cargar las tareas sin reiniciar la
aplicación.

Evidencia automatizada: `test/error_handling_test.dart` usa un adaptador falso
de Dio y repositorios falsos (sin red) para cubrir cada tipo de error, los
mensajes en la interfaz, el reintento de carga, el registro técnico y el
bloqueo de envíos duplicados.

## Formulario y validaciones

La pantalla de formulario (`/new` para crear y `/task/:id/edit` para editar)
usa un `Form` con `GlobalKey<FormState>` y controladores liberados en
`dispose()`. Antes de guardar se validan:

- **Título**: obligatorio (`El título es obligatorio`), mínimo 3 caracteres
  (`Mínimo 3 caracteres`) y máximo 80 (`Máximo 80 caracteres`).
- **Descripción**: opcional, con máximo 200 caracteres
  (`Máximo 200 caracteres`).
- **Prioridad**: selector con `Alta`, `Media` (valor inicial) y `Baja`.
- **Fecha límite**: opcional mediante `showDatePicker`; no es obligatoria
  para guardar.

El título y la descripción se recortan con `trim()` antes de enviarlos,
conservando el mismo valor en el ViewModel y en el cuerpo de la petición.
Mientras se guarda, el botón `Guardar` muestra un indicador y queda
deshabilitado; `Cancelar` vuelve a la pantalla anterior sin guardar ni
mostrar mensajes.

## Arquitectura

La aplicación sigue MVVM y se organiza por funcionalidades:

- `lib/app/taskflow_app.dart`: aplicación y rutas de `go_router`.
- `lib/core/app_theme.dart`: temas visuales compartidos (`appTheme` claro y
  `darkAppTheme` oscuro).
- `lib/core/task_failure.dart`: excepción de dominio `TaskFailure` con
  `message` y `kind` (`network`, `timeout`, `server`, `parse`).
- `lib/core/user_preferences.dart`: abstracción `UserPreferences` y su
  implementación `SharedPreferencesUserPreferences` sobre
  `SharedPreferencesAsync`.
- `lib/core/user_preferences_controller.dart`: `UserPreferencesController`
  (`ChangeNotifier`) con el nombre mostrado y el tema elegidos.
- `lib/core/settings_screen.dart`: pantalla de configuración (`/settings`).
- `lib/features/tasks/domain/task.dart`: modelo `Task`.
- `lib/features/tasks/data/`: `TaskApiService` (HTTP con dio) y
  `TaskRepository`, que expone las operaciones sobre tareas.
- `lib/features/tasks/viewmodel/task_list_viewmodel.dart`:
  `TaskListViewModel` (`ChangeNotifier`) con el estado de la lista
  (`TaskListStatus`: `loading`, `loaded`, `empty`, `error`), el panel de
  resumen, la creación, la edición, la eliminación y el cambio de estado.
  `load()` evita solicitudes
  simultáneas, limpia `errorMessage` antes de cada intento y guarda un
  mensaje comprensible mientras deja el detalle técnico en la consola con
  `debugPrint`.
- `lib/features/tasks/view/`: pantallas y widgets que leen o llaman al
  ViewModel con `context.watch` y `context.read`. La lista muestra indicador
  de carga, tarjetas con datos, el estado vacío con acción `Actualizar`, o
  el error con botón `Reintentar`. La barra superior permite actualizar y la
  lista admite deslizar hacia abajo con `RefreshIndicator`.

### Estados de la lista y cómo provocarlos

La lista remota distingue cuatro estados y permite recuperarse sin reiniciar
la aplicación. Esta es la evidencia funcional del avance autónomo:

- **Carga**: la petición sigue pendiente; se muestra un
  `CircularProgressIndicator` y el botón `Actualizar tareas` de la barra
  queda deshabilitado. En pruebas se provoca con una petición pendiente
  (`Completer`) en `test/widget_test.dart`.
- **Éxito**: con internet y `TaskApiService.userId = 2`, la API responde con
  tareas y se dibuja una tarjeta por tarea junto al panel de resumen. Se
  provoca con la carga normal de la aplicación; las pruebas usan una API
  falsa que devuelve tareas.
- **Vacío**: la petición terminó correctamente con cero tareas; se muestra
  `No hay tareas` y el botón `Actualizar`. Para provocarlo manualmente, cambia
  temporalmente `TaskApiService.userId` a `9999`, reinicia la app y restaura
  el valor `2` al terminar. En pruebas se usa una respuesta vacía `[]`.
- **Error**: la petición falla por red, servidor o formato; se muestra el
  mensaje comprensible de `TaskFailure` (`Revisa tu conexión a internet.`,
  `El servidor tardó demasiado.`, `La API respondió con HTTP 500.` o
  `La API devolvió datos inesperados.`) o `No se pudieron cargar las tareas`
  ante un error inesperado, junto con el botón `Reintentar`; la consola registra
  el detalle técnico (`Error al cargar tareas: ...`). Se provoca desactivando
  la red del emulador y pulsando actualizar; en pruebas se usa un adaptador
  falso de Dio o se lanza una excepción desde la API o el repositorio falso.
- **Reintento**: tras un error, al reactivar la red y pulsar `Reintentar` la
  lista vuelve sin reiniciar la app. Lo cubre la prueba
  `tapping Reintentar reloads tasks after an error`.
- **Actualizar**: el botón de la barra `Actualizar tareas` o el gesto de
  deslizar hacia abajo vuelven a leer el servidor; una marca local de
  completada puede desaparecer, como se explicó en la sesión 7. Lo cubren
  las pruebas de actualización de `test/widget_test.dart`.

Los estados del ViewModel se prueban con un repositorio falso en
`test/task_list_viewmodel_test.dart` (`loading`, `loaded`, `empty`, `error`,
reintento, bloqueo de cargas simultáneas y registro del detalle técnico).
No se ejecutó un dispositivo físico porque el teléfono estaba desconectado;
la evidencia de los estados y del reintento es la suite automatizada.

`lib/main.dart` configura `MultiProvider` con `Provider<TaskApiService>`,
`Provider<TaskRepository>`, `ChangeNotifierProvider<TaskListViewModel>`,
`Provider<UserPreferences>` y
`ChangeNotifierProvider<UserPreferencesController>`. La lista, el detalle y el
formulario comparten la misma instancia del ViewModel, por lo que cualquier
cambio se refleja en todas las pantallas.

## Pruebas (sesión 12)

La suite usa `flutter_test` y `mocktail` (dependencia de desarrollo). Ninguna
prueba consulta internet: los servicios de API se sustituyen con fakes en
memoria o mocks, y los errores de Dio se simulan con un adaptador HTTP falso.

```bash
flutter pub get
flutter test
```

Para medir cobertura de forma puntual se puede ejecutar
`flutter test --coverage`; el directorio `coverage/` está ignorado por Git y no
debe versionarse.

Qué cubre la suite:

- `test/task_test.dart`: conversión JSON de `Task`, valores por defecto y
  `copyWith`.
- `test/task_api_service_test.dart`: peticiones `GET`, `POST`, `PATCH` y
  `DELETE` contra un adaptador falso de Dio.
- `test/task_list_viewmodel_test.dart` y `test/task_summary_test.dart`:
  estados de carga, vacío, éxito, error y reintento; contadores de tareas
  pendientes y completadas hoy.
- `test/task_create_test.dart`, `test/task_crud_test.dart`,
  `test/task_detail_test.dart` y `test/task_card_test.dart`: validaciones del
  formulario, creación, edición, cambio de estado, eliminación con confirmación
  y navegación al detalle.
- `test/widget_test.dart`: carga de la lista, estados vacío y error,
  `Reintentar`, actualización desde la barra superior y deslizamiento.
- `test/error_handling_test.dart`: traducción de fallos de Dio a `TaskFailure`,
  mensajes en la interfaz, registro técnico y bloqueo de envíos duplicados.
- `test/mock_unit_test.dart`: pruebas unitarias con mocks de `TaskRepository`
  y `TaskApiService` (mocktail) para el modelo, el ViewModel y el repositorio,
  comprobando mensajes exactos, listas y contadores intactos ante fallos y
  llamadas verificadas una sola vez.
- `test/essential_flow_test.dart`: flujo esencial de widgets a través de la
  interfaz pública (cargar lista, abrir detalle, crear con validación, editar,
  eliminar con confirmación y error con `Reintentar`), verificando mensajes
  exactos, contadores y que la lista no cambie tras entradas rechazadas o
  llamadas fallidas.

## Preferencias locales (sesión 13)

TaskFlow recuerda el nombre mostrado y el tema entre cierres de la aplicación.
Estos datos son **preferencias locales del dispositivo**, no una sesión
autenticada: no se guardan contraseñas, tokens ni credenciales. Por eso se usa
`shared_preferences` con su API asíncrona `SharedPreferencesAsync` y claves
pequeñas y no sensibles:

- `user_name`: nombre mostrado en el saludo de la lista y en Configuración.
  Valor inicial `Estudiante` si todavía no hay nada guardado.
- `theme_mode`: tema elegido (`system`, `light` o `dark`). Valor inicial
  `system`; cualquier valor desconocido vuelve a `system`.

La pantalla **Configuración** (`/settings`) se abre con el botón de engranaje
(`Configuración`) de la barra superior de la lista y se conservan las rutas
anteriores (`/`, `/new`, `/task/:id` y `/task/:id/edit`). El campo `Tu nombre`
se precarga con el nombre guardado; al pulsar `Guardar` se recortan los
espacios, se guarda el nombre y el tema, se muestra `Nombre guardado` y el
saludo y el tema de la aplicación se actualizan. Si el nombre queda vacío no
se guarda nada ni se muestra confirmación. El selector `Tema` permite elegir
`Sistema`, `Claro` u `Oscuro`.

Al arrancar, `main()` espera la lectura asíncrona de las preferencias antes de
llamar a `runApp`, de modo que el nombre y el tema guardados se aplican desde
la primera pantalla. `UserPreferences` es una abstracción inyectada por
Provider; `SharedPreferencesUserPreferences` la implementa y
`UserPreferencesController` expone los valores a la interfaz.

Evidencia automatizada (el teléfono estaba desconectado; no se ejecutó un
dispositivo físico ni se tomaron capturas):

- `test/user_preferences_test.dart` usa `SharedPreferences.setMockInitialValues`
  para comprobar valores iniciales, lectura, guardado con `trim()`, los tres
temas, el valor desconocido y la carga al inicio.
- `test/settings_screen_test.dart` recorre la interfaz pública: abrir
  Configuración desde la lista, ver el nombre y tema guardados, guardar un
  nombre nuevo, rechazar un nombre vacío sin modificar lo almacenado y
  comprobar que el nombre persiste al crear una instancia nueva como tras
  reiniciar la aplicación.

## Búsqueda, filtros y accesibilidad (sesión 14)

La lista de tareas mantiene en el `TaskListViewModel` la lista completa `tasks`
y deriva `visibleTasks` sin modificar los datos del repositorio ni los
contadores del panel de resumen (`Tareas pendientes` y `Completadas hoy`).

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
- **Último filtro guardado**: como preferencia local no crítica se guardan en
  `shared_preferences` la búsqueda (`task_filter_query`) y el estado
  (`task_filter_status`, con `all` como valor por defecto si falta o es
  desconocido). Al arrancar, la lista restaura el último filtro usado.

Accesibilidad básica:

- Los botones que solo muestran icono tienen etiqueta o `tooltip`: la barra
  superior conserva `Actualizar tareas` y `Configuración`, y el botón de
  estado de cada `TaskCard` usa `Marcar como completada` o
  `Marcar como pendiente`.
- Los controles de filtrado y los botones de icono tienen áreas táctiles de al
  menos 48 dp.
- El estado no depende solo del color: cada tarea combina icono distinto y
  etiqueta accesible.
- La lista con el panel, los controles y las tarjetas es desplazable, de modo
  que a escalas grandes de texto no se produce desbordamiento.

Evidencia automatizada: `test/task_search_filter_test.dart` cubre búsqueda por
mayúsculas/minúsculas, título y descripción, filtro de estado, combinación,
limpieza, persistencia entre reinicios, mensaje sin resultados, separación del
estado vacío y de error, etiquetas accesibles, áreas táctiles de 48 dp y
renderizado con texto a escala 2x. `test/user_preferences_test.dart` cubre los
valores de filtro guardados y el valor desconocido.

## Cómo ejecutar

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```
