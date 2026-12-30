#!/usr/bin/env python3
"""Pruebas de Damas y Ajedrez v0.8.2 en el emulador inkemu.
Uso: /tmp/inkvenv/bin/python tools/test_app.py
"""
import time, pathlib, sys
from inkemu import Emu

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = ROOT / "app"
SHOTS = ROOT / "shots"

TOP, SECOND, BOTTOM = (240, 308), (240, 432), (240, 672)
DIFF = {1: (240, 248), 2: (240, 376), 3: (240, 504)}
MENU_BTN, RESTART_BTN = (100, 690), (244, 690)

fails = []
def check(cond, label):
    print(("OK  " if cond else "FAIL") + " " + label)
    if not cond:
        fails.append(label)

def sq(s):
    c = ord(s[0]) - ord('a') + 1
    r = 9 - int(s[1])
    return (65 + (c - 1) * 51, 215 + (r - 1) * 51)

def move(emu, m):
    emu.tap(*sq(m[:2])); emu.tap(*sq(m[2:4]))

def texts(emu):
    return " | ".join(t.get("text", "") for t in emu.texts())

def noerr(emu, label):
    check(emu.errors == [], f"sin errores Lua: {label} {emu.errors}")

# ---------- Menu 3 capas + Ajedrez PvP ----------
emu = Emu(APP, fresh=True, random_seed=7)
# v0.8.0 bilingue: locale del emulador es en -> ingles; selector ES
check("Checkers & Chess" in texts(emu), "locale en: menu en ingles")
emu.save_shot(SHOTS / "37-menu-en-v082.png")
emu.tap(185, 597)  # pastilla ES
check("Damas y Ajedrez" in texts(emu), "selector ES: menu en espanol")
emu.save_shot(SHOTS / "38-menu-es-v082.png")
check("Damas y Ajedrez" in texts(emu), "menu capa 1: titulo")
check("Ajedrez" in texts(emu) and "Damas" in texts(emu), "menu capa 1: juegos")
emu.save_shot(SHOTS / "25-menu-juego-v06.png")
emu.tap(*TOP)  # Ajedrez
check("2 jugadores (PvP)" in texts(emu), "menu capa 2: modo")
emu.save_shot(SHOTS / "26-menu-modo-v06.png")
emu.tap(*SECOND)  # PvC
check("Dificultad de la IA" in texts(emu), "menu capa 3: dificultad")
emu.save_shot(SHOTS / "27-menu-dificultad-v06.png")
emu.tap(*BOTTOM)  # Volver -> modo
check("2 jugadores (PvP)" in texts(emu), "Volver dificultad->modo")
emu.key("back")   # modo -> juegos
check("¿Que quieres jugar?" in texts(emu), "Back modo->juegos")
emu.tap(*TOP); emu.tap(*TOP)  # Ajedrez PvP
check("TURNO: CLARAS" in texts(emu), "ajedrez PvP inicio")
check("Claras 16" in texts(emu) and "Oscuras 16" in texts(emu), "16 vs 16")
check(all(f in texts(emu) for f in "abcdefgh"), "coordenadas a-h visibles")
emu.save_shot(SHOTS / "42-ajedrez-es-v082.png")
noerr(emu, "menu+inicio ajedrez")

# Secuencia: peon doble, caballo, alfil, captura, enroque ambos
for m in ["e2e4", "e7e5", "g1f3", "b8c6", "f1b5", "a7a6", "b5c6", "d7c6"]:
    move(emu, m)
check("Claras 15" in texts(emu) and "Oscuras 15" in texts(emu),
      "captura alfilxcaballo y recaptura peon: 15-15")
move(emu, "e1g1")  # enroque corto claras
check("TURNO: OSCURAS" in texts(emu), "enroque claras aceptado")
for m in ["g8f6", "d2d3", "f8d6", "c1g5", "e8g8"]:  # enroque oscuras
    move(emu, m)
check("TURNO: CLARAS" in texts(emu), "enroque oscuras aceptado")
# Dama y torre se mueven
move(emu, "d1d2"); move(emu, "c8e6")   # dama clara, alfil oscuro
move(emu, "a1d1"); move(emu, "a8d8")   # torres
check("TURNO: CLARAS" in texts(emu), "dama y torre se mueven")
noerr(emu, "ajedrez PvP secuencia")
emu.save_shot(SHOTS / "20-ajedrez-pvp.png")

# ---------- Captura al paso ----------
emu.tap(*RESTART_BTN)
for m in ["e2e4", "a7a6", "e4e5", "d7d5", "e5d6"]:
    move(emu, m)
check("Oscuras 15" in texts(emu), "captura al paso retira el peon: Oscuras 15")
check("TURNO: OSCURAS" in texts(emu), "turno tras al paso")
noerr(emu, "al paso")

# ---------- Coronacion con selector ----------
emu.tap(*RESTART_BTN)
for m in ["a2a4", "b7b5", "a4b5", "a7a6", "b5a6", "g8f6", "a6a7", "f6g8"]:
    move(emu, m)
move(emu, "a7b8")  # captura torre y corona: aparece selector
check("Corona tu peon" in texts(emu), "selector de coronacion visible")
emu.save_shot(SHOTS / "30-ajedrez-coronacion-v07.png")
emu.tap(36 + 52, 302 + 108)  # primera opcion: Dama
check("TURNO: OSCURAS" in texts(emu), "coronacion a dama aplicada")
check("Oscuras 13" in texts(emu), "coronacion capturo torre: Oscuras 13")
noerr(emu, "coronacion")

# ---------- Jaque mate (mate del loco) y ahogado no forzado ----------
emu.tap(*RESTART_BTN)
for m in ["f2f3", "e7e5", "g2g4", "d8h4"]:
    move(emu, m)
check("Jaque mate" in texts(emu), "jaque mate detectado")
check("GANAN LAS OSCURAS" in texts(emu), "banda de mate")
emu.save_shot(SHOTS / "22-ajedrez-mate.png")
noerr(emu, "mate")

# ---------- Ajedrez PvC 3 dificultades + tiempos ----------
for diff, name in [(1, "Tutorial"), (2, "Facil"), (3, "Dificil")]:
    emu.tap(*MENU_BTN)
    emu.tap(*TOP); emu.tap(*SECOND); emu.tap(*DIFF[diff])
    check("TU TURNO" in texts(emu), f"PvC {name} inicio")
    if diff == 1:
        emu.save_shot(SHOTS / "23-ajedrez-pvc-tutorial.png")
    t0 = time.perf_counter()
    move(emu, "e2e4")
    emu.wait(15000)
    dt = (time.perf_counter() - t0) * 1000
    check("TU TURNO" in texts(emu), f"PvC {name}: IA respondio y vuelve tu turno")
    print(f"     tiempo pared intercambio {name}: {dt:.1f} ms")
    if diff == 3:
        # segunda jugada en posicion mas abierta
        t0 = time.perf_counter()
        move(emu, "g1f3"); emu.wait(15000)
        dt = (time.perf_counter() - t0) * 1000
        check("TU TURNO" in texts(emu), "PvC Dificil: segunda respuesta IA")
        print(f"     tiempo pared 2a jugada Dificil: {dt:.1f} ms")
        emu.save_shot(SHOTS / "24-ajedrez-pvc-dificil.png")
    noerr(emu, f"PvC {name}")

# ---------- Regresion Damas PvP y PvC ----------
emu.tap(*MENU_BTN)
emu.tap(*SECOND); emu.tap(*TOP)  # Damas PvP
check("TURNO: CLARAS" in texts(emu), "damas PvP inicio")
emu.save_shot(SHOTS / "43-damas-es-v082.png")
# ficha clara r6c1 -> r5c2 ; oscura r3c6 -> r4c5 (crea captura obligatoria?)
def dsq(r, c):
    return (65 + (c - 1) * 51, 215 + (r - 1) * 51)
emu.tap(*dsq(6, 1)); emu.tap(*dsq(5, 2))
check("TURNO: OSCURAS" in texts(emu), "damas PvP movimiento claras")
emu.tap(*dsq(3, 4)); emu.tap(*dsq(4, 3))
check("Captura obligatoria" in texts(emu), "damas captura obligatoria senalada")
emu.save_shot(SHOTS / "31-damas-captura-v07.png")
emu.tap(*dsq(5, 2)); emu.tap(*dsq(3, 4))  # captura
check("Oscuras 11" in texts(emu), "damas captura retira pieza")
noerr(emu, "damas PvP")

emu.tap(*MENU_BTN)
emu.tap(*SECOND); emu.tap(*SECOND); emu.tap(*DIFF[3])  # Damas PvC Dificil
t0 = time.perf_counter()
emu.tap(*dsq(6, 3)); emu.tap(*dsq(5, 4))
emu.wait(15000)
dt = (time.perf_counter() - t0) * 1000
check("TU TURNO" in texts(emu), "damas PvC Dificil: IA respondio")
print(f"     tiempo pared damas PvC Dificil: {dt:.1f} ms")
noerr(emu, "damas PvC")

# ---------- v0.8.0: flujo completo en ingles ----------
emu.tap(*MENU_BTN)
emu.tap(295, 597)  # pastilla EN
check("Checkers & Chess" in texts(emu), "selector EN: menu en ingles")
emu.tap(*TOP)  # Chess
check("2 players (PvP)" in texts(emu), "EN capa 2: modo")
emu.tap(*SECOND)  # PvC
check("AI difficulty" in texts(emu) and "Easy" in texts(emu)
      and "Hard" in texts(emu), "EN capa 3: dificultad")
emu.save_shot(SHOTS / "39-dificultad-en-v082.png")
emu.tap(*DIFF[2])  # Easy
check("YOUR TURN" in texts(emu), "EN ajedrez PvC inicio")
check("Light 16" in texts(emu) and "Dark 16" in texts(emu), "EN contador")
move(emu, "e2e4"); emu.wait(15000)
check("YOUR TURN" in texts(emu), "EN ajedrez PvC: IA respondio")
emu.save_shot(SHOTS / "40-ajedrez-en-v082.png")
noerr(emu, "EN ajedrez PvC")
emu.tap(*MENU_BTN)
emu.tap(*SECOND); emu.tap(*TOP)  # Checkers PvP
check("TURN: LIGHT" in texts(emu), "EN damas PvP inicio")
emu.tap(*dsq(6, 1)); emu.tap(*dsq(5, 2))
check("TURN: DARK" in texts(emu), "EN damas movimiento")
emu.tap(*dsq(3, 4)); emu.tap(*dsq(4, 3))
check("Capture is mandatory" in texts(emu), "EN captura obligatoria")
emu.save_shot(SHOTS / "41-damas-en-v082.png")
noerr(emu, "EN damas PvP")
# persistencia del idioma elegido
emu2 = Emu(APP, state_dir=str(emu.state_dir))
check("Checkers & Chess" in texts(emu2), "idioma EN persistido en state")
noerr(emu2, "persistencia idioma")

print()
if fails:
    print(f"{len(fails)} FALLOS:"); [print(" -", f) for f in fails]
    sys.exit(1)
print("TODAS LAS PRUEBAS PASARON")
