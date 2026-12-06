#!/usr/bin/env bash
# Laboratorio 8 (Docker) · Ejecuta los pasos 0 a 4 del taller y guarda la
# salida de cada evidencia en $SALIDAS/E##.txt, con cada comando precedido
# de "$ ". Se usa en GitHub Actions (.github/workflows/evidencias.yml) y
# también en un equipo con Docker (Linux, macOS o Git Bash en Windows):
#     bash scripts/lab8/evidencias.sh
# Requisitos: docker, docker compose, curl, openssl y (para E15) newman.
# Opcionales: DOCKERHUB_USERNAME y DOCKERHUB_TOKEN para el docker login de E2.
set -u
cd "$(dirname "$0")/../.."
SALIDAS="${SALIDAS:-salidas}"
mkdir -p "$SALIDAS"
NOMBRE_GRUPO="${NOMBRE_GRUPO:-Grupo: Jorge Andrés Hernández García}"

# corre FICHERO "comando": imprime "$ comando", lo ejecuta y anexa la salida.
corre() {
  local fichero="$SALIDAS/$1"; shift
  printf '$ %s\n' "$*" >> "$fichero"
  bash -c "$*" >> "$fichero" 2>&1
  local estado=$?
  printf '\n' >> "$fichero"
  return $estado
}
nota() { printf '%s\n\n' "$2" >> "$SALIDAS/$1"; }
espera_pg() {   # espera al servidor definitivo (TCP), no al temporal de inicialización
  for _ in $(seq 1 60); do
    docker exec "$1" pg_isready -h 127.0.0.1 -U postgres >/dev/null 2>&1 && return 0
    sleep 1
  done
  return 1
}
espera_url() {
  for _ in $(seq 1 60); do curl -fsS "$1" >/dev/null 2>&1 && return 0; sleep 1; done
  return 1
}
espera_sano() {  # espera a que el servicio de compose esté "healthy"
  for _ in $(seq 1 90); do
    [ "$(docker inspect -f '{{.State.Health.Status}}' "$(docker compose ps -q "$1")" 2>/dev/null)" = healthy ] && return 0
    sleep 2
  done
  return 1
}

echo "== Paso 0 =="
corre E01.txt "docker version"
corre E01.txt "docker compose version"
if [ -n "${DOCKERHUB_USERNAME:-}" ] && [ -n "${DOCKERHUB_TOKEN:-}" ]; then
  corre E02.txt 'echo "$DOCKERHUB_TOKEN" | docker login -u "$DOCKERHUB_USERNAME" --password-stdin'
else
  nota E02.txt "(docker login no ejecutado: faltan DOCKERHUB_USERNAME y DOCKERHUB_TOKEN)"
fi
corre E02.txt "docker run hello-world"

echo "== Parte 1 =="
corre E03.txt "docker run -d -p 8080:80 --name web nginx:alpine"
espera_url http://localhost:8080
curl -s -o /dev/null http://localhost:8080/   # una visita para que haya registros
corre E03.txt "docker ps"
corre E03.txt "docker logs web"
corre E04.txt "docker exec web sh -c \"echo '<meta charset=utf-8><h1>$NOMBRE_GRUPO</h1>' > /usr/share/nginx/html/index.html\""
corre E04.txt "curl -s http://localhost:8080"
[ -n "${CAPTURAS:-}" ] && python3 scripts/lab8/capturas.py pagina http://localhost:8080 "$SALIDAS/E04-modificada.png"
corre E04.txt "docker rm -f web"
corre E04.txt "docker run -d -p 8080:80 --name web nginx:alpine"
espera_url http://localhost:8080
corre E04.txt "curl -s http://localhost:8080 | grep -o '<h1>.*</h1>'"
[ -n "${CAPTURAS:-}" ] && python3 scripts/lab8/capturas.py pagina http://localhost:8080 "$SALIDAS/E04-recreada.png"
docker rm -f web >/dev/null

echo "== Parte 2 =="
corre E06.txt "git ls-files Dockerfile .dockerignore"
corre E06.txt "cat Dockerfile"
corre E06.txt "cat .dockerignore"
corre E07.txt "docker build --progress=plain -t agrodecide-api:0.8.0 ."
corre E07.txt 'docker run -d -p 8080:8080 --name api -e AGRODECIDE_JWT_SECRET=$(openssl rand -hex 32) agrodecide-api:0.8.0'
espera_url http://localhost:8080/api/v1/salud
corre E07.txt "docker ps"
corre E07.txt "docker logs api"
corre E07.txt "curl -s -i http://localhost:8080/api/v1/salud"
corre E08.txt "docker build --progress=plain -f Dockerfile.simple -t agrodecide-api:simple ." >/dev/null
# El log del build simple es largo: en E08 basta el resultado y docker images.
corre E08.txt "docker images agrodecide-api"
corre E08.txt "docker history agrodecide-api:0.8.0 --format '{{.Size}}\t{{.CreatedBy}}' | head -12"
corre E08.txt "docker history agrodecide-api:simple --format '{{.Size}}\t{{.CreatedBy}}' | head -8"
# Caché de capas: se cambia UNA línea de código y se reconstruye.
corre E09.txt "sed -i 's/API local disponible en/API de AgroDecide disponible en/' agrodecide/__main__.py"
corre E09.txt "git diff --stat"
corre E09.txt "docker build --progress=plain -t agrodecide-api:0.8.0 . 2>&1 | grep -E '^#[0-9]+ (\[|CACHED|DONE)' "
nota E09.txt "--- Propuesta: Dockerfile.optimizado (copia requirements-2.0.txt e instala ANTES de copiar el código) ---"
git checkout -- agrodecide/__main__.py
corre E09.txt "docker build --progress=plain -f Dockerfile.optimizado -t agrodecide-api:opt . 2>&1 | grep -E '^#[0-9]+ (\[|CACHED|DONE)'"
corre E09.txt "sed -i 's/API local disponible en/API de AgroDecide disponible en/' agrodecide/__main__.py"
corre E09.txt "docker build --progress=plain -f Dockerfile.optimizado -t agrodecide-api:opt . 2>&1 | grep -E '^#[0-9]+ (\[|CACHED|DONE)'"
git checkout -- agrodecide/__main__.py
corre E09.txt "docker exec api whoami"
corre E09.txt "docker exec api id"
docker rm -f api >/dev/null

echo "== Parte 3 =="
PG_RUN='docker run -d --name pg --network red-lab -e POSTGRES_PASSWORD=clave-lab -v datos-lab:/var/lib/postgresql/data postgres:17'
PG_SQL="docker exec pg psql -U postgres -c \"CREATE TABLE equipo(id int, nombre text); INSERT INTO equipo VALUES (1, 'Portatil');\""
corre E10.txt "docker network create red-lab"
corre E10.txt "docker volume create datos-lab"
corre E10.txt "$PG_RUN"; espera_pg pg
corre E10.txt "$PG_SQL"
corre E10.txt "docker rm -f pg"
corre E10.txt "$PG_RUN"; espera_pg pg
corre E10.txt "docker exec pg psql -U postgres -c \"SELECT * FROM equipo;\""
corre E10.txt "docker volume ls"
# El mismo experimento SIN -v (sin volumen con nombre)
PG_SIN='docker run -d --name pg --network red-lab -e POSTGRES_PASSWORD=clave-lab postgres:17'
corre E11.txt "docker rm -f pg"
corre E11.txt "$PG_SIN"; espera_pg pg
corre E11.txt "$PG_SQL"
corre E11.txt "docker exec pg psql -U postgres -c \"SELECT * FROM equipo;\""
corre E11.txt "docker rm -f pg"
corre E11.txt "$PG_SIN"; espera_pg pg
corre E11.txt "docker exec pg psql -U postgres -c \"SELECT * FROM equipo;\""
# Resolución por nombre dentro de la red
corre E12.txt "docker run --rm --network red-lab postgres:17 pg_isready -h pg"
corre E12.txt "docker run --rm --network red-lab postgres:17 pg_isready -h localhost"
corre E12.txt "docker network inspect red-lab --format '{{range .Containers}}{{.Name}} -> {{.IPv4Address}}{{println}}{{end}}'"
corre E12.txt "docker rm -f pg"
corre E12.txt "docker volume rm datos-lab"
corre E12.txt "docker network rm red-lab"
docker volume prune -f >/dev/null

echo "== Parte 4 =="
corre E13.txt "cat compose.yaml"
corre E13.txt "cat .env.example"
corre E13.txt "grep -n '^\.env' .gitignore"
if [ ! -f .env ]; then   # valores aleatorios propios de esta ejecución; no se imprimen
  {
    echo "DB_USER=agro_admin"
    echo "DB_PASSWORD=$(openssl rand -hex 16)"
    echo "DB_APP_PASSWORD=$(openssl rand -hex 16)"
    echo "DB_MIGRATOR_PASSWORD=$(openssl rand -hex 16)"
    echo "JWT_SECRET=$(openssl rand -hex 32)"
  } > .env
fi
corre E13.txt "git check-ignore -v .env"
set -a; . ./.env; set +a
ADMIN_PASS="$(openssl rand -hex 12)"; export ADMIN_PASS

corre E14.txt "docker compose up -d --build"
espera_sano db; espera_sano api
corre E14.txt "docker compose ps -a"
corre E14.txt "docker compose logs migrate"
corre E14.txt "docker compose logs api"

corre E15.txt 'printf "%s\n%s\n" "$ADMIN_PASS" "$ADMIN_PASS" | docker compose exec -T api python -m agrodecide crear-admin admin@agrodecide.local'
corre E15.txt 'newman run postman/Lab8-Docker.postman_collection.json --env-var "contrasena_admin=$ADMIN_PASS" --reporters cli,json --reporter-json-export '"$SALIDAS"'/newman.json'
corre E15.txt "docker compose exec -T db psql -U \"\$DB_USER\" -d agrodecide -c \"SELECT * FROM prototipo.sensores;\""
[ -n "${CAPTURAS:-}" ] && python3 scripts/lab8/capturas.py adminer "$SALIDAS/E15-adminer.png"

CONSULTA="docker compose exec -T db psql -U \"\$DB_USER\" -d agrodecide -c \"SELECT id, nombre, ubicacion FROM prototipo.sensores;\""
nota E16.txt "=== 1) docker compose down + up: el volumen datos-db se conserva ==="
corre E16.txt "docker compose down"
corre E16.txt "docker volume ls --filter name=datos-db"
corre E16.txt "docker compose up -d"
espera_sano db; espera_sano api
corre E16.txt "$CONSULTA"
nota E16.txt "=== 2) docker compose down -v + up: el volumen se borra y la base queda vacía ==="
corre E16.txt "docker compose down -v"
corre E16.txt "docker volume ls --filter name=datos-db"
corre E16.txt "docker compose up -d"
espera_sano db; espera_sano api
corre E16.txt "$CONSULTA"
corre E16.txt "docker compose exec -T db psql -U \"\$DB_USER\" -d agrodecide -c \"SELECT count(*) AS usuarios FROM prototipo.usuarios;\""
corre E16.txt "docker compose logs db | grep -E 'initdb|01-roles|ready to accept' | tail -6"
docker compose down -v >/dev/null 2>&1
echo "Listo: salidas en $SALIDAS/"
