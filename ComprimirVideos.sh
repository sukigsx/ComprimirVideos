#!/bin/bash

#colores
rojo="\e[0;31m\033[1m" #rojo
verde="\e[;32m\033[1m"
azul="\e[0;34m\033[1m"
amarillo="\e[0;33m\033[1m"
rosa="\e[0;35m\033[1m"
turquesa="\e[0;36m\033[1m"
borra_colores="\033[0m\e[0m" #borra colores


# --- FUNCIONES DE VALIDACIÓN ---
preguntar_sn() {
  local mensaje="$1"
  local defecto="$2" # "s" o "n"
  local resp
  while true; do
    read -p "$mensaje" resp
    resp="${resp:-$defecto}"
    case "$resp" in
      s|S) echo "s"; return 0 ;;
      n|N) echo "n"; return 0 ;;
      *) echo -e "\n     ${rojo} Respuesta no válida.${amarillo} Escribe (${verde}S/s${amarillo}) o (${verde}N/n${amarillo})${borra_colores}" >&2;;
    esac
  done
}

preguntar_opcion() {
  local mensaje="$1"
  local defecto="$2"
  local max="$3"
  local resp
  while true; do
    read -p "$mensaje" resp
    resp="${resp:-$defecto}"
    if [[ "$resp" =~ ^[1-9][0-9]*$ ]] && [[ "$resp" -ge 1 && "$resp" -le "$max" ]]; then
      echo "$resp"
      return 0
    else
      echo -e "${rojo}\n    Opción no válida.${amarillo} Elige un número entre ${verde}1${amarillo} y${verde} $max${amarillo}.${borra_colores}" >&2
    fi
  done
}

# 0. Escanear qué hay en la carpeta actual y en subcarpetas
mapfile -d '' archivos_raiz < <(find . -maxdepth 1 -type f \( -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.avi" -o -iname "*.mov" -o -iname "*.m4v" -o -iname "*.wmv" -o -iname "*.flv" -o -iname "*.webm" \) ! -name "temp_*" -print0 | sort -z)
mapfile -d '' archivos_sub < <(find . -mindepth 2 -not -path "./originales/*" -type f \( -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.avi" -o -iname "*.mov" -o -iname "*.m4v" -o -iname "*.wmv" -o -iname "*.flv" -o -iname "*.webm" \) ! -name "temp_*" -print0 | sort -z)

total_raiz=${#archivos_raiz[@]}
total_sub=${#archivos_sub[@]}
total=$((total_raiz + total_sub))

if [[ $total -eq 0 ]]; then
  echo "No se encontraron vídeos en esta carpeta ni en sus subcarpetas."
  exit 0
fi

# Probar qué aceleración por hardware funciona REALMENTE en este equipo
modo_gpu="cpu"
vaapi_dev=""

if command -v nvidia-smi &> /dev/null && sudo ffmpeg -hide_banner -loglevel error -f lavfi -i color=c=black:s=256x256:d=0.1 -c:v h264_nvenc -f null - 2>/dev/null; then
  modo_gpu="nvidia"
  hw_texto="Gráfica NVIDIA (NVENC)"
else
  for dev in /dev/dri/renderD*; do
    if [[ -e "$dev" ]] && sudo ffmpeg -hide_banner -loglevel error -init_hw_device vaapi=va:"$dev" -filter_hw_device va -f lavfi -i color=c=black:s=256x256:d=0.1 -vf 'format=nv12,hwupload' -c:v h264_vaapi -f null - 2>/dev/null; then
      modo_gpu="vaapi"
      vaapi_dev="$dev"
      hw_texto="Gráfica Intel/AMD (VA-API en $vaapi_dev)"
      break
    fi
  done
fi

[[ "$modo_gpu" == "cpu" ]] && hw_texto="Procesador CPU (sin aceleración gráfica)"

clear
echo ""
echo -e "${azul}  COMPRESOR DE VÍDEOS${borra_colores}"
echo ""
echo -e "${turquesa}  Carpeta actual :${borra_colores} $(pwd)"
echo -e "${turquesa}  Motor gráfico  :${borra_colores} $hw_texto"
echo -e "${turquesa}  Encontrados    :${borra_colores} $total_raiz suelto(s) | $total_sub en subcarpetas"
echo ""

# --- PASO 1: HISTORIAL ---
registro="$(pwd)/.procesados_vaapi"
if [[ -s "$registro" ]]; then
  echo -e "${azul}[*]${verde} HISTORIAL PREVIO DETECTADO${borra_colores}"
  reiniciar=$(preguntar_sn "    ¿Volver a comprimir los vídeos ya procesados antes? [s/N]: " "n")
  if [[ "$reiniciar" == "s" ]]; then
    rm -f "$registro"
  fi
  echo ""
fi
touch "$registro"

# --- PASO 2: NOMBRES ---
echo -e "${azul}[*]${verde} NOMBRES DE LOS ARCHIVOS${borra_colores}"

if [[ $total_raiz -gt 0 ]]; then
  mantener_raiz=$(preguntar_sn "    • Vídeos sueltos ($total_raiz): ¿Mantener su nombre original? [S/n]: " "s")
  if [[ "$mantener_raiz" == "n" ]]; then
    while true; do
      read -p "      Escribe el nuevo nombre base (ej. Vacaciones): " nombre_raiz
      nombre_raiz="${nombre_raiz// /_}"
      if [[ -n "$nombre_raiz" ]]; then
        break
      else
        echo -e "\n    ${amarillo}  El nombre no puede estar vacío.${borra_colores}"
      fi
    done
  fi
fi

if [[ $total_sub -gt 0 ]]; then
  mantener_sub=$(preguntar_sn "    • Vídeos en subcarpetas ($total_sub): ¿Mantener su nombre original? [S/n]: " "s")
  if [[ "$mantener_sub" == "n" ]]; then
    echo "      Elige cómo renombrar los de subcarpetas:"
    echo "        1) Usar el nombre de cada subcarpeta (ej. Playa_1.mp4)"
    echo "        2) Escribir un nombre único para todos"
    modo_sub=$(preguntar_opcion "      Opción [1/2] (por defecto 1): " "1" "2")
    if [[ "$modo_sub" == "2" ]]; then
      while true; do
        read -p "      Escribe el nombre base para todos: " nombre_sub
        nombre_sub="${nombre_sub// /_}"
        if [[ -n "$nombre_sub" ]]; then
          break
        else
          echo -e"\n    ${amarillo}  El nombre no puede estar vacío.${borra_colores}"
        fi
      done
    fi
  fi
fi
echo ""

# --- PASO 3: CALIDAD Y FORMATO ---
echo -e "${azul}[*]${verde} CALIDAD Y FORMATO DE SALIDA${borra_colores}"
echo "    Nivel de compresión:"
echo "      1) Alta calidad (más peso)"
echo "      2) Normal / Equilibrado (recomendado)"
echo "      3) Máxima compresión (menos peso)"
opt_qp=$(preguntar_opcion "    Elige calidad [1-3] (por defecto 2): " "2" "3")
case "$opt_qp" in
  1) qp=23 ;;
  3) qp=32 ;;
  *) qp=28 ;;
esac

escalar=$(preguntar_sn "    • ¿Reducir resolución a 1080p como máximo? [s/N]: " "n")
a_mp4=$(preguntar_sn "    • ¿Convertir todos a formato .mp4? [s/N]: " "n")
echo ""

# --- PASO 4: COPIA DE SEGURIDAD ---
echo -e "${azul}[*]${verde} ARCHIVOS ORIGINALES${borra_colores}"
conservar_orig=$(preguntar_sn "    • ¿Guardar los originales en la carpeta 'originales/'? [s/N]: " "n")
clear
echo ""
echo -e "${turquesa} - Iniciando Compresion de Videos -${borra_colores}"
echo ""

# Configurar parámetros según hardware
if [[ "$modo_gpu" == "vaapi" ]]; then
  hw_args="-init_hw_device vaapi=va:${vaapi_dev} -filter_hw_device va"
  codec_video="-c:v h264_vaapi -qp $qp"
  if [[ "$escalar" == "s" ]]; then
    filtro_vf="fps=25,format=nv12,hwupload,scale_vaapi=w=1920:h=-2"
  else
    filtro_vf="fps=25,format=nv12,hwupload"
  fi
elif [[ "$modo_gpu" == "nvidia" ]]; then
  hw_args=""
  codec_video="-c:v h264_nvenc -cq $qp -preset p4"
  if [[ "$escalar" == "s" ]]; then
    filtro_vf="fps=25,scale=1920:-2"
  else
    filtro_vf="fps=25"
  fi
else
  hw_args=""
  codec_video="-c:v libx264 -crf $qp -preset fast"
  if [[ "$escalar" == "s" ]]; then
    filtro_vf="fps=25,scale=1920:-2"
  else
    filtro_vf="fps=25"
  fi
fi

if [[ "$a_mp4" == "s" ]]; then
  codec_audio="-c:a aac -b:a 128k"
else
  codec_audio="-c:a copy"
fi

archivos=("${archivos_raiz[@]}" "${archivos_sub[@]}")

# Variables para estadísticas e informe detallado
bytes_antes_total=0
bytes_despues_total=0
procesados_ok=0
saltados=0
fallidos=0
informe_lineas=()

actual=0
contador_raiz=1
contador_sub=1

for ruta_completa in "${archivos[@]}"; do
  ((actual++))
  
  ruta_limpia="${ruta_completa#./}"
  dir=$(dirname "$ruta_limpia")
  archivo=$(basename "$ruta_limpia")

  if grep -Fxq "$ruta_limpia" "$registro"; then
    echo "[$actual/$total] Saltando '$ruta_limpia' (ya procesado)."
    ((saltados++))
    continue
  fi

  if [[ "$a_mp4" == "s" ]]; then
    ext="mp4"
  else
    ext="${archivo##*.}"
  fi

  if [[ "$dir" == "." ]]; then
    if [[ "$mantener_raiz" == "s" ]]; then
      nuevo_archivo="${archivo%.*}.${ext}"
    else
      nuevo_archivo="${nombre_raiz}_${contador_raiz}.${ext}"
      while [[ -e "$nuevo_archivo" && "$nuevo_archivo" != "$ruta_limpia" ]]; do
        ((contador_raiz++))
        nuevo_archivo="${nombre_raiz}_${contador_raiz}.${ext}"
      done
      ((contador_raiz++))
    fi
    nueva_ruta="$nuevo_archivo"
  else
    if [[ "$mantener_sub" == "s" ]]; then
      nuevo_archivo="${archivo%.*}.${ext}"
      nueva_ruta="${dir}/${nuevo_archivo}"
    elif [[ "$modo_sub" == "2" ]]; then
      nuevo_archivo="${nombre_sub}_${contador_sub}.${ext}"
      nueva_ruta="${dir}/${nuevo_archivo}"
      while [[ -e "$nueva_ruta" && "$nueva_ruta" != "$ruta_limpia" ]]; do
        ((contador_sub++))
        nuevo_archivo="${nombre_sub}_${contador_sub}.${ext}"
        nueva_ruta="${dir}/${nuevo_archivo}"
      done
      ((contador_sub++))
    else
      nombre_carpeta=$(basename "$dir")
      nombre_carpeta="${nombre_carpeta// /_}"
      c=1
      nuevo_archivo="${nombre_carpeta}_${c}.${ext}"
      nueva_ruta="${dir}/${nuevo_archivo}"
      while [[ -e "$nueva_ruta" && "$nueva_ruta" != "$ruta_limpia" ]]; do
        ((c++))
        nuevo_archivo="${nombre_carpeta}_${c}.${ext}"
        nueva_ruta="${dir}/${nuevo_archivo}"
      done
    fi
  fi

  temp_ruta="${dir}/temp_${nuevo_archivo}"
  peso_orig=$(stat -c%s "$ruta_limpia")

  echo -e "${turquesa} ----------------------------------- ${borra_colores}"
  echo "[$actual/$total] Procesando: $ruta_limpia -> $nueva_ruta"

  sudo ffmpeg -nostdin -loglevel error -stats $hw_args -i "$ruta_limpia" -vf "$filtro_vf" $codec_video $codec_audio "$temp_ruta"
  estado_ffmpeg=$?

  # Comprobar si FFmpeg acabó bien O si el archivo generado es válido
  if [[ $estado_ffmpeg -eq 0 ]] || { [[ -s "$temp_ruta" ]] && ffprobe -v error "$temp_ruta" >/dev/null 2>&1; }; then
    peso_nuevo=$(stat -c%s "$temp_ruta")
    bytes_antes_total=$((bytes_antes_total + peso_orig))
    bytes_despues_total=$((bytes_despues_total + peso_nuevo))
    ((procesados_ok++))

    # Guardar datos para el informe detallado
    mb_orig=$(awk "BEGIN {printf \"%.1f\", $peso_orig/1048576}")
    mb_nuevo=$(awk "BEGIN {printf \"%.1f\", $peso_nuevo/1048576}")
    if [[ $peso_orig -gt 0 ]]; then
      dif_porc=$(awk "BEGIN {printf \"%.0f\", (($peso_orig - $peso_nuevo) * 100) / $peso_orig}")
    else
      dif_porc=0
    fi
    informe_lineas+=("$(printf "%-35s | %8s MB -> %8s MB (%+d%%)" "${nueva_ruta:0:35}" "$mb_orig" "$mb_nuevo" "$(( -dif_porc ))")")

    if [[ "$conservar_orig" == "s" ]]; then
      mkdir -p "originales/${dir}"
      mv -f "$ruta_limpia" "originales/${ruta_limpia}"
    else
      [[ "$ruta_limpia" != "$nueva_ruta" ]] && rm -f "$ruta_limpia"
    fi

    sudo mv -f "$temp_ruta" "$nueva_ruta"
    sudo chown $USER:$USER "$nueva_ruta"
    
    echo "$nueva_ruta" >> "$registro"
  else
    echo "Error al procesar $ruta_limpia. Se mantiene el original."
    sudo rm -f "$temp_ruta"
    ((fallidos++))
    informe_lineas+=("$(printf "%-35s | FALLÓ AL PROCESAR" "${ruta_limpia:0:35}")")
  fi
done

# --- RESUMEN FINAL ---
mb_antes_tot=$(awk "BEGIN {printf \"%.2f\", $bytes_antes_total/1048576}")
mb_despues_tot=$(awk "BEGIN {printf \"%.2f\", $bytes_despues_total/1048576}")
bytes_ahorrados=$((bytes_antes_total - bytes_despues_total))
#mb_ahorrados=$(awk "BEGIN {printf "%.2f", $bytes_ahorrados/1048576}")
mb_ahorrados=$(awk "BEGIN {printf \"%.2f\", $bytes_ahorrados/1048576}")

if [[ $bytes_antes_total -gt 0 ]]; then
#porc_ahorro=$(awk "BEGIN {printf "%.1f", ($bytes_ahorrados * 100) / $bytes_antes_total}")
porc_ahorro=$(awk "BEGIN {printf \"%.1f\", ($bytes_ahorrados * 100) / $bytes_antes_total}")

else
porc_ahorro="0.0"
fi
echo ""
echo -e "${verde}  ¡ PROCESO TERMINADO !${borra_colores}"
echo ""
echo -e "${turquesa}  Vídeos comprimidos :${borra_colores} $procesados_ok (Saltados: $saltados | Errores: $fallidos)"
echo -e "${turquesa}  Peso antes         :${borra_colores} ${mb_antes_tot} MB"
echo -e "${turquesa}  Peso después       :${borra_colores} ${mb_despues_tot} MB"
if [[ $bytes_ahorrados -ge 0 ]]; then
echo -e "${turquesa}  Ahorro real        :${borra_colores} ${mb_ahorrados} MB (-${porc_ahorro}%)"
else
echo -e "${turquesa}  Diferencia         :${borra_colores} +${mb_ahorrados#-} MB (aumentó un ${porc_ahorro#-}%)"
fi
echo "=================================================="
if [[ ${#informe_lineas[@]} -gt 0 ]]; then
echo ""
ver_informe=$(preguntar_sn "¿Quieres ver un informe detallado vídeo por vídeo? [s/N]: " "n")
if [[ "$ver_informe" == "s" ]]; then
clear
echo ""
echo -e "${turquesa} - Informe Detallado -${borra_colores}"
echo ""
echo "-------------------------------------------------------------------------"
printf "%-35s | %11s -> %11s (%s)\n" "ARCHIVO" "ANTES" "DESPUÉS" "CAMBIO"
echo "-------------------------------------------------------------------------"
for linea in "${informe_lineas[@]}"; do
echo "$linea"
done
echo "-------------------------------------------------------------------------"
fi
fi
echo -e "${amarillo}"
read -p " Pulsa una tecla para continuar" pause
echo -e "${borra_colores}"
