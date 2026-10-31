# Optimización de Recursos y Quality Assurance (Fase 8)

## 1. Gestión de Memoria para Audio (Singleton)
- **Problema:** Anteriormente, cada botón instanciaba un reproductor `AudioPlayer()`, saturando la memoria si habían 30 botones en el Grid.
- **Solución:** Se implementó `AudioService` (un patrón Singleton). Al reproducir un audio, si hay uno sonando, lo corta y lanza el nuevo al instante, utilizando un único canal nativo en memoria. Se configuró para baja latencia.

## 2. Ahorro Masivo de VRAM (Caché de Imágenes)
- Se utilizó la propiedad `cacheWidth: 200` en el widget `Image.file()` de `BotonPictograma`.
- Las imágenes en PNG que descargamos de ARASAAC miden 300x300. Al limitar la decodificación en memoria a 200px (o menos), se redujo drásticamente el peso que procesa la GPU, ideal para fluidez en tablets de baja gama.

## 3. Feedback Visual e Inmediatez (Haptics UI)
- Para la mejor experiencia infantil, el feedback debe ser inmediato (<100ms).
- Se implementó un `ScaleTransition` ultrarrápido (120ms) y un `InkWell` con un `splashColor` altamente contrastante (`Colors.white.withOpacity(0.6)`).
- Esto le confirma al usuario que su toque fue registrado de inmediato en la pantalla, incluso antes de que la rutina asincrónica termine de decodificar y lanzar el sonido.
