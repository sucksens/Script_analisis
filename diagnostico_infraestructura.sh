#!/bin/bash

# Script de Diagnóstico Técnico de Infraestructura Legacy (Ubuntu Server 12.04.1)
# Autor: José Ernesto Ruiz Valdivia
# Fecha: $(date +%Y-%m-%d)

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Variables globales
HOSTNAME=$(hostname)
FECHA=$(date +%Y-%m-%d_%H-%M-%S)
DIR_TEMP="/tmp/diagnostico_${HOSTNAME}_${FECHA}"
REPORT_FILE="reporte_diagnostico_${HOSTNAME}_${FECHA}.csv"
LOG_FILE="${DIR_TEMP}/diagnostico.log"

# Archivos de referencia
CVE_DB="$(dirname "$0")/cve_database.txt"
RECOMENDACIONES_DB="$(dirname "$0")/recomendaciones.txt"

# Verificar permisos root
if [ "$EUID" -ne 0 ]; then 
  echo -e "${RED}Error: Este script debe ejecutarse como root${NC}"
  exit 1
fi

# Crear directorio temporal
mkdir -p "$DIR_TEMP"

echo -e "${GREEN}======================================${NC}"
echo -e "${GREEN}DIAGNÓSTICO DE INFRAESTRUCTURA${NC}"
echo -e "${GREEN}======================================${NC}"
echo "Host: $HOSTNAME"
echo "Fecha: $(date)"
echo "--------------------------------------"

# Función para log
log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE"
}

# Función para escribir en CSV
write_csv() {
  local seccion=$1
  local metrica=$2
  local valor=$3
  local riesgo=$4
  local recomendacion=$5
  echo "\"$seccion\",\"$metrica\",\"$valor\",\"$riesgo\",\"$recomendacion\"" >> "$REPORT_FILE"
}

# Crear encabezado CSV
echo '"Sección","Métrica","Valor","Riesgo/Estado","Recomendación"' > "$REPORT_FILE"

# ========================================
# 1. HARDWARE Y SISTEMA OPERATIVO
# ========================================
echo -e "\n${YELLOW}[1/4] Analizando Hardware y Sistema Operativo...${NC}"
log "Iniciando análisis de hardware y SO"

# Hostname
write_csv "Hardware y SO" "Hostname" "$HOSTNAME" "Info" "Identificación del servidor"

# Versión Ubuntu
UBUNTU_VERSION=$(lsb_release -d 2>/dev/null || echo "Ubuntu 12.04.1 (Legacy)")
write_csv "Hardware y SO" "Versión Ubuntu" "$UBUNTU_VERSION" "ALTO" "Ubuntu 12.04.1 es EOL - Migración urgente"

# Kernel version
KERNEL_VERSION=$(uname -r)
write_csv "Hardware y SO" "Versión Kernel" "$KERNEL_VERSION" "ALTO" "Kernel antiguo - Migrar a versión soportada"

# Arquitectura
ARCH=$(uname -m)
write_csv "Hardware y SO" "Arquitectura" "$ARCH" "Info" "Arquitectura del sistema"

# CPUs
CPU_MODEL=$(grep -m1 "model name" /proc/cpuinfo | cut -d: -f2 | sed 's/^ *//')
CPU_CORES=$(nproc)
write_csv "Hardware y SO" "CPU Modelo" "$CPU_MODEL" "Info" "Modelo de procesador"
write_csv "Hardware y SO" "CPU Núcleos" "$CPU_CORES" "Info" "Número de núcleos disponibles"

# Memoria RAM
RAM_TOTAL=$(free -h | awk '/Mem:/ {print $2}')
RAM_AVAILABLE=$(free -h | awk '/Mem:/ {print $7}')
write_csv "Hardware y SO" "RAM Total" "$RAM_TOTAL" "Info" "Memoria total instalada"
write_csv "Hardware y SO" "RAM Disponible" "$RAM_AVAILABLE" "Info" "Memoria disponible actualmente"

# Discos
DISCOS=$(df -h | grep -E "^/dev/" | awk '{print $1 " " $2 " " $5}')
while read -r linea; do
  DISCO=$(echo $linea | awk '{print $1}')
  TAMANO=$(echo $linea | awk '{print $2}')
  USO=$(echo $linea | awk '{print $3}')
  RIESGO="Bajo"
  if [ "${USO%\%}" -gt 80 ]; then
    RIESGO="ALTO"
  elif [ "${USO%\%}" -gt 60 ]; then
    RIESGO="Medio"
  fi
  write_csv "Hardware y SO" "Disco $DISCO" "$TAMANO ($USO usado)" "$RIESGO" "Monitorear uso de disco"
done <<< "$DISCOS"

# Uptime
UPTIME=$(uptime -p 2>/dev/null || uptime)
write_csv "Hardware y SO" "Uptime" "$UPTIME" "Info" "Tiempo de actividad del servidor"

log "Completado análisis de hardware y SO"

# ========================================
# 2. CAPACIDAD Y RENDIMIENTO
# ========================================
echo -e "${YELLOW}[2/4] Analizando Capacidad y Rendimiento...${NC}"
log "Iniciando análisis de capacidad y rendimiento"

# Load Average
LOAD=$(uptime | awk -F'load average:' '{print $2}' | sed 's/^ *//')
write_csv "Rendimiento" "Load Average" "$LOAD" "Info" "Carga promedio del sistema"

# Uso CPU
CPU_USAGE=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
if (( $(echo "$CPU_USAGE > 80" | bc -l) )); then
  RIESGO_CPU="ALTO"
  REC_CPU="Investigar procesos que consumen CPU"
elif (( $(echo "$CPU_USAGE > 60" | bc -l) )); then
  RIESGO_CPU="Medio"
  REC_CPU="Monitorear uso de CPU"
else
  RIESGO_CPU="Bajo"
  REC_CPU="CPU en uso normal"
fi
write_csv "Rendimiento" "Uso CPU" "${CPU_USAGE}%" "$RIESGO_CPU" "$REC_CPU"

# Uso RAM
RAM_USAGE_PERCENT=$(free | awk '/Mem:/ {printf "%.1f", ($3/$2)*100}')
if (( $(echo "$RAM_USAGE_PERCENT > 80" | bc -l) )); then
  RIESGO_RAM="ALTO"
  REC_RAM="Considerar agregar más memoria RAM"
elif (( $(echo "$RAM_USAGE_PERCENT > 60" | bc -l) )); then
  RIESGO_RAM="Medio"
  REC_RAM="Monitorear uso de memoria"
else
  RIESGO_RAM="Bajo"
  REC_RAM="Uso de memoria normal"
fi
write_csv "Rendimiento" "Uso RAM" "${RAM_USAGE_PERCENT}%" "$RIESGO_RAM" "$REC_RAM"

# Top 5 procesos por CPU
write_csv "Rendimiento" "Top 5 procesos CPU" "$(ps aux --sort=-%cpu | head -6 | awk '{print $11, $3"%"}' | tail -5 | tr '\n' '; ')" "Info" "Procesos que más consumen CPU"

# Top 5 procesos por memoria
write_csv "Rendimiento" "Top 5 procesos RAM" "$(ps aux --sort=-%mem | head -6 | awk '{print $11, $4"%"}' | tail -5 | tr '\n' '; ')" "Info" "Procesos que más consumen memoria"

log "Completado análisis de capacidad y rendimiento"

# ========================================
# 3. ESCANEO DE PUERTOS Y SERVICIOS
# ========================================
echo -e "${YELLOW}[3/4] Analizando Puertos y Servicios...${NC}"
log "Iniciando escaneo de puertos y servicios"

# Detectar si usamos netstat o ss
if command -v ss &> /dev/null; then
  NETSTAT_CMD="ss -tulpn"
elif command -v netstat &> /dev/null; then
  NETSTAT_CMD="netstat -tulpn"
else
  NETSTAT_CMD=""
  write_csv "Puertos" "Escaneo" "No disponible (falta netstat/ss)" "ALTO" "Instalar net-tools o iproute2"
fi

if [ -n "$NETSTAT_CMD" ]; then
  # Obtener puertos abiertos
  OPEN_PORTS=$(eval "$NETSTAT_CMD" | grep LISTEN | awk '{print $4, $7}' | sort -u)
  
  # Puertos potencialmente inseguros
  INSECURE_PORTS=("21" "23" "3306" "5432" "6379" "27017")
  
  while IFS= read -r linea; do
    if [ -n "$linea" ]; then
      PUERTO=$(echo "$linea" | awk -F':' '{print $NF}' | awk '{print $1}')
      IP=$(echo "$linea" | awk -F':' '{print $4}' | awk '{print $1}')
      SERVICIO=$(echo "$linea" | awk '{for(i=5;i<=NF;i++) printf $i" "; print ""}' | sed 's/pid\///')
      
      # Evaluar riesgo del puerto
      RIESGO_PUERTO="Bajo"
      REC_PUERTO="Puerto estándar"
      
      for puerto_inseguro in "${INSECURE_PORTS[@]}"; do
        if [ "$PUERTO" == "$puerto_inseguro" ]; then
          RIESGO_PUERTO="ALTO"
          REC_PUERTO="Limitar acceso al puerto $PUERTO - Usar firewall"
          break
        fi
      done
      
      write_csv "Puertos" "Puerto $PUERTO" "$IP - $SERVICIO" "$RIESGO_PUERTO" "$REC_PUERTO"
    fi
  done <<< "$OPEN_PORTS"
  
  # Conteo de puertos abiertos
  TOTAL_PORTS=$(eval "$NETSTAT_CMD" | grep LISTEN | wc -l)
  write_csv "Puertos" "Total puertos abiertos" "$TOTAL_PORTS" "Info" "Cantidad de servicios expuestos"
fi

log "Completado escaneo de puertos y servicios"

# ========================================
# 4. VULNERABILIDADES DE SEGURIDAD
# ========================================
echo -e "${YELLOW}[4/4] Analizando Vulnerabilidades de Seguridad...${NC}"
log "Iniciando análisis de vulnerabilidades"

# Verificar actualizaciones disponibles
UPDATES=$(apt-get upgrade -s 2>/dev/null | grep -c "Inst" || echo "0")
SECURITY_UPDATES=$(apt-get upgrade -s 2>/dev/null | grep -i security | wc -l || echo "0")
write_csv "Seguridad" "Actualizaciones pendientes" "$UPDATES" "Info" "Paquetes con actualizaciones disponibles"
write_csv "Seguridad" "Actualizaciones de seguridad" "$SECURITY_UPDATES" "ALTO" "Aplicar actualizaciones de seguridad críticas"

# Estado del firewall
if command -v iptables &> /dev/null; then
  IPTABLES_RULES=$(iptables -L -n 2>/dev/null | grep -c "ACCEPT" || echo "0")
  if [ "$IPTABLES_RULES" -eq 0 ]; then
    write_csv "Seguridad" "Firewall" "Sin reglas configuradas" "ALTO" "Configurar iptables o UFW inmediatamente"
  else
    write_csv "Seguridad" "Firewall" "Configurado ($IPTABLES_RULES reglas)" "Bajo" "Firewall activo"
  fi
else
  write_csv "Seguridad" "Firewall" "No disponible" "ALTO" "Instalar y configurar firewall"
fi

# Verificar servicios críticos
CRITICAL_SERVICES=("openssh-server" "openssl" "apache2" "nginx")
for servicio in "${CRITICAL_SERVICES[@]}"; do
  if dpkg -l | grep -q "$servicio"; then
    VERSION=$(dpkg -l | grep "$servicio" | awk '{print $3}')
    RIESGO="Medio"
    REC="Revisar versión"
    write_csv "Seguridad" "$servicio" "Versión: $VERSION" "$RIESGO" "$REC"
  fi
done

# Verificar configuración SSH
if [ -f /etc/ssh/sshd_config ]; then
  SSH_ROOT=$(grep "^PermitRootLogin" /etc/ssh/sshd_config || echo "Not set")
  SSH_PASS_AUTH=$(grep "^PasswordAuthentication" /etc/ssh/sshd_config || echo "Not set")
  
  write_csv "Seguridad" "SSH Root Login" "$SSH_ROOT" "ALTO" "Desactivar root login - Use llaves SSH"
  write_csv "Seguridad" "SSH Password Auth" "$SSH_PASS_AUTH" "ALTO" "Deshabilitar autenticación por contraseña - Use llaves SSH"
fi

# Buscar CVEs conocidos en la base de datos
if [ -f "$CVE_DB" ]; then
  log "Buscando CVEs en base de datos"
  while IFS=| read -r cve paquete riesgo recomendacion; do
    if dpkg -l | grep -q "$paquete"; then
      write_csv "Vulnerabilidades CVE" "$cve" "Paquete afectado: $paquete" "$riesgo" "$recomendacion"
    fi
  done < "$CVE_DB"
else
  log "Base de datos CVE no encontrada"
  write_csv "Vulnerabilidades CVE" "Base de datos" "Archivo $CVE_DB no encontrado" "Info" "Crear base de datos de CVEs para Ubuntu 12.04"
fi

# Verificar usuarios con shell
USERS_SHELL=$(grep -E ':(bash|sh|zsh|csh)$' /etc/passwd | wc -l)
write_csv "Seguridad" "Usuarios con shell" "$USERS_SHELL" "Info" "Usuarios con acceso shell"

# Verificar permisos suid
SUID_FILES=$(find / -maxdepth -perm -4000 -type f 2>/dev/null | wc -l)
write_csv "Seguridad" "Archivos SUID" "$SUID_FILES" "Info" "Archivos con bit SUID activo"

log "Completado análisis de vulnerabilidades"

# ========================================
# RESUMEN FINAL
# ========================================
echo -e "\n${GREEN}======================================${NC}"
echo -e "${GREEN}RESUMEN DEL DIAGNÓSTICO${NC}"
echo -e "${GREEN}======================================${NC}"
echo "Reporte generado: $REPORT_FILE"
echo "Log detallado: $LOG_FILE"

# Conteo de riesgos
ALTO=$(grep -c "ALTO" "$REPORT_FILE" || echo "0")
MEDIO=$(grep -c "MEDIO" "$REPORT_FILE" || echo "0")
BAJO=$(grep -c "Bajo" "$REPORT_FILE" || echo "0")

echo -e "\n${RED}Riesgos ALTO: $ALTO${NC}"
echo -e "${YELLOW}Riesgos MEDIO: $MEDIO${NC}"
echo -e "${GREEN}Riesgos BAJO: $BAJO${NC}"

echo -e "\n${GREEN}======================================${NC}"
echo -e "${GREEN}DIAGNÓSTICO COMPLETADO${NC}"
echo -e "${GREEN}======================================${NC}"

log "Diagnóstico completado exitosamente"

exit 0
