# REVERDECER

Simulador 3D de limpieza, reciclaje y automatización para PC. Un astronauta restaura un planeta-vertedero. Sin enemigos ni cronómetros obligatorios.

## Al empezar una sesión
1. Lee `docs/ESTADO.md`: dice qué sigue.
2. Lee de `docs/DISENO.md` solo la sección que toque la tarea.
3. Si la tarea es visual, usa `docs/ESTILO.md` en lugar de abrir las imágenes de referencia.
4. No leas el PDF original: su contenido ya está en `docs/DISENO.md`.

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

## Al terminar una tarea
1. Prueba el cambio y di qué se comprobó y qué no.
2. Actualiza `docs/ESTADO.md`. Si hubo una decisión, añádela a `docs/DECISIONES.md`.
3. Haz commit cuando la persona usuaria lo pida.
