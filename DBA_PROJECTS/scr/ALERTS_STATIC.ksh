#!\bin\ksh
###############################################################################
# SCRIPT NAME : oracle.ksh
# DESCRIPTION : Contains certain Oracle-related functions that may be useful
#   for other scripts.
#
# AUTHOR      : Héctor Ortega
# CREATED     : 2026-12-01
# VERSION     : 1.0
#
# USAGE       : ./oracle.ksh
#
# PARAMETERS  : None
#
# DEPENDENCIES:
#
# INPUT       : None
#
# OUTPUT      : -
#
# EXIT CODES  : Dependen de la ejecución de las consultas.
#
# NOTES       : Requires OS authentication with SYSDBA privileges.
#
###############################################################################
#==============================================================================================================================
# Podemos usar DBA_OUTSTANDIG_ALERTS para ver las alertas activas, una vez las resolvemos, pasan a 
# DBA_ALERT_HISTORY.
# https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/DBA_OUTSTANDING_ALERTS.html
#
# La vista DBA_ALERT_HISTORY no es indicativa de eventos que están ocurriendo ahora, sino
# que es un histórico temporal de alertas que han ocurrido y se han resuelto.
# Tiene una retención limitada dada por AWR (Automatic Workload Repository).
# https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/DBA_ALERT_HISTORY.html
#
# Existen otras formas de leer el log. Las tratamos en otros scripts.
# Ver: https://oracle-base.com/articles/11g/read-alter-log-from-sql
#==============================================================================================================================
# Consultas realizadas:
#------------------------------------------------------------------------------------------------------------------------------
# Q1 obtiene de forma legible las alertas activas en la DB. En los campos "REASON" y "SUGGESTED_ACTION" reemplazamos 
# saltos de línea, CR y el carácter '|' para no romper la lógica de separado de campos al leer del script.
Q1="
SET HEADING OFF
SELECT A.SEQUENCE_ID || '|' || A.OWNER || '|' || NVL(A.OBJECT_TYPE, 'OTRO') || ', ' || A.OBJECT_NAME || '|' ||
    REPLACE(REPLACE(REPLACE(A.REASON, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' || 
    REPLACE(REPLACE(REPLACE(A.SUGGESTED_ACTION, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' || 
    TO_CHAR(A.CREATION_TIME, 'YYYY-MM-DD HH24:MI:SS') || '|' || TO_CHAR(A.TIME_SUGGESTED, 'YYYY-MM-DD HH24:MI:SS') || '|' ||
    A.MESSAGE_TYPE || '| Hostname: "' || A.HOST_ID || '", IP: "' || A.HOST_NW_ADDR || '" CONN AS "' || U.USERNAME || '"|' || 
    A.PDB_NAME || ', ' || A.CON_ID
FROM DBA_OUTSTANDING_ALERTS A LEFT JOIN DBA_USERS U ON A.USER_ID=U.USER_ID
ORDER BY A.CREATION_TIME ASC;
"
# Q2 es igual a Q1, pero para el histórico de alertas de la DB, no para las activas.
Q2="
SET HEADING OFF
SELECT A.SEQUENCE_ID || '|' || A.OWNER || '|' || NVL(A.OBJECT_TYPE, 'OTRO') || ', ' || A.OBJECT_NAME || '|' ||
    REPLACE(REPLACE(REPLACE(A.REASON, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' || 
    REPLACE(REPLACE(REPLACE(A.SUGGESTED_ACTION, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' || 
    TO_CHAR(A.CREATION_TIME, 'YYYY-MM-DD HH24:MI:SS') || '|' || TO_CHAR(A.TIME_SUGGESTED, 'YYYY-MM-DD HH24:MI:SS') || '|' ||
    A.MESSAGE_TYPE || '| Hostname: "' || A.HOST_ID || '", IP: "' || A.HOST_NW_ADDR || '" CONN AS "' || A.USER_ID || '"|' || 
    A.PDB_NAME || ', ' || A.CON_ID || '|' || A.RESOLUTION
FROM DBA_ALERT_HISTORY A LEFT JOIN DBA_USERS U ON A.USER_ID=U.USER_ID
WHERE ROWNUM<=3
ORDER BY A.CREATION_TIME ASC;
"
#-------------------------------------------------------------------------------------------------------------------------------

. ../lib/oracle.ksh

clear

if [[ -n "$1" ]]; then
    LOGFILE="$1"
else
    LOGFILE="${LOG_DIR}/alerts_static_$(date +%Y-%m-%d_%H-%M-%S).log"
fi

# Creamos el directorio si no existe
mkdir -p "$(dirname "$LOGFILE")"

# Registramos stdout y stderr, manteniendo la salida por pantalla
exec > >(tee -a "$LOGFILE") 2>&1

printf "\t\t**** INFORMACIÓN DE LAS VISTAS ESTÁTICAS DE ALERTAS ****%s" "${SEP_STRONG}"
sleep "${SPEED}"
#----------------------------------------------------------------------
printf "** INFO: ALERTAS ACTIVAS ACTUALMENTE **%s" "${SEP_LIGHT}"

ACTIVE_ALERTS=$(QUERY "SELECT COUNT(*) FROM DBA_OUTSTANDING_ALERTS")

if (( ${ACTIVE_ALERTS} > 0 )); then

    printf "** INFO: HAY %d ALERTAS ACTIVAS **%s" "${ACTIVE_ALERTS}" "${JUMP}"
    
    # Usamos como separador el caracter '|'. Extraemos información de la alerta y la mostramos. 
    # Formateamos de manera que quede legible para el usuario administrador.
    while IFS='|' read -r ID OWNER OBJETO RAZON ACCION CREADA ACTUALIZADA TIPO_ALERTA DESDE PDB
    do
        [[ -n "$OBJETO" && -n "$OWNER" ]] && printf "\tEl objeto afectado es %s, de %s.\n" "${OBJETO}" "${OWNER}"
        # Este es un mensaje de Oracle explicando la alerta.
        [[ -n "$RAZON" ]] && printf "\t%s\n" "${RAZON}"
        # Acciones recomendadas por Oracle.
        [[ -n "$ACCION" ]] && printf "\t%s\n" "${ACCION}"
        [[ -n "$CREADA" ]] && printf "\tCreada el %s\n" "${CREADA}"
        [[ -n "$ACTUALIZADA" ]] && printf "\tSe ha actualizado por última vez el %s\n" "${ACTUALIZADA}"
        # Hay dos tipos: "Notification" y "Warning"
        [[ -n "$TIPO_ALERTA" ]] && printf "\tTipo de Alerta: %s\n" "${TIPO_ALERTA}"
        # Este campo incluye hostname, IP y usuario con el que se ha conectado la persona causante de la alerta
        [[ -n "$DESDE" ]] && printf "\tSe ha originado en %s\n" "${DESDE}"
        # PDB e identificador al cual le afecta la alerta
        [[ -n "$PDB" ]] && printf "\tLa PDB afectada es %s\n" "${PDB}"
        
        sleep ${SPEED}
        printf "%s" "${JUMP}"

    done < <(QUERY "${Q1}")
    printf "%s" "${SLEEP_STRONG}"
else
    printf "** INFO: NO HAY ALERTAS ACTIVAS **%s" "${SEP_STRONG}"
    printf "** INFO: HISTÓRICO DE LAS 3 ÚLTIMAS ALERTAS **%s" "${SEP_LIGHT}"
    while IFS='|' read -r ID OWNER OBJETO RAZON ACCION CREADA ACTUALIZADA TIPO_ALERTA DESDE PDB RESOLUCION
        do
            [[ -n "$OBJETO" && -n "$OWNER" ]] && printf "\tEl objeto afectado es %s, de %s.\n" "${OBJETO}" "${OWNER}"
            # Este es un mensaje de Oracle explicando la alerta.
            [[ -n "$RAZON" ]] && printf "\t%s\n" "${RAZON}"
            [[ -n "$ACCION" ]] && printf "\t%s\n" "${ACCION}"
            [[ -n "$CREADA" ]] && printf "\tCreada el %s\n" "${CREADA}"
            [[ -n "$ACTUALIZADA" ]] && printf "\tSe ha actualizado por última vez el %s\n" "${ACTUALIZADA}"
            # Hay dos tipos: "Notification" y "Warning"
            [[ -n "$TIPO_ALERTA" ]] && printf "\tTipo de Alerta: %s\n" "${TIPO_ALERTA}"
            # Este campo incluye hostname, IP y usuario con el que se ha conectado la persona causante de la alerta
            [[ -n "$DESDE" ]] && printf "\tSe ha originado en %s\n" "${DESDE}"
            # PDB e identificador al cual le afecta la alerta
            [[ -n "$PDB" ]] && printf "\tLa PDB afectada es %s\n" "${PDB}"
            # Las posibilidades son "Cleared", "Outstanding" o "N/A".
            [[ -n "$RESOLUCION" ]] && printf "\tResolución: %s\n" "${RESOLUCION}"
            sleep ${SPEED}
            printf "%s" "${JUMP}"

        done < <(QUERY "${Q2}")
        printf "%s" "${SLEEP_STRONG}"
fi

printf "** INFO: FIN DEL SCRIPT. Para ver el resultado, revisa: 'cat %s'**" "${LOGFILE}"

exit

#============================================================================================================================#
# Relativo a la siguiente pregunta de test del 1Z0-083:
# Question    1  
# Which three are true about thresholds, metrics, and server-generated alerts? (Choose three.) 
#  
# A. All metrics are instance related. 
#   NO: Las métricas también pueden ser sobre otros componentes como tablespaces.
#
# B. Cleared stateful alerts are displayed by querying DBA_ALERT_HISTORY. 
#   SI: DBA_ALERT_HISTORY muestra únicamente alertas archivadas.
#
# C. A space usage management alert is automatically cleared after the underlying problem is resolved. 
#   SI: Las alertas de espacio son 'stateful', que significa que tienen un estado que depende de si el problema que 
#       las provocó sigue existiendo o ya se ha solucionado. Las 'stateless' suelen ser avisos puntuales.
#
# D. They are generated by SMON when a tablespace is 97% full. 
#   NO: Oracle utiliza su mecanismo de Server-Generated Alerts, basado en métricas y thresholds.
#       Se pueden consultar con la vista DBA_THRESHOLDS.
#
# E. Metrics are statistical counts for a specific unit. 
#   SI: Son medidas estadísticas que permiten monitorizar la DB (con unidades concretas para I/O, CPU...).
#
# F. STATISTICS_LEVEL must be set to ALL to generate alerts
#   NO: https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/STATISTICS_LEVEL.html
#       Oracle recomienda el valor TYPICAL, suficiente para la mayoría de casos y configurado por defecto.
#       El valor ALL recoge más estadísticas del OS y a nivel de fila, lo que puede sobrecargar la CPU.
#============================================================================================================================#



