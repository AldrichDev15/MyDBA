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

ERR="
WHENEVER SQLERROR EXIT SQL.SQLCODE
WHENEVER OSERROR EXIT FAILURE
"

FOR="
SET LINESIZE 500
COL INSTANCE_NAME FORMAT A8
COL STATUS FORMAT A10
"
#-------------------------------------------ORACLE FUNCTIONS---------------------------------#
QUERY() {

    # If no query exit function (error)
    if [[ $# -eq 0 ]]; then
        print "** ERROR: EMPTY QUERY **\n"
        return 1
    fi

    sqlplus -S / AS SYSDBA <<EOF
${ERR}
$1
EXIT SUCCESS;
EOF

    RC=$?

    if [[ ${RC} -ne 0 ]]; then
        printf "** ERROR: EXECUTING QUERY:\n%s\nERR. CODE: %s **\n" "$1" "${RC}"
    fi

    return "${RC}"
}

INSTANCE () {
    QUERY "
    SET HEADING OFF
    SELECT INSTANCE_NAME FROM V\$INSTANCE;
    "
}






