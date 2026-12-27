# REVERDECER

Simulador 3D de limpieza, reciclaje y automatización para PC. Un astronauta restaura un planeta-vertedero. Sin enemigos ni cronómetros obligatorios.

## Al empezar una sesión
1. Lee `docs/ESTADO.md`: dice qué sigue.
2. Lee de `docs/DISENO.md` solo la sección que toque la tarea.
3. Si toca materiales, agua, inventario o reparar la nave, lee `docs/MATERIALES.md`.
4. Si la tarea es visual, usa `docs/ESTILO.md` en lugar de abrir las imágenes de referencia.
5. No leas el PDF original: su contenido ya está en `docs/DISENO.md`.

## Tecnología
- Godot 4.8 (versión estándar, no .NET) con GDScript tipado. Blender para modelos, exportados a `.glb`.
- Equipo de desarrollo: Mac M1 con 8 GB de RAM. Renderer inicial: Mobile.
- El motivo de cada elección está en `docs/DECISIONES.md`.

## Reglas
- La persona usuaria empieza de cero: explica en español y sin jerga los pasos que deba hacer en el editor.
- Solo se construye el MVP hasta cumplir su criterio de avance (`docs/DISENO.md`, sección 6).
- Primero que funcione con cubos y cápsulas; el arte viene después.
- Precios, capacidades y porcentajes van en archivos de datos (`Resource`), no escritos dentro del código.
- La basura no usa física individual. Se agrupa por sectores y se reutilizan objetos.
- Un script, una responsabilidad. Si pasa de unas 200 líneas, divídelo.
- Archivos y carpetas en `snake_case`, en español y sin acentos.
- No subir secretos ni archivos pesados sin preguntar: el repositorio es público.

## Flujo de cada tarea
1. Codex implementa. Claude revisa el código, repite las pruebas y mira el juego.
2. Si algo está mal, vuelve a Codex para corregirse. Nada sin revisar se sube.
3. Cuando está bien, se actualiza `docs/ESTADO.md` (y `docs/DECISIONES.md` si hubo una decisión), y se hace commit y push a `main`.
4. Después se pasa a la siguiente tarea.

Si la persona usuaria pide un cambio que requiere tareas nuevas, se añaden a `docs/ESTADO.md` en el orden que corresponda antes de programarlas.
Codex no hace commit ni push.
