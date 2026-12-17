# Capturas de TaskFlow

Esta carpeta contiene las cuatro capturas reales de TaskFlow, tomadas con el
APK release (`build/app/outputs/flutter-apk/app-release.apk`, compilado con
`flutter build apk --release`) instalado y abierto en un teléfono físico
Android (Samsung SM-S938B, Android 17).

- `01-lista.png` — pantalla de lista (`/`) cargada desde la API, con el panel de
  resumen (`Tareas pendientes: 12`, `Completadas hoy: 0 de 5`), la búsqueda,
  los filtros y las tarjetas de tareas.
- `02-detalle.png` — pantalla `Detalle de tarea` (`/task/:id`) con título,
  prioridad, estado, usuario y las acciones disponibles.
- `03-formulario.png` — pantalla `Nueva tarea` (`/new`) mostrando la validación
  `El título es obligatorio` tras intentar guardar sin título.
- `04-error.png` — error de carga `El servidor tardó demasiado.` con el botón
  `Reintentar`, capturado con el internet del teléfono desactivado.

Las rutas de las imágenes son relativas a `docs/entrega-final.md`.
