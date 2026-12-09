# 🎬 ComprimirVideos — Script para comprimir videos de varios formatos

Script interactivo en Bash para comprimir, reescalar y renombrar colecciones de vídeos de forma masiva aprovechando la **aceleración por hardware (GPU)** disponible en el equipo.

---

## ✨ Características principales

* **Detección automática de hardware:** Realiza una prueba rápida al iniciar para elegir el mejor motor disponible en el sistema:
  * **NVIDIA:** Aceleración por hardware mediante `h264_nvenc` (NVENC).
  * **Intel / AMD:** Aceleración por hardware mediante `h264_vaapi` (escanea automáticamente `/dev/dri/renderD*`).
  * **CPU (Fallback):** Si no hay GPU compatible o los drivers no coinciden, utiliza `libx264` automáticamente sin interrumpir el proceso.
* **Escaneo inteligente y recursivo:** Detecta vídeos sueltos en la carpeta actual y dentro de subcarpetas (`mp4`, `mkv`, `avi`, `mov`, `m4v`, `wmv`, `flv`, `webm`).
* **Renombrado flexible:** Permite mantener los nombres originales, asignar un nombre base numerado o renombrar los vídeos de cada subcarpeta heredando el nombre de su carpeta contenedora.
* **Control de calidad y formato:**
  * 3 niveles de compresión (`QP/CRF` 23, 28 y 32).
  * Opción de reescalar resolución máxima a **1080p** manteniendo la relación de aspecto.
  * Opción de unificar todos los archivos a formato **`.mp4`** (con audio AAC a 128 kbps) o conservar el contenedor y pista de audio originales.
* **Copia de seguridad opcional:** Permite conservar los archivos originales intactos moviéndolos a una carpeta `originales/` que replica la estructura de directorios.
* **Historial de progreso:** Crea un registro oculto (`.procesados_vaapi`) para evitar recomprimir vídeos si se interrumpe y reanuda el proceso más tarde.
* **Estadísticas finales:** Muestra el espacio total ahorrado en MB al finalizar.

---

## 📋 Requisitos

* Sistema operativo **Linux** con **Bash**.
* **`ffmpeg`** y **`ffprobe`** instalados en el sistema.
* Drivers gráficos configurados (opcional, si no están disponibles usará la CPU):
  * Drivers propietarios de NVIDIA (`nvidia-smi`) para NVENC.
  * Drivers Mesa / Intel Media Driver (`libva`) para VA-API.

---

## 💻 Uso

Abre una terminal en la carpeta donde tengas tus vídeos (o con subcarpetas llenas de vídeos) y ejecuta:

```bash
vidopt
```

El asistente te guiará paso a paso:

```text
==================================================
  COMPRESOR DE VÍDEOS
==================================================
  Carpeta actual : /home/usuario/Videos/Viaje
  Motor gráfico  : Gráfica Intel/AMD (VA-API en /dev/dri/renderD128)
  Encontrados    : 2 suelto(s) | 15 en subcarpetas
==================================================

[*] NOMBRES DE LOS ARCHIVOS
    • Vídeos sueltos (2): ¿Mantener su nombre original? [S/n]:
    • Vídeos en subcarpetas (15): ¿Mantener su nombre original? [S/n]:

[*] CALIDAD Y FORMATO DE SALIDA
    Nivel de compresión:
      1) Alta calidad (más peso)
      2) Normal / Equilibrado (recomendado)
      3) Máxima compresión (menos peso)
    Elige calidad [1-3] (por defecto 2):
    • ¿Reducir resolución a 1080p como máximo? [s/N]:
    • ¿Convertir todos a formato .mp4? [s/N]:

[*] ARCHIVOS ORIGINALES
    • ¿Guardar los originales en la carpeta 'originales/'? [s/N]:
```

> **Consejo:** Las opciones en **MAYÚSCULA** (`[S/n]` o `[s/N]`) indican la acción por defecto si pulsas `Enter` directamente.

---
## 🚀 Instalación

- Clona este repositorio o descarga el script:
   ```bash
   git clone https://github.com/sukigsx/ComprimirVideos.git
   cd ComprimirVideos
   chmod +x ComprimirVideos.sh
   ./ComprimirVideos.sh
   ```

- Tambien puedes descargar el script directamente con WGET:
   ```bash
   wget -O ComprimirVideos.sh.sh https://raw.githubusercontent.com/sukigsx/ComprimirVideos/refs/heads/main/ComprimirVideos.sh && chmod +x ComprimirVideos.sh
   ```

- Utilizando mi script de ( ejecutar_scripts )
   https://github.com/sukigsx/ejecutar_scripts/tree/main

---
