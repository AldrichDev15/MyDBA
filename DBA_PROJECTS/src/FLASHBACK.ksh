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

PRETTY "UNDO" "Dinámico con V\$UNDOSTAT"
# Comprobamos los prerequisitos.
PRERREQ

sleep "${SPEED}"

typeset -i UNDO_RET=$(QUERY "SELECT TRIM(VALUE) FROM V\$PARAMETER WHERE NAME = 'undo_retention';")

# Vemos cuantos TS de UNDO tenemos
typeset -i UNDO_TS=$(QUERY "SELECT COUNT(*) FROM DBA_TABLESPACES WHERE CONTENTS='UNDO';")

# Vemos el tamaño de bloque del tablespace de UNDO
typeset -i BLOCK_TAM=$(QUERY "SELECT BLOCK_SIZE FROM DBA_TABLESPACES WHERE CONTENTS='UNDO';")

# Los ORA-0155 ocurren cuando la query no encuentra bloques de UNDO de la imagen que intenta 
# reconstruir.
# Para ver si tenemos, usamos la siguiente query
# https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/V-UNDOSTAT.html
typeset -i ORA0155=$(QUERY "SELECT SSOLDERRCNT FROM V\$UNDOSTAT")

if (( ${ORA0155} == 0 )); then
    printf "** INFO: NO HA HABIDO ERRORES DE UNDO (ORA-0155) **"
    printf "** OK: FIN DEL SCRIPT **\n%s\n" "${SEP_STRONG}"
    exit 1;
fi




