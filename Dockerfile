# Imagen del backend de AgroDecide (Laboratorio 8 · Docker)
# Equivalente en Python del Dockerfile de dos etapas del taller:
#   Java eclipse-temurin:21-jdk / 21-jre  ->  Python python:3.12 / python:3.12-slim

# Etapa 1: construir con la imagen completa (compiladores, cabeceras, pip)
FROM python:3.12 AS build
WORKDIR /app
COPY . .
RUN pip install --no-cache-dir --prefix=/install -r requirements-2.0.txt \
 && python -m compileall -q agrodecide backend   # las pruebas ya corren en CI

# Etapa 2: ejecutar solo con la imagen mínima
FROM python:3.12-slim
WORKDIR /app
RUN useradd --system --uid 1001 app \
 && mkdir -p /app/datos && chown app /app/datos   # no ejecutar como root
COPY --from=build /install /usr/local
COPY --from=build /app/agrodecide ./agrodecide
COPY --from=build /app/backend ./backend
COPY --from=build /app/alembic ./alembic
COPY --from=build /app/alembic.ini /app/openapi.yaml ./
COPY --from=build /app/database ./database
ENV AGRODECIDE_HOST=0.0.0.0 \
    AGRODECIDE_DB_PATH=/app/datos/agrodecide.sqlite3 \
    PYTHONUNBUFFERED=1
USER app
EXPOSE 8080
ENTRYPOINT ["python", "-m", "agrodecide"]
CMD ["servir", "--puerto", "8080"]
