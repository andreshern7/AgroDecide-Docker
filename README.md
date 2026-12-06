# AgroDecide · Prototipo 2

AgroDecide es un proyecto académico de Ingeniería de Software II en la Universidad Nacional de Colombia, sede Bogotá. La API prototipo administra sensores y mediciones de humedad del suelo, con autenticación JWT y autorización por roles, y un cliente web que consume la API. El [informe académico](docs/ENTREGA_PROTOTIPO_1.md) documenta el diseño para previsiones de humedad y precios, consultas agrícolas y un asistente local.

Entregables del Prototipo 2: [depuración con breakpoints](docs/breakpoints.md), [mejoras desde el P1](docs/mejoras-p1.md), [reporte de cobertura](docs/cobertura/README.md), [coordinación de entrega](docs/entrega-p2.md) y [tabla de trazabilidad](docs/trazabilidad.md).

[Repositorio de entrega](https://github.com/JuanDiegoMT/Ingesof2)

> **Laboratorio 8 · Docker.** Este repositorio es la copia (con historial) del proyecto del equipo que usa Jorge Andrés Hernández García para el Laboratorio 8: Dockerfile de dos etapas, `compose.yaml` con PostgreSQL y publicación de la imagen en GitHub Container Registry.

**Integrantes**
- Juan Diego Mendoza Torres
- Sergio Tovar Vásquez
- Oscar Daniel Aguas Quiroz
- Nicolás Arturo Jaramillo Garrido
- Jorge Andrés Hernández García

## Ejecutar con Docker Compose (recomendado)

Solo necesita **Docker** (Docker Desktop en Windows/macOS o Docker Engine en Linux). No hace falta instalar Python ni PostgreSQL.

```bash
git clone https://github.com/andreshern7/AgroDecide-Docker.git
cd AgroDecide-Docker
cp .env.example .env        # en Windows PowerShell: Copy-Item .env.example .env
# edite .env y cambie las contraseñas y JWT_SECRET (openssl rand -hex 32)
docker compose up -d --build
docker compose ps           # db "healthy", migrate "Exited (0)", api "healthy"
curl -i http://localhost:8080/api/v1/salud
```

Cree la cuenta administradora (pide la contraseña dos veces, de 12 a 128 caracteres):

```bash
docker compose exec api python -m agrodecide crear-admin admin@agrodecide.local
```

| Servicio | Qué hace | URL en su equipo |
| --- | --- | --- |
| `db` | PostgreSQL 17 con los datos en el volumen `datos-db`; al iniciar por primera vez crea los roles `agro` y `agro_migrator` | (interno, puerto 5432 de la red de Compose) |
| `migrate` | Aplica el esquema con `alembic upgrade head` usando `agro_migrator` y termina | — |
| `api` | Backend de AgroDecide sobre PostgreSQL con el rol `agro` | http://localhost:8080/api/v1/salud |
| `adminer` | Interfaz web de la base (Sistema: PostgreSQL, Servidor: `db`, Usuario: `agro`, Base: `agrodecide`) | http://localhost:8081 |
| `web` | Cliente web estático servido con `nginx:alpine` | http://localhost:8082 |

Flujo principal en Postman: importe [postman/Lab8-Docker.postman_collection.json](postman/Lab8-Docker.postman_collection.json), ponga `contrasena_admin` y ejecute inicio de sesión y creación de sensor.

Comandos útiles:

```bash
docker compose logs api     # registros de la API
docker compose down         # detiene y borra contenedores; los datos siguen en el volumen
docker compose down -v      # además borra el volumen datos-db: la base vuelve a quedar vacía
```

La imagen publicada de cada versión etiquetada (`v*`) está en GitHub Container Registry y se ejecuta sin clonar el repositorio:

```bash
docker run -d -p 8080:8080 -e AGRODECIDE_JWT_SECRET=$(openssl rand -hex 32) ghcr.io/andreshern7/agrodecide-docker:v0.8.0
curl -i http://localhost:8080/api/v1/salud
```

Sin `AGRODECIDE_DB_BACKEND=postgres`, el contenedor usa SQLite interno (útil para probar la imagen sola).

## Tecnologías

- Python 3.11 o posterior y servidor WSGI de la biblioteca estándar.
- SQLite embebido, con una base local y restricciones relacionales.
- Argon2id mediante la biblioteca del sistema `libargon2` o, como respaldo, el paquete `argon2-cffi`.
- JWT HS256, OpenAPI 3.0.3 y colección Postman 2.1.
- Cliente web en HTML/CSS/JavaScript (sin framework), con pruebas en Node.js.

## Ejecutar el backend en local

Desde el directorio que contiene este README, compruebe los requisitos.

```bash
python3 --version
python3 -c 'from ctypes.util import find_library; print(find_library("argon2"))'
```

Si la segunda instrucción imprime `None`, instale el paquete de su distribución que proporciona `libargon2`. Por ejemplo, Fedora utiliza `libargon2` y Debian/Ubuntu utilizan `libargon2-1`. La API usa un archivo SQLite y no requiere un proceso de base de datos aparte.

Configure el entorno de la sesión y arranque el servidor.

```bash
export AGRODECIDE_JWT_SECRET="$(openssl rand -hex 32)"
export AGRODECIDE_DB_PATH=agrodecide.sqlite3
export AGRODECIDE_CORS_ORIGINS=http://127.0.0.1:8080
python3 -m agrodecide crear-admin admin@example.invalid
python3 -m agrodecide servir
```

El comando `crear-admin` solicita dos veces la contraseña y requiere entre 12 y 128 caracteres. La cuenta persiste en el archivo SQLite. Ejecute el comando una sola vez por cuenta y ejecute el servidor con la misma ruta de base de datos. La API queda disponible en `http://127.0.0.1:8000`. Use `servir --puerto 8081` si 8000 está ocupado y ajuste `base_url` en la colección.

| Variable | Función | Ejemplo |
| --- | --- | --- |
| `AGRODECIDE_JWT_SECRET` | Clave de firma requerida, de al menos 32 bytes. | Genere un valor aleatorio con `openssl rand -hex 32`. |
| `AGRODECIDE_DB_PATH` | Ruta a un archivo local SQLite en un directorio escribible. | `agrodecide.sqlite3` |
| `AGRODECIDE_CORS_ORIGINS` | Orígenes exactos separados por comas. Vacío desactiva acceso desde otros orígenes en navegador. | `http://127.0.0.1:8080` |

[Plantilla de variables](.env.example). El proceso lee variables exportadas en el entorno. Use HTTP únicamente para las pruebas en loopback. Los pasos previstos para una exposición por red están en la sección 4(f) del informe.

## API, pruebas y prototipos de interfaz

- [Contrato OpenAPI](openapi.yaml) y [descarga desde la API en ejecución](http://127.0.0.1:8000/openapi.yaml).
- [Colección Postman](postman/AgroDecide.postman_collection.json). Importe el archivo, configure `base_url` y los valores locales `correo_admin` y `contrasena_admin` de una cuenta creada por CLI. Ejecute toda la colección en orden, con una base desechable. Los recursos de prueba se eliminan al final y la cuenta agricultora aleatoria queda en dicha base.
- [Wireframes adaptables](docs/wireframes.html). Abra el archivo en el navegador para consultar los diseños web y móvil identificados en cada pantalla. El enlace público de solo lectura está pendiente.
- GitHub Projects · Enlace pendiente de creación o confirmación por el equipo.

[Resultados y pasos de verificación](docs/EVIDENCIA_API.md).

## Ejecutar el cliente web en local

El cliente vive en `frontend/`. La URL del backend se lee de `frontend/js/config.js`
(variable `BACKEND_URL`, por defecto `http://127.0.0.1:8000`); para cambiarla sin
tocar el código, defina `window.AGRO_BACKEND_URL` antes de cargar los scripts.

Con el backend ya corriendo, sirva los archivos estáticos desde otra terminal y
abra el navegador en el origen autorizado por `AGRODECIDE_CORS_ORIGINS`.

```bash
cd frontend
python3 -m http.server 8080   # en Windows: py -m http.server 8080
# abra http://127.0.0.1:8080/index.html
```

El origen `http://127.0.0.1:8080` debe coincidir con `AGRODECIDE_CORS_ORIGINS`
del backend. El token JWT se guarda en memoria del navegador, nunca en disco ni
en el repositorio.

## Pruebas

Requisitos de las pruebas: `python3 -m pip install argon2-cffi coverage` (si falta
`libargon2` del sistema) y Node.js 20 o posterior.

Un solo comando ejecuta **todas** las pruebas del backend (unitarias de dominio,
dobles de casos de uso e integración WSGI con SQLite temporal):

```bash
python3 -m unittest discover -s tests -v   # en Windows: py -m unittest discover -s tests -v
```

Las pruebas de integración sobre PostgreSQL (`tests/integracion/`) se **saltan**
automáticamente si `psycopg` no está instalado o no hay un servidor PostgreSQL
configurado; para ejecutarlas, vea [docs/implementation/ADAPTADOR_POSTGRES.md](docs/implementation/ADAPTADOR_POSTGRES.md).

Las pruebas del cliente (Node.js, sin red, con dobles de `fetch`). Las comillas
son necesarias para que el patrón funcione igual en Bash, Git Bash y PowerShell:

```bash
node --test "frontend/tests/*.test.js"
```

## Cobertura

Un comando genera la medición, el resumen en consola y el reporte HTML:

```bash
python3 -m coverage run --source=agrodecide -m unittest discover -s tests && python3 -m coverage report -m && python3 -m coverage html -d docs/cobertura/html
```

En Windows reemplace `python3` por `py`. El reporte queda en
`docs/cobertura/html/index.html`. Dominio y aplicación superan el 70 % exigido
(97 % y 98 %). Detalles, cifras por módulo y análisis en
[docs/cobertura/README.md](docs/cobertura/README.md).

## Nota de compatibilidad: Argon2id sin libargon2 del sistema

El hash de contraseñas usa Argon2id. Por defecto el backend carga la
biblioteca del sistema `libargon2` mediante `ctypes`. En equipos donde esa
biblioteca no está instalada (habitualmente Windows), antes fallaba el
arranque con `RuntimeError: Se requiere la biblioteca del sistema libargon2`.

Ahora el backend usa un **respaldo** automático: si `libargon2` del sistema
no está disponible, emplea el paquete de Python
[`argon2-cffi`](https://pypi.org/project/argon2-cffi/), que trae la
implementación compilada. La selección es automática en
`agrodecide/seguridad.py::crear_hash_argon2()`:

1. Si `libargon2` del sistema existe, se usa esa (comportamiento original, sin cambios).
2. Si no, se usa `argon2-cffi` con los mismos parámetros de coste.
3. Si no hay ninguna de las dos, se lanza un error explicando ambas opciones.

Para habilitar el respaldo en un equipo sin `libargon2`:

```bash
python3 -m pip install argon2-cffi
```

En Linux con `libargon2` instalado no se requiere `argon2-cffi` y el
comportamiento es idéntico al anterior. Los hashes generados por una u otra
ruta son del mismo formato `$argon2id$...` y compatibles entre entornos.
