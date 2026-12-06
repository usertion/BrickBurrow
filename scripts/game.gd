# SPDX-License-Identifier: GPL-3.0-or-later
extends Node2D
const W := 540.0
const H := 840.0
const COLS := 42
const ROWS := 40
const TILE := 12.0
const GRID := Vector2(18, 102)
const R := 4.0
const PY := 748.0
const PW := 108.0
const INK := Color("edf4f6")
const MUTED := Color("a6c1cb")
const MODE := Rect2(18, 15, 116, 34)
const PAUSE := Rect2(326, 15, 92, 34)
const LANG := Rect2(430, 15, 92, 34)
var cells := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var ball := Vector2.ZERO
var velocity := Vector2.ZERO
var paddle := 270.0
var remaining := 0
var initial := 0
var score := 0
var level := 1
var lives := 5
var best := 0
var spanish := false
var relaxed := false
var state := "ready"
var paused := false
var speed := 425.0
var settings := ConfigFile.new()
var finger := -1

func _ready() -> void:
	rng.randomize()
	spanish = OS.get_locale_language() == "es"
	if settings.load("user://settings.cfg") == OK:
		spanish = bool(settings.get_value("game", "spanish", spanish))
		relaxed = bool(settings.get_value("game", "relaxed", false))
		best = int(settings.get_value("game", "best", 0))
	new_game()

func tr2(en: String, es: String) -> String:
	return es if spanish else en

func save_settings() -> void:
	settings.set_value("game", "spanish", spanish)
	settings.set_value("game", "relaxed", relaxed)
	settings.set_value("game", "best", best)
	settings.save("user://settings.cfg")

func new_game() -> void:
	score = 0
	level = 1
	lives = 5
	paused = false
	new_level()

func new_level() -> void:
	cells.resize(COLS * ROWS)
	cells.fill(0)
	remaining = 0
	var phase := float(level) * 0.71
	for y in range(ROWS):
		for x in range(COLS):
			var dx := float(x) - 20.5
			var dy := float(y) - 18.5
			var r := Vector2(dx, dy).length()
			var a := atan2(dy, dx)
			var solid := absf(r - 16.0) < 3.0 or absf(r - 8.5) < 2.4 or r < 2.5
			var gate := absf(sin(a + phase + (1.35 if r < 12.0 else 0.0))) < 0.17 and r > 3.0
			if level % 3 == 2:
				solid = absf(dx) + absf(dy) < 23.0 and (floori((dx + dy + 80.0) / 5.0) % 2 == 0 or absf(dx) < 1.5)
				gate = absf(dx - dy - 3.0) < 1.8
			elif level % 3 == 0:
				solid = r < 18.5 and sin(a * 4.0 + r * 0.46 + phase) > 0.12
				gate = false
			if solid and not gate:
				cells[y * COLS + x] = 3 if r < 3.0 else (2 if absf(sin(x * 0.71 + y * 0.37 + level)) > 0.94 else 1)
				remaining += 1
	initial = remaining
	speed = minf(425.0 + (level - 1) * 22.0, 670.0)
	reset_ball()

func reset_ball() -> void:
	ball = Vector2(paddle, PY - R - 2.0)
	velocity = Vector2.ZERO
	state = "ready"

func launch() -> void:
	if state == "ready":
		velocity = Vector2(rng.randf_range(-0.42, 0.42), -1.0).normalized() * speed
		state = "playing"
	elif state == "over":
		new_game()
	elif state == "cleared":
		level += 1
		new_level()

func move_paddle(x: float) -> void:
	paddle = clampf(x, PW / 2.0, W - PW / 2.0)
	if state == "ready":
		ball.x = paddle

func pointer_down(p: Vector2) -> void:
	if LANG.has_point(p):
		spanish = not spanish
		save_settings()
	elif MODE.has_point(p):
		relaxed = not relaxed
		save_settings()
		new_game()
	elif PAUSE.has_point(p):
		if state == "playing" or state == "ready":
			paused = not paused
	elif paused:
		paused = false
	else:
		move_paddle(p.x)
		launch()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1:
			finger = event.index
			pointer_down(event.position)
		elif not event.pressed and finger == event.index:
			finger = -1
	elif event is InputEventScreenDrag:
		if event.index == finger and not paused:
			move_paddle(event.position.x)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			pointer_down(event.position)
	elif event is InputEventMouseMotion:
		if not paused:
			move_paddle(event.position.x)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			if paused:
				paused = false
			else:
				launch()
		elif event.keycode == KEY_P:
			paused = not paused

func step(dt: float) -> void:
	var old := ball
	ball += velocity * dt
	if ball.x < R:
		ball.x = R
		velocity.x = absf(velocity.x)
	elif ball.x > W - R:
		ball.x = W - R
		velocity.x = -absf(velocity.x)
	if ball.y < R:
		ball.y = R
		velocity.y = absf(velocity.y)
	if velocity.y > 0.0 and old.y + R <= PY and ball.y + R >= PY and absf(ball.x - paddle) <= PW / 2.0 + R:
		var angle := clampf((ball.x - paddle) / (PW / 2.0), -1.0, 1.0) * 1.18
		if absf(angle) < 0.1:
			angle = -0.1 if angle < 0 else 0.1
		velocity = Vector2(sin(angle), -cos(angle)) * speed
		ball.y = PY - R - 0.1
	var lo := Vector2i(((ball - Vector2.ONE * R - GRID) / TILE).floor())
	var hi := Vector2i(((ball + Vector2.ONE * R - GRID) / TILE).floor())
	var hit := false
	for y in range(maxi(0, lo.y), mini(ROWS - 1, hi.y) + 1):
		if hit:
			break
		for x in range(maxi(0, lo.x), mini(COLS - 1, hi.x) + 1):
			var i := y * COLS + x
			if cells[i] == 0:
				continue
			var p := GRID + Vector2(x, y) * TILE
			var rect := Rect2(p + Vector2.ONE * 0.65, Vector2.ONE * (TILE - 1.3))
			var nearest := ball.clamp(rect.position, rect.end)
			if ball.distance_squared_to(nearest) > R * R:
				continue
			cells[i] -= 1
			score += 10
			best = maxi(best, score)
			if cells[i] == 0:
				remaining -= 1
			if old.x + R <= rect.position.x or old.x - R >= rect.end.x:
				velocity.x = -velocity.x
			elif old.y + R <= rect.position.y or old.y - R >= rect.end.y:
				velocity.y = -velocity.y
			elif absf(ball.x - nearest.x) > absf(ball.y - nearest.y):
				velocity.x = -velocity.x
			else:
				velocity.y = -velocity.y
			ball = old
			hit = true
			break
	if remaining == 0:
		state = "cleared"
		save_settings()
	elif ball.y > H + R:
		if not relaxed:
			lives -= 1
		if lives <= 0:
			state = "over"
			save_settings()
		else:
			reset_ball()

func _physics_process(delta: float) -> void:
	if not paused and state == "playing":
		var n := maxi(1, ceili(speed * delta / 2.0))
		for j in range(n):
			step(delta / n)
			if state != "playing":
				break
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if state == "playing":
			paused = true
		finger = -1
		save_settings()

func label_at(s: String, p: Vector2, size: int, color: Color = INK) -> void:
	draw_string(ThemeDB.fallback_font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func centered(s: String, y: float, size: int, color: Color = INK) -> void:
	var width := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	label_at(s, Vector2((W - width) / 2.0, y), size, color)

func pill(rect: Rect2, s: String) -> void:
	draw_rect(rect, Color("25313c"))
	var width := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	label_at(s, rect.position + Vector2((rect.size.x - width) / 2.0, 22), 14)

func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("151e28"))
	if cells.size() != COLS * ROWS:
		return
	pill(MODE, tr2("Relax", "Relajado") if relaxed else tr2("Classic", "Clásico"))
	pill(PAUSE, tr2("Resume", "Seguir") if paused else tr2("Pause", "Pausa"))
	pill(LANG, "ES / EN")
	label_at("BrickBurrow", Vector2(144, 37), 19)
	label_at(tr2("Level", "Nivel") + " %d" % level, Vector2(18, 74), 17)
	label_at(tr2("Score", "Puntos") + " %d" % score, Vector2(130, 74), 17)
	label_at(tr2("Best", "Récord") + " %d" % best, Vector2(280, 74), 15, MUTED)
	label_at("∞" if relaxed else tr2("Lives", "Vidas") + " %d" % lives, Vector2(445, 74), 16, MUTED)
	for y in range(ROWS):
		for x in range(COLS):
			var value := cells[y * COLS + x]
			if value == 0:
				continue
			var r := Vector2(x - 20.5, y - 18.5).length()
			var color := Color("f4ce69") if value == 3 else (Color("c88068") if value == 2 else (Color("487fa6") if r > 12.0 else Color("46988b")))
			var p := GRID + Vector2(x, y) * TILE
			draw_rect(Rect2(p + Vector2.ONE * 0.65, Vector2.ONE * (TILE - 1.3)), color)
	var progress := 1.0 - float(remaining) / maxf(1.0, float(initial))
	draw_rect(Rect2(18, 595, 504, 3), Color("25313c"))
	draw_rect(Rect2(18, 595, 504 * clampf(progress, 0.0, 1.0), 3), Color("46988b"))
	centered(tr2("Bricks left: ", "Ladrillos restantes: ") + str(remaining), 620, 14, MUTED)
	draw_rect(Rect2(paddle - PW / 2.0, PY, PW, 9), Color("fa987a"))
	draw_circle(ball, R, Color("fff7e2"))
	if paused or state != "playing":
		draw_rect(Rect2(65, 646, 410, 69), Color("10171e"))
		var message := tr2("Tap to launch", "Toca para lanzar")
		if paused:
			message = tr2("Paused — tap to resume", "Pausa — toca para seguir")
		elif state == "cleared":
			message = tr2("Level cleared — tap", "Nivel superado — toca")
		elif state == "over":
			message = tr2("Game over — retry", "Fin de partida — reintentar")
		centered(message, 686, 20)
	centered(tr2("Drag to move · Break. Bounce. Explore.", "Arrastra para mover · Rompe. Rebota. Explora."), 808, 15, MUTED)
