# SPDX-License-Identifier: GPL-3.0-or-later
extends Node2D
var W := 540.0
var H := 840.0
const COLS := 42
const ROWS := 40
const TILE := 12.0
var GRID := Vector2(18, 150)
const R := 4.0
var PY := 680.0
const PW := 108.0
const PH := 18.0
const TOP_Y := 110.0
const TOP_W := 92.0
const CEILING := 90.0
const TOUCH_HEIGHT := 160.0
const COLOR_PERIOD := 1.4
const EFFECT_COLORS := [Color("63c7f5"), Color("f6ce68"), Color("8bd8a3"), Color("56c8ae"), Color("ee9b56"), Color("ef6674"), Color("a99be9"), Color("c2d5fa")]
const EFFECT_LABELS := ["↔", "»", "×1.50", "×1.75", "×2", "×2.25", "×0.50", "×0.75"]
const EFFECT_SPEEDS := [1.0, 1.0, 1.5, 1.75, 2.0, 2.25, 0.5, 0.75]
const EFFECT_TIMES := [3.0, 4.0, 4.0, 4.0, 4.0, 4.0, 6.0, 6.0]
const INK := Color("edf4f6")
const MUTED := Color("a6c1cb")
const MODE := Rect2(18, 15, 116, 34)
var SOUND := Rect2(326, 15, 92, 34)
var LANG := Rect2(430, 15, 92, 34)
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
var holding := false
var mouse_held := false
var keyboard_held := false
var top_phase := 0.0
var top_x := 270.0
var effect := -1
var effect_left := 0.0
var top_kind := 0
var color_elapsed := 0.0
var fast_bag: Array[int] = []
var other_bag: Array[int] = []
var sound_on := true
var sounds: Array[AudioStreamWAV] = []
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var hit_cooldown := 0.0
var speed := 425.0
var settings := ConfigFile.new()
var finger := -1

func _ready() -> void:
	rng.randomize()
	update_layout()
	get_viewport().size_changed.connect(update_layout)
	setup_audio()
	spanish = OS.get_locale_language() == "es"
	if settings.load("user://settings.cfg") == OK:
		spanish = bool(settings.get_value("game", "spanish", spanish))
		relaxed = bool(settings.get_value("game", "relaxed", false))
		best = int(settings.get_value("game", "best", 0))
		sound_on = bool(settings.get_value("game", "sound", true))
	new_game()

func update_layout() -> void:
	var size := get_viewport_rect().size
	if size.x < 1.0 or size.y < 1.0:
		return
	var old_grid := GRID
	W = maxf(540.0, size.x)
	H = maxf(840.0, size.y)
	PY = H - TOUCH_HEIGHT
	GRID = Vector2((W - COLS * TILE) / 2.0, maxf(150.0, (TOP_Y + PH + PY - ROWS * TILE) / 2.0))
	SOUND.position.x = W - 214.0
	LANG.position.x = W - 110.0
	paddle = clampf(paddle, PW / 2.0, W - PW / 2.0)
	top_x = clampf(top_x, TOP_W / 2.0, W - TOP_W / 2.0)
	if state == "ready":
		ball = Vector2(paddle, PY - R - 2.0)
	else:
		ball += GRID - old_grid
		ball = ball.clamp(Vector2(R, CEILING + R), Vector2(W - R, PY - R))

func tone(freq: float, end_freq: float, duration: float, gain: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(duration * rate)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / float(frames)
		phase += TAU * lerpf(freq, end_freq, t) / float(rate)
		var env := minf(1.0, t * 35.0) * pow(1.0 - t, 2.0)
		var sample := int(sin(phase) * env * gain * 32767.0)
		bytes.encode_s16(i * 2, sample)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	return wav

func setup_audio() -> void:
	sounds = [tone(650, 400, 0.055, 0.24), tone(290, 420, 0.085, 0.25), tone(500, 1400, 0.18, 0.3), tone(240, 85, 0.25, 0.3), tone(520, 1040, 0.32, 0.28)]
	for i in range(8):
		var player := AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)

func play_sound(kind: int) -> void:
	if not sound_on or voices.is_empty():
		return
	if kind == 0:
		if hit_cooldown > 0.0:
			return
		hit_cooldown = 0.045
	var player := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	player.stream = sounds[kind]
	player.play()

func tr2(en: String, es: String) -> String:
	return es if spanish else en

func save_settings() -> void:
	settings.set_value("game", "spanish", spanish)
	settings.set_value("game", "relaxed", relaxed)
	settings.set_value("game", "best", best)
	settings.set_value("game", "sound", sound_on)
	settings.save("user://settings.cfg")

func new_game() -> void:
	score = 0
	level = 1
	lives = 5
	holding = false
	new_level()

func new_level() -> void:
	cells.resize(COLS * ROWS)
	cells.fill(0)
	remaining = 0
	var pattern_level := maxi(1, level - 3)
	var phase := float(pattern_level) * 0.71
	for y in range(ROWS):
		for x in range(COLS):
			var dx := float(x) - 20.5
			var dy := float(y) - 18.5
			var r := Vector2(dx, dy).length()
			var a := atan2(dy, dx)
			var solid := absf(r - 16.0) < 3.0 or absf(r - 8.5) < 2.4 or r < 2.5
			var gate := absf(sin(a + phase + (1.35 if r < 12.0 else 0.0))) < 0.17 and r > 3.0
			if pattern_level % 3 == 2:
				solid = absf(dx) + absf(dy) < 23.0 and (floori((dx + dy + 80.0) / 5.0) % 2 == 0 or absf(dx) < 1.5)
				gate = absf(dx - dy - 3.0) < 1.8
			elif pattern_level % 3 == 0:
				solid = r < 18.5 and sin(a * 4.0 + r * 0.46 + phase) > 0.12
				gate = false
			# Compact beginner mazes: contiguous brick masses, with wide open passages.
			if level == 1:
				solid = x >= 9 and x <= 32 and y >= 12 and y <= 24
				gate = (x >= 18 and x <= 23) or (y >= 16 and y <= 19)
			elif level == 2:
				solid = x >= 6 and x <= 35 and y >= 8 and y <= 29
				gate = (x >= 18 and x <= 23) or (y >= 17 and y <= 20) or ((x >= 10 and x <= 13 or x >= 28 and x <= 31) and y >= 20) or ((x >= 10 and x <= 13 or x >= 28 and x <= 31) and y <= 17)
			elif level == 3:
				solid = x >= 4 and x <= 37 and y >= 5 and y <= 32
				# Alternating entrances, connected transverse tunnels and blind bays.
				gate = (y >= 10 and y <= 13 and x <= 31) or (y >= 20 and y <= 23 and x >= 10) or (x >= 18 and x <= 21 and y >= 13 and y <= 20) or (x >= 9 and x <= 12 and y >= 23) or (x >= 29 and x <= 32 and y <= 10) or (x >= 25 and x <= 28 and y >= 27)

			if solid and not gate:
				cells[y * COLS + x] = 1 if level <= 3 else (3 if r < 3.0 else (2 if absf(sin(x * 0.71 + y * 0.37 + pattern_level)) > 0.94 else 1))
				remaining += 1
	initial = remaining
	top_phase = 0.0
	top_x = TOP_W / 2.0
	fast_bag.clear()
	other_bag.clear()
	top_kind = 0 if rng.randf() < 0.5 else 2
	next_top_kind()
	color_elapsed = 0.0
	speed = minf(370.0 + (level - 1) * 18.0, 670.0)
	reset_ball()

func reset_ball() -> void:
	ball = Vector2(paddle, PY - R - 2.0)
	velocity = Vector2.ZERO
	effect = -1
	effect_left = 0.0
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

func pointer_down(p: Vector2) -> bool:
	if LANG.has_point(p):
		spanish = not spanish
		save_settings()
	elif SOUND.has_point(p):
		sound_on = not sound_on
		save_settings()
	elif MODE.has_point(p):
		relaxed = not relaxed
		save_settings()
		new_game()
	elif p.y >= PY + PH:
		move_paddle(p.x)
		if state == "over" or state == "cleared":
			launch()
		holding = true
		launch()
		return true
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1:
			if pointer_down(event.position):
				finger = event.index
		elif not event.pressed and finger == event.index:
			finger = -1
			holding = false
	elif event is InputEventScreenDrag:
		if event.index == finger and holding:
			move_paddle(event.position.x)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_held = pointer_down(event.position)
			else:
				mouse_held = false
				holding = false
	elif event is InputEventMouseMotion:
		if mouse_held:
			move_paddle(event.position.x)
	elif event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		keyboard_held = event.pressed
		holding = keyboard_held
		if holding:
			if state == "over" or state == "cleared":
				launch()
			launch()

func multiplier() -> float:
	return float(EFFECT_SPEEDS[effect]) if effect >= 0 else 1.0

func next_top_kind() -> void:
	# Alternate fast effects with slow/utility effects; shuffle each bag independently.
	var was_fast := top_kind >= 2 and top_kind <= 5
	if was_fast:
		if other_bag.is_empty():
			other_bag.assign([0, 1, 6, 7])
			other_bag.shuffle()
		top_kind = other_bag.pop_back()
	else:
		if fast_bag.is_empty():
			fast_bag.assign([2, 3, 4, 5])
			fast_bag.shuffle()
		top_kind = fast_bag.pop_back()

func activate(kind: int) -> void:
	effect = kind
	effect_left = float(EFFECT_TIMES[kind])
	if velocity.length_squared() > 0.0:
		velocity = velocity.normalized() * speed * multiplier()
	play_sound(2)

func advance_extras(dt: float) -> void:
	top_phase += dt * 155.0
	var span := W - TOP_W
	top_x = TOP_W / 2.0 + pingpong(top_phase, span)
	color_elapsed += dt
	while color_elapsed >= COLOR_PERIOD:
		color_elapsed -= COLOR_PERIOD
		next_top_kind()
	hit_cooldown = maxf(0.0, hit_cooldown - dt)
	if effect_left > 0.0:
		effect_left = maxf(0.0, effect_left - dt)
		if effect_left == 0.0:
			effect = -1
			if velocity.length_squared() > 0.0:
				velocity = velocity.normalized() * speed

func damage(i: int, piercing: bool) -> void:
	cells[i] = 0 if piercing else cells[i] - 1
	score += 10
	best = maxi(best, score)
	play_sound(0)
	if cells[i] == 0:
		remaining -= 1

func step(dt: float) -> void:
	var old := ball
	ball += velocity * dt
	var piercing := effect == 1
	if piercing:
		if ball.x < -R:
			ball.x += W + 2.0 * R
		elif ball.x > W + R:
			ball.x -= W + 2.0 * R
		if ball.y < CEILING:
			ball.y = PY - R - 2.0
	else:
		if ball.x < R:
			ball.x = R
			velocity.x = absf(velocity.x)
		elif ball.x > W - R:
			ball.x = W - R
			velocity.x = -absf(velocity.x)
		if velocity.y < 0.0 and old.y - R >= TOP_Y + PH and ball.y - R <= TOP_Y + PH and absf(ball.x - top_x) <= TOP_W / 2.0 + R:
			ball.y = TOP_Y + PH + R + 0.1
			# The color at contact selects the effect; ceiling misses give nothing.
			if top_kind == 0:
				var upper_angle := clampf((ball.x - top_x) / (TOP_W / 2.0), -1.0, 1.0) * 1.18
				if absf(upper_angle) < 0.1:
					upper_angle = -0.1 if upper_angle < 0.0 else 0.1
				velocity = Vector2(sin(upper_angle), cos(upper_angle)) * speed
			else:
				velocity.y = absf(velocity.y)
			activate(top_kind)
		if ball.y < CEILING + R:
			ball.y = CEILING + R
			velocity.y = absf(velocity.y)
	if velocity.y > 0.0 and old.y + R <= PY and ball.y + R >= PY and absf(ball.x - paddle) <= PW / 2.0 + R:
		var angle := clampf((ball.x - paddle) / (PW / 2.0), -1.0, 1.0) * 1.18
		if absf(angle) < 0.1:
			angle = -0.1 if angle < 0 else 0.1
		velocity = Vector2(sin(angle), -cos(angle)) * speed * multiplier()
		ball.y = PY - R - 0.1
		play_sound(1)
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
			damage(i, piercing)
			if piercing:
				continue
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
		play_sound(4)
		save_settings()
	elif ball.y > PY + PH + R + 12.0:
		play_sound(3)
		if not relaxed:
			lives -= 1
		if lives <= 0:
			state = "over"
			save_settings()
		else:
			reset_ball()

func _physics_process(delta: float) -> void:
	if holding and state == "playing":
		advance_extras(delta)
		if keyboard_held:
			move_paddle(paddle + Input.get_axis("ui_left", "ui_right") * 420.0 * delta)
		# Recompute step size after every collision: a top hit may change speed instantly.
		var time_left := delta
		while time_left > 0.000001 and state == "playing":
			var substep := minf(time_left, 1.8 / maxf(1.0, velocity.length()))
			step(substep)
			time_left -= substep
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		holding = false
		mouse_held = false
		keyboard_held = false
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
	pill(SOUND, tr2("Sound", "Sonido") if sound_on else tr2("Muted", "Silencio"))
	pill(LANG, "ES / EN")
	label_at("BrickBurrow", Vector2(144, 37), 19)
	label_at(tr2("Level", "Nivel") + " %d" % level, Vector2(18, 74), 17)
	label_at(tr2("Score", "Puntos") + " %d" % score, Vector2(130, 74), 17)
	label_at(tr2("Best", "Récord") + " %d" % best, Vector2(280, 74), 15, MUTED)
	label_at("∞" if relaxed else tr2("Lives", "Vidas") + " %d" % lives, Vector2(W - 95.0, 74), 16, MUTED)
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
	draw_rect(Rect2(18, 84, W - 36.0, 3), Color("25313c"))
	draw_rect(Rect2(18, 84, (W - 36.0) * clampf(progress, 0.0, 1.0), 3), Color("46988b"))
	var top_color: Color = EFFECT_COLORS[top_kind]
	draw_rect(Rect2(top_x - TOP_W / 2.0, TOP_Y, TOP_W, PH), top_color)
	var tag: String = EFFECT_LABELS[top_kind]
	var tag_width := ThemeDB.fallback_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	label_at(tag, Vector2(top_x - tag_width / 2.0, TOP_Y + 14.0), 15, Color("10171e"))
	draw_rect(Rect2(top_x - TOP_W / 2.0, TOP_Y + PH + 3.0, TOP_W * (1.0 - color_elapsed / COLOR_PERIOD), 2), top_color)
	draw_rect(Rect2(0, PY + PH + 14.0, W, H - PY - PH - 14.0), Color("10171e"))
	draw_line(Vector2(0, PY + PH + 14.0), Vector2(W, PY + PH + 14.0), Color("344552"), 1.0)
	draw_rect(Rect2(paddle - PW / 2.0, PY, PW, PH), Color("fa987a"))
	if effect >= 0:
		draw_circle(ball, R + 3.0, Color(EFFECT_COLORS[effect], 0.28))
	draw_circle(ball, R, EFFECT_COLORS[effect] if effect >= 0 else Color("fff7e2"))
	if effect >= 0:
		centered(EFFECT_LABELS[effect] + "  %.1fs" % effect_left, PY - 19.0, 20, EFFECT_COLORS[effect])
	if not holding or state != "playing":
		draw_rect(Rect2(W / 2.0 - 205.0, PY - 107.0, 410, 64), Color("10171e"))
		var message := tr2("Hold to launch", "Mantén pulsado para lanzar")
		if state == "playing":
			message = tr2("Paused — hold to resume", "Pausa — mantén para seguir")
		elif state == "cleared":
			message = tr2("Level cleared — hold", "Nivel superado — mantén")
		elif state == "over":
			message = tr2("Game over — hold to retry", "Fin de partida — mantén")
		centered(message, PY - 68.0, 20)
	centered(tr2("HOLD + DRAG HERE", "MANTÉN Y ARRASTRA AQUÍ"), PY + 68.0, 17, MUTED)
	centered(tr2("Release to pause", "Suelta para pausar"), PY + 94.0, 14, MUTED)
