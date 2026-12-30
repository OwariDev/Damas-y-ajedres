-- Damas y Ajedrez para InkApp (Xteink X4 Pro, 480x800) v0.8.2
-- Todo dibujado con codigo: rectangulos, circulos, poligonos, patrones
-- y texto. Sin imagenes. Menu en 3 capas: juego, modo PvP/PvC y
-- dificultad Tutorial/Facil/Dificil.
-- Reglas: movimientos diagonales de 1 casilla, captura obligatoria,
-- captura multiple en el mismo turno, coronacion al llegar al fondo.
-- La dama (rey) se mueve 1 casilla en cualquier diagonal (no voladora).
-- Ajedrez completo: jaque, mate, ahogado, enroque, captura al paso y
-- coronacion con selector; piezas dibujadas a puro codigo.
-- Dificultades: Tutorial (IA casi aleatoria + jugada sugerida al jugador),
-- Facil (heuristica de 1 jugada), Dificil (minimax alfa-beta de profundidad
-- 4 con tope duro de nodos y busqueda troceada con ctx:after, para no
-- bloquear el hilo Lua: en v0.3.0 la profundidad 6 hizo que el firmware
-- cerrara la app por tardar demasiado en responder).

local W, H = 480, 800
local BX, BY, CELL = 40, 190, 51          -- tablero 408x408
local BTN_Y, BTN_H = 662, 56

-- Piezas: 0 vacio, 1 claras (abajo), 2 oscuras (arriba), +2 si es dama
local board, turn, sel, legal, winner, msg
local must_continue = false
local screen = "games"                    -- "games" | "mode" | "difficulty" | "game"
local game_kind = "damas"                 -- "damas" | "ajedrez"
local back_consumed = false               -- up de Back ya respondido en down
local mode = "pvp"                        -- "pvp" | "pvc"
local difficulty = 2                      -- 1 Tutorial, 2 Facil, 3 Dificil
local DIFF_NAMES = {"Tutorial", "Fácil", "Difícil"}

----------------------------------------------------------------------
-- Bilingue ES/EN (v0.8.0): el idioma sigue a ctx.i18n.locale del
-- lector (en -> ingles; es u otro -> espanol por defecto) y el
-- selector ES/EN de la primera pantalla lo fija a mano, guardado
-- en ctx.state. Los textos viven en espanol en el codigo y tr()
-- los traduce al dibujar.
----------------------------------------------------------------------
local lang = "es"
local EN = {
  ["Fácil"] = "Easy", ["Difícil"] = "Hard",
  ["Tu turno: toca una clara"] = "Your turn: tap a light piece",
  ["Toca una pieza clara"] = "Tap a light piece",
  ["Toca una pieza oscura"] = "Tap a dark piece",
  ["¡Ganaste!"] = "You win!", ["Gana la IA"] = "AI wins",
  ["Ganan las claras"] = "Light wins",
  ["Ganan las oscuras"] = "Dark wins",
  ["Pensando..."] = "Thinking...",
  ["¡Captura obligatoria!"] = "Capture is mandatory!",
  ["¡Sigue capturando!"] = "Keep capturing!",
  ["Sigue capturando con esa pieza"] = "Keep capturing with it",
  ["Esa no: usa las marcadas !"] = "Not that one: use a ! piece",
  ["Esa pieza no puede moverse"] = "That piece cannot move",
  ["¡Jaque mate! Ganaste"] = "Checkmate! You win",
  ["¡Jaque mate! Gana la IA"] = "Checkmate! AI wins",
  ["¡Jaque mate! Ganan las claras"] = "Checkmate! Light wins",
  ["¡Jaque mate! Ganan las oscuras"] = "Checkmate! Dark wins",
  ["Rey ahogado: tablas"] = "Stalemate: draw",
  ["Tablas: regla de 50 jugadas"] = "Draw: 50-move rule",
  ["Tablas: material insuficiente"] = "Draw: insufficient material",
  ["¡Jaque! Defiende tu rey"] = "Check! Defend your king",
  ["¡Jaque a las claras!"] = "Check on Light!",
  ["¡Jaque a las oscuras!"] = "Check on Dark!",
  ["Corona tu peon: elige pieza"] = "Promote: choose a piece",
  ["Corona tu peon"] = "Promote your pawn",
  ["IA tranquila y jugada sugerida"] = "Gentle AI + suggested move",
  ["IA heurística de una jugada"] = "One-move heuristic AI",
  ["IA que piensa varias jugadas"] = "Thinks several moves ahead",
  ["Dama"] = "Queen", ["Torre"] = "Rook",
  ["Alfil"] = "Bishop", ["Caballo"] = "Knight",
  ["Claras"] = "Light", ["Oscuras"] = "Dark",
  ["Reiniciar"] = "Restart", ["Salir"] = "Exit", ["Volver"] = "Back",
  ["Ajedrez"] = "Chess", ["Damas"] = "Checkers",
  ["Damas y Ajedrez"] = "Checkers & Chess",
  ["TABLAS"] = "DRAW", ["¡GANASTE!"] = "YOU WIN!",
  ["GANA LA IA"] = "AI WINS",
  ["GANAN LAS CLARAS"] = "LIGHT WINS",
  ["GANAN LAS OSCURAS"] = "DARK WINS",
  ["TU TURNO"] = "YOUR TURN", ["TURNO DE LA IA"] = "AI'S TURN",
  ["TURNO: CLARAS"] = "TURN: LIGHT", ["TURNO: OSCURAS"] = "TURN: DARK",
  ["Toca la pieza de coronacion"] = "Tap the promotion piece",
  ["Reiniciar o Menu: otra partida"] = "Restart or Menu: new game",
  ["La IA esta pensando..."] = "The AI is thinking...",
  ["Sugerencia: pieza ? al doble anillo"] = "Hint: ? piece to the double ring",
  ["Toca un destino marcado"] = "Tap a marked destination",
  ["Toca tu pieza y luego su destino"] = "Tap a piece, then its destination",
  ["Toca un destino marcado para seguir"] =
    "Tap a marked square to continue",
  ["Solo se mueven las piezas con !"] = "Only ! pieces can move",
  ["¿Que quieres jugar?"] = "What do you want to play?",
  ["Dos clásicos de tablero, a puro código"] =
    "Two board classics, drawn in code",
  ["Jaque, enroque, coronación"] = "Check, castling, promotion",
  ["Captura obligatoria"] = "Mandatory captures",
  ["PvP en el lector o PvC vs la mini IA"] = "PvP on the reader or PvC vs mini AI",
  ["¿Como quieres jugar?"] = "How do you want to play?",
  ["En PvC juegas Claras y mueves primero"] = "In PvC you play Light and move first",
  ["2 jugadores (PvP)"] = "2 players (PvP)",
  ["En el mismo lector"] = "On the same reader",
  ["Contra la IA (PvC)"] = "Against the AI (PvC)",
  ["Mini IA, tres dificultades"] = "Mini AI, three difficulties",
  ["Elige modo para empezar la partida"] = "Choose a mode to start the game",
  ["Dificultad de la IA"] = "AI difficulty",
  ["Juegas Claras y mueves primero"] = "You play Light and move first",
}
local function tr(t)
  if lang == "en" and t then return EN[t] or t end
  return t
end
-- Idioma efectivo: eleccion manual guardada, o locale del lector
local function detect_lang(ctx)
  local saved = ctx.state and ctx.state.lang
  if saved == "es" or saved == "en" then lang = saved return end
  local loc = ctx.i18n and ctx.i18n.locale
  if type(loc) == "string" and loc:sub(1, 2) == "en" then
    lang = "en"
  else
    lang = "es"
  end
end
local function set_lang(ctx, l)
  lang = l
  if ctx.state then
    ctx.state.lang = l
    if ctx.save_state then pcall(function() ctx:save_state() end) end
  end
  ctx:invalidate("full")
end
----------------------------------------------------------------------
-- Texto que cabe (v0.8.1): en hardware real la fuente rinde mas
-- ancha que en el emulador y varios textos se salian de su
-- contenedor. draw_fit mide con font:measure(s) (API real) con un
-- margen de seguridad del 8% (la negrita puede no medirse) y baja
-- de tamano large->medium->small hasta que el texto cabe en max_w.
----------------------------------------------------------------------
local FONT_ORDER = {"large", "medium", "small"}
local function text_width(font, t)
  if font and font.measure then
    local ok, w = pcall(function() return font:measure(t) end)
    if ok and type(w) == "number" and w > 0 then return w end
  end
  return #t * 12  -- respaldo conservador (bytes, acentos cuentan doble)
end
local function draw_fit(ctx, g, cx, y, t, level, max_w, opts)
  opts = opts or {}
  local start = (level == "large" and 1) or (level == "medium" and 2) or 3
  local chosen = 3
  for i = start, 3 do
    if text_width(ctx.fonts[FONT_ORDER[i]], t) * 1.08 <= max_w then
      chosen = i break
    end
  end
  g:text(cx, y + (chosen - start) * 3, t,
         {font = ctx.fonts[FONT_ORDER[chosen]], align = "center",
          bold = opts.bold, color = opts.color})
end
local ai_pending = false
local ai_token = 0                        -- invalida pasos de IA programados
local ai_search = nil                     -- busqueda Dificil troceada en curso

local function inside(r, c) return r >= 1 and r <= 8 and c >= 1 and c <= 8 end
local function side_of(p) if p == 0 then return 0 elseif p % 2 == 1 then return 1 else return 2 end end
local function is_king(p) return p >= 3 end
local function other(side) return (side == 1) and 2 or 1 end

----------------------------------------------------------------------
-- Motor de reglas sobre un tablero cualquiera b (sirve para la IA)
----------------------------------------------------------------------

local DIAG = {{-1,-1},{-1,1},{1,-1},{1,1}}

-- Capturas y pasos de una pieza en b, en una sola pasada.
-- Listas de {fr,fc,r,c,cap_r,cap_c}
local function piece_moves(b, r, c)
  local p = b[r][c]
  if p == 0 then return {}, {} end
  local side = side_of(p)
  -- Capturas: en cualquier diagonal, tambien hacia atras (regla clasica)
  local caps = {}
  for _, d in ipairs(DIAG) do
    local mr, mc = r + d[1], c + d[2]
    local lr, lc = r + 2*d[1], c + 2*d[2]
    if inside(lr, lc) and b[lr][lc] == 0 then
      local mid = b[mr][mc]
      if mid ~= 0 and side_of(mid) ~= side then
        caps[#caps+1] = {fr = r, fc = c, r = lr, c = lc, cap_r = mr, cap_c = mc}
      end
    end
  end
  local dirs
  if is_king(p) then dirs = DIAG
  elseif side == 1 then dirs = {{-1,-1},{-1,1}}   -- claras suben
  else dirs = {{1,-1},{1,1}} end                  -- oscuras bajan
  local steps = {}
  for _, d in ipairs(dirs) do
    local nr, nc = r + d[1], c + d[2]
    if inside(nr, nc) and b[nr][nc] == 0 then
      steps[#steps+1] = {fr = r, fc = c, r = nr, c = nc}
    end
  end
  return caps, steps
end

-- Movimientos de una pieza en b (capturas si las hay o si se piden)
local function moves_on(b, r, c, captures_only)
  local caps, steps = piece_moves(b, r, c)
  if captures_only or #caps > 0 then return caps end
  return steps
end

-- Todos los movimientos legales de un lado. Si only={r,c}, solo las
-- capturas de esa pieza (continuacion de captura multiple).
-- La captura obligatoria se aplica aqui: si hay captura, solo capturas.
local function gen_moves(b, side, only)
  if only then return moves_on(b, only.r, only.c, true) end
  local caps, steps = {}, {}
  for r = 1, 8 do for c = 1, 8 do
    if side_of(b[r][c]) == side then
      local pc, ps = piece_moves(b, r, c)
      for _, m in ipairs(pc) do caps[#caps+1] = m end
      for _, m in ipairs(ps) do steps[#steps+1] = m end
    end
  end end
  if #caps > 0 then return caps end
  return steps
end

-- Aplica m en b; devuelve datos para deshacer y si corono
local function apply_b(b, m)
  local p = b[m.fr][m.fc]
  local undo = {p = p, cap = 0}
  b[m.fr][m.fc] = 0
  if m.cap_r then undo.cap = b[m.cap_r][m.cap_c] b[m.cap_r][m.cap_c] = 0 end
  local crowned = false
  if not is_king(p) and ((side_of(p) == 1 and m.r == 1) or (side_of(p) == 2 and m.r == 8)) then
    p = p + 2
    crowned = true
  end
  b[m.r][m.c] = p
  return undo, crowned
end

local function undo_b(b, m, undo)
  b[m.r][m.c] = 0
  b[m.fr][m.fc] = undo.p
  if m.cap_r then b[m.cap_r][m.cap_c] = undo.cap end
end

-- Tras aplicar m: ¿sigue el mismo lado capturando con esa pieza?
local function continuation(b, m, crowned)
  if m.cap_r and not crowned then
    local more = moves_on(b, m.r, m.c, true)
    if #more > 0 then return more end
  end
  return nil
end

local function count_on(b, side)
  local n = 0
  for r = 1, 8 do for c = 1, 8 do
    if side_of(b[r][c]) == side then n = n + 1 end
  end end
  return n
end

----------------------------------------------------------------------
-- Mini IA (juega Oscuras, lado 2)
----------------------------------------------------------------------

-- Evaluacion desde la perspectiva de la IA: material + coronas + avance
local function eval_b(b)
  local score = 0
  for r = 1, 8 do for c = 1, 8 do
    local p = b[r][c]
    if p ~= 0 then
      local v = is_king(p) and 300 or 100
      if not is_king(p) then
        if side_of(p) == 2 then v = v + r * 4 else v = v + (9 - r) * 4 end
      end
      if c >= 3 and c <= 6 and r >= 3 and r <= 6 then v = v + 6 end
      if side_of(p) == 2 then score = score + v else score = score - v end
    end
  end end
  return score
end

-- Tope duro de nodos por jugada de la IA. En v0.3.0 eran 70,000 con
-- profundidad 6 y el firmware cerro la app por tardar demasiado.
-- Ahora: profundidad total 4, tope bajo y busqueda troceada por
-- movimiento raiz con ctx:after (ver ai_step), de modo que ningun
-- tramo sincrono pasa de una fraccion de segundo en hardware.
local nodes, NODE_LIMIT = 0, 6000
local AI_DEPTH = 4   -- pliegues totales, incluido el movimiento raiz

local function minimax(b, depth, alpha, beta, side, only)
  nodes = nodes + 1
  if depth == 0 or nodes > NODE_LIMIT then return eval_b(b) end
  local moves = gen_moves(b, side, only)
  if #moves == 0 then
    -- Sin movimientos pierde el lado en turno; premia ganar antes
    if side == 2 then return -99999 - depth else return 99999 + depth end
  end
  if side == 2 then
    local best = -math.huge
    for _, m in ipairs(moves) do
      local undo, crowned = apply_b(b, m)
      local v
      if continuation(b, m, crowned) then
        v = minimax(b, depth - 1, alpha, beta, 2, {r = m.r, c = m.c})
      else
        v = minimax(b, depth - 1, alpha, beta, 1, nil)
      end
      undo_b(b, m, undo)
      if v > best then best = v end
      if best > alpha then alpha = best end
      if alpha >= beta then break end
    end
    return best
  else
    local best = math.huge
    for _, m in ipairs(moves) do
      local undo, crowned = apply_b(b, m)
      local v
      if continuation(b, m, crowned) then
        v = minimax(b, depth - 1, alpha, beta, 1, {r = m.r, c = m.c})
      else
        v = minimax(b, depth - 1, alpha, beta, 2, nil)
      end
      undo_b(b, m, undo)
      if v < best then best = v end
      if best < beta then beta = best end
      if alpha >= beta then break end
    end
    return best
  end
end

-- Puntaje heuristico de 1 jugada de m para el lado `side`
-- (la evaluacion es desde la perspectiva de la IA, lado 2).
local function heuristic_score(m, side)
  local undo, crowned = apply_b(board, m)
  local s = eval_b(board)
  if side == 1 then s = -s end
  if continuation(board, m, crowned) then
    s = s + 60
  else
    local opp = gen_moves(board, other(side), nil)
    if #opp > 0 and opp[1].cap_r then s = s - 70 end
  end
  undo_b(board, m, undo)
  return s
end

-- Elige un movimiento de la IA entre moves (ya legales, captura obligatoria
-- incluida) para Tutorial y Facil. Dificil se busca troceado en ai_step.
local function ai_choose(moves)
  if difficulty == 1 then
    -- Tutorial: casi aleatoria (la captura ya viene impuesta por las reglas)
    return moves[math.random(#moves)]
  else
    -- Facil: heuristica de 1 jugada con un poco de ruido
    local best, best_score = moves[1], -math.huge
    for _, m in ipairs(moves) do
      local s = heuristic_score(m, 2) + math.random(0, 8)
      if s > best_score then best, best_score = m, s end
    end
    return best
  end
end

-- Jugada sugerida al jugador en Tutorial (heuristica de 1 jugada)
local function tutorial_hint()
  local moves = gen_moves(board, 1, nil)
  if #moves == 0 then return nil end
  local best, best_score = moves[1], -math.huge
  for _, m in ipairs(moves) do
    local s = heuristic_score(m, 1)
    if s > best_score then best, best_score = m, s end
  end
  return best
end

-- Evalua UN movimiento raiz de la busqueda Dificil (un tramo sincrono
-- corto: minimax de AI_DEPTH-1 pliegues bajo ese movimiento).
local function ai_eval_root(search, m)
  local undo, crowned = apply_b(board, m)
  local v
  if continuation(board, m, crowned) then
    v = minimax(board, AI_DEPTH - 1, search.alpha, math.huge, 2,
                {r = m.r, c = m.c})
  else
    v = minimax(board, AI_DEPTH - 1, search.alpha, math.huge, 1, nil)
  end
  undo_b(board, m, undo)
  return v
end

----------------------------------------------------------------------
-- Estado de la partida e interfaz
----------------------------------------------------------------------

local function new_game()
  board = {}
  for r = 1, 8 do
    board[r] = {}
    for c = 1, 8 do
      local p = 0
      if (r + c) % 2 == 1 then
        if r <= 3 then p = 2 elseif r >= 6 then p = 1 end
      end
      board[r][c] = p
    end
  end
  turn, sel, legal, winner = 1, nil, {}, nil
  must_continue, ai_pending = false, false
  ai_search = nil
  ai_token = ai_token + 1
  msg = (mode == "pvc") and "Tu turno: toca una clara" or "Toca una pieza clara"
end

local function any_capture(side)
  for r = 1, 8 do for c = 1, 8 do
    if side_of(board[r][c]) == side and #moves_on(board, r, c, true) > 0 then return true end
  end end
  return false
end

local function capturers(side)
  local list = {}
  for r = 1, 8 do for c = 1, 8 do
    if side_of(board[r][c]) == side and #moves_on(board, r, c, true) > 0 then
      list[#list + 1] = {r = r, c = c}
    end
  end end
  return list
end

local ai_step  -- forward

local function schedule_ai(ctx, token, delay)
  local ok = pcall(function()
    ctx:after(delay or 350,
              function() if token == ai_token then ai_step(ctx, token) end end)
  end)
  if not ok then ai_step(ctx, token) end  -- sin temporizador: directo
end

local function end_turn(ctx)
  sel, legal, must_continue = nil, {}, false
  turn = other(turn)
  if count_on(board, turn) == 0 or #gen_moves(board, turn, nil) == 0 then
    winner = other(turn)
    ai_pending = false
    if mode == "pvc" then
      msg = (winner == 1) and "¡Ganaste!" or "Gana la IA"
    else
      msg = (winner == 1) and "Ganan las claras" or "Ganan las oscuras"
    end
  elseif mode == "pvc" and turn == 2 then
    ai_pending = true
    msg = "Pensando..."
    schedule_ai(ctx, ai_token)
  else
    local caps = capturers(turn)
    if #caps > 0 then
      msg = "¡Captura obligatoria!"
      if #caps == 1 then
        sel = caps[1]
        legal = moves_on(board, sel.r, sel.c, true)
      end
    elseif mode == "pvc" then
      msg = "Tu turno: toca una clara"
    else
      msg = (turn == 1) and "Toca una pieza clara" or "Toca una pieza oscura"
    end
  end
  ctx:invalidate()
end

-- Aplica un movimiento en la partida visible; maneja captura multiple
-- y cambio de turno. Sirve igual para jugador e IA.
local function do_move(ctx, m)
  local _, crowned = apply_b(board, m)
  local more = continuation(board, m, crowned)
  if more then
    if mode == "pvc" and turn == 2 then
      msg = "Pensando..."
      ctx:invalidate()
      schedule_ai(ctx, ai_token)  -- la IA sigue capturando paso a paso
    else
      sel, legal, must_continue = {r = m.r, c = m.c}, more, true
      msg = "¡Sigue capturando!"
      ctx:invalidate()
    end
    return
  end
  end_turn(ctx)
end

-- Un paso de la IA: elige y aplica un movimiento (o una captura de la
-- cadena). En Dificil la eleccion se trocea: cada llamada evalua un solo
-- movimiento raiz y cede el control con ctx:after, para que el firmware
-- nunca vea un bloqueo largo. Sin temporizador cae a sincrono, pero con
-- profundidad 4 y tope de nodos el total sigue siendo corto.
local damas_ai_step = function(ctx, token)
  if token ~= ai_token or screen ~= "game" or winner or turn ~= 2 then
    ai_pending, ai_search = false, nil
    return
  end
  local m
  if difficulty == 3 then
    if not ai_search then
      local only = nil
      if must_continue and sel then only = {r = sel.r, c = sel.c} end
      local moves = gen_moves(board, 2, only)
      if #moves == 0 then end_turn(ctx) return end
      nodes = 0
      ai_search = {moves = moves, idx = 1, best = moves[1],
                   best_score = -math.huge, alpha = -math.huge}
    end
    local search = ai_search
    local cand = search.moves[search.idx]
    local v = ai_eval_root(search, cand)
    if v > search.best_score then
      search.best, search.best_score = cand, v
    end
    if search.best_score > search.alpha then
      search.alpha = search.best_score
    end
    search.idx = search.idx + 1
    if search.idx <= #search.moves then
      schedule_ai(ctx, token, 20)  -- cede el control entre tramos
      return
    end
    m = search.best
    ai_search = nil
  else
    local only = nil
    if must_continue and sel then only = {r = sel.r, c = sel.c} end
    local moves = gen_moves(board, 2, only)
    if #moves == 0 then end_turn(ctx) return end
    m = ai_choose(moves)
  end
  -- Estado de cadena para el siguiente paso, si lo hay
  sel, legal = {r = m.fr, c = m.fc}, {}
  local _, crowned = apply_b(board, m)
  local more = continuation(board, m, crowned)
  if more then
    sel, legal, must_continue = {r = m.r, c = m.c}, more, true
    msg = "Pensando..."
    ctx:invalidate()
    schedule_ai(ctx, token)
  else
    ai_pending = false
    end_turn(ctx)
  end
end

local function try_move(ctx, r, c)
  for _, m in ipairs(legal) do
    if m.r == r and m.c == c then do_move(ctx, m) return end
  end
end

local function tap_board(ctx, r, c)
  if winner or ai_pending then return end
  if mode == "pvc" and turn ~= 1 then return end
  if sel then
    for _, m in ipairs(legal) do
      if m.r == r and m.c == c then try_move(ctx, r, c) return end
    end
  end
  if must_continue then
    msg = "Sigue capturando con esa pieza"
    ctx:invalidate()
    return
  end
  if side_of(board[r][c]) == turn then
    local ms = moves_on(board, r, c, any_capture(turn))
    if #ms > 0 then
      sel, legal = {r = r, c = c}, ms
      if any_capture(turn) then msg = "¡Captura obligatoria!" end
    else
      sel, legal = nil, {}
      if any_capture(turn) then
        msg = "Esa no: usa las marcadas !"
      else
        msg = "Esa pieza no puede moverse"
      end
    end
  else
    sel, legal = nil, {}
    if any_capture(turn) then msg = "¡Captura obligatoria!" end
  end
  ctx:invalidate()
end

----------------------------------------------------------------------
-- Ajedrez: motor de reglas
-- Piezas: 1 peon, 2 caballo, 3 alfil, 4 torre, 5 dama, 6 rey.
-- Signo + claras (abajo, filas 7-8), - oscuras (arriba, filas 1-2).
----------------------------------------------------------------------

local ch_board, ch_turn, ch_sel, ch_legal, ch_winner, ch_msg
local ch_castle, ch_ep, ch_half, ch_last, ch_promo_pending
local ch_ai_search = nil

local function ch_side(p) return (p > 0) and 1 or 2 end
local function ch_type(p) return math.abs(p) end

local CH_KNIGHT = {{-2,-1},{-2,1},{-1,-2},{-1,2},{1,-2},{1,2},{2,-1},{2,1}}
local CH_KING = {{-1,-1},{-1,0},{-1,1},{0,-1},{0,1},{1,-1},{1,0},{1,1}}
local CH_DIAG = {{-1,-1},{-1,1},{1,-1},{1,1}}
local CH_ORTH = {{-1,0},{1,0},{0,-1},{0,1}}

-- ¿La casilla (r,c) esta atacada por el lado `by` en b?
local function ch_attacked(b, r, c, by)
  local sign = (by == 1) and 1 or -1
  -- Peones: las claras atacan hacia arriba (fila menor)
  local pr = (by == 1) and (r + 1) or (r - 1)
  for _, dc in ipairs({-1, 1}) do
    if inside(pr, c + dc) and b[pr][c + dc] == sign * 1 then return true end
  end
  for _, d in ipairs(CH_KNIGHT) do
    local nr, nc = r + d[1], c + d[2]
    if inside(nr, nc) and b[nr][nc] == sign * 2 then return true end
  end
  for _, d in ipairs(CH_KING) do
    local nr, nc = r + d[1], c + d[2]
    if inside(nr, nc) and b[nr][nc] == sign * 6 then return true end
  end
  for _, d in ipairs(CH_DIAG) do
    local nr, nc = r + d[1], c + d[2]
    while inside(nr, nc) do
      local p = b[nr][nc]
      if p ~= 0 then
        if ch_side(p) == by and (ch_type(p) == 3 or ch_type(p) == 5) then
          return true
        end
        break
      end
      nr, nc = nr + d[1], nc + d[2]
    end
  end
  for _, d in ipairs(CH_ORTH) do
    local nr, nc = r + d[1], c + d[2]
    while inside(nr, nc) do
      local p = b[nr][nc]
      if p ~= 0 then
        if ch_side(p) == by and (ch_type(p) == 4 or ch_type(p) == 5) then
          return true
        end
        break
      end
      nr, nc = nr + d[1], nc + d[2]
    end
  end
  return false
end

local function ch_king_pos(b, side)
  local target = (side == 1) and 6 or -6
  for r = 1, 8 do for c = 1, 8 do
    if b[r][c] == target then return r, c end
  end end
  return nil
end

local function ch_in_check(b, side)
  local r, c = ch_king_pos(b, side)
  if not r then return false end
  return ch_attacked(b, r, c, other(side))
end

-- Aplica m en b con estado st {castle, ep, half}; devuelve datos p/ deshacer
local function ch_apply(b, st, m)
  local p = b[m.fr][m.fc]
  local undo = {cap = b[m.r][m.c], ep = st.ep, half = st.half,
                wk = st.castle.wk, wq = st.castle.wq,
                bk = st.castle.bk, bq = st.castle.bq, ep_cap = 0}
  if m.ep then
    undo.ep_cap = b[m.fr][m.c]
    b[m.fr][m.c] = 0
  end
  b[m.fr][m.fc] = 0
  if m.promo then
    b[m.r][m.c] = (p > 0) and m.promo or -m.promo
  else
    b[m.r][m.c] = p
  end
  if m.castle == "K" then
    b[m.r][6] = b[m.r][8] b[m.r][8] = 0
  elseif m.castle == "Q" then
    b[m.r][4] = b[m.r][1] b[m.r][1] = 0
  end
  -- Derechos de enroque
  if p == 6 then st.castle.wk, st.castle.wq = false, false end
  if p == -6 then st.castle.bk, st.castle.bq = false, false end
  if (m.fr == 8 and m.fc == 8) or (m.r == 8 and m.c == 8) then st.castle.wk = false end
  if (m.fr == 8 and m.fc == 1) or (m.r == 8 and m.c == 1) then st.castle.wq = false end
  if (m.fr == 1 and m.fc == 8) or (m.r == 1 and m.c == 8) then st.castle.bk = false end
  if (m.fr == 1 and m.fc == 1) or (m.r == 1 and m.c == 1) then st.castle.bq = false end
  -- Captura al paso: solo tras un avance doble de peon
  if ch_type(p) == 1 and math.abs(m.r - m.fr) == 2 then
    st.ep = {r = (m.r + m.fr) // 2, c = m.c}
  else
    st.ep = nil
  end
  if ch_type(p) == 1 or undo.cap ~= 0 or m.ep then st.half = 0
  else st.half = st.half + 1 end
  return undo
end

local function ch_undo(b, st, m, undo)
  local p = b[m.r][m.c]
  if m.promo then p = (p > 0) and 1 or -1 end
  b[m.fr][m.fc] = p
  b[m.r][m.c] = undo.cap
  if m.ep then b[m.fr][m.c] = undo.ep_cap end
  if m.castle == "K" then
    b[m.r][8] = b[m.r][6] b[m.r][6] = 0
  elseif m.castle == "Q" then
    b[m.r][1] = b[m.r][4] b[m.r][4] = 0
  end
  st.ep, st.half = undo.ep, undo.half
  st.castle.wk, st.castle.wq = undo.wk, undo.wq
  st.castle.bk, st.castle.bq = undo.bk, undo.bq
end

-- Movimientos pseudo-legales de un lado (sin filtrar jaque propio,
-- salvo enroque que si revisa casillas atacadas)
local function ch_pseudo(b, st, side)
  local moves = {}
  local function add(fr, fc, r, c, extra)
    local m = {fr = fr, fc = fc, r = r, c = c}
    if extra then for k, v in pairs(extra) do m[k] = v end end
    moves[#moves + 1] = m
  end
  for r = 1, 8 do for c = 1, 8 do
    local p = b[r][c]
    if p ~= 0 and ch_side(p) == side then
      local t = ch_type(p)
      if t == 1 then
        local dir = (side == 1) and -1 or 1
        local start_row = (side == 1) and 7 or 2
        local promo_row = (side == 1) and 1 or 8
        local function pawn_add(nr, nc, extra)
          if nr == promo_row then
            for _, pr in ipairs({5, 4, 3, 2}) do
              local e = {promo = pr}
              if extra then for k, v in pairs(extra) do e[k] = v end end
              add(r, c, nr, nc, e)
            end
          else
            add(r, c, nr, nc, extra)
          end
        end
        if inside(r + dir, c) and b[r + dir][c] == 0 then
          pawn_add(r + dir, c)
          if r == start_row and b[r + 2 * dir][c] == 0 then
            add(r, c, r + 2 * dir, c)
          end
        end
        for _, dc in ipairs({-1, 1}) do
          local nr, nc = r + dir, c + dc
          if inside(nr, nc) then
            local q = b[nr][nc]
            if q ~= 0 and ch_side(q) ~= side then
              pawn_add(nr, nc)
            elseif st.ep and st.ep.r == nr and st.ep.c == nc then
              add(r, c, nr, nc, {ep = true})
            end
          end
        end
      elseif t == 2 or t == 6 then
        local dirs = (t == 2) and CH_KNIGHT or CH_KING
        for _, d in ipairs(dirs) do
          local nr, nc = r + d[1], c + d[2]
          if inside(nr, nc) then
            local q = b[nr][nc]
            if q == 0 or ch_side(q) ~= side then add(r, c, nr, nc) end
          end
        end
        if t == 6 then
          -- Enroque: derechos, casillas libres y no atacadas
          local home = (side == 1) and 8 or 1
          local foe = other(side)
          if r == home and c == 5 and not ch_attacked(b, home, 5, foe) then
            local k_ok = (side == 1) and st.castle.wk or st.castle.bk
            local q_ok = (side == 1) and st.castle.wq or st.castle.bq
            local rook = (side == 1) and 4 or -4
            if k_ok and b[home][8] == rook and b[home][6] == 0
               and b[home][7] == 0
               and not ch_attacked(b, home, 6, foe)
               and not ch_attacked(b, home, 7, foe) then
              add(r, c, home, 7, {castle = "K"})
            end
            if q_ok and b[home][1] == rook and b[home][2] == 0
               and b[home][3] == 0 and b[home][4] == 0
               and not ch_attacked(b, home, 4, foe)
               and not ch_attacked(b, home, 3, foe) then
              add(r, c, home, 3, {castle = "Q"})
            end
          end
        end
      else
        local dirs = (t == 3) and CH_DIAG or (t == 4) and CH_ORTH or CH_KING
        for _, d in ipairs(dirs) do
          local nr, nc = r + d[1], c + d[2]
          while inside(nr, nc) do
            local q = b[nr][nc]
            if q == 0 then
              add(r, c, nr, nc)
            else
              if ch_side(q) ~= side then add(r, c, nr, nc) end
              break
            end
            nr, nc = nr + d[1], nc + d[2]
          end
        end
      end
    end
  end end
  return moves
end

-- Movimientos legales: pseudo-legales que no dejan al rey en jaque
local function ch_legal_moves(b, st, side)
  local out = {}
  for _, m in ipairs(ch_pseudo(b, st, side)) do
    local undo = ch_apply(b, st, m)
    if not ch_in_check(b, side) then out[#out + 1] = m end
    ch_undo(b, st, m, undo)
  end
  return out
end

local function ch_count(b, side)
  local n = 0
  for r = 1, 8 do for c = 1, 8 do
    if b[r][c] ~= 0 and ch_side(b[r][c]) == side then n = n + 1 end
  end end
  return n
end

-- Material insuficiente para dar mate (rey solo o rey + pieza menor)
local function ch_insufficient(b)
  local minors = 0
  for r = 1, 8 do for c = 1, 8 do
    local t = ch_type(b[r][c])
    if t == 1 or t == 4 or t == 5 then return false end
    if t == 2 or t == 3 then minors = minors + 1 end
  end end
  return minors <= 1
end

----------------------------------------------------------------------
-- Mini IA de ajedrez (juega Oscuras, lado 2)
----------------------------------------------------------------------

local CH_VALUES = {100, 320, 330, 500, 900, 0}

-- Evaluacion desde la perspectiva de la IA (oscuras): material +
-- avance de peones + centro para piezas menores
local function ch_eval(b)
  local score = 0
  for r = 1, 8 do for c = 1, 8 do
    local p = b[r][c]
    if p ~= 0 then
      local t = ch_type(p)
      local v = CH_VALUES[t]
      if t == 1 then
        v = v + ((ch_side(p) == 2) and (r - 2) or (7 - r)) * 6
      elseif t == 2 or t == 3 then
        if c >= 3 and c <= 6 and r >= 3 and r <= 6 then v = v + 12 end
      end
      if ch_side(p) == 2 then score = score + v else score = score - v end
    end
  end end
  return score
end

-- Candados anti-crash (aprendidos en Damas v0.3.0): profundidad 3,
-- tope duro de nodos bajo y busqueda troceada por movimiento raiz
-- con ctx:after. Ningun tramo sincrono se acerca al limite.
local ch_nodes, CH_NODE_LIMIT = 0, 3500
local CH_AI_DEPTH = 3

local function ch_order(b, moves)
  -- Capturas primero (victima mas valiosa antes): mejora la poda
  table.sort(moves, function(a, m2)
    local va = CH_VALUES[ch_type(b[a.r][a.c])] or 0
    local vb = CH_VALUES[ch_type(b[m2.r][m2.c])] or 0
    if a.promo then va = va + 800 end
    if m2.promo then vb = vb + 800 end
    return va > vb
  end)
  return moves
end

local function ch_minimax(b, st, depth, alpha, beta, side)
  ch_nodes = ch_nodes + 1
  if depth == 0 or ch_nodes > CH_NODE_LIMIT then return ch_eval(b) end
  local moves = ch_order(b, ch_legal_moves(b, st, side))
  if #moves == 0 then
    if ch_in_check(b, side) then
      -- Mate: premia darlo antes y perderlo despues
      if side == 2 then return -99999 - depth else return 99999 + depth end
    end
    return 0  -- rey ahogado
  end
  if side == 2 then
    local best = -math.huge
    for _, m in ipairs(moves) do
      local undo = ch_apply(b, st, m)
      local v = ch_minimax(b, st, depth - 1, alpha, beta, 1)
      ch_undo(b, st, m, undo)
      if v > best then best = v end
      if best > alpha then alpha = best end
      if alpha >= beta then break end
    end
    return best
  else
    local best = math.huge
    for _, m in ipairs(moves) do
      local undo = ch_apply(b, st, m)
      local v = ch_minimax(b, st, depth - 1, alpha, beta, 2)
      ch_undo(b, st, m, undo)
      if v < best then best = v end
      if best < beta then beta = best end
      if alpha >= beta then break end
    end
    return best
  end
end

local function ch_state()
  return {castle = ch_castle, ep = ch_ep, half = ch_half}
end

local function ch_sync(st)
  ch_castle, ch_ep, ch_half = st.castle, st.ep, st.half
end

-- Puntaje heuristico de 1 jugada de m para el lado `side`
local function ch_heuristic(m, side)
  local st = ch_state()
  local undo = ch_apply(ch_board, st, m)
  local s = ch_eval(ch_board)
  if side == 1 then s = -s end
  if ch_in_check(ch_board, other(side)) then s = s + 25 end
  ch_undo(ch_board, st, m, undo)
  return s
end

local function ch_ai_choose(moves)
  if difficulty == 1 then
    -- Tutorial: casi aleatoria; al coronar, siempre dama
    local pool = {}
    for _, m in ipairs(moves) do
      if not m.promo or m.promo == 5 then pool[#pool + 1] = m end
    end
    return pool[math.random(#pool)]
  else
    -- Facil: heuristica de 1 jugada con un poco de ruido
    local best, best_score = moves[1], -math.huge
    for _, m in ipairs(moves) do
      local s = ch_heuristic(m, 2) + math.random(0, 12)
      if s > best_score then best, best_score = m, s end
    end
    return best
  end
end

-- Jugada sugerida al jugador en Tutorial
local function ch_tutorial_hint()
  local moves = ch_legal_moves(ch_board, ch_state(), 1)
  if #moves == 0 then return nil end
  local best, best_score = nil, -math.huge
  for _, m in ipairs(moves) do
    if not m.promo or m.promo == 5 then
      local s = ch_heuristic(m, 1)
      if s > best_score then best, best_score = m, s end
    end
  end
  return best
end

----------------------------------------------------------------------
-- Estado de la partida de ajedrez
----------------------------------------------------------------------

local function ch_new_game()
  ch_board = {}
  local back = {4, 2, 3, 5, 6, 3, 2, 4}
  for r = 1, 8 do
    ch_board[r] = {}
    for c = 1, 8 do
      local p = 0
      if r == 1 then p = -back[c]
      elseif r == 2 then p = -1
      elseif r == 7 then p = 1
      elseif r == 8 then p = back[c] end
      ch_board[r][c] = p
    end
  end
  ch_turn, ch_sel, ch_legal, ch_winner = 1, nil, {}, nil
  ch_castle = {wk = true, wq = true, bk = true, bq = true}
  ch_ep, ch_half, ch_last, ch_promo_pending = nil, 0, nil, nil
  ch_ai_search = nil
  ai_pending = false
  ai_token = ai_token + 1
  ch_msg = (mode == "pvc") and "Tu turno: toca una clara"
           or "Toca una pieza clara"
end

local ch_do_move  -- forward

local function ch_finish_turn(ctx)
  ch_sel, ch_legal = nil, {}
  local st = ch_state()
  local moves = ch_legal_moves(ch_board, st, ch_turn)
  local check = ch_in_check(ch_board, ch_turn)
  if #moves == 0 then
    if check then
      ch_winner = other(ch_turn)
      if mode == "pvc" then
        ch_msg = (ch_winner == 1) and "¡Jaque mate! Ganaste" or "¡Jaque mate! Gana la IA"
      else
        ch_msg = (ch_winner == 1) and "¡Jaque mate! Ganan las claras"
                 or "¡Jaque mate! Ganan las oscuras"
      end
    else
      ch_winner = 0
      ch_msg = "Rey ahogado: tablas"
    end
    ai_pending = false
  elseif ch_half >= 100 then
    ch_winner = 0
    ch_msg = "Tablas: regla de 50 jugadas"
    ai_pending = false
  elseif ch_insufficient(ch_board) then
    ch_winner = 0
    ch_msg = "Tablas: material insuficiente"
    ai_pending = false
  elseif mode == "pvc" and ch_turn == 2 then
    ai_pending = true
    ch_msg = "Pensando..."
    schedule_ai(ctx, ai_token)
  elseif check then
    ch_msg = (mode == "pvc") and "¡Jaque! Defiende tu rey"
             or ((ch_turn == 1) and "¡Jaque a las claras!" or "¡Jaque a las oscuras!")
  elseif mode == "pvc" then
    ch_msg = "Tu turno: toca una clara"
  else
    ch_msg = (ch_turn == 1) and "Toca una pieza clara" or "Toca una pieza oscura"
  end
  ctx:invalidate()
end

ch_do_move = function(ctx, m)
  local st = ch_state()
  ch_apply(ch_board, st, m)
  ch_sync(st)
  ch_last = m
  ch_promo_pending = nil
  ch_turn = other(ch_turn)
  ch_finish_turn(ctx)
end

-- Un paso de la IA de ajedrez. En Dificil la eleccion se trocea:
-- cada llamada evalua un movimiento raiz y cede el control.
local function ch_ai_step(ctx, token)
  if token ~= ai_token or screen ~= "game" or ch_winner or ch_turn ~= 2 then
    ai_pending, ch_ai_search = false, nil
    return
  end
  local m
  if difficulty == 3 then
    if not ch_ai_search then
      local moves = ch_order(ch_board,
                             ch_legal_moves(ch_board, ch_state(), 2))
      if #moves == 0 then ch_finish_turn(ctx) return end
      ch_nodes = 0
      ch_ai_search = {moves = moves, idx = 1, best = moves[1],
                      best_score = -math.huge, alpha = -math.huge}
    end
    local search = ch_ai_search
    local cand = search.moves[search.idx]
    local st = ch_state()
    local undo = ch_apply(ch_board, st, cand)
    local v = ch_minimax(ch_board, st, CH_AI_DEPTH - 1,
                         search.alpha, math.huge, 1)
    ch_undo(ch_board, st, cand, undo)
    if v > search.best_score then
      search.best, search.best_score = cand, v
    end
    if search.best_score > search.alpha then
      search.alpha = search.best_score
    end
    search.idx = search.idx + 1
    if search.idx <= #search.moves then
      schedule_ai(ctx, token, 20)
      return
    end
    m = search.best
    ch_ai_search = nil
  else
    local moves = ch_legal_moves(ch_board, ch_state(), 2)
    if #moves == 0 then ch_finish_turn(ctx) return end
    m = ch_ai_choose(moves)
  end
  ai_pending = false
  ch_do_move(ctx, m)
end

local function ch_tap_board(ctx, r, c)
  if ch_winner or ai_pending or ch_promo_pending then return end
  if mode == "pvc" and ch_turn ~= 1 then return end
  if ch_sel then
    for _, m in ipairs(ch_legal) do
      if m.r == r and m.c == c then
        if m.promo then
          -- Selector de coronacion: guarda la jugada y espera el toque
          ch_promo_pending = {fr = m.fr, fc = m.fc, r = m.r, c = m.c,
                              ep = m.ep}
          ch_msg = "Corona tu peon: elige pieza"
          ctx:invalidate()
        else
          ch_do_move(ctx, m)
        end
        return
      end
    end
  end
  local p = ch_board[r][c]
  if p ~= 0 and ch_side(p) == ch_turn then
    local ms = {}
    for _, m in ipairs(ch_legal_moves(ch_board, ch_state(), ch_turn)) do
      if m.fr == r and m.fc == c then
        -- Un destino por casilla (la coronacion se elige despues)
        local dup = false
        for _, x in ipairs(ms) do
          if x.r == m.r and x.c == m.c then dup = true break end
        end
        if not dup then ms[#ms + 1] = m end
      end
    end
    if #ms > 0 then
      ch_sel, ch_legal = {r = r, c = c}, ms
    else
      ch_sel, ch_legal = nil, {}
      ch_msg = "Esa pieza no puede moverse"
    end
  else
    ch_sel, ch_legal = nil, {}
  end
  ctx:invalidate()
end


-- Despachador de IA segun el juego elegido
ai_step = function(ctx, token)
  if game_kind == "ajedrez" then ch_ai_step(ctx, token)
  else damas_ai_step(ctx, token) end
end

local function start_game(ctx)
  screen = "game"
  if game_kind == "ajedrez" then ch_new_game() else new_game() end
  ctx:invalidate("full")
end

local function go_games(ctx)
  ai_token = ai_token + 1
  ai_pending, ai_search, ch_ai_search = false, nil, nil
  ch_promo_pending = nil
  screen = "games"
  ctx:invalidate("full")
end

function on_load(ctx) detect_lang(ctx) screen = "games" new_game() end
function on_resume(ctx) detect_lang(ctx) ctx:invalidate("full") end

----------------------------------------------------------------------
-- Dibujo
----------------------------------------------------------------------

local function draw_chip(g, cx, cy, side, on_dark)
  if side == 1 then
    g:circle(cx, cy, 15, {fill = true, color = 0})
    g:circle(cx, cy, 15, {line_width = 3, color = on_dark and 0 or 15})
    g:circle(cx, cy, 9, {line_width = 2})
  else
    g:circle(cx, cy, 15, {fill = true, color = 15})
    g:circle(cx, cy, 15, {line_width = 3, color = on_dark and 0 or 15})
    g:circle(cx, cy, 9, {line_width = 2, color = 0})
  end
end

-- Geometria de los menus (compartida entre dibujo y toques)
-- Capa 1: Ajedrez o Damas. Capa 2: PvP o PvC. Capa 3: dificultad.
local MENU_PVP = {x = 40, y = 260, w = 400, h = 96}
local MENU_PVC = {x = 40, y = 384, w = 400, h = 96}
local MENU_EXIT = {x = 140, y = 640, w = 200, h = 64}
local function lang_rect(i)  -- pastillas ES/EN, capa 1
  return {x = 140 + (i - 1) * 110, y = 576, w = 90, h = 42}
end
local DIFF_DESCS = {
  "IA tranquila y jugada sugerida",
  "IA heurística de una jugada",
  "IA que piensa varias jugadas",
}
local function diff_rect(i)
  return {x = 40, y = 204 + (i - 1) * 128, w = 400, h = 88}
end
local DIFF_BACK = {x = 140, y = 640, w = 200, h = 64}
local function in_rect(ev, r)
  return ev.x >= r.x and ev.x <= r.x + r.w and ev.y >= r.y and ev.y <= r.y + r.h
end

----------------------------------------------------------------------
-- Dibujo de piezas de ajedrez a puro codigo (sin imagenes ni fuentes
-- de simbolos): siluetas con poligonos, circulos y lineas. Claras:
-- relleno blanco, contorno y detalles negros. Oscuras: al reves.
----------------------------------------------------------------------

local function ch_poly(g, cx, cy, pts, fill, ink, sc)
  sc = sc or 1
  local abs = {}
  for i = 1, #pts, 2 do
    abs[#abs + 1] = cx + pts[i] * sc
    abs[#abs + 1] = cy + pts[i + 1] * sc
  end
  g:polygon(abs, {fill = true, color = fill})
  local n = #abs
  for i = 1, n, 2 do
    local j = i + 2
    if j > n then j = 1 end
    g:line(abs[i], abs[i + 1], abs[j], abs[j + 1],
           {line_width = math.max(1, math.floor(3 * sc + 0.5)), color = ink})
  end
end

local function ch_base(g, cx, cy, fill, ink, half_w, sc)
  sc = sc or 1
  g:rect(cx - half_w * sc, cy + 13 * sc, half_w * 2 * sc, 7 * sc,
         {fill = true, color = fill})
  g:rect(cx - half_w * sc, cy + 13 * sc, half_w * 2 * sc, 7 * sc,
         {line_width = math.max(1, math.floor(2 * sc + 0.5)), color = ink})
end

local function draw_ch_piece(g, cx, cy, p, sc)
  sc = sc or 1
  local lw = function(n) return math.max(1, math.floor(n * sc + 0.5)) end
  local side = ch_side(p)
  local t = ch_type(p)
  local fill = (side == 1) and 0 or 15
  local ink = (side == 1) and 15 or 0
  if t == 1 then
    -- Peon: cabeza redonda, cuerpo trapezoidal, base
    ch_poly(g, cx, cy, {-6,-5, 6,-5, 11,13, -11,13}, fill, ink, sc)
    g:circle(cx, cy - 13 * sc, 8 * sc, {fill = true, color = fill})
    g:circle(cx, cy - 13 * sc, 8 * sc, {line_width = lw(3), color = ink})
    ch_base(g, cx, cy, fill, ink, 13, sc)
  elseif t == 4 then
    -- Torre: almenas, cuerpo trapezoidal, base
    ch_poly(g, cx, cy, {-10,-6, 10,-6, 13,13, -13,13}, fill, ink, sc)
    g:rect(cx - 13 * sc, cy - 19 * sc, 26 * sc, 13 * sc, {fill = true, color = fill})
    g:rect(cx - 13 * sc, cy - 19 * sc, 26 * sc, 13 * sc, {line_width = lw(3), color = ink})
    g:line(cx - 4 * sc, cy - 19 * sc, cx - 4 * sc, cy - 11 * sc, {line_width = lw(4), color = ink})
    g:line(cx + 4 * sc, cy - 19 * sc, cx + 4 * sc, cy - 11 * sc, {line_width = lw(4), color = ink})
    ch_base(g, cx, cy, fill, ink, 14, sc)
  elseif t == 2 then
    -- Caballo: perfil de cabeza de caballo mirando a la izquierda
    ch_poly(g, cx, cy,
      {-13,13, -12,3, -17,-5, -9,-9, -11,-19, -3,-14, 3,-19,
       11,-10, 13,13}, fill, ink)
    g:circle(cx - 4 * sc, cy - 9 * sc, 2 * sc, {fill = true, color = ink})
    g:circle(cx - 13 * sc, cy - 4 * sc, 2 * sc, {fill = true, color = ink})
    g:line(cx + 6 * sc, cy - 13 * sc, cx + 9 * sc, cy + 8 * sc, {line_width = lw(2), color = ink})
    ch_base(g, cx, cy, fill, ink, 14, sc)
  elseif t == 3 then
    -- Alfil: mitra puntiaguda con corte diagonal y bolita arriba
    ch_poly(g, cx, cy,
      {0,-16, 10,-5, 12,7, 6,13, -6,13, -12,7, -10,-5}, fill, ink)
    g:circle(cx, cy - 20 * sc, 4 * sc, {fill = true, color = fill})
    g:circle(cx, cy - 20 * sc, 4 * sc, {line_width = lw(2), color = ink})
    g:line(cx - 5 * sc, cy - 7 * sc, cx + 5 * sc, cy + 3 * sc, {line_width = lw(4), color = ink})
    ch_base(g, cx, cy, fill, ink, 13, sc)
  elseif t == 5 then
    -- Dama: corona de picos con bolitas en las puntas
    ch_poly(g, cx, cy,
      {-14,13, -15,-9, -8,1, -4,-13, 0,-1, 4,-13, 8,1, 15,-9, 14,13},
      fill, ink)
    for _, bx in ipairs({-15, -4, 4, 15}) do
      local by = (math.abs(bx) == 15) and -13 or -17
      g:circle(cx + bx * sc, cy + by * sc, 4 * sc, {fill = true, color = fill})
      g:circle(cx + bx * sc, cy + by * sc, 4 * sc, {line_width = lw(2), color = ink})
    end
    g:line(cx - 10 * sc, cy + 7 * sc, cx + 10 * sc, cy + 7 * sc, {line_width = lw(2), color = ink})
    ch_base(g, cx, cy, fill, ink, 14, sc)
  else
    -- Rey: corona redondeada con cruz arriba
    ch_poly(g, cx, cy,
      {-13,13, -12,-7, -6,-13, 6,-13, 12,-7, 13,13}, fill, ink)
    g:rect(cx - 3 * sc, cy - 25 * sc, 6 * sc, 13 * sc, {fill = true, color = fill})
    g:rect(cx - 3 * sc, cy - 25 * sc, 6 * sc, 13 * sc, {line_width = lw(2), color = ink})
    g:rect(cx - 8 * sc, cy - 21 * sc, 16 * sc, 6 * sc, {fill = true, color = fill})
    g:rect(cx - 8 * sc, cy - 21 * sc, 16 * sc, 6 * sc, {line_width = lw(2), color = ink})
    g:line(cx - 8 * sc, cy + 4 * sc, cx + 8 * sc, cy + 4 * sc, {line_width = lw(2), color = ink})
    ch_base(g, cx, cy, fill, ink, 14, sc)
  end
end

-- Selector de coronacion: panel con Dama/Torre/Alfil/Caballo
local PROMO_TYPES = {5, 4, 3, 2}
local PROMO_NAMES = {"Dama", "Torre", "Alfil", "Caballo"}
local PROMO_PANEL = {x = 36, y = 302, w = 416, h = 196}
local function promo_slot(i)
  return {x = PROMO_PANEL.x + (i - 1) * 104, y = PROMO_PANEL.y,
          w = 104, h = PROMO_PANEL.h}
end

local function draw_diamond(g, cx, cy, r, filled)
  local pts = {cx, cy - r, cx + r, cy, cx, cy + r, cx - r, cy}
  if filled then
    g:polygon(pts, {fill = true})
  else
    g:polygon(pts, {fill = true, color = 0})
    for i = 1, 8, 2 do
      local j = i + 2
      if j > 8 then j = 1 end
      g:line(pts[i], pts[i + 1], pts[j], pts[j + 1], {line_width = 2})
    end
  end
end

local function draw_checker_strip(g, y)
  for i = 0, 19 do
    if i % 2 == 0 then
      g:rect(i * 24, y, 24, 24, {fill = true})
    else
      g:rect(i * 24, y, 24, 24, {fill = true, color = 0})
    end
  end
end

local function draw_divider(g, y)
  g:line(84, y, 216, y, {line_width = 2})
  g:line(264, y, 396, y, {line_width = 2})
  draw_diamond(g, 240, y, 8, true)
  draw_diamond(g, 76, y, 5, false)
  draw_diamond(g, 404, y, 5, false)
end


----------------------------------------------------------------------
-- UI de partida con la identidad de los menus v0.6.0 (v0.7.0):
-- marco doble, franjas ajedrezadas, sombras desplazadas, medallones
-- y rombos. Solo presentacion; no toca logica ni IA.
----------------------------------------------------------------------

-- Distintivo circular consistente para ! (alerta) y ? (sugerencia)
local function draw_badge(ctx, g, cx, cy, symbol, inverted)
  if inverted then
    g:circle(cx, cy, 11, {fill = true, color = 0})
    g:circle(cx, cy, 11, {line_width = 2})
    g:text(cx, cy - 9, symbol,
           {font = ctx.fonts.small, align = "center", bold = true})
  else
    g:circle(cx, cy, 11, {fill = true})
    g:circle(cx, cy, 11, {line_width = 2, color = 0})
    g:text(cx, cy - 9, symbol,
           {font = ctx.fonts.small, align = "center", bold = true,
            color = 0})
  end
end

-- Marco y encabezado de partida, como el de los menus pero compacto
local function draw_game_frame(ctx, g, title, kind)
  g:clear(0)
  draw_checker_strip(g, 0)
  draw_checker_strip(g, H - 24)
  g:rect(12, 36, W - 24, H - 72, {radius = 18, line_width = 3})
  g:rect(20, 44, W - 40, H - 88, {radius = 14, line_width = 1})
  if kind == "ajedrez" then
    draw_ch_piece(g, 68, 70, 5, 0.8)       -- dama clara
    draw_ch_piece(g, W - 68, 72, -2, 0.8)  -- caballo oscuro
  else
    draw_chip(g, 68, 68, 2, false)
    draw_chip(g, W - 68, 68, 1, false)
  end
  draw_fit(ctx, g, W // 2, 46, tr(title), "large", 272, {bold = true})
  draw_divider(g, 88)
end

-- Banda de turno: sombra, medallon con la ficha del color en turno,
-- etiqueta y flecha hacia su lado del tablero
local function draw_turn_band(ctx, g, shown, label, kind)
  local dark = (shown == 2)
  g:rect(41, 101, 416, 44, {radius = 14, fill = true})
  if dark then
    g:rect(36, 96, 416, 44, {radius = 14, fill = true})
  else
    g:rect(36, 96, 416, 44, {radius = 14, fill = true, color = 0})
    g:rect(36, 96, 416, 44, {radius = 14, line_width = 3})
  end
  local cx, cy = 72, 118
  g:circle(cx, cy, 19, {fill = true, color = dark and 15 or 0})
  g:circle(cx, cy, 19, {line_width = 2, color = dark and 0 or 15})
  if kind == "ajedrez" then
    -- Rey del color en turno; en banda oscura, rey claro para contraste
    draw_ch_piece(g, cx, cy + 2, (shown == 1) and 6 or -6, 0.55)
  else
    draw_chip(g, cx, cy, shown, dark)
  end
  draw_fit(ctx, g, 235, 106, tr(label), "medium", 252,
           {bold = true, color = dark and 0 or 15})
  if dark then
    g:polygon({392, 105, 405, 118, 392, 131, 379, 118},
              {fill = true, color = 0})
  else
    draw_diamond(g, 392, 118, 13, false)
  end
  if shown == 1 then
    g:polygon({385, 112, 399, 112, 392, 126}, {fill = true})
  else
    g:polygon({385, 124, 399, 124, 392, 110}, {fill = true})
  end
end

-- Mensaje de estado en pastilla; negra si es alerta (captura
-- obligatoria, jaque, pensando, victoria)
local function draw_msg_pill(ctx, g, text, alert)
  g:rect(40, 150, 416, 32, {radius = 16, fill = true})
  if alert then
    g:rect(36, 146, 416, 32, {radius = 16, fill = true})
  else
    g:rect(36, 146, 416, 32, {radius = 16, fill = true, color = 0})
    g:rect(36, 146, 416, 32, {radius = 16, line_width = 3})
  end
  local dcol = alert and 0 or 15
  for _, dx in ipairs({58, 422}) do
    g:polygon({dx, 155, dx + 7, 162, dx, 169, dx - 7, 162},
              {fill = true, color = dcol})
  end
  draw_fit(ctx, g, W // 2, 152, tr(text), "medium", 318,
           {bold = true, color = alert and 0 or 15})
end

-- Marco del tablero: doble borde, rombos en las esquinas y barra
-- gruesa en el lado de quien mueve. En ajedrez, coordenadas a-h/1-8.
local function draw_board_frame(ctx, g, shown, winner, coords)
  g:rect(BX - 6, BY - 6, CELL * 8 + 12, CELL * 8 + 12, {line_width = 2})
  if not winner then
    if shown == 2 then
      g:rect(BX - 6, BY - 9, CELL * 8 + 12, 6, {fill = true})
    elseif shown == 1 then
      g:rect(BX - 6, BY + CELL * 8 + 3, CELL * 8 + 12, 6, {fill = true})
    end
  end
  for _, corner in ipairs({{BX - 6, BY - 6}, {BX + CELL * 8 + 6, BY - 6},
                           {BX - 6, BY + CELL * 8 + 6},
                           {BX + CELL * 8 + 6, BY + CELL * 8 + 6}}) do
    draw_diamond(g, corner[1], corner[2], 7, true)
  end
  if coords then
    for c = 1, 8 do
      g:text(BX + (c - 1) * CELL + CELL // 2, BY + CELL * 8 + 10,
             string.char(96 + c),
             {font = ctx.fonts.small, align = "center", bold = true})
    end
    for r = 1, 8 do
      g:text(32, BY + (r - 1) * CELL + CELL // 2 - 9, tostring(9 - r),
             {font = ctx.fonts.small, align = "center", bold = true})
    end
  end
end

-- Contador de piezas con medallones y modo/dificultad al centro
local function draw_counter_row(ctx, g, light_n, dark_n, kind)
  local cy = 642
  g:circle(56, cy, 14, {fill = true, color = 0})
  g:circle(56, cy, 14, {line_width = 2})
  if kind == "ajedrez" then draw_ch_piece(g, 56, cy + 1, 5, 0.45)
  else draw_chip(g, 56, cy, 1, false) end
  draw_fit(ctx, g, 120, cy - 9, tr("Claras") .. " " .. light_n,
           "small", 100, {bold = true})
  g:circle(424, cy, 14, {fill = true, color = 0})
  g:circle(424, cy, 14, {line_width = 2})
  if kind == "ajedrez" then draw_ch_piece(g, 424, cy + 1, -5, 0.45)
  else draw_chip(g, 424, cy, 2, false) end
  draw_fit(ctx, g, 360, cy - 9, tr("Oscuras") .. " " .. dark_n,
           "small", 100, {bold = true})
  if mode == "pvc" then
    draw_fit(ctx, g, W // 2, cy - 16, tr(DIFF_NAMES[difficulty]),
             "small", 104, {bold = true})
    for k = 1, 3 do
      draw_diamond(g, W // 2 + (k - 2) * 22, cy + 11, 6, k <= difficulty)
    end
  else
    draw_diamond(g, W // 2 - 34, cy, 6, true)
    draw_fit(ctx, g, W // 2, cy - 9, "PvP", "small", 56, {bold = true})
    draw_diamond(g, W // 2 + 34, cy, 6, true)
  end
end

-- Iconos de los botones de partida, dibujados con codigo
local function draw_game_icon(g, kind, cx, cy)
  if kind == "menu" then
    for i = -1, 1 do
      g:line(cx - 9, cy + i * 8, cx + 9, cy + i * 8, {line_width = 3})
    end
    draw_diamond(g, cx, cy, 4, true)
  elseif kind == "restart" then
    -- Flecha circular aproximada con segmentos
    local pts = {}
    for i = 0, 10 do
      local a = -0.6 + i * 0.52
      pts[#pts + 1] = {cx + 11 * math.cos(a), cy + 11 * math.sin(a)}
    end
    for i = 1, #pts - 1 do
      g:line(pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2],
             {line_width = 3})
    end
    local hx, hy = pts[1][1], pts[1][2]
    g:polygon({hx + 2, hy - 9, hx + 10, hy + 3, hx - 4, hy + 2},
              {fill = true})
  else  -- salir: cruz
    g:line(cx - 8, cy - 8, cx + 8, cy + 8, {line_width = 4})
    g:line(cx + 8, cy - 8, cx - 8, cy + 8, {line_width = 4})
  end
end

-- Botones Menu | Reiniciar | Salir con sombra e icono, como los de menu
local GAME_BTNS = {
  {x = 36, label = "Menu", icon = "menu"},
  {x = 180, label = "Reiniciar", icon = "restart"},
  {x = 324, label = "Salir", icon = "exit"},
}
local function draw_game_buttons(ctx, g)
  for _, b in ipairs(GAME_BTNS) do
    g:rect(b.x + 5, BTN_Y + 5, 128, BTN_H, {radius = 14, fill = true})
    g:rect(b.x, BTN_Y, 128, BTN_H, {radius = 14, fill = true, color = 0})
    g:rect(b.x, BTN_Y, 128, BTN_H, {radius = 14, line_width = 3})
    draw_game_icon(g, b.icon, b.x + 16, BTN_Y + BTN_H // 2)
    draw_fit(ctx, g, b.x + 80, BTN_Y + BTN_H // 2 - 13, tr(b.label),
             "medium", 80, {bold = true})
  end
end

-- Ayuda inferior con rombos a los lados
local function draw_hint_line(ctx, g, hint)
  draw_diamond(g, 40, 737, 5, false)
  draw_diamond(g, W - 40, 737, 5, false)
  draw_fit(ctx, g, W // 2, 728, tr(hint), "small", 356, {})
end

local function draw_chess_game(ctx, g)
  draw_game_frame(ctx, g, "Ajedrez", "ajedrez")

  local shown = (ch_winner and ch_winner ~= 0) and ch_winner or ch_turn
  local label
  if ch_winner == 0 then
    label = "TABLAS"
  elseif ch_winner then
    if mode == "pvc" then
      label = (ch_winner == 1) and "¡GANASTE!" or "GANA LA IA"
    else
      label = (ch_winner == 1) and "GANAN LAS CLARAS" or "GANAN LAS OSCURAS"
    end
  elseif mode == "pvc" then
    label = (ch_turn == 1) and "TU TURNO" or "TURNO DE LA IA"
  else
    label = (ch_turn == 1) and "TURNO: CLARAS" or "TURNO: OSCURAS"
  end
  draw_turn_band(ctx, g, shown, label, "ajedrez")
  local alert = ch_winner ~= nil or ai_pending or ch_promo_pending ~= nil
    or ch_in_check(ch_board, ch_turn)
  draw_msg_pill(ctx, g, ch_msg, alert)
  draw_board_frame(ctx, g, shown, ch_winner, true)

  for r = 1, 8 do for c = 1, 8 do
    local x, y = BX + (c - 1) * CELL, BY + (r - 1) * CELL
    if (r + c) % 2 == 1 then
      g:pattern(x, y, CELL, CELL, {kind = "dot", density = 28})
    end
    g:rect(x, y, CELL, CELL, {line_width = 1})
  end end

  -- Ultimo movimiento resaltado
  if ch_last then
    for _, sq in ipairs({{ch_last.fr, ch_last.fc}, {ch_last.r, ch_last.c}}) do
      local x = BX + (sq[2] - 1) * CELL
      local y = BY + (sq[1] - 1) * CELL
      g:rect(x + 3, y + 3, CELL - 6, CELL - 6, {line_width = 3})
    end
  end

  -- Destinos legales: punto si mueve, anillo si captura
  for _, m in ipairs(ch_legal) do
    local cx = BX + (m.c - 1) * CELL + CELL // 2
    local cy = BY + (m.r - 1) * CELL + CELL // 2
    if ch_board[m.r][m.c] ~= 0 or m.ep then
      g:circle(cx, cy, 22, {line_width = 4})
    else
      g:circle(cx, cy, 8, {fill = true})
      g:circle(cx, cy, 8, {line_width = 2, color = 0})
    end
  end

  for r = 1, 8 do for c = 1, 8 do
    local p = ch_board[r][c]
    if p ~= 0 then
      local cx = BX + (c - 1) * CELL + CELL // 2
      local cy = BY + (r - 1) * CELL + CELL // 2
      draw_ch_piece(g, cx, cy, p)
    end
  end end

  -- Rey en jaque: marco grueso + distintivo !
  if not ch_winner and ch_in_check(ch_board, ch_turn) then
    local kr, kc = ch_king_pos(ch_board, ch_turn)
    if kr then
      local x, y = BX + (kc - 1) * CELL, BY + (kr - 1) * CELL
      g:rect(x + 2, y + 2, CELL - 4, CELL - 4, {line_width = 5})
      draw_badge(ctx, g, x + CELL - 8, y + 8, "!", false)
    end
  end

  if ch_sel and not ai_pending then
    local x, y = BX + (ch_sel.c - 1) * CELL, BY + (ch_sel.r - 1) * CELL
    g:rect(x + 2, y + 2, CELL - 4, CELL - 4, {line_width = 4})
    g:rect(x + 7, y + 7, CELL - 14, CELL - 14, {line_width = 2})
  end

  -- Tutorial: jugada sugerida, como en Damas
  if mode == "pvc" and difficulty == 1 and ch_turn == 1
     and not ch_winner and not ai_pending and not ch_promo_pending then
    local hint_m = ch_tutorial_hint()
    if hint_m then
      local ox = BX + (hint_m.fc - 1) * CELL + CELL // 2
      local oy = BY + (hint_m.fr - 1) * CELL + CELL // 2
      local dx = BX + (hint_m.c - 1) * CELL + CELL // 2
      local dy = BY + (hint_m.r - 1) * CELL + CELL // 2
      g:circle(dx, dy, 16, {line_width = 3})
      g:circle(dx, dy, 11, {line_width = 2})
      draw_badge(ctx, g, ox - 17, oy - 17, "?", true)
    end
  end

  draw_counter_row(ctx, g, ch_count(ch_board, 1), ch_count(ch_board, 2), "ajedrez")
  draw_game_buttons(ctx, g)
  local hint
  if ch_promo_pending then hint = "Toca la pieza de coronacion"
  elseif ch_winner then hint = "Reiniciar o Menu: otra partida"
  elseif ai_pending then hint = "La IA esta pensando..."
  elseif mode == "pvc" and difficulty == 1 and ch_turn == 1 then
    hint = "Sugerencia: pieza ? al doble anillo"
  elseif ch_sel then hint = "Toca un destino marcado"
  else hint = "Toca tu pieza y luego su destino" end
  draw_hint_line(ctx, g, hint)

  -- Panel de coronacion encima del tablero, con el nuevo estilo
  if ch_promo_pending then
    local pp = PROMO_PANEL
    g:rect(pp.x + 6, pp.y + 6, pp.w, pp.h, {radius = 16, fill = true})
    g:rect(pp.x, pp.y, pp.w, pp.h, {radius = 16, fill = true, color = 0})
    g:rect(pp.x, pp.y, pp.w, pp.h, {radius = 16, line_width = 4})
    g:rect(pp.x + 8, pp.y + 8, pp.w - 16, pp.h - 16,
           {radius = 12, line_width = 1})
    draw_fit(ctx, g, W // 2, pp.y + 14, tr("Corona tu peon"),
             "medium", 330, {bold = true})
    draw_divider(g, pp.y + 52)
    for i = 1, 4 do
      local s = promo_slot(i)
      g:rect(s.x + 12, s.y + 66, s.w - 20, 112, {radius = 12, fill = true})
      g:rect(s.x + 8, s.y + 62, s.w - 20, 112,
             {radius = 12, fill = true, color = 0})
      g:rect(s.x + 8, s.y + 62, s.w - 20, 112, {radius = 12, line_width = 3})
      g:circle(s.x + s.w // 2, s.y + 104, 30, {line_width = 2})
      g:circle(s.x + s.w // 2, s.y + 104, 26, {line_width = 1})
      draw_ch_piece(g, s.x + s.w // 2, s.y + 106, PROMO_TYPES[i])
      draw_fit(ctx, g, s.x + s.w // 2, s.y + 148, tr(PROMO_NAMES[i]),
               "small", 80, {bold = true})
    end
  end
end

-- Toque en el selector de coronacion; true si lo consumio
local function ch_promo_tap(ctx, ev)
  if not ch_promo_pending then return false end
  for i = 1, 4 do
    if in_rect(ev, promo_slot(i)) then
      local m = ch_promo_pending
      m.promo = PROMO_TYPES[i]
      ch_do_move(ctx, m)
      return true
    end
  end
  -- Tocar fuera cancela la coronacion (la jugada no se hace)
  ch_promo_pending = nil
  ch_sel, ch_legal = nil, {}
  ch_msg = (mode == "pvc") and "Tu turno: toca una clara"
           or "Toca una pieza clara"
  ctx:invalidate()
  return true
end

----------------------------------------------------------------------
-- Menus con identidad visual (v0.6.0): botones con sombra desplazada
-- e iconos dibujados. Marco, franjas y rombos viven arriba, junto a
-- la UI de partida que comparte la misma identidad (v0.7.0).
----------------------------------------------------------------------

-- Iconos de menu dibujados con codigo, centrados en cx, cy
local function draw_menu_icon(g, kind, cx, cy)
  if kind == "ajedrez" then
    draw_ch_piece(g, cx, cy + 4, -2)  -- caballo oscuro
  elseif kind == "damas" or kind == "pvp" then
    -- Dos fichas solapadas, clara y oscura
    g:circle(cx - 11, cy + 8, 16, {fill = true, color = 0})
    g:circle(cx - 11, cy + 8, 16, {line_width = 3})
    g:circle(cx - 11, cy + 8, 9, {line_width = 2})
    g:circle(cx + 12, cy - 9, 16, {fill = true})
    g:circle(cx + 12, cy - 9, 16, {line_width = 3})
    g:circle(cx + 12, cy - 9, 9, {line_width = 2, color = 0})
  elseif kind == "pvc" then
    -- Robot simple: antena, cabeza, ojos y boca
    g:line(cx, cy - 24, cx, cy - 34, {line_width = 3})
    g:circle(cx, cy - 38, 5, {fill = true})
    g:rect(cx - 24, cy - 24, 48, 44, {radius = 10, fill = true, color = 0})
    g:rect(cx - 24, cy - 24, 48, 44, {radius = 10, line_width = 3})
    g:rect(cx - 30, cy - 10, 6, 16, {fill = true})
    g:rect(cx + 24, cy - 10, 6, 16, {fill = true})
    g:circle(cx - 11, cy - 6, 5, {fill = true})
    g:circle(cx + 11, cy - 6, 5, {fill = true})
    g:line(cx - 10, cy + 10, cx + 10, cy + 10, {line_width = 3})
    g:line(cx - 10, cy + 10, cx - 10, cy + 15, {line_width = 2})
    g:line(cx + 10, cy + 10, cx + 10, cy + 15, {line_width = 2})
  end
end

-- Boton grande de menu: sombra desplazada, borde grueso, medallon
-- con icono a la izquierda, titulo y subtitulo
local function draw_menu_button(ctx, g, r, label, sub, icon)
  g:rect(r.x + 7, r.y + 7, r.w, r.h, {radius = 16, fill = true})
  g:rect(r.x, r.y, r.w, r.h, {radius = 16, fill = true, color = 0})
  g:rect(r.x, r.y, r.w, r.h, {radius = 16, line_width = 4})
  local cx, cy = r.x + 54, r.y + r.h // 2
  g:circle(cx, cy, 32, {fill = true, color = 0})
  g:circle(cx, cy, 32, {line_width = 3})
  g:circle(cx, cy, 27, {line_width = 1})
  draw_menu_icon(g, icon, cx, cy)
  -- Texto centrado en el area libre a la derecha del medallon
  local tx = r.x + 96 + (r.w - 108) // 2
  draw_fit(ctx, g, tx, r.y + 20, tr(label), "medium", r.w - 120,
           {bold = true})
  if sub then
    draw_fit(ctx, g, tx, r.y + 56, tr(sub), "small", r.w - 120, {})
  end
end

-- Boton discreto de abajo: Volver / Salir, con flecha o cruz dibujada
local function draw_menu_small(ctx, g, r, label, is_back)
  g:rect(r.x + 5, r.y + 5, r.w, r.h, {radius = 14, fill = true})
  g:rect(r.x, r.y, r.w, r.h, {radius = 14, fill = true, color = 0})
  g:rect(r.x, r.y, r.w, r.h, {radius = 14, line_width = 3})
  local cx, cy = r.x + 38, r.y + r.h // 2
  if is_back then
    g:line(cx + 8, cy - 11, cx - 8, cy, {line_width = 4})
    g:line(cx - 8, cy, cx + 8, cy + 11, {line_width = 4})
  else
    g:line(cx - 8, cy - 8, cx + 8, cy + 8, {line_width = 4})
    g:line(cx + 8, cy - 8, cx - 8, cy + 8, {line_width = 4})
  end
  draw_fit(ctx, g, r.x + r.w // 2 + 16, r.y + r.h // 2 - 14, tr(label),
           "medium", 116, {bold = true})
end

-- Marco y encabezado comun de las 3 capas. step = capa actual (1-3),
-- compact para la capa de dificultad, cuyos botones empiezan antes.
local function draw_menu_header(ctx, g, step, title, subtitle, note, compact)
  g:clear(0)
  draw_checker_strip(g, 0)
  draw_checker_strip(g, H - 24)
  g:rect(12, 36, W - 24, H - 72, {radius = 18, line_width = 3})
  g:rect(20, 44, W - 40, H - 88, {radius = 14, line_width = 1})
  local ty = compact and 56 or 64
  -- Ornamentos a los lados del titulo: ficha y caballo
  draw_chip(g, 68, ty + 20, 2, false)
  draw_ch_piece(g, W - 68, ty + 24, -2)
  draw_fit(ctx, g, W // 2, ty, tr(title), "large", 272, {bold = true})
  local dy = compact and 104 or 126
  draw_divider(g, dy)
  -- Indicador de capa: 3 rombos, rellenos hasta la capa actual
  for i = 1, 3 do
    draw_diamond(g, W // 2 + (i - 2) * 44, dy + 24, 8, i <= step)
  end
  draw_fit(ctx, g, W // 2, compact and 140 or 168, tr(subtitle),
           "medium", 376, {bold = true})
  if note then
    draw_fit(ctx, g, W // 2, compact and 172 or 206, tr(note),
             "small", 376, {})
  end
end

local function draw_games(ctx, g)
  draw_menu_header(ctx, g, 1, "Damas y Ajedrez", "¿Que quieres jugar?",
                   "Dos clásicos de tablero, a puro código", false)
  draw_menu_button(ctx, g, MENU_PVP, "Ajedrez",
                   "Jaque, enroque, coronación", "ajedrez")
  draw_menu_button(ctx, g, MENU_PVC, "Damas",
                   "Captura obligatoria", "damas")
  draw_divider(g, 522)
  draw_fit(ctx, g, W // 2, 542, tr("PvP en el lector o PvC vs la mini IA"),
           "small", 376, {})
  -- Selector de idioma ES/EN (eleccion manual, se guarda)
  for i, l in ipairs({"es", "en"}) do
    local r = lang_rect(i)
    local selected = (lang == l)
    g:rect(r.x + 4, r.y + 4, r.w, r.h, {radius = 20, fill = true})
    if selected then
      g:rect(r.x, r.y, r.w, r.h, {radius = 20, fill = true})
    else
      g:rect(r.x, r.y, r.w, r.h, {radius = 20, fill = true, color = 0})
      g:rect(r.x, r.y, r.w, r.h, {radius = 20, line_width = 3})
    end
    draw_fit(ctx, g, r.x + r.w // 2, r.y + 9, l:upper(), "medium", 66,
             {bold = true, color = selected and 0 or 15})
  end
  draw_menu_small(ctx, g, MENU_EXIT, "Salir", false)
end

local function draw_mode(ctx, g)
  local title = (game_kind == "ajedrez") and "Ajedrez" or "Damas"
  draw_menu_header(ctx, g, 2, title, "¿Como quieres jugar?",
                   "En PvC juegas Claras y mueves primero", false)
  draw_menu_button(ctx, g, MENU_PVP, "2 jugadores (PvP)",
                   "En el mismo lector", "pvp")
  draw_menu_button(ctx, g, MENU_PVC, "Contra la IA (PvC)",
                   "Mini IA, tres dificultades", "pvc")
  draw_divider(g, 522)
  draw_fit(ctx, g, W // 2, 542, tr("Elige modo para empezar la partida"),
           "small", 376, {})
  draw_menu_small(ctx, g, MENU_EXIT, "Volver", true)
end

local function draw_difficulty(ctx, g)
  local title = (game_kind == "ajedrez") and "Ajedrez" or "Damas"
  draw_menu_header(ctx, g, 3, title, "Dificultad de la IA",
                   "Juegas Claras y mueves primero", true)
  for i = 1, 3 do
    local r = diff_rect(i)
    g:rect(r.x + 7, r.y + 7, r.w, r.h, {radius = 16, fill = true})
    g:rect(r.x, r.y, r.w, r.h, {radius = 16, fill = true, color = 0})
    g:rect(r.x, r.y, r.w, r.h, {radius = 16, line_width = 4})
    if difficulty == i then
      -- Ultima dificultad elegida: marco interior y rombo marcador
      g:rect(r.x + 7, r.y + 7, r.w - 14, r.h - 14,
             {radius = 12, line_width = 2})
      draw_diamond(g, r.x + 24, r.y + 24, 8, true)
    end
    -- Medidor de dificultad: 1 a 3 rombos rellenos
    for k = 1, 3 do
      draw_diamond(g, r.x + r.w - 96 + (k - 1) * 32, r.y + 30, 10, k <= i)
    end
    draw_fit(ctx, g, W // 2 - 24, r.y + 14, tr(DIFF_NAMES[i]),
             "medium", 216, {bold = true})
    draw_fit(ctx, g, W // 2, r.y + 50, tr(DIFF_DESCS[i]),
             "small", 356, {})
  end
  draw_menu_small(ctx, g, DIFF_BACK, "Volver", true)
end

local function draw_game(ctx, g)
  draw_game_frame(ctx, g, "Damas", "damas")

  local shown = winner or turn
  local label
  if winner then
    if mode == "pvc" then
      label = (winner == 1) and "¡GANASTE!" or "GANA LA IA"
    else
      label = (winner == 1) and "GANAN LAS CLARAS" or "GANAN LAS OSCURAS"
    end
  elseif mode == "pvc" then
    label = (turn == 1) and "TU TURNO" or "TURNO DE LA IA"
  else
    label = (turn == 1) and "TURNO: CLARAS" or "TURNO: OSCURAS"
  end
  draw_turn_band(ctx, g, shown, label, "damas")
  local human = (mode == "pvp") or (turn == 1)
  local alert = winner ~= nil or ai_pending or must_continue
    or (human and any_capture(turn))
  draw_msg_pill(ctx, g, msg, alert)
  draw_board_frame(ctx, g, shown, winner, false)

  for r = 1, 8 do for c = 1, 8 do
    local x, y = BX + (c - 1) * CELL, BY + (r - 1) * CELL
    if (r + c) % 2 == 1 then
      g:pattern(x, y, CELL, CELL, {kind = "dot", density = 28})
    end
    g:rect(x, y, CELL, CELL, {line_width = 1})
  end end

  for _, m in ipairs(legal) do
    local cx = BX + (m.c - 1) * CELL + CELL // 2
    local cy = BY + (m.r - 1) * CELL + CELL // 2
    g:circle(cx, cy, 8, {fill = true})
    g:circle(cx, cy, 8, {line_width = 2, color = 0})
  end

  for r = 1, 8 do for c = 1, 8 do
    local p = board[r][c]
    if p ~= 0 then
      local cx = BX + (c - 1) * CELL + CELL // 2
      local cy = BY + (r - 1) * CELL + CELL // 2
      if side_of(p) == 1 then
        g:circle(cx, cy, 21, {fill = true, color = 0})
        g:circle(cx, cy, 21, {line_width = 3})
        g:circle(cx, cy, 14, {line_width = 2})
      else
        g:circle(cx, cy, 21, {fill = true})
        g:circle(cx, cy, 14, {line_width = 2, color = 0})
      end
      if is_king(p) then
        local col = (side_of(p) == 1) and 15 or 0
        g:line(cx - 9, cy + 6, cx - 9, cy - 6, {line_width = 3, color = col})
        g:line(cx - 9, cy - 6, cx, cy + 1, {line_width = 3, color = col})
        g:line(cx, cy + 1, cx + 9, cy - 6, {line_width = 3, color = col})
        g:line(cx + 9, cy - 6, cx + 9, cy + 6, {line_width = 3, color = col})
        g:line(cx - 9, cy + 6, cx + 9, cy + 6, {line_width = 3, color = col})
      end
    end
  end end

  -- Captura obligatoria del jugador humano: marco + "!" y anillos
  local human_turn = (mode == "pvp") or (turn == 1)
  if not winner and human_turn and not ai_pending and any_capture(turn) then
    for _, p in ipairs(capturers(turn)) do
      local x, y = BX + (p.c - 1) * CELL, BY + (p.r - 1) * CELL
      local cx, cy = x + CELL // 2, y + CELL // 2
      g:rect(x + 2, y + 2, CELL - 4, CELL - 4, {line_width = 4})
      draw_badge(ctx, g, cx + 17, cy - 17, "!", false)
      if not sel then
        for _, m in ipairs(moves_on(board, p.r, p.c, true)) do
          local dx = BX + (m.c - 1) * CELL + CELL // 2
          local dy = BY + (m.r - 1) * CELL + CELL // 2
          g:circle(dx, dy, 10, {line_width = 3})
          g:circle(dx, dy, 3, {fill = true})
        end
      end
    end
  end

  if sel and not ai_pending then
    local x, y = BX + (sel.c - 1) * CELL, BY + (sel.r - 1) * CELL
    g:rect(x + 2, y + 2, CELL - 4, CELL - 4, {line_width = 4})
    g:rect(x + 7, y + 7, CELL - 14, CELL - 14, {line_width = 2})
  end

  -- Tutorial: jugada sugerida, distintivo ? en el origen y doble
  -- anillo en el destino
  if mode == "pvc" and difficulty == 1 and turn == 1
     and not winner and not ai_pending and not must_continue then
    local hint_m = tutorial_hint()
    if hint_m then
      local ox = BX + (hint_m.fc - 1) * CELL + CELL // 2
      local oy = BY + (hint_m.fr - 1) * CELL + CELL // 2
      local dx = BX + (hint_m.c - 1) * CELL + CELL // 2
      local dy = BY + (hint_m.r - 1) * CELL + CELL // 2
      g:circle(dx, dy, 16, {line_width = 3})
      g:circle(dx, dy, 11, {line_width = 2})
      draw_badge(ctx, g, ox - 17, oy - 17, "?", true)
    end
  end

  draw_counter_row(ctx, g, count_on(board, 1), count_on(board, 2), "damas")
  draw_game_buttons(ctx, g)
  local hint
  if winner then hint = "Reiniciar o Menu: otra partida"
  elseif ai_pending then hint = "La IA esta pensando..."
  elseif must_continue then hint = "Toca un destino marcado para seguir"
  elseif human_turn and any_capture(turn) then hint = "Solo se mueven las piezas con !"
  elseif mode == "pvc" and difficulty == 1 and turn == 1 then
    hint = "Sugerencia: pieza ? al doble anillo"
  elseif sel then hint = "Toca un destino marcado"
  else hint = "Toca tu pieza y luego su destino" end
  draw_hint_line(ctx, g, hint)
end

function on_draw(ctx, g)
  detect_lang(ctx)
  if screen == "games" then draw_games(ctx, g)
  elseif screen == "mode" then draw_mode(ctx, g)
  elseif screen == "difficulty" then draw_difficulty(ctx, g)
  elseif game_kind == "ajedrez" then draw_chess_game(ctx, g)
  else draw_game(ctx, g) end
end

----------------------------------------------------------------------
-- Entrada
----------------------------------------------------------------------

function on_input(ctx, ev)
  if ev.type == "pointer" and ev.phase == "up" and ev.gesture == "tap" then
    if screen == "games" then
      if in_rect(ev, MENU_PVP) then
        game_kind = "ajedrez" screen = "mode" ctx:invalidate("full")
      elseif in_rect(ev, MENU_PVC) then
        game_kind = "damas" screen = "mode" ctx:invalidate("full")
      elseif in_rect(ev, lang_rect(1)) then
        set_lang(ctx, "es")
      elseif in_rect(ev, lang_rect(2)) then
        set_lang(ctx, "en")
      elseif in_rect(ev, MENU_EXIT) then
        ctx:quit()
      end
      return true
    end
    if screen == "mode" then
      if in_rect(ev, MENU_PVP) then
        mode = "pvp" start_game(ctx)
      elseif in_rect(ev, MENU_PVC) then
        mode = "pvc" screen = "difficulty" ctx:invalidate("full")
      elseif in_rect(ev, MENU_EXIT) then
        screen = "games" ctx:invalidate("full")
      end
      return true
    end
    if screen == "difficulty" then
      if in_rect(ev, DIFF_BACK) then
        screen = "mode" ctx:invalidate("full")
      else
        for i = 1, 3 do
          if in_rect(ev, diff_rect(i)) then
            difficulty = i
            start_game(ctx)
            break
          end
        end
      end
      return true
    end
    -- Pantalla de juego
    if game_kind == "ajedrez" and ch_promo_tap(ctx, ev) then
      return true
    end
    if ev.y >= BTN_Y and ev.y <= BTN_Y + BTN_H then
      if ev.x < 168 then
        go_games(ctx)
      elseif ev.x < 316 then
        start_game(ctx)
      else
        ctx:quit()
      end
      return true
    end
    local c = (ev.x - BX) // CELL + 1
    local r = (ev.y - BY) // CELL + 1
    if inside(r, c) then
      if game_kind == "ajedrez" then ch_tap_board(ctx, r, c)
      else tap_board(ctx, r, c) end
      return true
    end
  end
  -- Back se responde en la bajada (down): si no, el firmware ofrece
  -- salir. La subida (up) de esa misma pulsacion tambien se consume.
  if ev.type == "key" and ev.key == "back" and ev.phase == "up"
     and back_consumed then
    back_consumed = false
    return true
  end
  if ev.type == "key" and ev.key == "back" and ev.phase == "down" then
    back_consumed = true
    if screen == "game" then
      go_games(ctx)
      return true
    elseif screen == "difficulty" then
      screen = "mode" ctx:invalidate("full")
      return true
    elseif screen == "mode" then
      screen = "games" ctx:invalidate("full")
      return true
    end
    back_consumed = false
    return false  -- en el menu de juegos, el sistema ofrece salir
  end
  return false
end
