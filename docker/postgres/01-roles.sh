#!/bin/sh
# Se ejecuta UNA sola vez, cuando el volumen de datos está vacío
# (mecanismo /docker-entrypoint-initdb.d de la imagen oficial postgres).
# Crea los dos roles del proyecto con contraseñas tomadas del entorno y
# aplica la separación de privilegios de database/security/setup_roles.sql:
#   agro_migrator -> dueño del esquema; solo lo usa Alembic (servicio migrate)
#   agro          -> rol de la API; solo DML
set -eu

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
     -v app_pw="$DB_APP_PASSWORD" -v mig_pw="$DB_MIGRATOR_PASSWORD" <<'SQL'
CREATE ROLE agro LOGIN PASSWORD :'app_pw';
CREATE ROLE agro_migrator LOGIN PASSWORD :'mig_pw';
SQL

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
     -f /opt/agrodecide/setup_roles.sql
