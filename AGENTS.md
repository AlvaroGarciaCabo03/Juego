# Trabajo en este proyecto

Para cualquier trabajo con Godot, leer y aplicar las skills descargadas pertinentes de `.agents/skills/` antes de actuar. Es una preferencia expresa del creador y se aplica también a futuras sesiones.

- Configuración: `godot-project-setup`.
- Código: `gdscript-patterns`.
- Escenas: `scene-organization`.
- Interfaz y navegación: `godot-ui`.
- Pruebas: `godot-testing`.
- Audio: `audio-system`.
- Sprites por referencia: `ai-pixel-art-image-generation` (composición, silueta y paletas; usar la herramienta de imágenes disponible sin instalar proveedores externos).
- Transiciones: `tween-animation`; clips y sprites animados: `animation-system`.
- Pixel art y animación: `pixel-art-studio` (paletas, clusters y timing).
- Shaders: `shader-basics`.
- Arte 2D: `2d-essentials`.
- Persistencia, cuando se implemente: `save-load`.

Consultar `BASES_DEL_JUEGO.md`. El flujo activo de Godot abre `scenes/kitchen.tscn` y presenta una jornada con dos minijuegos sincronizados a la música, primero Cuchillo y después Sartén. El rendimiento de ambos determina los platos y el cobro. Tras entregar y cobrar, el árbol de mejoras se abre en una pantalla independiente y opaca: no debe aparecer sobre el comensal ni junto al HUD de cocina. El engranaje de pausa permanece arriba tanto en cocina como en mejoras. No hay barra inferior ni navegación manual entre estaciones: se cambia automáticamente con un fundido visible de 400 ms que respeta la pausa y despeja la cocina antes de la ventana de la primera diana. La interacción activa (cuchillo animado y círculos de remover sobre la comida) está en `docs/INTEGRATED_RHYTHM_DESIGN.md`; el ciclo musical está en `docs/RHYTHM_DESIGN.md`. La prueba de ingredientes y técnicas se conserva como alternativa en `docs/TECHNIQUE_DESIGN.md`, junto con el antecedente HTML.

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


## Reinicio del progreso por versión

El creador pide empezar desde cero cada vez que se entregue una versión nueva del prototipo. Antes de publicar una entrega jugable, incrementar obligatoriamente `application/config/version` en `project.godot` a un identificador nuevo y estable. No reutilizar el identificador de una entrega anterior. Incluir el cambio en el mismo commit que la entrega y verificar el reinicio.

El autoload `ProgressVersion` compara esta versión al arrancar con el marcador local. Una versión diferente reinicia monedas, jornadas, mejoras y servicio pendiente; abrir de nuevo la misma versión conserva el progreso. Los ajustes de volumen, pantalla y accesibilidad se conservan. No borrar carpetas de usuario ni archivos ajenos: solo se limpian los archivos de progreso conocidos y sus copias/temporales. El marcador de versión de datos es independiente de `SAVE_VERSION`, que describe el esquema JSON.


## Tipografía y calidad visual

Todo texto se compone en Godot con `assets/fonts/PixelifySans.ttf`, a través de `assets/themes/game_theme.tres`. Incluye títulos de estación, monedas, dianas, juicios, ayudas, pausa, ajustes y mejoras. Prohibido incrustar letras o números en fondos o sprites; los fondos carecen de placas de interfaz. Los temas locales pueden ajustar colores y tamaños, pero comparten el mismo recurso FontFile; no introducir otra familia ni depender del fallback del sistema.

Los sprites se revisan sobre la cocina a tamaño real y en poses de reposo/contacto/barrido, con pivotes del filo y del cuenco correctos. Los antebrazos deben continuar fuera del encuadre sin extremos recortados visibles. La diana activa comparte centro y radio con la detección; el anticipo es decorativo y no acepta clics. Consultar `docs/VISUAL_REDESIGN.md`.


## Jornada sin paneles

Mientras la sesión está en COUNT_IN, KNIFE o PAN, ocultar título, caja, instrucciones, contadores y cualquier pista lateral. El engranaje es el único control fijo. La cuenta y la guía de corte se dibujan junto a la zanahoria; las señales de remover van sobre la sartén. Las instrucciones pertenecen al inicio y el resumen al servicio/mejoras. Los clics de cuchillo se reciben en el ingrediente, no en toda la tabla; Espacio sigue siendo alternativa. El fondo no incluye placas de interfaz. Ver `docs/IMMERSIVE_DESIGN.md`.


## Cuadrícula del mundo y música continua

El mundo activo se rasteriza en `WorldPresenter/World`, SubViewport de 512 × 256 con encuadre lógico 1024 × 512. Todos los elementos del mundo comparten píxel de 2 × 2 al presentarse, con nearest explícito tanto al reducir como al ampliar. No modificar la escala de cada sprite para simular una cuadrícula independiente. Las interfaces y menús se componen después para mantener la fuente legible. Conservar puntero y hover en coordenadas lógicas, pausa y prioridad de los menús.

La música original de 100 BPM se reproduce mediante un solo transporte y continúa en servicio, mejoras y jornadas siguientes. `start_rhythm` alinea el turno con el próximo pulso sin reiniciar la pista; `stop_rhythm` desacopla el reloj de juego sin parar el reproductor. Pausar sí congela música y juego; silenciar no cambia la sincronía. El generador y la autoría están documentados en `assets/audio/README.md`. Ver `docs/PIXEL_MUSIC_DESIGN.md`.


La reducción anterior a 256 × 128 fue rechazada por pérdida de nitidez. No volver a ese raster: conservar como mínimo 512 × 256 y revisar capturas a 1024 × 512 antes de entregar cambios de resolución.
