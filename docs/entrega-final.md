# Presentación escrita de TaskFlow

## 1. Proyecto

- **Repositorio:** https://github.com/astarothDev95/TaskFlow
- **APK:** compilado localmente con `flutter build apk --release` en
  `build/app/outputs/flutter-apk/app-release.apk` (51,6 MB / 54.100.585 bytes).
  El archivo **no está comprometido en Git** (la carpeta `build/` está
  ignorada), por lo que el estudiante lo comparte por separado. El APK se
  instaló y abrió en un dispositivo físico Android (Samsung SM-S938B,
  Android 17).
- **Problema que resuelve:** un estudiante necesita organizar sus actividades
  académicas y saber cuáles faltan sin perder de vista su avance diario.
  TaskFlow ofrece una lista de tareas con su detalle, permite crear, editar,
  eliminar y cambiar el estado de cada tarea, filtrar por texto o estado y
  recordar preferencias locales de uso.
- **Usuario objetivo:** estudiante que planifica entregas semanales y quiere una
  lista sencilla con tareas pendientes y completadas.
- **Historial:** el repositorio muestra al menos 16 commits del curso: hay 19
  commits publicados en `main` antes de este documento, más el commit de esta
  entrega.

## 2. Resultado de la aplicación

Capturas tomadas con el APK release compilado localmente e instalado y abierto
en un dispositivo físico Android (Samsung SM-S938B, Android 17):

![Listado remoto de tareas](capturas/01-lista.png)
![Detalle de una tarea](capturas/02-detalle.png)
![Formulario y validación](capturas/03-formulario.png)
![Error recuperable y Reintentar](capturas/04-error.png)

Qué se observó en cada captura (una frase por captura):

- **01-lista.png:** la lista se cargó desde la API y muestra el panel de resumen
  (`Tareas pendientes: 12`, `Completadas hoy: 0 de 5`), el campo de búsqueda,
  los filtros `Todas`/`Pendientes`/`Completadas` y las tarjetas con título,
  prioridad y estado.
- **02-detalle.png:** al abrir una tarea se muestra la pantalla `Detalle de
  tarea` con su título, `Prioridad: Media`, `Estado: pendiente`, `Usuario: 2`
  y las acciones `Marcar como completada`, `Editar tarea`, `Eliminar tarea` y
  `Volver al listado`.
- **03-formulario.png:** en `Nueva tarea`, al intentar guardar sin título se
  muestra la validación `El título es obligatorio`.
- **04-error.png:** con el internet del teléfono desactivado, la carga de la
  lista muestra `El servidor tardó demasiado.` junto al botón `Reintentar`.

## 3. Cómo funciona

- **Arquitectura:** View → ViewModel → Repository → TaskApiService → API.

  - **View:** `lib/features/tasks/view/task_list_screen.dart` (lista),
    `task_detail_screen.dart` (detalle), `task_form_screen.dart` (crear y
    editar), `task_card.dart`, `task_search_controls.dart` y
    `task_summary_panel.dart`; además `lib/core/settings_screen.dart`
    (configuración) y `lib/app/taskflow_app.dart` (rutas de `go_router` y
    tema).
  - **ViewModel:** `lib/features/tasks/viewmodel/task_list_viewmodel.dart`
    (`TaskListViewModel`, `ChangeNotifier` con la lista completa `tasks`, la
    lista filtrada `visibleTasks`, los estados `loading`/`loaded`/`empty`/
    `error` y las operaciones CRUD).
  - **Repository:** `lib/features/tasks/data/task_repository.dart`
    (`getTasks`, `createTask`, `updateTask`, `deleteTask`; traduce los fallos
    de Dio y de formato a `TaskFailure` de `lib/core/task_failure.dart`).
  - **TaskApiService:** `lib/features/tasks/data/task_api_service.dart`
    (cliente `dio`, URL base, `userId = 2` y timeouts de 10 segundos).
  - **API:** JSONPlaceholder, `https://jsonplaceholder.typicode.com`.
  - El modelo de dominio es `Task` (`lib/features/tasks/domain/task.dart`) y
    las preferencias locales se gestionan en `lib/core/user_preferences.dart`
    y `lib/core/user_preferences_controller.dart` con `shared_preferences`.

- **API y endpoints utilizados:**

  - `GET /todos?userId=2` — listar las tareas del usuario (`fetchTasks`).
  - `POST /todos` — crear una tarea; envía `title`, `description`, `priority`,
    `completed` y `userId`.
  - `PATCH /todos/:id` — editar una tarea o cambiar su estado; envía `title` y
    `completed`.
  - `DELETE /todos/:id` — eliminar una tarea.

  No se usa `GET /todos/:id`: el detalle se resuelve con la lista ya cargada
  en el ViewModel compartido.

- **Flujo comprobado:** en el dispositivo físico se observó el flujo esencial
  (ver la lista cargada desde la API, abrir el detalle, la validación del
  formulario y el error de carga con `Reintentar`). Además, el 2026-12-16 con el
  APK release instalado se verificaron manualmente crear, editar y eliminar
  tarea: crear mostró `Tarea creada`, la tarea apareció al inicio de la lista y
  `Tareas pendientes` pasó de 12 a 13; editar abrió `Editar tarea` precargado,
  mostró `Tarea actualizada` y el detalle reflejó el nuevo título; eliminar
  mostró el diálogo `¿Eliminar esta tarea?` con `Cancelar`/`Eliminar`,
  `Tarea eliminada` y pendientes volvió a 12. Las operaciones CRUD no
  comprobadas manualmente (cambiar estado desde el detalle y cancelar el
  diálogo) están verificadas mediante las pruebas automatizadas.

- **Pruebas:** la última ejecución registrada deja `flutter analyze` sin
  incidencias y `flutter test` con **174 pruebas aprobadas**. Las pruebas usan
  `flutter_test` y `mocktail`, sustituyen la API por fakes o adaptadores falsos
  de Dio y no consultan internet. El detalle por archivo está en el `README.md`
  (sección `## Pruebas`).

- **Limitación conocida:** JSONPlaceholder simula las escrituras: acepta
  `POST`, `PATCH` y `DELETE` y responde como si guardara, pero no persiste los
  cambios de forma permanente. Al recargar desde el servidor (botón
  `Actualizar tareas`, deslizar hacia abajo o reiniciar la app), las tareas
  creadas, editadas o eliminadas localmente desaparecen o vuelven al estado
  original. Además, la descripción y la prioridad se conservan solo en la lista
  local y la fecha límite del formulario no forma parte del modelo `Task`.
