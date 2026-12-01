#!/bin/ksh
###############################################################################
# SCRIPT NAME : SERVICES.ksh
# DESCRIPTION : Displays informationa about the services of certain Oracle instance.
#
# AUTHOR      : Héctor Ortega
# CREATED     : 2026-12-01
# VERSION     : 1.0
#
# USAGE       : ./SERVICES.ksh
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
. ../lib/oracle.ksh # ORACLE util functions

clear
printf "\n\n\n** INFO: SHOWING SERVICES INFORMATION FOR %s **\n" "$(INSTANCE)"
sleep ${SPEED}

# Other Oracle services:
#   - SYS$USERS --> Used for sessions not attached to any other service.
#   - SYS$BACKGROUND --> Used for background processes.
# Oracle recommends using DBMS_SERVICE to create new services.
