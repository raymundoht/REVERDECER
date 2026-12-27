# Estado del proyecto

Actualizado: 2026-12-26. Mantener este archivo corto: lo terminado se resume en una línea.

## Ahora
**Etapa 1: interacción.** El proyecto de Godot arranca y muestra un suelo y una cápsula. Aún no hay controles.

- `escenas/principal.tscn`: escena que se ejecuta (suelo de 40 x 40 m, luz, cielo y cámara fija).
- `escenas/jugador.tscn`: personaje provisional, un `CharacterBody3D` sin script.

## Siguiente tarea
**1.1** Mover al personaje con WASD y añadir una cámara en tercera persona que lo siga y gire con el ratón.

## Etapas del MVP
Cada punto está pensado para una sesión.

### 0. Preparación
- [x] 0.1 Documentos y repositorio
- [x] 0.2 Proyecto de Godot vacío que arranca

### 1. Interacción
- [ ] 1.1 Movimiento del personaje y cámara en tercera persona
- [ ] 1.2 Recoger y soltar un objeto con la pinza
- [ ] 1.3 Parcela con residuos de 3 materiales

### 2. Economía
- [ ] 2.1 Mochila de 12 objetos y su indicador
- [ ] 2.2 Centro de reciclaje: clasificar y vender por créditos
- [ ] 2.3 Tienda con 3 mejoras

### 3. Progreso del mundo
- [ ] 3.1 Porcentaje de limpieza de la parcela
- [ ] 3.2 Transición visual: suelo, vegetación y color
- [ ] 3.3 Sonidos y efectos

### 4. Pulido y prueba
- [ ] 4.1 Guardar y cargar
- [ ] 4.2 Interfaz y menú
- [ ] 4.3 Modelos de Blender en lugar de cubos
- [ ] 4.4 Rendimiento y exportación para PC
- [ ] 4.5 Prueba de 15-20 minutos con jugadores

## Problemas abiertos
Ninguno.

## Decisiones pendientes
- Nombre definitivo (no bloquea el prototipo).
- Las 3 mejoras exactas del MVP (antes de 2.3).
- Cómo se clasifica: a mano o automáticamente al vender (antes de 2.2).
