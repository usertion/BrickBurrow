# SPDX-License-Identifier: GPL-3.0-or-later
extends Node2D
var W := 540.0
var H := 840.0
var COLS := 21
var ROWS := 20
var TILE := 24.0
var GRID := Vector2(18, 150)
const BASE_R := 8.0
var R := 8.0
const MAX_LIVES := 9
const COMBO_GOAL := 50
const VITAL_COLOR := Color("e85b79")
const WALL := -1
const WALL_COLOR := Color("63717d")
const WALL_EDGE := Color("93a2ad")
const DOOR_COLOR := Color("e6ad68")
const MAX_BALLS := 9
const SPLIT_COLORS := {2: Color("78b9e8"), 3: Color("b299ee"), 5: Color("f6ce68")}
var PY := 680.0
const PW := 108.0
const PH := 18.0
const TOP_Y := 110.0
const TOP_W := 92.0
const CEILING := 90.0
const TOUCH_HEIGHT := 160.0
const COLOR_PERIOD := 1.4
const EFFECT_COLORS := [Color("63c7f5"), Color("f6ce68"), Color("8bd8a3"), Color("56c8ae"), Color("ee9b56"), Color("ef6674"), Color("a99be9"), Color("c2d5fa"), Color("ffae69"), Color("f06d83"), Color("78e8e1"), Color("e58ac4"), Color("a7e58a"), Color("9b9ec1"), Color("74c7ed"), Color("d98c62"), Color("9dddeb"), Color("b18c7c"), Color("d75465")]
const EFFECT_LABELS := ["↔", "»", "×1.50", "×1.75", "×2", "×2.25", "×0.50", "×0.75", "BOOM", "½ P", "×3 B", "⇄", "BIG", "GHOST", "MAG", "CHAOS", "SAFE", "HEAVY", "REGEN"]
const EFFECT_SPEEDS := [1.0, 1.0, 1.5, 1.75, 2.0, 2.25, 0.5, 0.75, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
const EFFECT_TIMES := [3.0, 4.0, 4.0, 4.0, 4.0, 4.0, 6.0, 6.0, 5.0, 6.0, 6.0, 4.0, 5.0, 5.0, 6.0, 6.0, 5.0, 5.0, 2.0]
const NEW_POWER_EN := ["Shockwave", "Shrink", "Multiball", "Mirror", "Giant", "Ghost", "Magnet", "Chaos", "Shield", "Heavy", "Regeneration"]
const NEW_POWER_ES := ["Onda expansiva", "Encogimiento", "Multibola", "Espejo", "Gigante", "Fantasma", "Imán", "Caos", "Escudo", "Pala pesada", "Regeneración"]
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
var combo := 0
var life_brick := -1
var reward_flash := 0.0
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
var power_bag: Array[int] = []
var original_cells := PackedInt32Array()
var door_cells := PackedInt32Array()
var split_bricks: Dictionary = {}
var wall_hits: Dictionary = {}
var weakened := false
var stalled := 0.0
var rescue_knife := 0.0
var hunt_index := -1
var pending_split := 0
var motion_watch: Dictionary = {}
var assist_flash := 0.0
var split_flash := 0.0
var split_message := ""
var assist_en := ""
var assist_es := ""
var wall_sound_cooldown := 0.0
var extras: Array[Dictionary] = []
var auxiliary := false
var aux_lost := false
var target_paddle := 270.0
var save_elapsed := 0.0
var loaded := false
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
	if not load_game():
		new_game()
	loaded = true

func configure_grid() -> void:
	COLS = 21 if level < 6 else 42
	ROWS = 20 if level < 6 else 40
	TILE = 24.0 if level < 6 else 12.0
	GRID = Vector2((W - COLS * TILE) / 2.0, maxf(150.0, (TOP_Y + PH + PY - ROWS * TILE) / 2.0))

func paddle_width() -> float:
	return PW * 0.5 if effect == 9 else PW

func power_count() -> int:
	return mini(EFFECT_LABELS.size(), 8 + maxi(0, floori((level - 5) / 2.0) + 1))

func save_path() -> String:
	return "user://relaxed_v5.cfg" if relaxed else "user://classic_v5.cfg"

func save_game() -> void:
	if not loaded or cells.size() != COLS * ROWS or auxiliary:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("run", "data", {
		"level": level, "score": score, "lives": lives, "state": state,
		"cells": cells, "original": original_cells, "initial": initial,
		"combo": combo, "life_brick": life_brick, "ball_radius_version": 2,
		"doors": door_cells, "split_bricks": split_bricks, "wall_hits": wall_hits,
		"weakened": weakened, "stalled": stalled, "rescue_knife": rescue_knife,
		"ball": ball - GRID, "velocity": velocity, "paddle": paddle / W,
		"top_phase": top_phase, "top_kind": top_kind, "color_elapsed": color_elapsed,
		"effect": effect, "effect_left": effect_left, "bag": power_bag,
		"extras": extras.map(func(item: Dictionary) -> Dictionary: return {"pos": item["pos"] - GRID, "vel": item["vel"], "temporary": item.get("temporary", true)})
	})
	var path := save_path()
	var tmp := path + ".tmp"
	if cfg.save(tmp) == OK:
		var absolute := ProjectSettings.globalize_path(path)
		var backup := absolute + ".bak"
		if FileAccess.file_exists(absolute):
			if FileAccess.file_exists(backup):
				DirAccess.remove_absolute(backup)
			if DirAccess.rename_absolute(absolute, backup) != OK:
				return
		DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), absolute)
	save_settings()

func load_game() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(save_path()) != OK:
		if cfg.load(save_path() + ".bak") != OK:
			return false
	var d: Variant = cfg.get_value("run", "data", {})
	if not d is Dictionary:
		return false
	var saved_level := int(d.get("level", 0))
	if saved_level < 1:
		return false
	var expected := 420 if saved_level < 6 else 1680
	var saved_cells: Variant = d.get("cells")
	var saved_original: Variant = d.get("original")
	if not saved_cells is PackedInt32Array or not saved_original is PackedInt32Array:
		return false
	if saved_cells.size() != expected or saved_original.size() != expected:
		return false
	level = saved_level
	configure_grid()
	cells = saved_cells
	original_cells = saved_original
	door_cells.clear()
	var saved_doors: Variant = d.get("doors", PackedInt32Array())
	if saved_doors is PackedInt32Array:
		for idx in saved_doors:
			if idx >= 0 and idx < cells.size():
				door_cells.append(idx)
	remaining = 0
	for value in cells:
		if value > 0:
			remaining += 1
	initial = maxi(remaining, int(d.get("initial", remaining)))
	split_bricks.clear()
	wall_hits.clear()
	var saved_split: Variant = d.get("split_bricks", {})
	if saved_split is Dictionary:
		for key in saved_split:
			var idx := int(key)
			var factor := int(saved_split[key])
			if idx >= 0 and idx < cells.size() and cells[idx] > 0 and factor in [2, 3, 5]:
				split_bricks[idx] = factor
	var saved_hits: Variant = d.get("wall_hits", {})
	if saved_hits is Dictionary:
		for key in saved_hits:
			var idx := int(key)
			if idx >= 0 and idx < cells.size() and cells[idx] == WALL:
				wall_hits[idx] = clampi(int(saved_hits[key]), 0, 2)
	weakened = bool(d.get("weakened", false))
	stalled = maxf(0.0, float(d.get("stalled", 0.0)))
	rescue_knife = clampf(float(d.get("rescue_knife", 0.0)), 0.0, 4.0)
	pending_split = 0
	motion_watch = {}
	split_flash = 0.0
	hunt_index = -1
	assist_flash = 0.0
	score = maxi(0, int(d.get("score", 0)))
	best = maxi(best, score)
	lives = clampi(int(d.get("lives", 5)), 0, MAX_LIVES)
	combo = clampi(int(d.get("combo", 0)), 0, COMBO_GOAL - 1)
	life_brick = int(d.get("life_brick", -1))
	if life_brick < 0 or life_brick >= cells.size() or cells[life_brick] <= 0:
		life_brick = -1
	reward_flash = 0.0
	# Existing v5 saves retain their exact layout and progress.
	if not d.has("life_brick") and remaining == initial:
		place_vital_brick()
		if life_brick >= 0:
			original_cells[life_brick] = 3
	state = str(d.get("state", "ready"))
	if not state in ["ready", "playing", "cleared", "over"]:
		state = "ready"
	speed = minf(370.0 + (level - 1) * 18.0, 670.0)
	effect = clampi(int(d.get("effect", -1)), -1, power_count() - 1)
	effect_left = clampf(float(d.get("effect_left", 0.0)), 0.0, 6.0)
	if effect_left <= 0.0:
		effect = -1
	R = BASE_R * 3.0 if effect == 12 else BASE_R
	paddle = clampf(float(d.get("paddle", 0.5)) * W, paddle_width() / 2.0, W - paddle_width() / 2.0)
	target_paddle = paddle
	ball = Vector2(d.get("ball", Vector2.ZERO)) + GRID
	velocity = Vector2(d.get("velocity", Vector2.ZERO))
	top_phase = maxf(0.0, float(d.get("top_phase", 0.0)))
	top_x = TOP_W / 2.0 + pingpong(top_phase, W - TOP_W)
	top_kind = clampi(int(d.get("top_kind", 0)), 0, power_count() - 1)
	color_elapsed = clampf(float(d.get("color_elapsed", 0.0)), 0.0, COLOR_PERIOD)
	power_bag.clear()
	for kind in d.get("bag", []):
		if int(kind) >= 0 and int(kind) < power_count():
			power_bag.append(int(kind))
	extras.clear()
	for item in d.get("extras", []):
		var temporary := bool(item.get("temporary", true))
		if extras.size() < MAX_BALLS - 1 and (not temporary or effect == 10):
			extras.append({"pos": Vector2(item["pos"]) + GRID, "vel": Vector2(item["vel"]), "temporary": temporary})
	holding = false
	if state == "ready":
		ball = Vector2(paddle, PY - R - 2.0)
	elif state == "playing" and int(d.get("ball_radius_version", 1)) < 2:
		# A wider ball might overlap a wall after restoring a pre-v0.6 save.
		# Only relocate it if the saved position is no longer geometrically safe.
		if overlaps_bricks(ball, R) or ball.y + R >= PY or ball.y - R <= CEILING:
			ball = Vector2(paddle, PY - R - 2.0)
			velocity = Vector2(0.24, -1.0).normalized() * speed * multiplier()
	return true

func update_layout() -> void:
	var size := get_viewport_rect().size
	if size.x < 1.0 or size.y < 1.0:
		return
	var old_grid := GRID
	W = maxf(540.0, size.x)
	H = maxf(840.0, size.y)
	PY = H - TOUCH_HEIGHT
	configure_grid()
	SOUND.position.x = W - 214.0
	LANG.position.x = W - 110.0
	paddle = clampf(paddle, PW / 2.0, W - PW / 2.0)
	top_x = clampf(top_x, TOP_W / 2.0, W - TOP_W / 2.0)
	if state == "ready":
		ball = Vector2(paddle, PY - R - 2.0)
	else:
		ball += GRID - old_grid
		ball = ball.clamp(Vector2(R, CEILING + R), Vector2(W - R, PY - R))
		for item in extras:
			var pos: Vector2 = item["pos"]
			item["pos"] = (pos + GRID - old_grid).clamp(Vector2(R, CEILING + R), Vector2(W - R, PY - R))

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
	sounds = [tone(650, 400, 0.055, 0.24), tone(290, 420, 0.085, 0.25), tone(500, 1400, 0.18, 0.3), tone(240, 85, 0.25, 0.3), tone(520, 1040, 0.32, 0.28), tone(750, 1800, 0.30, 0.32), tone(180, 110, 0.075, 0.22)]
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
	combo = 0
	reward_flash = 0.0
	holding = false
	new_level()

# A macro cell is 24 world units, even after the fine grid unlocks.
# 0 = tunnel, 1 = excavatable, 2 = gate, -1 = permanent wall.
func macro_rect(plan: PackedInt32Array, x: int, y: int, w: int, h: int, value: int) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and xx < 21 and yy >= 0 and yy < 20:
				plan[yy * 21 + xx] = value

func shell(plan: PackedInt32Array, x: int, y: int, w: int, h: int, gates: Array[int]) -> void:
	macro_rect(plan, x, y, w, h, 1)
	macro_rect(plan, x, y, w, 1, WALL)
	macro_rect(plan, x, y + h - 1, w, 1, WALL)
	macro_rect(plan, x, y, 1, h, WALL)
	macro_rect(plan, x + w - 1, y, 1, h, WALL)
	for gx in gates:
		macro_rect(plan, gx, y + h - 1, 3, 1, 2)
		macro_rect(plan, gx, y + h - 3, 3, 2, 0)
	var tx := x + floori(float(w - 3) / 2.0)
	macro_rect(plan, tx, y, 3, 1, 2)
	macro_rect(plan, tx, y + 1, 3, 2, 0)

func make_maze() -> PackedInt32Array:
	var plan := PackedInt32Array()
	plan.resize(420)
	plan.fill(0)
	if level == 1:
		shell(plan, 4, 5, 13, 10, [9])
		macro_rect(plan, 9, 8, 3, 5, 0)
		macro_rect(plan, 6, 9, 9, 2, 0)
	elif level == 2:
		shell(plan, 3, 3, 15, 13, [5, 13])
		macro_rect(plan, 10, 4, 1, 11, WALL)
		macro_rect(plan, 10, 8, 1, 3, 2)
		macro_rect(plan, 5, 6, 3, 8, 0)
		macro_rect(plan, 13, 6, 3, 8, 0)
		macro_rect(plan, 8, 8, 2, 3, 0)
		macro_rect(plan, 11, 8, 2, 3, 0)
		macro_rect(plan, 9, 4, 3, 2, 0)
	else:
		shell(plan, 2, 2, 17, 15, [4, 14])
		match (level - 3) % 6:
			0: # Serpentine
				macro_rect(plan, 3, 6, 12, 1, WALL)
				macro_rect(plan, 6, 11, 12, 1, WALL)
				macro_rect(plan, 12, 6, 3, 1, 2)
				macro_rect(plan, 6, 11, 3, 1, 2)
				macro_rect(plan, 4, 8, 12, 2, 0)
				macro_rect(plan, 7, 13, 7, 2, 0)
			1: # Four rooms
				macro_rect(plan, 10, 3, 1, 13, WALL)
				macro_rect(plan, 3, 9, 15, 1, WALL)
				macro_rect(plan, 10, 5, 1, 3, 2)
				macro_rect(plan, 10, 12, 1, 3, 2)
				macro_rect(plan, 5, 9, 3, 1, 2)
				macro_rect(plan, 13, 9, 3, 1, 2)
				for yy in [5, 11]:
					for xx in [5, 13]:
						macro_rect(plan, xx, yy, 3, 3, 0)
				macro_rect(plan, 9, 3, 3, 2, 0)
			2: # Spine
				macro_rect(plan, 9, 4, 3, 11, 0)
				for yy in [5, 9, 13]:
					macro_rect(plan, 3, yy, 5, 1, WALL)
					macro_rect(plan, 13, yy, 5, 1, WALL)
					macro_rect(plan, 5, yy, 3, 1, 2)
					macro_rect(plan, 13, yy, 3, 1, 2)
				macro_rect(plan, 7, 15, 7, 1, 0)
			3: # Inner fortress
				macro_rect(plan, 6, 5, 9, 9, 1)
				macro_rect(plan, 6, 5, 9, 1, WALL)
				macro_rect(plan, 6, 13, 9, 1, WALL)
				macro_rect(plan, 6, 6, 1, 7, WALL)
				macro_rect(plan, 14, 6, 1, 7, WALL)
				macro_rect(plan, 9, 13, 3, 1, 2)
				macro_rect(plan, 6, 8, 1, 3, 2)
				macro_rect(plan, 9, 8, 3, 3, 0)
			4: # Citadel
				macro_rect(plan, 5, 4, 3, 11, 0)
				macro_rect(plan, 13, 4, 3, 11, 0)
				macro_rect(plan, 8, 5, 5, 1, WALL)
				macro_rect(plan, 8, 12, 5, 1, WALL)
				macro_rect(plan, 9, 12, 3, 1, 2)
				macro_rect(plan, 8, 8, 1, 3, 2)
				macro_rect(plan, 12, 8, 1, 3, 2)
			5: # Switchback
				macro_rect(plan, 7, 3, 1, 10, WALL)
				macro_rect(plan, 13, 6, 1, 10, WALL)
				macro_rect(plan, 7, 6, 1, 3, 2)
				macro_rect(plan, 13, 10, 1, 3, 2)
				macro_rect(plan, 9, 5, 3, 8, 0)
				macro_rect(plan, 4, 8, 3, 3, 0)
				macro_rect(plan, 14, 11, 3, 3, 0)
		if floori(float(level - 3) / 6.0) % 2 == 1:
			for yy in range(20):
				for xx in range(10):
					var left := yy * 21 + xx
					var right := yy * 21 + 20 - xx
					var swap := plan[left]
					plan[left] = plan[right]
					plan[right] = swap
	return plan

func new_level() -> void:
	configure_grid()
	cells.resize(COLS * ROWS)
	cells.fill(0)
	door_cells.clear()
	remaining = 0
	var plan := make_maze()
	var scale := 1 if level < 6 else 2
	for y in range(ROWS):
		for x in range(COLS):
			var idx := y * COLS + x
			var kind := plan[floori(float(y) / scale) * 21 + floori(float(x) / scale)]
			if kind == WALL:
				cells[idx] = WALL
			elif kind > 0:
				cells[idx] = 1
				if kind == 2:
					door_cells.append(idx)
				elif level >= 6 and rng.randf() < minf(0.06 + (level - 6) * 0.004, 0.15):
					cells[idx] = 2
				remaining += 1

	initial = remaining
	combo = 0
	reward_flash = 0.0
	place_vital_brick()
	place_split_bricks()
	wall_hits.clear()
	weakened = false
	stalled = 0.0
	rescue_knife = 0.0
	hunt_index = -1
	pending_split = 0
	assist_flash = 0.0
	original_cells = cells.duplicate()
	top_phase = 0.0
	top_x = TOP_W / 2.0
	power_bag.clear()
	top_kind = -1
	next_top_kind()
	color_elapsed = 0.0
	speed = minf(370.0 + (level - 1) * 18.0, 670.0)
	reset_ball()
	save_game()

func place_split_bricks() -> void:
	split_bricks.clear()
	var candidates: Array[int] = []
	for i in range(cells.size()):
		if cells[i] > 0 and i != life_brick and not door_cells.has(i):
			candidates.append(i)
	candidates.shuffle()
	var count := mini(candidates.size(), clampi(ceili(float(remaining) / 40.0), 2, 8))
	for j in range(count):
		var roll := rng.randf()
		split_bricks[candidates[j]] = 2 if roll < 0.65 else (3 if roll < 0.95 else 5)
		cells[candidates[j]] = 1

func notify_assist(en: String, es: String) -> void:
	assist_en = en
	assist_es = es
	assist_flash = 2.8

func spawn_balls(count: int, temporary: bool) -> int:
	var available := mini(count, MAX_BALLS - 1 - extras.size())
	if available <= 0:
		return 0
	var direction := velocity.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.UP
	for j in range(available):
		var angle := (0.32 + floorf(float(j) / 2.0) * 0.22) * (1.0 if j % 2 == 0 else -1.0)
		extras.append({"pos": ball, "vel": direction.rotated(angle) * speed * multiplier(), "temporary": temporary, "watch": {}})
	play_sound(2)
	return available

func flush_splits() -> void:
	if pending_split <= 0:
		return
	var count := pending_split
	pending_split = 0
	var added := spawn_balls(count, false)
	if added > 0:
		split_message = tr2("Split brick", "Ladrillo multiplicador") + " · +%d" % added
		split_flash = 3.0

func nearest_remaining() -> int:
	var chosen := -1
	var distance := INF
	for i in range(cells.size()):
		if cells[i] <= 0:
			continue
		var p := GRID + Vector2(i % COLS, floori(float(i) / COLS)) * TILE + Vector2.ONE * TILE / 2.0
		var d := ball.distance_squared_to(p)
		if d < distance:
			distance = d
			chosen = i
	return chosen

func advance_assistance(dt: float) -> void:
	assist_flash = maxf(0.0, assist_flash - dt)
	split_flash = maxf(0.0, split_flash - dt)
	rescue_knife = maxf(0.0, rescue_knife - dt)
	if remaining <= 0:
		return
	if not weakened and remaining <= maxi(1, floori(float(initial) * 0.05)):
		weakened = true
		notify_assist("Armour weakened", "Blindaje debilitado")
	var before := stalled
	stalled += dt
	if before < 15.0 and stalled >= 15.0:
		velocity = velocity.rotated(0.18 if rng.randf() < 0.5 else -0.18)
		notify_assist("Trajectory adjusted", "Trayectoria ajustada")
	if before < 45.0 and stalled >= 45.0:
		rescue_knife = 4.0
		notify_assist("Rescue knife", "Cuchillo de rescate")
	if before < 60.0 and stalled >= 60.0:
		notify_assist("Hunt mode", "Modo caza")
	hunt_index = nearest_remaining() if remaining <= 5 or stalled >= 60.0 else -1
	# Last resort: one remote hit on a remaining brick after a prolonged
	# drought, never an automatic level skip or a new required wall.
	if stalled >= 90.0 and remaining <= 5:
		var target := nearest_remaining()
		if target >= 0:
			damage(target, true, false)
			notify_assist("Rescue pulse", "Pulso de rescate")

func steer_hunt(dt: float) -> void:
	if float(motion_watch.get("escape", 0.0)) > 0.0:
		return
	if hunt_index < 0 or hunt_index >= cells.size() or cells[hunt_index] <= 0:
		return
	var target := GRID + Vector2(hunt_index % COLS, floori(float(hunt_index) / COLS)) * TILE + Vector2.ONE * TILE / 2.0
	var desired := target - ball
	if desired.length_squared() < 1.0 or velocity.length_squared() < 1.0:
		return
	# Avoid steering the ball away from the player just before a catch.
	if ball.y > PY - 70.0 and velocity.y > 0.0:
		return
	var turn := 1.7 if stalled >= 60.0 else 0.42
	velocity = velocity.rotated(clampf(velocity.angle_to(desired), -turn * dt, turn * dt))

func place_vital_brick() -> void:
	life_brick = -1
	if relaxed or level % 2 == 0:
		return
	var best_rank := -10000.0
	for y in range(1, ROWS - 1):
		for x in range(1, COLS - 1):
			var i := y * COLS + x
			if cells[i] <= 0 or door_cells.has(i):
				continue
			var neighbours := 0
			for yy in range(y - 1, y + 2):
				for xx in range(x - 1, x + 2):
					if cells[yy * COLS + xx] > 0:
						neighbours += 1
			var center_distance := Vector2(float(x) - (COLS - 1) / 2.0, float(y) - (ROWS - 1) / 2.0).length()
			var rank := float(neighbours) * 3.0 - center_distance * 0.35 + rng.randf_range(0.0, 0.3)
			if rank > best_rank:
				best_rank = rank
				life_brick = i
	if life_brick >= 0:
		cells[life_brick] = 3

func award_life() -> void:
	if relaxed or lives >= MAX_LIVES:
		return
	lives += 1
	reward_flash = 2.2
	play_sound(5)

func overlaps_bricks(pos: Vector2, radius: float) -> bool:
	var lo := Vector2i(((pos - Vector2.ONE * radius - GRID) / TILE).floor())
	var hi := Vector2i(((pos + Vector2.ONE * radius - GRID) / TILE).floor())
	for y in range(maxi(0, lo.y), mini(ROWS - 1, hi.y) + 1):
		for x in range(maxi(0, lo.x), mini(COLS - 1, hi.x) + 1):
			if cells[y * COLS + x] == 0:
				continue
			var p := GRID + Vector2(x, y) * TILE
			var rect := Rect2(p, Vector2.ONE * TILE) if cells[y * COLS + x] == WALL else Rect2(p + Vector2.ONE * 0.65, Vector2.ONE * (TILE - 1.3))
			if pos.distance_squared_to(pos.clamp(rect.position, rect.end)) < radius * radius:
				return true
	return false

func reset_ball() -> void:
	motion_watch = {}
	pending_split = 0
	split_flash = 0.0
	combo = 0
	R = BASE_R
	extras.clear()
	target_paddle = paddle
	ball = Vector2(paddle, PY - R - 2.0)
	velocity = Vector2.ZERO
	effect = -1
	effect_left = 0.0
	state = "ready"

func launch() -> void:
	if state == "ready":
		motion_watch = {}
		velocity = Vector2(rng.randf_range(-0.42, 0.42), -1.0).normalized() * speed
		state = "playing"
	elif state == "cleared":
		level += 1
		new_level()

func move_paddle(x: float) -> void:
	target_paddle = W - x if effect == 11 else x
	target_paddle = clampf(target_paddle, paddle_width() / 2.0, W - paddle_width() / 2.0)
	if effect != 17:
		paddle = target_paddle
	if state == "ready":
		ball.x = paddle

func game_over_button(restart: bool) -> Rect2:
	return Rect2(W / 2.0 - 200.0, PY - (125.0 if restart else 185.0), 400.0, 48.0)

func continue_run() -> void:
	if state != "over":
		return
	lives = 5
	holding = false
	mouse_held = false
	keyboard_held = false
	stalled = 0.0
	rescue_knife = 0.0
	hunt_index = -1
	assist_flash = 0.0
	reset_ball()
	save_game()

func pointer_down(p: Vector2) -> bool:
	if state == "over":
		if game_over_button(false).has_point(p):
			continue_run()
			return false
		if game_over_button(true).has_point(p):
			new_game()
			return false
		if not LANG.has_point(p) and not SOUND.has_point(p) and not MODE.has_point(p):
			return false
	if LANG.has_point(p):
		spanish = not spanish
		save_settings()
	elif SOUND.has_point(p):
		sound_on = not sound_on
		save_settings()
	elif MODE.has_point(p):
		save_game()
		relaxed = not relaxed
		save_settings()
		if not load_game():
			new_game()
	elif p.y >= PY + PH:
		move_paddle(p.x)
		if state == "cleared":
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
			save_game()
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
				save_game()
	elif event is InputEventMouseMotion:
		if mouse_held:
			move_paddle(event.position.x)
	elif event is InputEventKey and event.pressed and not event.echo and state == "over":
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			continue_run()
		elif event.keycode == KEY_R:
			new_game()
	elif event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		if state == "over":
			return
		keyboard_held = event.pressed
		holding = keyboard_held
		if not holding:
			save_game()
		if holding:
			if state == "cleared":
				launch()
			launch()

func multiplier() -> float:
	return float(EFFECT_SPEEDS[effect]) if effect >= 0 else 1.0

func power_group(kind: int) -> int:
	if kind >= 2 and kind <= 5:
		return 1
	if kind == 6 or kind == 7:
		return 2
	if kind >= 9 and kind % 2 == 1 or kind == 18:
		return 3
	return 4

func next_top_kind() -> void:
	if power_bag.is_empty():
		for kind in range(power_count()):
			power_bag.append(kind)
		power_bag.shuffle()
	var chosen := -1
	for i in range(power_bag.size()):
		if power_bag[i] != top_kind and power_group(power_bag[i]) != power_group(top_kind):
			chosen = i
			break
	if chosen == -1:
		for i in range(power_bag.size()):
			if power_bag[i] != top_kind:
				chosen = i
				break
	if chosen == -1:
		chosen = 0
	top_kind = power_bag[chosen]
	power_bag.remove_at(chosen)

func clear_effect() -> void:
	effect = -1
	effect_left = 0.0
	R = BASE_R
	for i in range(extras.size() - 1, -1, -1):
		if bool(extras[i].get("temporary", true)):
			extras.remove_at(i)
		else:
			var v: Vector2 = extras[i]["vel"]
			extras[i]["vel"] = v.normalized() * speed
	target_paddle = paddle
	paddle = clampf(paddle, PW / 2.0, W - PW / 2.0)
	if velocity.length_squared() > 0.0:
		velocity = velocity.normalized() * speed

func regenerate() -> void:
	var eligible: Array[int] = []
	for i in range(cells.size()):
		if cells[i] != 0 or original_cells[i] <= 0:
			continue
		var p := GRID + Vector2(i % COLS, floori(float(i) / COLS)) * TILE + Vector2.ONE * TILE / 2.0
		if ball.distance_to(p) > TILE * 2.0:
			eligible.append(i)
	eligible.shuffle()
	var amount := mini(eligible.size(), ceili(float(initial - remaining) * 0.05))
	for j in range(amount):
		cells[eligible[j]] = 1
		remaining += 1

func activate(kind: int) -> void:
	clear_effect()
	effect = kind
	effect_left = float(EFFECT_TIMES[kind])
	if kind == 12:
		R = BASE_R * 3.0
		ball.y = maxf(ball.y, TOP_Y + PH + R + 0.1)
		for item in extras:
			var pos: Vector2 = item["pos"]
			if overlaps_bricks(pos, R):
				item["pos"] = ball
	elif kind == 10:
		var added := spawn_balls(2, true)
		if added > 0:
			split_message = tr2("Upper paddle: multiball", "Pala superior: multibola") + " · +%d" % added
			split_flash = 3.0
	elif kind == 18:
		regenerate()
	if velocity.length_squared() > 0.0:
		velocity = velocity.normalized() * speed * multiplier()
	for item in extras:
		var v: Vector2 = item["vel"]
		item["vel"] = v.normalized() * speed * multiplier()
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
	wall_sound_cooldown = maxf(0.0, wall_sound_cooldown - dt)
	reward_flash = maxf(0.0, reward_flash - dt)
	if effect == 17:
		paddle = move_toward(paddle, target_paddle, 210.0 * dt)
	if effect_left > 0.0:
		effect_left = maxf(0.0, effect_left - dt)
		if effect_left == 0.0:
			clear_effect()

func damage(i: int, piercing: bool, allow_split: bool = true) -> void:
	if cells[i] <= 0:
		return
	cells[i] = 0 if piercing else cells[i] - 1
	score += 10
	best = maxi(best, score)
	play_sound(0)
	if cells[i] == 0:
		remaining -= 1
		stalled = 0.0
		if split_bricks.has(i):
			if allow_split:
				pending_split += int(split_bricks[i]) - 1
			split_bricks.erase(i)
		if i == life_brick:
			life_brick = -1
			award_life()
		if not relaxed:
			combo += 1
			if combo >= COMBO_GOAL:
				combo -= COMBO_GOAL
				award_life()

func shockwave(x: int, y: int) -> void:
	for yy in range(maxi(0, y - 1), mini(ROWS - 1, y + 1) + 1):
		for xx in range(maxi(0, x - 1), mini(COLS - 1, x + 1) + 1):
			var i := yy * COLS + xx
			if cells[i] > 0:
				damage(i, true)

# Permanent structure has priority over normal and piercing impacts.
func rigid_contact() -> void:
	motion_watch["bounces"] = int(motion_watch.get("bounces", 0)) + 1

func wall_overlap(pos: Vector2) -> bool:
	var lo := Vector2i(((pos - Vector2.ONE * R - GRID) / TILE).floor())
	var hi := Vector2i(((pos + Vector2.ONE * R - GRID) / TILE).floor())
	for y in range(maxi(0, lo.y), mini(ROWS - 1, hi.y) + 1):
		for x in range(maxi(0, lo.x), mini(COLS - 1, hi.x) + 1):
			if cells[y * COLS + x] != WALL:
				continue
			var rect := Rect2(GRID + Vector2(x, y) * TILE, Vector2.ONE * TILE)
			if pos.distance_squared_to(pos.clamp(rect.position, rect.end)) < R * R - 0.01:
				return true
	return false

func in_playfield(pos: Vector2) -> bool:
	return pos.x >= R and pos.x <= W - R and pos.y >= CEILING + R and pos.y <= PY - R

func escape_trap(spread: Vector2) -> void:
	var direction := velocity.normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.UP
	var best_direction := direction
	var best_score := -INF
	# Try several safe deflections, favoring travel along the confined axis.
	for angle in [0.42, -0.42, 0.80, -0.80, 1.25, -1.25, 1.57, -1.57, 2.35, -2.35, PI]:
		var candidate := direction.rotated(float(angle))
		var clearance := 0.0
		for distance in [3.0, 6.0, 12.0, 20.0, 32.0]:
			var p := ball + candidate * float(distance)
			if not in_playfield(p) or wall_overlap(p):
				break
			clearance = float(distance)
		var axis := absf(candidate.x) if spread.x < spread.y else absf(candidate.y)
		var rank := clearance + 18.0 * axis
		if clearance > 0.0 and rank > best_score:
			best_score = rank
			best_direction = candidate
	# If collision geometry already overlaps a rigid wall, make only the
	# smallest local correction needed to return to a legal position.
	if best_score == -INF and wall_overlap(ball):
		for radius in range(2, ceili(TILE + R) + 1, 2):
			var found := false
			for i in range(16):
				var candidate := Vector2.RIGHT.rotated(TAU * float(i) / 16.0)
				var p := ball + candidate * float(radius)
				if in_playfield(p) and not overlaps_bricks(p, R):
					ball = p
					best_direction = candidate
					found = true
					break
			if found:
				break
	if best_score == -INF and best_direction == direction:
		best_direction = direction.rotated(0.7 if rng.randf() < 0.5 else -0.7)
	velocity = best_direction * speed * multiplier()
	motion_watch = {"escape": 1.8}
	notify_assist("Ball freed", "Bola desatascada")

func watch_motion(dt: float) -> void:
	var escape := maxf(0.0, float(motion_watch.get("escape", 0.0)) - dt)
	motion_watch["escape"] = escape
	if state != "playing" or velocity.length_squared() < 1.0:
		return
	# Do not interfere with a ball travelling down to the player's paddle.
	if ball.y > PY - 70.0:
		motion_watch = {"escape": escape}
		return
	var lower: Vector2 = motion_watch.get("min", ball)
	var upper: Vector2 = motion_watch.get("max", ball)
	lower = Vector2(minf(lower.x, ball.x), minf(lower.y, ball.y))
	upper = Vector2(maxf(upper.x, ball.x), maxf(upper.y, ball.y))
	motion_watch["min"] = lower
	motion_watch["max"] = upper
	var elapsed := float(motion_watch.get("time", 0.0)) + dt
	motion_watch["time"] = elapsed
	if elapsed < 2.5:
		return
	var spread := upper - lower
	var contacts := int(motion_watch.get("bounces", 0))
	var stuck := contacts >= 2 and (minf(spread.x, spread.y) < 38.0 or (contacts >= 5 and maxf(spread.x, spread.y) < 105.0))
	if stuck or (maxf(spread.x, spread.y) < 12.0):
		escape_trap(spread)
	else:
		motion_watch = {"escape": escape}

func bounce_wall(old: Vector2) -> bool:
	var lo := Vector2i(((ball - Vector2.ONE * R - GRID) / TILE).floor())
	var hi := Vector2i(((ball + Vector2.ONE * R - GRID) / TILE).floor())
	var strongest := 0.0
	var normal := Vector2.ZERO
	var wall_index := -1
	for y in range(maxi(0, lo.y), mini(ROWS - 1, hi.y) + 1):
		for x in range(maxi(0, lo.x), mini(COLS - 1, hi.x) + 1):
			if cells[y * COLS + x] != WALL:
				continue
			var rect := Rect2(GRID + Vector2(x, y) * TILE, Vector2.ONE * TILE)
			var offset := ball - ball.clamp(rect.position, rect.end)
			if offset.length_squared() > R * R:
				continue
			var n := old - old.clamp(rect.position, rect.end)
			if n.length_squared() < 0.0001:
				n = offset if offset.length_squared() > 0.0001 else -velocity
			n = n.normalized()
			var approach := -velocity.dot(n)
			if approach > strongest:
				strongest = approach
				normal = n
				wall_index = y * COLS + x
	if strongest <= 0.0:
		return false
	velocity = velocity.bounce(normal)
	rigid_contact()
	ball = old
	if weakened and wall_index >= 0:
		var hits := int(wall_hits.get(wall_index, 0)) + 1
		if hits >= 3:
			cells[wall_index] = 0
			wall_hits.erase(wall_index)
		else:
			wall_hits[wall_index] = hits
	if wall_sound_cooldown <= 0.0:
		play_sound(6)
		wall_sound_cooldown = 0.07
	return true

func step(dt: float) -> void:
	steer_hunt(dt)
	if effect == 14 and velocity.y > 0.0 and ball.y > PY - 200.0:
		velocity.x += clampf((paddle - ball.x) * 5.0, -600.0, 600.0) * dt
		velocity = velocity.normalized() * speed * multiplier()
	var old := ball
	ball += velocity * dt
	var piercing := effect == 1 or rescue_knife > 0.0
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
			rigid_contact()
		elif ball.x > W - R:
			ball.x = W - R
			velocity.x = -absf(velocity.x)
			rigid_contact()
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
			if not auxiliary:
				activate(top_kind)
		if ball.y < CEILING + R:
			ball.y = CEILING + R
			velocity.y = absf(velocity.y)
			rigid_contact()
	if velocity.y > 0.0 and old.y + R <= PY and ball.y + R >= PY and absf(ball.x - paddle) <= paddle_width() / 2.0 + R:
		combo = 0
		motion_watch = {}
		var angle := clampf((ball.x - paddle) / (paddle_width() / 2.0), -1.0, 1.0) * 1.18
		if effect == 15:
			angle = clampf(angle + rng.randf_range(-0.45, 0.45), -1.18, 1.18)
		if absf(angle) < 0.1:
			angle = -0.1 if angle < 0 else 0.1
		velocity = Vector2(sin(angle), -cos(angle)) * speed * multiplier()
		ball.y = PY - R - 0.1
		play_sound(1)
	var lo := Vector2i(((ball - Vector2.ONE * R - GRID) / TILE).floor())
	var hi := Vector2i(((ball + Vector2.ONE * R - GRID) / TILE).floor())
	var wall_hit := bounce_wall(old)
	var hit := false
	for y in range(maxi(0, lo.y), mini(ROWS - 1, hi.y) + 1):
		for x in range(maxi(0, lo.x), mini(COLS - 1, hi.x) + 1):
			var i := y * COLS + x
			if cells[i] <= 0:
				continue
			var p := GRID + Vector2(x, y) * TILE
			var rect := Rect2(p + Vector2.ONE * 0.65, Vector2.ONE * (TILE - 1.3))
			var nearest := ball.clamp(rect.position, rect.end)
			if ball.distance_squared_to(nearest) > R * R:
				continue
			damage(i, piercing)
			if effect == 8:
				shockwave(x, y)
			# One physical reflection per step, but a wide ball can strike
			# several touching bricks at the same time.
			if piercing or hit or wall_hit:
				continue
			if old.x + R <= rect.position.x or old.x - R >= rect.end.x:
				velocity.x = -velocity.x
			elif old.y + R <= rect.position.y or old.y - R >= rect.end.y:
				velocity.y = -velocity.y
			elif absf(ball.x - nearest.x) > absf(ball.y - nearest.y):
				velocity.x = -velocity.x
			else:
				velocity.y = -velocity.y
			if effect == 15:
				velocity = velocity.rotated(rng.randf_range(-0.22, 0.22))
			hit = true
	if hit:
		ball = old
	flush_splits()
	if remaining == 0:
		state = "cleared"
		play_sound(4)
		save_settings()
	elif ball.y > PY + PH + R + 12.0:
		if effect == 16:
			ball.y = PY - R - 0.1
			velocity.y = -absf(velocity.y)
			play_sound(1)
			return
		if auxiliary:
			aux_lost = true
			return
		if not extras.is_empty():
			var replacement: Dictionary = extras.pop_back()
			ball = replacement["pos"]
			velocity = replacement["vel"]
			motion_watch = replacement.get("watch", {})
			return
		play_sound(3)
		if not relaxed:
			lives -= 1
		combo = 0
		if lives <= 0:
			state = "over"
			holding = false
			mouse_held = false
			keyboard_held = false
			save_settings()
		else:
			reset_ball()
		save_game()

func advance_secondary(delta: float) -> void:
	if extras.is_empty() or state != "playing":
		return
	var main_pos := ball
	var main_vel := velocity
	var main_watch := motion_watch
	auxiliary = true
	for i in range(extras.size() - 1, -1, -1):
		var temporary := bool(extras[i].get("temporary", true))
		ball = extras[i]["pos"]
		velocity = extras[i]["vel"]
		motion_watch = extras[i].get("watch", {})
		aux_lost = false
		var left := delta
		while left > 0.000001 and state == "playing" and not aux_lost:
			var substep := minf(left, 1.8 / maxf(1.0, velocity.length()))
			step(substep)
			left -= substep
		if aux_lost:
			extras.remove_at(i)
		else:
			watch_motion(delta)
			extras[i] = {"pos": ball, "vel": velocity, "temporary": temporary, "watch": motion_watch}
		if state != "playing":
			break
	ball = main_pos
	velocity = main_vel
	motion_watch = main_watch
	auxiliary = false

func _physics_process(delta: float) -> void:
	if holding and state == "playing":
		advance_extras(delta)
		advance_assistance(delta)
		if keyboard_held:
			move_paddle(paddle + Input.get_axis("ui_left", "ui_right") * 420.0 * delta)
		# Recompute step size after every collision: a top hit may change speed instantly.
		var time_left := delta
		while time_left > 0.000001 and state == "playing":
			var substep := minf(time_left, 1.8 / maxf(1.0, velocity.length()))
			step(substep)
			time_left -= substep
		watch_motion(delta)
		advance_secondary(delta)
		save_elapsed += delta
		if save_elapsed >= 2.0 or state != "playing":
			save_elapsed = 0.0
			save_game()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		holding = false
		mouse_held = false
		keyboard_held = false
		finger = -1
		save_game()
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

func draw_game_over() -> void:
	draw_rect(Rect2(W / 2.0 - 220.0, PY - 266.0, 440.0, 204.0), Color("10171e"))
	centered(tr2("Game over", "Fin de partida"), PY - 237.0, 25)
	centered(tr2("Choose how to play again", "¿Cómo quieres continuar?"), PY - 211.0, 16, MUTED)
	draw_rect(game_over_button(false), Color("3c766b"))
	draw_rect(game_over_button(true), Color("344552"))
	centered(tr2("Continue level %d" % level, "Continuar nivel %d" % level), PY - 155.0, 19)
	centered(tr2("Restart from level 1", "Reiniciar desde nivel 1"), PY - 95.0, 19)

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
			var r := Vector2((x + 0.5) * TILE / 12.0 - 21.0, (y + 0.5) * TILE / 12.0 - 19.0).length()
			var color := Color("f4ce69") if value == 3 else (Color("c88068") if value == 2 else (Color("487fa6") if r > 12.0 else Color("46988b")))
			var p := GRID + Vector2(x, y) * TILE
			var idx := y * COLS + x
			if value == WALL:
				draw_rect(Rect2(p, Vector2.ONE * TILE), Color("a48465") if weakened else WALL_COLOR)
				draw_rect(Rect2(p + Vector2.ONE, Vector2.ONE * (TILE - 2.0)), WALL_EDGE, false, 1.0)
				if weakened:
					var hits := int(wall_hits.get(idx, 0))
					draw_line(p + Vector2(TILE * 0.25, 2), p + Vector2(TILE * 0.65, TILE * 0.5), Color("42342e"), 1.0)
					if hits > 0:
						draw_line(p + Vector2(TILE * 0.65, TILE * 0.5), p + Vector2(TILE * 0.35, TILE - 2), Color("42342e"), 1.0)
				continue
			if door_cells.has(idx):
				color = DOOR_COLOR
			var vital := idx == life_brick
			if split_bricks.has(idx):
				color = SPLIT_COLORS[int(split_bricks[idx])]
			draw_rect(Rect2(p + Vector2.ONE * 0.65, Vector2.ONE * (TILE - 1.3)), VITAL_COLOR if vital else color)
			if split_bricks.has(idx):
				var tag_split := "×%d" % int(split_bricks[idx])
				var font_size := maxi(8, floori(TILE * 0.48))
				var tw := ThemeDB.fallback_font.get_string_size(tag_split, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
				label_at(tag_split, p + Vector2((TILE - tw) / 2.0, TILE * 0.72), font_size, Color("10171e"))
			if vital:
				var mid := p + Vector2.ONE * TILE / 2.0
				var heart_size := TILE * 0.15
				draw_circle(mid + Vector2(-heart_size * 0.72, -heart_size * 0.45), heart_size, INK)
				draw_circle(mid + Vector2(heart_size * 0.72, -heart_size * 0.45), heart_size, INK)
				draw_colored_polygon(PackedVector2Array([mid + Vector2(-heart_size * 1.55, -heart_size * 0.12), mid + Vector2(heart_size * 1.55, -heart_size * 0.12), mid + Vector2(0.0, heart_size * 1.6)]), INK)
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
	draw_rect(Rect2(paddle - paddle_width() / 2.0, PY, paddle_width(), PH), Color("fa987a"))
	if effect == 16:
		draw_line(Vector2(0, PY + PH + 9.0), Vector2(W, PY + PH + 9.0), EFFECT_COLORS[16], 3.0)
	var visible_ball := effect != 13 or fmod(effect_left, 0.65) > 0.3 or ball.y > PY - 110.0
	if visible_ball:
		if effect >= 0:
			draw_circle(ball, R + 3.0, Color(EFFECT_COLORS[effect], 0.28))
		draw_circle(ball, R, EFFECT_COLORS[effect] if effect >= 0 else Color("fff7e2"))
	for item in extras:
		draw_circle(item["pos"], R, EFFECT_COLORS[10] if bool(item.get("temporary", true)) else Color("d9c6ff"))
	if hunt_index >= 0 and hunt_index < cells.size() and cells[hunt_index] > 0:
		var center := GRID + Vector2(hunt_index % COLS, floori(float(hunt_index) / COLS)) * TILE + Vector2.ONE * TILE / 2.0
		draw_arc(center, TILE * 0.85, 0.0, TAU, 24, Color("f6ce68"), 1.5)
	if holding and state == "playing":
		var info := tr2("Bricks", "Ladrillos") + " %d  ·  " % remaining + tr2("Balls", "Bolas") + " %d" % (extras.size() + 1)
		if split_flash > 0.0:
			info = split_message
		elif assist_flash > 0.0:
			info = tr2(assist_en, assist_es)
		elif rescue_knife > 0.0:
			info = tr2("Rescue knife", "Cuchillo de rescate") + " %.1fs" % rescue_knife
		elif hunt_index >= 0:
			info += tr2(" · HUNT", " · CAZA")
		centered(info, PY - 46.0, 15, Color("f6ce68") if assist_flash > 0.0 or split_flash > 0.0 else MUTED)
	if effect >= 0:
		centered(EFFECT_LABELS[effect] + "  %.1fs" % effect_left, PY - 19.0, 20, EFFECT_COLORS[effect])
	if state == "over":
		draw_game_over()
	elif not holding or state != "playing":
		draw_rect(Rect2(W / 2.0 - 205.0, PY - 107.0, 410, 64), Color("10171e"))
		var message := tr2("Hold to launch", "Mantén pulsado para lanzar")
		if state == "playing":
			message = tr2("Paused — hold to resume", "Pausa — mantén para seguir")
		elif state == "cleared":
			message = tr2("Level cleared — hold", "Nivel superado — mantén")
		centered(message, PY - 68.0, 20)
		if state == "ready" and level >= 5 and level <= 25 and level % 2 == 1:
			var idx := floori((level - 5) / 2.0)
			centered(tr2("New power: " + NEW_POWER_EN[idx], "Nuevo poder: " + NEW_POWER_ES[idx]), PY - 47.0, 14, MUTED)
	if not relaxed:
		var combo_color := VITAL_COLOR if reward_flash > 0.0 else Color("8bd8a3")
		var combo_text := tr2("Combo", "Racha") + " %d/%d" % [combo, COMBO_GOAL]
		if reward_flash > 0.0:
			combo_text = tr2("+1 LIFE!", "¡+1 VIDA!")
		elif lives >= MAX_LIVES:
			combo_text += tr2(" · MAX LIVES", " · VIDAS MÁX.")
		centered(combo_text, PY + 48.0, 17, combo_color)
		draw_rect(Rect2(W * 0.25, PY + 53.0, W * 0.5, 3.0), Color("344552"))
		draw_rect(Rect2(W * 0.25, PY + 53.0, W * 0.5 * float(combo) / COMBO_GOAL, 3.0), combo_color)
	centered(tr2("HOLD + DRAG HERE", "MANTÉN Y ARRASTRA AQUÍ"), PY + 82.0, 17, MUTED)
	centered(tr2("Release to pause", "Suelta para pausar"), PY + 107.0, 14, MUTED)
