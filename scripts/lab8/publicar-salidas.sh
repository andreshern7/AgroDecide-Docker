#!/usr/bin/env bash
# Copia la carpeta de salidas ($1) a la rama lab8-salidas, en la subcarpeta $2.
# Solo para GitHub Actions: usa GH_TOKEN, GITHUB_REPOSITORY y GITHUB_RUN_ID.
set -euo pipefail
ORIGEN="$(cd "$1" && pwd)"
DESTINO="$2"
TMP="$(mktemp -d)"
cd "$TMP"
git init -q
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git remote add origin "https://x-access-token:${GH_TOKEN}@github.com/${GITHUB_REPOSITORY}.git"
if git fetch -q --depth 1 origin lab8-salidas 2>/dev/null; then
  git checkout -q -B lab8-salidas FETCH_HEAD
else
  git checkout -q --orphan lab8-salidas
fi
rm -rf "$DESTINO"
mkdir -p "$DESTINO"
cp -r "$ORIGEN"/. "$DESTINO"/
echo "https://github.com/${GITHUB_REPOSITORY}/actions/runs/${GITHUB_RUN_ID}" > "$DESTINO/EJECUCION.txt"
date -u +"%Y-%m-%dT%H:%M:%SZ" >> "$DESTINO/EJECUCION.txt"
git add -A
git commit -q -m "Salidas del Laboratorio 8: $DESTINO (ejecución ${GITHUB_RUN_ID})"
git push -q origin HEAD:lab8-salidas
