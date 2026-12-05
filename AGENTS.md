# Trabajo en este proyecto

Para cualquier trabajo con Godot, leer y aplicar las skills descargadas pertinentes de `.agents/skills/` antes de actuar. Es una preferencia expresa del creador y se aplica también a futuras sesiones.

- Configuración: `godot-project-setup`.
- Código: `gdscript-patterns`.
- Escenas: `scene-organization`.
- Interfaz y navegación: `godot-ui`.
- Pruebas: `godot-testing`.
- Audio: `audio-system`.
- Pixel art y animación: `pixel-art-studio` (paletas, clusters y timing).
- Shaders: `shader-basics`.
- Arte 2D: `2d-essentials`.
- Persistencia, cuando se implemente: `save-load`.

Consultar `BASES_DEL_JUEGO.md`. No convertir propuestas de diseño en requisitos aprobados. La versión actual conserva las tres vistas, el ambiente y la pausa. El ciclo vigente es una jornada rítmica: cuenta de entrada, media jornada de cuchillo, media de sartén, servicio y cobro por rendimiento, y árbol de mejoras solo al finalizar. Consultar `docs/RHYTHM_DESIGN.md`; `docs/GAMEPLAY_DESIGN.md` es histórico.

## Coordinación automática de modelos

El creador autoriza y solicita delegar automáticamente entre modelos cuando las herramientas de la sesión lo permitan, sin pedirle que cambie de modelo manualmente. El agente principal coordina, integra y verifica el resultado; delegar no implica cambiar el modelo de la conversación principal.

| Modelo | Responsabilidad |
| --- | --- |
| Astra | Diseñar arquitectura e implementaciones complejas, analizar problemas difíciles y revisar cambios cuando su complejidad lo justifique. |
| Sol | Implementar escenas, interfaces y mecánicas; diseñar pruebas habituales, integrar resultados y corregir fallos. |
| Luna | Ejecutar pruebas existentes, comprobar requisitos concretos y realizar verificaciones sencillas con criterios de aceptación explícitos. |

### Flujo de trabajo

- Para cambios relevantes: Astra diseña → Sol implementa → Luna verifica → Sol corrige los fallos → Astra revisa si la complejidad lo justifica.
- Para cambios pequeños y directos, usar Sol sin activar toda la cadena. Evitar delegaciones que solo añadan tiempo y coste.
- Sol o Astra diseñan las pruebas importantes y sus criterios de aceptación. Luna no es la única responsable de decidir si una funcionalidad compleja está bien probada.
- Delegar tareas independientes en paralelo cuando resulte útil. Asignar un responsable por archivo para evitar ediciones simultáneas incompatibles; mantener secuenciales los pasos que dependan de resultados anteriores.
- Proporcionar a cada subagente el objetivo, los archivos necesarios, las restricciones, los criterios de aceptación y las skills pertinentes. Todos deben respetar estas instrucciones y las decisiones de diseño aprobadas.
- Comprobar la disponibilidad real de herramientas y modelos. No afirmar que se ha usado un modelo si no se ha ejecutado. Si la delegación no está disponible, continuar con el modelo actual e indicar esa limitación brevemente.
- Usar las versiones actuales disponibles de cada familia. Como referencia para las herramientas de esta sesión: Astra `gpt-6.2-astra`, Sol `gpt-6.2-sol` y Luna `gpt-6-luna`. No inventar identificadores ni sustituir silenciosamente una familia por otra.

Esta es una preferencia de coordinación para el proyecto, no una garantía de que todas las sesiones permitan seleccionar modelos o lanzar subagentes.
