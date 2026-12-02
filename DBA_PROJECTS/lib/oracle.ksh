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
# USAGE       : ./oracle.ksh
#
# PARAMETERS  : None
#
# DEPENDENCIES:
#
# INPUT       : None
#
# OUTPUT      : 
#
# EXIT CODES  :
#
# NOTES       : Requires OS authentication with SYSDBA privileges.
#
###############################################################################

#-------------------------------------------GLOBAL VARIABLES---------------------------------#
SPEED=2
PAUSE=5

SEP_STRONG="\n>================================================================<\n"
SEP_LIGHT="\n>----------------------------------------------------------------<\n"
JUMP="\n\n"

QUERY_ERROR="
WHENEVER SQLERROR EXIT SQL.SQLCODE
WHENEVER OSERROR EXIT FAILURE
"

QUERY_FORMAT="
SET LINESIZE 32767
SET FEEDBACK OFF
"

LOG_DIR="/tmp"

#-------------------------------------------FUNCIONES ORACLE---------------------------------#
QUERY() {
    # If no query exit function (error)
    if [[ $# -eq 0 ]]; then
        print "** ERROR: QUERY VACÍA **\n"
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
        printf "** ERROR: EJECUTANDO QUERY:\n%s\nERR. CODE: %s **\n" "$1" "${RC}"
    fi

    return "${RC}"
}

# Devuelve el nombre de la instancia de DB actual.
INSTANCE () {
    QUERY "
    SET HEADING OFF
    SELECT INSTANCE_NAME FROM V\$INSTANCE;
    "
}






