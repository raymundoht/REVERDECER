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
- Se trabaja solo en el primer planeta y en el orden de `docs/ESTADO.md`. Lo marcado como "Después" no se programa todavía.
- Primero que funcione con cubos y cápsulas; el arte viene después.
- Precios, capacidades y porcentajes van en archivos de datos (`Resource`), no escritos dentro del código.
- La basura no usa física individual. Se agrupa por sectores y se reutilizan objetos. Excepción: lo que el jugador acaba de soltar se mueve hasta detenerse y vuelve a su sector.
- Un script, una responsabilidad. Si pasa de unas 200 líneas, divídelo.
- Archivos y carpetas en `snake_case`, en español y sin acentos.
- No subir secretos ni archivos pesados sin preguntar: el repositorio es público.

## Flujo de cada tarea
1. Codex implementa. Claude revisa el código, repite las pruebas y mira el juego.
2. Si algo está mal, vuelve a Codex para corregirse. Nada sin revisar se sube.
3. Cuando está bien, se actualiza `docs/ESTADO.md` (y `docs/DECISIONES.md` si hubo una decisión), y se hace commit y push a `main`.
4. Después se pasa a la siguiente tarea.

**`docs/ESTADO.md` controla todo el proyecto.** Cada pedido de la persona usuaria se anota ahí antes de programarlo, con todos sus detalles y en el orden que corresponda. Al empezar o terminar una tarea se actualiza ahí su estado. No se crean otros archivos de seguimiento: `DISENO.md`, `MATERIALES.md` y `ESTILO.md` solo amplían cómo es cada cosa.
Una idea nueva no interrumpe la tarea en curso: se anota y se sigue, salvo que la persona pida otra cosa.
Gemini sustituye a Codex cuando agota su límite. Ninguno de los dos hace commit ni push.
