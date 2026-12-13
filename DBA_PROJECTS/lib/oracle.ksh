#!/bin/ksh
###############################################################################
# SCRIPT NAME : oracle.ksh
# DESCRIPTION : Contains certain Oracle-related functions that may be useful
#   for other scripts.
#
# AUTHOR      : Héctor Ortega
# CREATED     : 2026-12-01
# VERSION     : 1.0
#
# MODO DE USO :
#
###############################################################################

#-------------------------------------------GLOBAL VARIABLES---------------------------------#
SPEED=2
PAUSE=5

SEP_STRONG=">======================================================================<"
SEP_LIGHT=">----------------------------------------------------------------------<"

QUERY_ERROR="
WHENEVER SQLERROR EXIT SQL.SQLCODE
WHENEVER OSERROR EXIT FAILURE
"

QUERY_FORMAT="
SET LINESIZE 32767
SET PAGESIZE 0
SET FEEDBACK OFF
SET HEADING OFF
SET TRIMSPOOL ON
SET TRIMOUT ON
SET TAB OFF
SET VERIFY OFF
SET ECHO OFF
"

# Obtiene de forma legible las alertas activas en la DB. En los campos "REASON" y "SUGGESTED_ACTION" reemplazamos
# saltos de línea, CR y el carácter '|' para no romper la lógica de separado de campos al leer del script.
Q_OUTSTANDING_ALERTS="
SELECT A.SEQUENCE_ID || '|' || A.OWNER || '|' || NVL(A.OBJECT_TYPE, 'OTRO') || ', ' || A.OBJECT_NAME || '|' ||
    REPLACE(REPLACE(REPLACE(A.REASON, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' ||
    REPLACE(REPLACE(REPLACE(A.SUGGESTED_ACTION, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' ||
    TO_CHAR(A.CREATION_TIME, 'YYYY-MM-DD HH24:MI:SS') || '|' || TO_CHAR(A.TIME_SUGGESTED, 'YYYY-MM-DD HH24:MI:SS') || '|' ||
    A.MESSAGE_TYPE || '| Hostname: \"' || A.HOST_ID || '\", IP: \"' || A.HOST_NW_ADDR || '\" CONN AS \"' || NVL(U.USERNAME, 'DESCONOCIDO') || '\"|' ||
    A.PDB_NAME || ', ' || A.CON_ID
FROM DBA_OUTSTANDING_ALERTS A LEFT JOIN DBA_USERS U ON A.USER_ID=U.USER_ID
ORDER BY A.CREATION_TIME ASC;
"

# Para obtener un histórico de alertas de la DB, no las activas.
Q_ALERT_HISTORY="
SELECT A.SEQUENCE_ID || '|' || A.OWNER || '|' || NVL(A.OBJECT_TYPE, 'OTRO') || ', ' || A.OBJECT_NAME || '|' ||
    REPLACE(REPLACE(REPLACE(A.REASON, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' ||
    REPLACE(REPLACE(REPLACE(A.SUGGESTED_ACTION, '|', '/'), CHR(10), ' '), CHR(13), ' ') || '|' ||
    TO_CHAR(A.CREATION_TIME, 'YYYY-MM-DD HH24:MI:SS') || '|' || TO_CHAR(A.TIME_SUGGESTED, 'YYYY-MM-DD HH24:MI:SS') || '|' ||
    A.MESSAGE_TYPE || '|Hostname: \"' || A.HOST_ID || '\", IP: \"' || A.HOST_NW_ADDR || '\" CONN AS \"' || NVL(U.USERNAME, 'DESCONOCIDO') || '\"|' ||
    A.PDB_NAME || ', ' || A.CON_ID || '|' || A.RESOLUTION
FROM DBA_ALERT_HISTORY A LEFT JOIN DBA_USERS U ON A.USER_ID=U.USER_ID
WHERE ROWNUM<=3
ORDER BY A.CREATION_TIME ASC;
"

#
Q_BKP_ASYNC_STATS="
SELECT
    AIO.SID || ',' || AIO.SERIAL || '|' || AIO.TYPE || '|' || RS.STATUS || '|' || RS.OBJECT_TYPE || ' a ' ||
    RS.OUTPUT_DEVICE_TYPE || '|' || NVL(AIO.FILENAME, '-') || ', de ' || ROUND(AIO.BYTES / POWER(1024, 2)) || ' MB|Inicio: ' ||
    TO_CHAR(RS.START_TIME, 'DD/MM/YYYY HH24:MI:SS') || ', fin: ' || NVL(TO_CHAR(RS.END_TIME, 'DD/MM/YYYY HH24:MI:SS'), 'RUNNING') || '. Transcurrido: ' ||
    NVL(TO_CHAR(ROUND(AIO.ELAPSED_TIME / 100 / 60, 3)), '-') || ' mins|' || AIO.BUFFER_COUNT || ' buffers de ' || ROUND(AIO.BUFFER_SIZE / 1024 / 1024, 2) || ' MB|' ||
    NVL(TO_CHAR(ROUND(AIO.EFFECTIVE_BYTES_PER_SECOND/POWER(1024, 2),3)), '-') || ' MB/s|' || (AIO.SHORT_WAIT_TIME_TOTAL + AIO.LONG_WAIT_TIME_TOTAL) / 100 || ' s (' ||
    CASE
        WHEN AIO.ELAPSED_TIME = 0 THEN '0%'
        ELSE ROUND(
            (AIO.SHORT_WAIT_TIME_TOTAL +
             AIO.LONG_WAIT_TIME_TOTAL) /
             AIO.ELAPSED_TIME, 2
        ) * 100 || '%'
    END || ')|' || RS.CON_ID
FROM V\$BACKUP_ASYNC_IO AIO
JOIN V\$RMAN_STATUS RS
    ON RS.RECID = AIO.RMAN_STATUS_RECID
    AND RS.STAMP = AIO.RMAN_STATUS_STAMP
WHERE AIO.TYPE IN ('INPUT', 'OUTPUT', 'AGGREGATE')
ORDER BY AIO.SID, AIO.SERIAL, RS.START_TIME, AIO.TYPE;
"
Q_BKP_SYNC_STATS="
SELECT
    AIO.SID || ',' || AIO.SERIAL || '|' || AIO.TYPE || '|' || RS.STATUS || '|' || RS.OBJECT_TYPE || ' a ' ||
    RS.OUTPUT_DEVICE_TYPE || '|' || NVL(AIO.FILENAME, '-') || ', de ' || ROUND(AIO.BYTES / POWER(1024, 2)) || ' MB|Inicio: ' ||
    TO_CHAR(RS.START_TIME, 'DD/MM/YYYY HH24:MI:SS') || ', fin: ' || NVL(TO_CHAR(RS.END_TIME, 'DD/MM/YYYY HH24:MI:SS'), 'RUNNING') || '. Transcurrido: ' ||
    NVL(TO_CHAR(ROUND(AIO.ELAPSED_TIME / 100 / 60, 3)), '-') || ' mins|' ||
    NVL(TO_CHAR(ROUND(AIO.EFFECTIVE_BYTES_PER_SECOND / POWER(1024, 2),3)), '-') || ' MB/s|' ||
    RS.CON_ID
FROM V\$BACKUP_SYNC_IO AIO
JOIN V\$RMAN_STATUS RS
    ON RS.RECID = AIO.RMAN_STATUS_RECID
    AND RS.STAMP = AIO.RMAN_STATUS_STAMP
WHERE AIO.TYPE IN ('INPUT', 'OUTPUT', 'AGGREGATE')
ORDER BY AIO.SID, AIO.SERIAL, RS.START_TIME, AIO.TYPE;
"
#-------------------------------------------FUNCIONES ORACLE---------------------------------#
QUERY() {
    # If no query exit function (error)
    if [[ $# -eq 0 ]]; then
        printf "** ERROR: QUERY VACÍA **\n%s\n" "${SEP_STRONG}" >&2
        return 1
    fi
    sqlplus -S / AS SYSDBA <<EOF
${QUERY_ERROR}
${QUERY_FORMAT}
$1
EXIT SUCCESS;
EOF

    RC=$?

    if [[ ${RC} -ne 0 ]]; then
        printf "** ERROR: EJECUTANDO QUERY:\n%s\nERR. CODE: %s **\n" "$1" "${RC}" >&2
    fi

    return "${RC}"
}

# Devuelve el nombre de la instancia de DB actual.
INSTANCE () {
    QUERY "
    SELECT INSTANCE_NAME FROM V\$INSTANCE;
    "
}

# Comprueba los permisos del usuario del OS.
# También crea la estructura de directorios para los logs si no existe.
PRERREQ () {

    if ! id -nG | grep -qw dba; then
        printf "** ERROR: El usuario %s no pertenece al grupo DBA. **\n%s\n" "$(whoami)" "${SEP_STRONG}"
        exit 1
    fi

    if [[ -z "${ORACLE_HOME}" ]]; then
        printf "** ERROR: ORACLE_HOME no definido **\n%s\n" "${SEP_STRONG}"
        exit 1
    fi

    if [[ ! -d "${ORACLE_HOME}" ]]; then
        printf "** ERROR: ORACLE_HOME no encontrado **\n%s\n" "${SEP_STRONG}"
        exit 1
    fi
    
    if [[ -z "${ORACLE_BASE}" ]]; then
        printf "** ERROR: ORACLE_BASE no definido **\n%s\n" "${SEP_STRONG}"
        exit 1
    fi

    if [[ ! -d "${ORACLE_BASE}" ]]; then
        printf "** ERROR: ORACLE_BASE no encontrado **\n%s\n" "${SEP_STRONG}"
        exit 1
    fi

    if [[ -z "${ORACLE_SID}" ]]; then
        printf "** ERROR: ORACLE_SID no definido **\n%s\n" "${SEP_STRONG}"
        exit 1
    fi

    if [[ ! -x "${ORACLE_HOME}/bin/sqlplus" ]]; then
        printf "** ERROR: SQL*Plus no disponible. **\n%s\n" "${SEP_STRONG}"
        exit 1
    fi

    # Creamos el directorio de los logs si no existe. Según el estándar OFA.
    mkdir -p "${ORACLE_BASE}/admin/${ORACLE_SID}/logs"
    printf "** INFO: El usuario pertenece al grupo DBA y tiene permisos para ejecutar SQL*Plus. **\n"
    printf "** INFO: ORACLE_BASE: %s **\n" "${ORACLE_BASE}"
    printf "** INFO: ORACLE_HOME: %s **\n" "${ORACLE_HOME}"
    printf "** INFO: ORACLE_SID: %s **\n" "${ORACLE_SID}"
    printf "** INFO: Directorio de logs: %s **\n" "${ORACLE_BASE}/admin/${ORACLE_SID}/logs"
    printf "\n\t\t** OK ** \n%s\n" "${SEP_STRONG}"
}






