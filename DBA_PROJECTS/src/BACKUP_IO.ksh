#!/bin/ksh
###############################################################################
# NOMBRE DEL SCRIPT : BACKUP_IO.ksh
# DESCRIPCIÓN       : 
#
# AUTOR             : Héctor Ortega
# CREADO            : 2026-12-01
#
# MODO DE USO       : ./BACKUP_IO.ksh
#
# NOTAS             : Siempre nos vamos a conectar mediante sqlplus a la CDB en caso de estar en 
#                   arquitectura multi-tenant.
#
# Mejoras:

###############################################################################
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

printf "\t**** INFORMACIÓN DE LAS VISTAS DINÁMICAS DE E/S ****\n%s\n" "${SEP_STRONG}"
# Comprobamos los prerequisitos.
PRERREQ

sleep "${SPEED}"

# https://docs.oracle.com/en/database/oracle/oracle-database/19/refrn/DISK_ASYNCH_IO.html
ASYNC_IO=$(QUERY "
SELECT TRIM(VALUE) FROM V\$PARAMETER
WHERE NAME = 'disk_asynch_io';
") || exit 1

# https://medium.com/@seb42230/rman-buffers-tuning-7e9bb37421b9
if [[ "${ASYNC_IO}" == "TRUE" ]]; then
    printf "** INFO: La E/S asíncrona está activa. **\n"
    printf "** INFO: Detalles de las operaciones asíncronas **\n%s\n" "${SEP_LIGHT}"

    ASYNC_STATS=$(QUERY "${Q_BKP_ASYNC_STATS}") || exit 1

    if [[ -z "${ASYNC_STATS}" ]]; then
        printf "** INFO: No hay operaciones asíncronas de RMAN para mostrar. **\n"
    else
        SESION_ANTERIOR=""
        printf '%s\n' "${ASYNC_STATS}" |
        while IFS='|' read -r SESION TIPO ESTADO OPERACION FICHERO TIEMPO BUFFERS RENDIMIENTO ESPERA CON_ID
        do
            # Nos va dando las operaciones hechas por cada sesión
            if [[ "${SESION}" != "${SESION_ANTERIOR}" ]]; then
                [[ -n "${SESION_ANTERIOR}" ]] && printf "\n"
                printf " * SESIÓN %s\n  %s\n" "${SESION}" "${SEP_LIGHT}"
                SESION_ANTERIOR="${SESION}"
            fi

            printf "\t[%s] %s sobre %s (contenedor %s)\n" "${TIPO}" "${OPERACION}" "${FICHERO}" "${CON_ID}"
            [[ -n "${ESTADO}" ]] && printf "\tEstado: %s | %s\n" "${ESTADO}" "${TIEMPO}"
            printf "\tBuffers: %s | Velocidad: %s | Esperas: %s\n" \
                "${BUFFERS}" "${RENDIMIENTO}" "${ESPERA}"
            sleep "${SPEED}"
        done
    fi
    printf "\n%s\n" "${SEP_STRONG}"
fi
printf "** INFO: Detalles de las operaciones síncronas **\n%s\n" "${SEP_LIGHT}"

SYNC_STATS=$(QUERY "${Q_BKP_SYNC_STATS}") || exit 1

if [[ -z "${SYNC_STATS}" ]]; then
    printf "** INFO: No hay operaciones síncronas de RMAN para mostrar. **\n"
else
    SESION_ANTERIOR=""
    printf '%s\n' "${SYNC_STATS}" |
    while IFS='|' read -r SESION TIPO ESTADO OPERACION FICHERO TIEMPO RENDIMIENTO CON_ID
    do

        if [[ "${SESION}" != "${SESION_ANTERIOR}" ]]; then
            [[ -n "${SESION_ANTERIOR}" ]] && printf "\n"
            printf " * SESIÓN %s\n  %s\n" "${SESION}" "${SEP_LIGHT}"
            SESION_ANTERIOR="${SESION}"
        fi

        printf "\t[%s] %s sobre %s (contenedor %s)\n" "${TIPO}" "${OPERACION}" "${FICHERO}" "${CON_ID}"
        [[ -n "${ESTADO}" ]] && printf "\tEstado: %s | %s\n" "${ESTADO}" "${TIEMPO}"
        printf "\tVelocidad: %s\n" "${RENDIMIENTO}"
        sleep "${SPEED}"
    done
fi
printf "\n%s\n" "${SEP_STRONG}"
printf "** INFO: FIN DEL SCRIPT. **\n%s\n" "${SEP_STRONG}"

exit
# Estas vistas dinámicas muestran información de estadísticas de I/O generadas por trabajos de RMAN (backup, restauración...) 
# en curso o recientes.
# Genera una línea por cada data file de entrada, otra para el rendimiento total de todos los datafiles y una última para 
# la pieza de backup resultante. La información no es persistente a reinicios de instancia.

#============================================================================================================================#
# While backing up to an SBT channel, you determine that the read phase of your compressed Recovery Manager (RMAN) 
# incremental level 0 backup is a bottleneck. 
# FORCE LOGGING is enabled for the database.  
# Which two could improve read performance? (Choose two.) 
#
# A. Increase the size of tape I/O buffers. 
#   NO: Porque los buffers de la cinta están relacionados con la escritura hacia el dispositivo STB
#   y el cuello de botella es la lectura.

# B. Disable FORCE LOGGING for the database.
#   NO: No mejora directamente la lectura, tiene más que ver con la escritura de redo, pero no influye en la lectura.

# C. Increase the size of the database buffer cache. 
#   NO: La DB Buffer Cache es donde la DB guarda bloques leídos de los datafiles, pero RMAN tiene su propio
#   sistema de buffering para realizar los backups. 
#   No depende directamente de la DB Buffer Cache para almacenar los bloques que está procesando.

# D. Enable asynchronous disk I/O. 
#   SI: Permite tener varias operaciones de I/O pendientes simultáneamente.
#https://docs.oracle.com/en/database/oracle/oracle-database/19/bradv/tuning-rman-performance.html#GUID-5AAB8C9A-41C6-4400-B643-08D10D7106AD

# E. Increase the level of RMAN multiplexing.
#   SI: "Multiplexing is the RMAN’s ability to read simultaneously several data files (input) at backup time 
#   so speed up reading phase. The consequence is that the resulting backup pieces will contain the interlaced 
#   data of several data files.
#   Al aumentar el multiplexado, podemos conseguir que RMAN alimente los buffers de salida con mayor rapidez.
#============================================================================================================================#
