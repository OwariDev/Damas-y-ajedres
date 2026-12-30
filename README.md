# Damas y Ajedrez / Checkers & Chess

**v0.8.2** · InkApp (`.xtapp`) en Lua para la **Xteink X4 Pro** (firmware stock XTOS Licorice). Damas y ajedrez bilingüe ES/EN, todo dibujado con código —tablero, piezas, menús e iconos— sin imágenes, para que el paquete pese poco y se lea perfecto en tinta electrónica.

Bilingual checkers & chess for the **Xteink X4 Pro** (stock XTOS Licorice), as a Lua InkApp (`.xtapp`). Everything is drawn in code — board, pieces, menus and icons — with no images, so the package stays tiny and readable on the 1-bit e-ink screen.

![Menu](publish/screenshots/es-1-menu.png) ![Ajedrez](publish/screenshots/es-2-ajedrez.png) ![Damas](publish/screenshots/es-3-damas.png)

## Características / Features

- **Menú en 3 capas / 3-layer menu**: juego → modo (PvP/PvC) → dificultad.
- **Damas 8×8 / Checkers 8×8**: captura obligatoria (también hacia atrás), capturas múltiples, coronación, marcadores de piezas que pueden capturar.
- **Ajedrez completo / Full chess**: movimientos legales, jaque, mate, ahogado, enroque, captura al paso, selector de coronación, tablas por 50 movimientos y material insuficiente, coordenadas a-h/1-8.
- **Mini IA, 3 dificultades / Mini AI, 3 difficulties**: Tutorial (suave + jugada sugerida), Fácil (heurística de un movimiento), Difícil (minimax alfa-beta ajustado para nunca congelar el lector).
- **Bilingüe ES/EN**: sigue el idioma del lector (`ctx.i18n.locale`), selector manual ES/EN en la primera pantalla, se recuerda entre sesiones.
- Banda de turno, destinos legales marcados, contador de piezas, último movimiento resaltado.

## Instalación / Install

1. Descarga `damas.xtapp` / Download `damas.xtapp`.
2. Conecta el lector por USB y copia `damas.xtapp` a la raíz de la microSD. / Connect the reader in USB mode and copy `damas.xtapp` to the microSD root.
3. Expulsa, abre **All Files** con el filtro **All**, toca `damas.xtapp` y confirma **Install**. / Eject, open **All Files** with the **All** filter, tap `damas.xtapp` and confirm **Install**.
4. Ábrelo desde **≡ → Ink App**. / Open it from **≡ → Ink App**.

Las actualizaciones se instalan encima y conservan los ajustes; no desinstales primero. / Updates install over the app and keep its settings; do not uninstall first.

## Compilar desde el código / Build from source

La app es `app/manifest.json` + `app/index.lua` (+ `app/icon.png`). El código del juego es el Lua; los JSON son solo metadatos. Empaqueta con la herramienta comunitaria [xtpack](https://github.com/omer-faruq-xteink/touch-licorice-apps):

The app is `app/manifest.json` + `app/index.lua` (+ `app/icon.png`). The game code is the Lua; the JSON files are just metadata. Package it with the community [xtpack](https://github.com/omer-faruq-xteink/touch-licorice-apps) tool:

```
python3 xtpack.py app -o dist/damas.xtapp
```

Pruebas en el emulador [inkemu](https://ermakov-oleg.github.io/inkemu/docs/): `python3 tools/test_app.py` (requiere inkemu instalado).

## Licencia / License

MIT

## Binarios pendientes / Pending binaries

El icono (`app/icon.png`, `publish/icon-512.png`), las capturas (`publish/screenshots/`) y el paquete compilado (`dist/damas.xtapp`) todavía no están en este repo: se subirán en una segunda pasada. El código fuente completo está en `app/index.lua` y se puede empaquetar como se indica abajo.

The icon (`app/icon.png`, `publish/icon-512.png`), screenshots (`publish/screenshots/`) and compiled package (`dist/damas.xtapp`) are not in this repo yet: they will be added in a second pass. The full source is in `app/index.lua` and can be packaged as shown below.
