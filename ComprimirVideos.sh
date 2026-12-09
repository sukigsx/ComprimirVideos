#!/bin/bash

#!/usr/bin/env bash

#VARIABLES PRINCIPALES
# con export son las variables necesarias para exportar al los siguientes script
#variables para el menu_info

export NombreScript="ComprimirVideos"
export DescripcionDelScript="Script para comprimir videos de varios formatos"
export Correo="scripts@mbbsistemas.es"
export Web="https://repositorio.mbbsistemas.es"
export version="1.0"
conexion="Sin comprobar"
software="Sin comprobar"
actualizado="Sin comprobar"
paqueteria="No detectada"

# VARIABLE QUE RECOJEN LAS RUTAS
ruta_ejecucion=$(dirname "$(readlink -f "$0")") #es la ruta de ejecucion del script sin la / al final
ruta_escritorio=$(xdg-user-dir DESKTOP) #es la ruta de tu escritorio sin la / al final

# VARIABLES PARA LA ACTUALIZAION CON GITHUB
NombreScriptActualizar="ComprimirVideos.sh" #contiene el nombre del script para poder actualizar desde github
DireccionGithub="https://github.com/sukigsx/ComprimirVideos.git" #contiene la direccion de github para actualizar el script
nombre_carpeta_repositorio="ComprimiVideos" #poner el nombre de la carpeta cuando se clona el repo para poder eliminarla

# VARIABLES DE SOFTWARE NECESARIO
# Asociamos comandos con los paquetes correspondientes.
# Formato si cambian: [comando]="paquete_debian / paquete_redhat / paquete_arch"
# Formato si son iguales: [comando]="paquete_unico"
declare -A requeridos
requeridos=(
    # Requeridos para poder actualizar
        [git]="git/git/git"
        [diff]="diffutils/diffutils/diffutils"
        [sudo]="sudo/sudo/sudo"
        [ping]="iputils-ping/iputils/iputils/"
        [xdg-user-dir]="xdg-user-dirs/xdg-user-dirs/xdg-user-dirs"

    # Requeridos para el script en si
    [ffmpeg]="ffmpeg/ffmpeg/ffmpeg"
    [ffprobe]="ffmpg/ffmpg/ffmpg"
    #[dos]="dos"
    #[uno]="uno"
    #[2]="2"
    #[3]="3"
)
###########################
## FUNCIONES PRINCIPALES ##
###########################
#colores
rojo="\e[0;31m\033[1m" #rojo
verde="\e[;32m\033[1m"
azul="\e[0;34m\033[1m"
amarillo="\e[0;33m\033[1m"
rosa="\e[0;35m\033[1m"
turquesa="\e[0;36m\033[1m"
borra_colores="\033[0m\e[0m" #borra colores

#toma el control al pulsar control + c
trap ctrl_c INT
function ctrl_c()
{
clear
echo ""
echo -e "${azul} GRACIAS POR UTILIZAR MI SCRIPT${borra_colores}"
echo ""
sleep 1
exit
}

menu_info(){
# muestra el menu de sukigsx
echo ""
echo -e "${rosa}            _    _                  ${azul}   Nombre del script${borra_colores} $NombreScript"
echo -e "${rosa}  ___ _   _| | _(_) __ _ _____  __  ${azul}   Descripcion${borra_colores} $DescripcionDelScript"
echo -e "${rosa} / __| | | | |/ / |/ _\ / __\ \/ /  ${azul}   Version            =${borra_colores} $version"
echo -e "${rosa} \__ \ |_| |   <| | (_| \__ \>  <   ${azul}   Conexion Internet  =${borra_colores} $conexion"
echo -e "${rosa} |___/\__,_|_|\_\_|\__, |___/_/\_\  ${azul}   Software necesario =${borra_colores} $software"
echo -e "${rosa}                  |___/             ${azul}   Actualizado        =${borra_colores} $actualizado"
echo -e "${rosa}                                    ${azul}   Sistema paqueteria =${borra_colores} $paqueteria"
echo -e ""
echo -e "${azul} Contacto:${borra_colores} ( Correo${rosa} $Correo${borra_colores} ) ( Web${rosa} $Web${borra_colores} )${borra_colores}"
echo ""
}

#comprobar si hay actualizaciones y que lo marque en el menu_info y tambien pregunta si quieres actualizar
comprobar_actualizaciones(){

    git clone $DireccionGithub /tmp/comprobar >/dev/null 2>&1
    diff $ruta_ejecucion/$NombreScriptActualizar /tmp/comprobar/$NombreScriptActualizar >/dev/null 2>&1

    if [ $? = 0 ]
    then
        #esta actualizado, solo lo comprueba
        actualizado="SI"
        chmod -R +w /tmp/comprobar
        rm -R /tmp/comprobar
    else
        #hay que actualizar, comprueba y actualiza
        echo ""
        echo -e "${amarillo} Existe una actualizacion del script${borra_colores}"
        read -p " Quieres actualizar ? (S/n): " sino
        if [[ $sino == [sS] ]]; then
            actualizar_script
        else
            actualizado="NO"
        fi
        chmod -R +w /tmp/comprobar
        rm -R /tmp/comprobar
    fi
}

#funcion para actualizar el script
actualizar_script(){
    git clone $DireccionGithub /tmp/comprobar >/dev/null 2>&1

    cp -r /tmp/comprobar/* $ruta_ejecucion
    chmod -R +w /tmp/comprobar
    rm -R /tmp/comprobar
    echo ""
    echo -e "${amarillo} Sera necesario ejecutarlo de nuevo.${borra_colores}"

    printf " Actualizando... "
    for i in {1..20}; do
        printf "#"
        sleep 0.1
    done
    printf " [ \e[32mOK\e[0m ]\n"

    echo ""
    sleep 1
    exit
}

# Funcion para comprobar el software necesario
software_necesario(){
    # Detectamos la paqueteria y establecemos el idx_distro antes de evaluar la matriz
    paqueteria

    echo ""
    echo -e "${azul} Comprobando el software necesario.${borra_colores}"
    echo ""

    # Array para acumular los paquetes que fallen
    local faltantes=()

    for comando in "${!requeridos[@]}"; do
        # Evaluamos si el valor de la matriz contiene variantes por barra '/'
        if [[ "${requeridos[$comando]}" == *"/"* ]]; then
            paquete_real=$(echo "${requeridos[$comando]}" | cut -d'/' -f$idx_distro)
        else
            paquete_real="${requeridos[$comando]}"
        fi

        command -v "$comando" &>/dev/null
        sino=$?
        contador=1
        fallo_actual=0

        while [ $sino -ne 0 ]; do
            if [ $contador -ge 4 ] || [ "$conexion" = "no" ]; then
                # En lugar de abortar aquí, guardamos el paquete y salimos del while
                faltantes+=("$paquete_real")
                fallo_actual=1
                break
            else
                echo -e "${amarillo} Se necesita instalar ${borra_colores}$comando${amarillo} para la ejecucion del script${borra_colores}"
                echo " Instalando $paquete_real. Intento $contador/3." #; sleep 2

                # Ejecución de la instalación silenciosa
                $instalar "$paquete_real" &>/dev/null

                ((contador++))
                command -v "$comando" &>/dev/null
                sino=$?
            fi
        done

        # Mostramos el estado individual de cada paquete al terminar su comprobación
        if [ $fallo_actual -eq 0 ]; then
            echo -e " [${verde}ok${borra_colores}] $comando ($paquete_real)."
        else
            echo -e " [${rojo}FALLO${borra_colores}] $comando ($paquete_real)."
        fi
    done

    # Al finalizar TODO el bucle, comprobamos si el array 'faltantes' tiene elementos
    if [ ${#faltantes[@]} -gt 0 ]; then
        clear
        menu_info
        echo -e " ${amarillo}NO se puede ejecutar el script sin los paquetes necesarios: ${rojo}${faltantes[*]}${amarillo}.${borra_colores}"
        echo -e " ${amarillo}NO se han podido instalar: ${rojo}${faltantes[*]}${amarillo}.${borra_colores}"
        echo -e " ${amarillo}Inténtelo usted manualmente con:${borra_colores}"
        echo -e "   $instalar ${faltantes[*]}"
        echo ""
        echo -e "${azul} Listado de los paquetes necesarios para poder ejecutar el script:${borra_colores}"

        for cmd_lista in "${!requeridos[@]}"; do
            if [[ "${requeridos[$cmd_lista]}" == *"/"* ]]; then
                echo -e "     $(echo "${requeridos[$cmd_lista]}" | cut -d'/' -f$idx_distro)"
            else
                echo -e "     ${requeridos[$cmd_lista]}"
            fi
        done

        echo ""
        echo -e " ${rojo}No se puede ejecutar el script sin todo el software necesario.${borra_colores}\n Pulsa una tecla para continuar"; read pause
        ctrl_c
    fi

    echo ""
    echo -e "${azul} Todo el software ${verde}OK${borra_colores}"
    software="SI"
}



































# Funcion para comprobar el software necesario
software_necesario_original(){
    # Detectamos la paqueteria y establecemos el idx_distro antes de evaluar la matriz
    paqueteria

    echo ""
    echo -e "${azul} Comprobando el software necesario.${borra_colores}"
    echo ""

    for comando in "${!requeridos[@]}"; do
        # Evaluamos si el valor de la matriz contiene variantes por barra '/'
        if [[ "${requeridos[$comando]}" == *"/"* ]]; then
            paquete_real=$(echo "${requeridos[$comando]}" | cut -d'/' -f$idx_distro)
        else
            paquete_real="${requeridos[$comando]}"
        fi

        command -v "$comando" &>/dev/null
        sino=$?
        contador=1
        while [ $sino -ne 0 ]; do
            if [ $contador -ge 4 ] || [ "$conexion" = "no" ]; then
                clear
                menu_info
                echo -e " ${amarillo}NO se puede ejecutar el script sin los paquetes necesarios ${rojo}$paquete_real${amarillo}.${borra_colores}"
                echo -e " ${amarillo}NO se ha podido instalar ${rojo}$paquete_real${amarillo}.${borra_colores}"
                echo -e " ${amarillo}Inténtelo usted con: (${borra_colores}$instalar $paquete_real${amarillo})${borra_colores}"
                echo ""
                echo -e "${azul} Listado de los paquetes necesarios para poder ejecutar el script:${borra_colores}"

                # Listar los nombres traducidos de los paquetes para comodidad del usuario
                for cmd_lista in "${!requeridos[@]}"; do
                    if [[ "${requeridos[$cmd_lista]}" == *"/"* ]]; then
                        echo -e "     $(echo "${requeridos[$cmd_lista]}" | cut -d'/' -f$idx_distro)"
                    else
                        echo -e "     ${requeridos[$cmd_lista]}"
                    fi
                done

                echo ""
                echo -e " ${rojo}No se puede ejecutar el script sin todo el software necesario.${borra_colores}\n Pulsa una tecla para continuar"; read pause

            else
                echo -e "${amarillo} Se necesita instalar ${borra_colores}$comando${amarillo} para la ejecucion del script${borra_colores}"
                echo " Instalando $paquete_real. Intento $contador/3."; sleep 2

                # Ejecución de la instalación silenciosa
                $instalar "$paquete_real" &>/dev/null

                let "contador=contador+1"
                command -v "$comando" &>/dev/null
                sino=$?
            fi
        done
        echo -e " [${verde}ok${borra_colores}] $comando ($paquete_real)."
    done

    echo ""
    echo -e "${azul} Todo el software ${verde}OK${borra_colores}"
    software="SI"
}

# Funcion de detectar sistema de paquetado para instalar
paqueteria(){
    echo ""
    echo -e "${azul} Detectando sistema de paquetería...${borra_colores}"
    echo ""

    if command -v apt >/dev/null 2>&1; then
        echo -e "${verde} Sistema de paquetería detectado: APT (Debian, Ubuntu, Mint, etc.)${borra_colores}"
        instalar="sudo apt install -y"
        paqueteria="apt"
        idx_distro=1

    elif command -v dnf >/dev/null 2>&1; then
        echo -e "${verde} Sistema de paquetería detectado: DNF (Fedora, RHEL, Rocky, AlmaLinux)${borra_colores}"
        instalar="sudo dnf install -y"
        paqueteria="dnf"
        idx_distro=2

    elif command -v pacman >/dev/null 2>&1; then
        echo -e "${verde} Sistema de paquetería detectado: PACMAN (Arch Linux, Manjaro)${borra_colores}"
        instalar="sudo pacman -S --noconfirm"
        paqueteria="pacman"
        idx_distro=3

    else
        echo -e "${rojo} Sistema de paquetería no soportado automáticamente.${borra_colores}"
        paqueteria="No detectada"
        exit 1
    fi
}


#comprobar si se ejecuta en una terminal bash
terminal_bash() {

    shell_actual="$(ps -p $$ -o comm=)"

    if [ "$shell_actual" != "bash" ]; then
        echo -e "${amarillo} Este script ${rojo}NO${amarillo} se está ejecutando en Bash.${borra_colores}"
        echo -e "   Shell detectado: ${rojo}$shell_actual${borra_colores}"
        echo -e "   Puede ocasionar problemas ya que solo está pensado para bash."
        echo -e "   ${rojo}No${borra_colores} se procede con la instalación ni la ejecución."
        echo ""
        echo -e "${azul} GRACIAS POR UTILIZAR MI SCRIPT${borra_colores}"
        echo ""
        exit 1
    fi
}

conexion(){
#funcion de comprobar conexion a internet
#para que funciones necesita:
#   conexion ainternet
#   la paleta de colores
#   software: ping

if ping -c1 -W1 8.8.8.8 &>/dev/null
then
    conexion="SI"
    echo ""
    echo -e " Conexion a internet = ${verde}SI${borra_colores}"
else
    conexion="NO"
    echo ""
    echo -e " Conexion a internet = ${rojo}NO${borra_colores}"
fi
}

#logica de inicio
clear
menu_info
conexion
if [ $conexion = "SI" ]; then
    comprobar_actualizaciones
    if [ $actualizado = "SI" ]; then
        terminal_bash
        software_necesario
        if [ "$software" = "SI" ]; then
            export software="SI"
            export conexion="SI"
            export actualizado="SI"
            #bash $ruta_ejecucion/ #PON LA RUTA
        else
            echo ""
        fi
    else
        terminal_bash
        software_necesario
        if [ $software = "SI" ]; then
            export software="SI"
            export conexion="SI"
            export actualizado="NOOOOO"
            #bash $ruta_ejecucion/ #PON LA RUTA
        else
            echo ""
        fi
    fi
else
    software_necesario
    if [ $software = "SI" ]; then
        export software="SI"
        export conexion="NO"
        export actualizado="No se ha podido comprobar la actualizacion del script"
        #bash $ruta_ejecucion/ #PON LA RUTA
    else
        echo ""
    fi
fi

sleep 2
clear
menu_info


# ESTE ES EL SCRIPT EN CUESTION
# --- PROTECCIÓN DE SEGURIDAD ---
if [[ "$(pwd)" == "/" || "$(pwd)" == "$HOME" ]]; then
  echo -e "${rojo} ERROR DE SEGURIDAD:${amarillo} No puedes ejecutar este script directamente en '/' ni en tu carpeta personal ($HOME)."
  echo -e "${turquesa} NOTA: Entra primero dentro de la carpeta donde estén tus vídeos (ej. cd ~/Vídeos/Vacaciones) y vuelve a lanzarlo.${borra_colores}"
  read -p " Pulsa una tecla para continuar" p; ctrl_c
fi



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
  echo -e "${rojo} No se encontraron vídeos en esta carpeta ni en sus subcarpetas.${borra_colores}"
  echo -e "${amarillo}"
  read -p " Pulsa una tecla para continuar" pause; echo -e "${borra_colores}"
  ctrl_c
fi

# Probar qué aceleración por hardware funciona REALMENTE en este equipo
modo_gpu="cpu"
vaapi_dev=""

if command -v nvidia-smi &> /dev/null && ffmpeg -hide_banner -loglevel error -f lavfi -i color=c=black:s=256x256:d=0.1 -c:v h264_nvenc -f null - 2>/dev/null; then
  modo_gpu="nvidia"
  hw_texto="Gráfica NVIDIA (NVENC)"
else
  for dev in /dev/dri/renderD*; do
    if [[ -e "$dev" ]] && ffmpeg -hide_banner -loglevel error -init_hw_device vaapi=va:"$dev" -filter_hw_device va -f lavfi -i color=c=black:s=256x256:d=0.1 -vf 'format=nv12,hwupload' -c:v h264_vaapi -f null - 2>/dev/null; then
      modo_gpu="vaapi"
      vaapi_dev="$dev"
      hw_texto="Gráfica Intel/AMD (VA-API en $vaapi_dev)"
      break
    fi
  done
fi

[[ "$modo_gpu" == "cpu" ]] && hw_texto="Procesador CPU (sin aceleración gráfica)"

clear
menu_info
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
menu_info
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

  ffmpeg -nostdin -loglevel error -stats $hw_args -i "$ruta_limpia" -vf "$filtro_vf" $codec_video $codec_audio "$temp_ruta"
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

    mv -f "$temp_ruta" "$nueva_ruta"
    chown $USER:$USER "$nueva_ruta"
    
    echo "$nueva_ruta" >> "$registro"
  else
    echo "Error al procesar $ruta_limpia. Se mantiene el original."
    rm -f "$temp_ruta"
    ((fallidos++))
    informe_lineas+=("$(printf "%-35s | FALLÓ AL PROCESAR" "${ruta_limpia:0:35}")")
  fi
done

# --- RESUMEN FINAL ---
mb_antes_tot=$(awk "BEGIN {printf \"%.2f\", $bytes_antes_total/1048576}")
mb_despues_tot=$(awk "BEGIN {printf \"%.2f\", $bytes_despues_total/1048576}")
bytes_ahorrados=$((bytes_antes_total - bytes_despues_total))
mb_ahorrados=$(awk "BEGIN {printf \"%.2f\", $bytes_ahorrados/1048576}")

if [[ $bytes_antes_total -gt 0 ]]; then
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
echo "-----------------------------------------------------------------------------"
printf "%-35s | %11s -> %11s (%s)\n" "ARCHIVO" "ANTES" "DESPUÉS" "CAMBIO"
echo "-----------------------------------------------------------------------------"
for linea in "${informe_lineas[@]}"; do
echo "$linea"
done
echo "-----------------------------------------------------------------------------"
fi
fi
echo -e "${amarillo}"
read -p " Pulsa una tecla para continuar" pause
echo -e "${borra_colores}"
