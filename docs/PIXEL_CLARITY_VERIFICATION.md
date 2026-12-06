# Corrección de nitidez 0.6.1-pixel-clarity

Se aumenta el raster del mundo de 256 × 128 a 512 × 256: de 32.768 a 131.072 píxeles internos. La ampliación nearest es ×2, con celdas comunes de 2 × 2 en el encuadre 1024 × 512. La geometría lógica y la entrada mantienen sus coordenadas. Las guías y anillos se afinan a la nueva cuadrícula y los juicios usan tamaño 30 para recuperar trazos sin ocupar demasiado espacio.

Godot 4.7.2, OpenGL Compatibility sobre llvmpipe. Uniform_pixel_smoke con --capture pasó: resolución, correspondencia con el texel nativo, clic, hover y ventana al doble. Gameplay_smoke, integrated_smoke y version_reset_smoke también terminaron con código 0 y cero fallos. Las capturas de cuatro poses se revisaron a tamaño de juego y se compararon con la versión anterior; el fondo recupera detalle visible. No se modificaron los PNG maestros ni se interpolaron las capturas mediante herramientas de imagen.

Comprobación independiente de las capturas, solo lectura con Pillow/NumPy:

cuchillo: 0/131072 celdas no uniformes
corte: 0/131072 celdas no uniformes
sarten: 0/131072 celdas no uniformes
remover: 0/131072 celdas no uniformes
