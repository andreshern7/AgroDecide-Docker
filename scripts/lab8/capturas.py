"""Capturas de navegador para las evidencias del Laboratorio 8 (Playwright).

Uso:
  python3 scripts/lab8/capturas.py pagina URL salida.png
  python3 scripts/lab8/capturas.py adminer salida.png      (usa DB_APP_PASSWORD)
  python3 scripts/lab8/capturas.py vista URL salida.png     (solo la ventana visible)
  python3 scripts/lab8/capturas.py seccion URL "selector" ALTO salida.png
"""
import os
import sys

from playwright.sync_api import sync_playwright


def pagina(page, url, salida):
    page.goto(url, wait_until="networkidle")
    page.screenshot(path=salida, full_page=True)


def vista(page, url, salida):
    page.goto(url, wait_until="networkidle", timeout=90000)
    page.screenshot(path=salida)


def seccion(page, url, selector, alto, salida):
    page.goto(url, wait_until="networkidle", timeout=90000)
    caja = page.locator(selector).first.bounding_box()
    page.screenshot(path=salida, full_page=True,
                    clip={"x": 0, "y": max(caja["y"] - 16, 0), "width": 1280, "height": int(alto)})


def adminer(page, salida):
    page.goto("http://localhost:8081/", wait_until="networkidle")
    page.select_option("select[name='auth[driver]']", "pgsql")
    page.fill("input[name='auth[server]']", "db")
    page.fill("input[name='auth[username]']", "agro")
    page.fill("input[name='auth[password]']", os.environ["DB_APP_PASSWORD"])
    page.fill("input[name='auth[db]']", "agrodecide")
    page.click("input[type='submit']")
    page.wait_for_load_state("networkidle")
    page.goto(
        "http://localhost:8081/?pgsql=db&username=agro&db=agrodecide&ns=prototipo&select=sensores",
        wait_until="networkidle",
    )
    page.screenshot(path=salida, full_page=True)


def main():
    modo = sys.argv[1]
    with sync_playwright() as p:
        navegador = p.chromium.launch()
        page = navegador.new_page(viewport={"width": 1280, "height": 720})
        if modo == "pagina":
            pagina(page, sys.argv[2], sys.argv[3])
        elif modo == "vista":
            page.set_viewport_size({"width": 1280, "height": 900})
            vista(page, sys.argv[2], sys.argv[3])
        elif modo == "seccion":
            page.set_viewport_size({"width": 1280, "height": 900})
            seccion(page, sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5])
        elif modo == "adminer":
            adminer(page, sys.argv[2])
        else:
            raise SystemExit(f"Modo desconocido: {modo}")
        navegador.close()


if __name__ == "__main__":
    main()
