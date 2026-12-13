#!/bin/ksh
###############################################################################
# NOMBRE DEL SCRIPT : FLASHBACK.ksh
# DESCRIPCIÓN       : 
#
# AUTOR             : Héctor Ortega
# CREADO            : 2026-12-01
#
# MODO DE USO       : ./FLASHBACK.ksh
#
# NOTAS             : 
#
# Mejoras:
###############################################################################
# La tecnología flashback se basa en el UNDO y permite realizar lo siguiente:
# - Recuperar objetos como filas o tablas sin usar point-in-time media recovery.
# - Hacer consultas con datos anteriores.
# - Realizar consultas que devuelven metadatos de los cambios realizados. 
# - Hacer rollback de una transacción y las que dependen de ella mientras la DB está online.
# Como esta tecnología usa undo, es importante conocer la retención.

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd) || exit 1
ORACLE_LIB="${SCRIPT_DIR}/../lib/oracle.ksh"
if [[ ! -r "${ORACLE_LIB}" ]]; then
    printf "** ERROR: No se encuentra la biblioteca %s **\n" "${ORACLE_LIB}" >&2
    exit 1
fi
. "${ORACLE_LIB}"

clear

printf "\t**** INFORMACIÓN DE LAS VISTAS DINÁMICAS DE E/S ****\n%s\n" "${SEP_STRONG}"
# Comprobamos los prerequisitos.
PRERREQ

sleep "${SPEED}"

UNDO_RET=$(QUERY "
SELECT TRIM(VALUE) FROM V\$PARAMETER
WHERE NAME = 'undo_retention';
")
