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
Detalle: información completa y futuras acciones de editar o eliminar.
Formulario: campos de título, descripción y prioridad.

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
- Marcar una tarea como completada es local: solo cambia la copia en memoria
  de la app y se pierde al reiniciar; la API no guarda ese cambio.
- La carga sigue la cadena `main.dart` → `TaskListViewModel.load()` →
  `TaskRepository.getTasks()` → `TaskApiService.fetchTasks()` (Dio) →
  `Task.fromJson` → `notifyListeners()`. La consola registra
  `GET /todos?userId=2 → HTTP 200` cuando la respuesta llega correctamente.

## Arquitectura

La aplicación sigue MVVM y se organiza por funcionalidades:

- `lib/app/taskflow_app.dart`: aplicación y rutas de `go_router`.
- `lib/core/app_theme.dart`: tema visual compartido.
- `lib/features/tasks/domain/task.dart`: modelo `Task`.
- `lib/features/tasks/data/`: `TaskApiService` (HTTP con dio) y
  `TaskRepository`, que expone las operaciones sobre tareas.
- `lib/features/tasks/viewmodel/task_list_viewmodel.dart`:
  `TaskListViewModel` (`ChangeNotifier`) con el estado de la lista, el panel
  de resumen, la creación y el cambio de estado.
- `lib/features/tasks/view/`: pantallas y widgets que leen o llaman al
  ViewModel con `context.watch` y `context.read`.

`lib/main.dart` configura `MultiProvider` con `Provider<TaskApiService>`,
`Provider<TaskRepository>` y `ChangeNotifierProvider<TaskListViewModel>`.
La lista, el detalle y el formulario comparten la misma instancia del
ViewModel, por lo que cualquier cambio se refleja en todas las pantallas.

## Cómo ejecutar

```bash
flutter pub get
flutter run
flutter test
```
