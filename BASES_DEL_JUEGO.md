# Bases del juego

Documento vivo. Separamos lo confirmado de las propuestas: una idea no pasa a ser requisito hasta que el creador la acepte.

## Concepto confirmado

Juego incremental de cocina en primera persona, con estética pixel art de inspiración 16-bit. Stardew Valley sirve como referencia de acabado y ambiente visual, trasladada a una perspectiva distinta y con identidad gráfica propia.

El alcance inicial se limita a tres pantallas. Más adelante se ampliará y refinará el concepto.

## Las tres pantallas

| Pantalla | Elementos confirmados | Función temática |
| --- | --- | --- |
| Preparación | Manos, cuchillo, tabla de cortar y encimera o superficie equivalente. | Preparar los ingredientes. |
| Sartén | Vista de trabajo similar, con manos y sartén, sin cuchillo. | Cocinar. |
| Cliente | Vista del cliente desde la perspectiva del cocinero. | Contacto con quien recibe la comida; interacción por definir. |

## Dirección visual confirmada

- Pixel art con estética 16-bit.
- Perspectiva en primera persona.
- Referencia visual: Stardew Valley; no se presupone su cámara cenital ni sus mecánicas.
- Las tres vistas deben pertenecer a la misma cocina y compartir estilo.

## Propuestas iniciales, pendientes de aprobación

### P1. Tres vistas fijas dibujadas en 2D

Representar la primera persona con ilustraciones pixel art y animaciones de manos. Cambiar entre las tres estaciones con pestañas o flechas. No hace falta desplazamiento libre para este alcance.

### P2. Bucle principal

Cortar ingredientes → cocinarlos en la sartén → entregar el plato al cliente → cobrar → comprar mejoras → repetir con mayor capacidad o valor por plato.

El carácter incremental vendría de mejorar la producción y las ganancias. No se ha decidido que sea un juego idle, que avance cerrado o que incluya reinicios de prestigio.

### P3. Primera receta muy sencilla

Empezar con una sola receta, por ejemplo verduras salteadas. Permite probar las tres estaciones antes de ampliar el recetario. Ni la receta ni sus ingredientes están confirmados.

### P4. Mejoras visibles

Un cuchillo que permita preparar más cantidad, una sartén con mayor capacidad y platos que generen más ingresos. Mostrar los cambios en los utensilios además de en las cifras.

### P5. Cocina tranquila

Para la primera versión, permitir cocinar sin límite de tiempo ni clientes que abandonen enfadados. La calidad podría dar una bonificación sin convertir cada plato en una prueba de reflejos.

## Decisiones pendientes

- Aprobar, modificar o descartar P1–P5.
- Interacción: clics, mantener pulsado, gestos o pequeñas acciones con timing.
- Grado de automatización y cómo se desbloquea.
- Cómo se reciben pedidos y se entrega la comida.
- Primera receta y ritmo de progresión.
- Plataforma y controles objetivo.
- Nombre, ambientación, paleta y resolución base.

## Preparación técnica

Se han instalado skills locales para Godot 4 en `.agents/skills/`: configuración de proyectos, GDScript, escenas, pruebas, interfaz, guardado y fundamentos 2D. La procedencia y licencia están en `.agents/skills/SOURCES.md`.

La versión concreta de Godot, el lenguaje y la estructura del proyecto se decidirán al preparar el prototipo. Este documento no implica que exista ya una implementación ni un motor instalado.

## Registro

- 2026-12-04: concepto inicial confirmado y primeras propuestas registradas. Ninguna propuesta P1–P5 está aprobada todavía.

## Primer prototipo visual — 2026-12-04

El creador aprobó la estética del boceto y pidió llevarla a Godot con imágenes estáticas y navegación por los recuadros Tabla, Sartén y Cliente. Implementado en `scenes/kitchen.tscn`, con una sola vista visible cada vez. Las recetas, mejoras y ritmo incremental siguen pendientes de definición; el prototipo no los implementa.

El proyecto usa Godot 4.7.2 y GDScript. El uso de las skills descargadas pertinentes para todo trabajo con Godot es una instrucción expresa, recogida en `AGENTS.md`.

## Ambiente en standby — 2026-12-04

El creador pidió buscar e instalar skills de pixel art y dar vida al ambiente. Se añaden vapor suave en la sartén, oscilación de luz en faroles, variación de la llama y motas de polvo. Se conserva el arte aprobado y la navegación. No se animan todavía las manos ni el cliente.

## Revisión de precisión del pixel art

El creador pidió mayor definición por objeto. Se refina el atlas sin cambiar las tres vistas; se elimina la deformación del fondo y se reemplaza el vapor por clusters independientes. El escalado del juego pasa a ser entero. El arte de manos y cliente continúa sin animación propia.

## Menú de pausa y ajustes

Confirmado por el creador: implementar Reanudar, Ajustes y Salir del juego con funcionamiento habitual. Acceso con Esc y botón Pausa; la cocina se detiene. Ajustes iniciales: tres volúmenes, pantalla completa, sincronización vertical, movimiento ambiental y restablecimiento. Las preferencias se conservan entre sesiones. Salir muestra una confirmación. No se añade todavía un menú de inicio ni guardado de progreso.


## Primera jornada jugable

El creador encarga diseñar e implementar el juego a partir de estas bases. Las decisiones siguientes se toman para esta primera versión jugable y pueden ajustarse tras probarla; no se atribuyen a una aprobación anterior de los valores concretos.

- Un pedido activo: aceptar en Cliente, cortar en Tabla, cocinar en Sartén y servir en Cliente.
- Tres recetas con desbloqueos por platos servidos: verduras, setas y arroz.
- Dar la vuelta durante la zona indicada de cocción añade propina. No se quema la comida y no hay clientes que abandonen.
- Dinero y seis compras de equipo: dos niveles de cuchillo, sartén y vajilla.
- Primera meta de 24 platos; después se puede seguir jugando.
- Progreso guardado entre sesiones, independiente de los ajustes. El tiempo de cocción no avanza durante la pausa ni con el juego cerrado.
- Efectos sonoros cortos para acciones válidas, mediante el bus Efectos de los ajustes.

Reglas, precios, duración base y criterios de aceptación en `docs/GAMEPLAY_DESIGN.md`. El arte aprobado se conserva; las ilustraciones de las manos y el cliente no se convierten en personajes totalmente animados en esta iteración.


## Cambio de ciclo: jornada rítmica

El creador sustituye el ciclo de pedidos por jornadas laborales. Cada jornada se reparte en dos mitades de igual duración: cuchillo y sartén. Ambos minijuegos siguen la música, con interacciones distintas. Al terminar se sirven platos y se cobra según el rendimiento de las dos mitades. El árbol de mejoras se abre exclusivamente después del servicio, no durante el trabajo.

Para probar esta dirección se implementa una jornada corta a 100 BPM: cuatro pulsos de entrada, dieciséis de cuchillo y dieciséis de sartén. Las ventanas de acierto, los patrones y los precios son valores de prueba definidos por el equipo, ajustables tras jugar. Reglas y criterios en `docs/RHYTHM_DESIGN.md`.

El progreso económico previo se conserva en su archivo histórico. La prueba rítmica utiliza otro archivo para evitar sobrescribirlo. El antiguo ciclo de aceptar/cortar/cocinar pedidos y comprar entre ellos deja de ser el flujo activo.


## Prototipo de técnicas integrado en Godot

El creador pide llevar la prueba de ingredientes y técnicas al juego nativo de Godot. Esta dirección sustituye al ritmo como flujo activo: importa decidir cómo cocinar, no pulsar muchas veces. El HTML anterior queda como antecedente y no se utiliza para ejecutar el juego.

La vista única muestra tomate y cebolla, tabla, sartén, resultado del plato, monedas, raciones, turnos y recetario. Se conserva el estilo cálido y el menú de pausa. No hay clientes, mapas ni árbol de mejoras en esta prueba.

Se mantienen las reglas de la prueba: ensalada conocida (2 monedas, 1 turno), sartén por 4 monedas tras dos ensaladas, sofrito oculto hasta probar la sartén (3 monedas, 2 turnos). Hay un ensayo opcional separado y dos rondas con presupuestos 2 raciones/2 turnos y 1 ración/2 turnos. Las raciones son mezclas de tomate y cebolla. Avanzar con sobrantes y reiniciar siempre es posible. El modo muestra se abre manualmente y no descubre recetas ni cambia el saldo real. El diseño técnico está en `docs/TECHNIQUE_DESIGN.md`.

## Regreso a la jornada rítmica

El creador confirma que prefiere los minijuegos rítmicos. La jornada de Cuchillo y Sartén vuelve a ser el flujo principal de Godot, con servicio, cobro y mejoras al terminar. Su diseño se recoge en `docs/RHYTHM_DESIGN.md`. El prototipo de técnicas queda como alternativa.


## Pausa superior y pantalla de mejoras

El creador pide que el acceso a la pausa sea un engranaje en la parte superior. Al entregar el plato y liquidar la jornada, la cocina desaparece y se abre una pantalla propia del árbol de mejoras. Debe mostrar las ramas y requisitos, saldo y resultado de la jornada. «Siguiente jornada» vuelve al cuchillo y comienza otra sesión rítmica. Los precios, efectos, guardados y cálculo del cobro se conservan.


## Datos de las versiones de prueba

El creador solicita que cada nueva versión reinicie los datos de partida. La limpieza se aplica automáticamente al primer arranque de una versión nueva, en el ordenador donde se ejecuta el juego. Afecta al progreso (dinero, equipo, jornadas y cobros pendientes), no a las preferencias de volumen y pantalla. La misma versión conserva su progreso al cerrar y volver a abrir. Cada entrega jugable debe llevar un identificador de versión nuevo.


### Interacción integrada en la cocina

El cuchillo se mantiene levantado y baja al hacer clic en la tabla o pulsar Espacio. Solo los aciertos rítmicos cortan y separan rodajas. En la sartén se remueve pulsando círculos numerados sobre la comida cuando su aro se cierra, con una cuchara que acompaña el gesto. Se sustituyen los controles A/D de volteo. Ambas mitades conservan la misma música, puntuación y reparto de la jornada.


### Transiciones y arte de ingredientes

Se retira la barra inferior de estaciones: la jornada decide automáticamente cuándo mostrar tabla, sartén y servicio. Un fundido cálido de 270 ms suaviza el cambio sin tapar manos, dianas o HUD ni detener la música. La pausa congela también el fundido. La zanahoria y las rodajas usan sprites con volumen, hojas y piel; cada acierto recorta una sección y la rodaja salta y se asienta sobre su sombra.


### Identidad visual compartida

Una sola familia, Pixelify Sans, para todos los textos generados en Godot. Los fondos no llevan letras ni cifras. Manos, utensilios, zanahoria y rodajas comparten dirección de luz, contornos y paleta cálida. La sartén mejora su lectura con diana de radio 27, anticipo pequeño no interactivo, trayectoria, juicios locales y trozos de comida que siguen el cuenco.


### Jugar mirando la comida

La jornada oculta panel lateral, pista de notas, puntos, pulsos, rótulos y caja. Solo permanece el engranaje. Las marcas rectas se juntan en el filo sobre la zanahoria y los juicios aparecen junto al alimento. En Sartén los aros y el juicio siguen sobre la comida. La cuenta de entrada también ocurre junto al ingrediente. La información de instrucciones se muestra antes de empezar y los resultados al servir. El paso de estación oscurece toda la cocina y revela la siguiente vista en 400 ms sin detener la música.


### Una cuadrícula y una canción

Fondo, utensilios, ingredientes, ambiente y señales se renderizan juntos a 256 × 128 y se amplían ×4 sin suavizado en el encuadre base. El píxel del mundo es común en todas las poses. La banda sonora original «La cocina despierta» tiene 32 compases y 128 pulsos a 100 BPM (76,8 s) y se repite durante toda la sesión. No termina con la jornada ni se reinicia al volver a cocinar; cada turno toma su ancla en el siguiente pulso musical. El reloj compensa latencia, mantiene continuidad al repetir el bucle y se congela con la pausa.


### Corrección de nitidez

Se aumenta el raster del mundo a 512 × 256 y ampliación ×2: cuatro veces más píxeles que la iteración anterior. Se conserva la cuadrícula común, con celdas de 2 × 2 y nearest explícito. La resolución anterior se descarta porque ocultaba demasiado detalle de la cocina.
