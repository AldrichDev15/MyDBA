#!/bin/ksh
###############################################################################
# NOMBRE DEL SCRIPT : DBA_ALERTS.ksh
# DESCRIPCIÓN       : Muestra las alertas actuales o las 3 últimas alertas resueltas y guarda la salida.
#
# AUTOR             : Héctor Ortega
# CREADO            : 2026-12-01
#
# MODO DE USO       : ./DBA_ALERTS.ksh
#
# NOTAS             : Siempre nos vamos a conectar mediante sqlplus a la CDB. Es por ello que las alertas 
#                   se mostrarán a nivel de CDB inicialmente.
#
# Mejoras:
# - Añadir como parámetro el ID de la PDB de la que se quieren ver alertas.
# - Conseguir que los resultados se guarden en un log con fecha y hora bajo los estándares OFA.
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

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd) || exit 1
ORACLE_LIB="${SCRIPT_DIR}/../lib"
if [[ ! -d "${ORACLE_LIB}" ]]; then
    printf "** ERROR: No se encuentra la biblioteca %s **\n" "${ORACLE_LIB}" >&2
    exit 1
fi

for file in "${ORACLE_LIB}"/*.ksh; do
    . "${file}"
done

clear

printf "\t**** INFORMACIÓN DE LAS VISTAS ESTÁTICAS DE ALERTAS ****\n%s\n" "${SEP_STRONG}"
# Comprobamos los prerequisitos.
PRERREQ

sleep "${SPEED}"
#----------------------------------------------------------------------
printf "** INFO: ALERTAS ACTIVAS ACTUALMENTE **\n%s\n" "${SEP_LIGHT}"

typeset -i ACTIVE_ALERTS
ACTIVE_ALERTS=$(QUERY "
SET HEADING OFF
SET FEEDBACK OFF
SELECT COUNT(*) FROM DBA_OUTSTANDING_ALERTS;")

if (( ${ACTIVE_ALERTS} > 0 )); then

    printf "** INFO: HAY %d ALERTAS ACTIVAS **\n\n" "${ACTIVE_ALERTS}"
    
    # Usamos como separador el caracter '|'. Extraemos información de la alerta y la mostramos. 
    # Formateamos de manera que quede legible para el usuario administrador.
    while IFS='|' read -r ID OWNER OBJETO RAZON ACCION CREADA ACTUALIZADA TIPO_ALERTA DESDE PDB
    do
        [[ -n "$OBJETO" && -n "$OWNER" ]] && printf "* El objeto afectado es %s, de %s.\n" "${OBJETO}" "${OWNER}"
        # Este es un mensaje de Oracle explicando la alerta.
        [[ -n "$RAZON" ]] && printf "* %s\n" "${RAZON}"
        # Acciones recomendadas por Oracle.
        [[ -n "$ACCION" ]] && printf "* %s\n" "${ACCION}"
        [[ -n "$CREADA" ]] && printf "* Creada el %s\n" "${CREADA}"
        [[ -n "$ACTUALIZADA" ]] && printf "* Se ha actualizado por última vez el %s\n" "${ACTUALIZADA}"
        # Hay dos tipos: "Notification" y "Warning"
        [[ -n "$TIPO_ALERTA" ]] && printf "* Tipo de Alerta: %s\n" "${TIPO_ALERTA}"
        # Este campo incluye hostname, IP y usuario con el que se ha conectado la persona causante de la alerta
        [[ -n "$DESDE" ]] && printf "* Se ha originado en %s\n" "${DESDE}"
        # PDB e identificador al cual le afecta la alerta
        [[ -n "$PDB" ]] && printf "* La PDB afectada es %s\n" "${PDB}"
        sleep ${SPEED}
        printf "\n\n"

    done < <(QUERY "${Q_OUTSTANDING_ALERTS}")
    printf "\n%s\n" "${SLEEP_STRONG}"
else
    printf "** INFO: NO HAY ALERTAS ACTIVAS **\n%s\n" "${SEP_STRONG}"
    printf "** INFO: HISTÓRICO DE LAS 3 ÚLTIMAS ALERTAS **\n%s\n" "${SEP_LIGHT}"
    while IFS='|' read -r ID OWNER OBJETO RAZON ACCION CREADA ACTUALIZADA TIPO_ALERTA DESDE PDB RESOLUCION
        do
            [[ -n "$OBJETO" && -n "$OWNER" ]] && printf "* El objeto afectado es %s, de %s.\n" "${OBJETO}" "${OWNER}"
            # Este es un mensaje de Oracle explicando la alerta.
            [[ -n "$RAZON" ]] && printf "* %s\n" "${RAZON}"
            [[ -n "$ACCION" ]] && printf "* %s\n" "${ACCION}"
            [[ -n "$CREADA" ]] && printf "* Creada el %s\n" "${CREADA}"
            [[ -n "$ACTUALIZADA" ]] && printf "* Se ha actualizado por última vez el %s\n" "${ACTUALIZADA}"
            # Hay dos tipos: "Notification" y "Warning"
            [[ -n "$TIPO_ALERTA" ]] && printf "* Tipo de Alerta: %s\n" "${TIPO_ALERTA}"
            # Este campo incluye hostname, IP y usuario con el que se ha conectado la persona causante de la alerta
            [[ -n "$DESDE" ]] && printf "* Se ha originado en %s\n" "${DESDE}"
            # PDB e identificador al cual le afecta la alerta
            [[ -n "$PDB" ]] && printf "* La PDB afectada es %s\n" "${PDB}"
            # Las posibilidades son "Cleared", "Outstanding" o "N/A".
            [[ -n "$RESOLUCION" ]] && printf "* Resolución: %s\n" "${RESOLUCION}"
            sleep ${SPEED}
            printf "\n\n"

        done < <(QUERY "${Q_ALERT_HISTORY}")
        printf "\n%s\n" "${SLEEP_STRONG}"
fi

printf "** INFO: FIN DEL SCRIPT. Para ver el resultado, revisa: 'cat %s' **\n%s\n" "${LOGFILE}" "${SEP_STRONG}"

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



