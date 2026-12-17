#!/bin/ksh
###############################################################################
# SCRIPT NAME : ora_func.ksh
# DESCRIPTION : Contiene funciones de Oracle relacionadas con otros scripts
#
# AUTHOR      : Héctor Ortega
# CREATED     : 2026-12-01
# VERSION     : 1.0
#
# MODO DE USO :
#
###############################################################################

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

PRETTY () {
    SEP=">=======================================================================<"
    printf "\t%s\t\n\n" "${SEP}"
    printf ">\t\t$1\t\t<\n\n"
    printf ">\t\t$2\t\t<\n\n"
    printf "\t%s\t\n\n" "${SEP}"

    clear
}