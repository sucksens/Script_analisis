# Script de Diagnóstico Técnico de Infraestructura Legacy

Este script realiza un diagnóstico completo de servidores Ubuntu 12.04.1 (legacy) generando un reporte de vulnerabilidades, capacidad de servidores y plan de mitigación de riesgos.

## Requisitos

- Ubuntu Server 12.04.1 (o versiones similares)
- Permisos de root (ejecutar con sudo)
- Paquetes requeridos:
  - net-tools o iproute2
  - bc (para cálculos numéricos)

## Instalación

```bash
# Descargar el script
wget https://tu-repo/diagnostico_infraestructura.sh

# Dar permisos de ejecución
chmod +x diagnostico_infraestructura.sh

# Ejecutar el script
sudo ./diagnostico_infraestructura.sh
```

## Funcionalidades

### 1. Hardware y Sistema Operativo
- Hostname
- Versión de Ubuntu y kernel
- Arquitectura del sistema
- Información de CPU (modelo, núcleos)
- Memoria RAM (total, disponible)
- Discos y particiones (tamaño, uso)
- Uptime del servidor

### 2. Capacidad y Rendimiento
- Load average
- Uso de CPU (%)
- Uso de RAM (%)
- Top 5 procesos por CPU
- Top 5 procesos por memoria

### 3. Escaneo de Puertos y Servicios
- Lista completa de puertos abiertos
- Servicios escuchando en cada puerto
- Procesos asociados
- Identificación de servicios potencialmente inseguros
- Total de puertos abiertos

### 4. Vulnerabilidades de Seguridad
- Actualizaciones pendientes
- Actualizaciones de seguridad críticas
- Estado del firewall
- Servicios críticos (OpenSSH, OpenSSL, Apache, Nginx)
- Configuración SSH (root login, password auth)
- Búsqueda de CVEs conocidos
- Usuarios con shell activo
- Archivos con permiso SUID

## Archivos Generados

- **reporte_diagnostico_<hostname>_<fecha>.csv** - Reporte principal en formato CSV
  - Puede importarse directamente a Excel
  - Contiene: Sección, Métrica, Valor, Riesgo/Estado, Recomendación

- **diagnostico.log** - Log detallado del proceso en /tmp/

## Archivos de Referencia

- **cve_database.txt** - Base de datos de CVEs conocidos para Ubuntu 12.04
- **recomendaciones.txt** - Guía de mitigación de riesgos

## Formato del Reporte CSV

```csv
Sección,Métrica,Valor,Riesgo/Estado,Recomendación
Hardware y SO,Hostname,servidor01,Info,Identificación del servidor
Hardware y SO,Versión Ubuntu,"Ubuntu 12.04.1 (Legacy)",ALTO,Ubuntu 12.04.1 es EOL - Migración urgente
```

## Niveles de Riesgo

- **ALTO** - Requiere atención inmediata
- **Medio** - Debe abordarse pronto
- **Bajo** - Informativo o monitoreo regular
- **Info** - Información general

## Ejemplo de Ejecución

```bash
$ sudo ./diagnostico_infraestructura.sh

======================================
DIAGNÓSTICO DE INFRAESTRUCTURA
======================================
Host: servidor01
Fecha: 2024-02-12 14:30:15
--------------------------------------

[1/4] Analizando Hardware y Sistema Operativo...
[2/4] Analizando Capacidad y Rendimiento...
[3/4] Analizando Puertos y Servicios...
[4/4] Analizando Vulnerabilidades de Seguridad...

======================================
RESUMEN DEL DIAGNÓSTICO
======================================
Reporte generado: reporte_diagnostico_servidor01_2024-02-12_14-30-15.csv
Log detallado: /tmp/diagnostico_servidor01_2024-02-12_14-30-15/diagnostico.log

Riesgos ALTO: 15
Riesgos MEDIO: 8
Riesgos BAJO: 12

======================================
DIAGNÓSTICO COMPLETADO
======================================
```

## Post-Instalación

1. Abrir el archivo CSV generado en Excel o similar
2. Filtrar por nivel de riesgo (ALTO primero)
3. Revisar las recomendaciones para cada ítem
4. Crear un plan de acción priorizado

## Advertencia Importante

Ubuntu 12.04.1 alcanzó su End of Life (EOL) en abril de 2017. No recibe actualizaciones de seguridad oficiales. Se recomienda encarecidamente migrar a una versión soportada (Ubuntu 20.04 LTS o superior) lo antes posible.

## Soporte

Para problemas o consultas:
- Revisar el log detallado en /tmp/diagnostico_<hostname>_<fecha>/
- Verificar que se tienen permisos de root
- Verificar que los paquetes requeridos están instalados

## Licencia

Este script se proporciona tal cual sin garantía. Úselo bajo su propia responsabilidad.
