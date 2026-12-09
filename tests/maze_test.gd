# SPDX-License-Identifier: GPL-3.0-or-later
extends SceneTree

const Game = preload("res://scripts/game.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var game = Game.new()
	for n in range(1, 33):
		game.level = n
		var plan: PackedInt32Array = game.make_maze()
		var visited := PackedByteArray()
		visited.resize(420)
		var queue: Array[int] = [0]
		visited[0] = 1
		var cursor := 0
		while cursor < queue.size():
			var i := queue[cursor]
			cursor += 1
			var x := i % 21
			var y := floori(float(i) / 21.0)
			for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var p: Vector2i = Vector2i(x, y) + offset
				if p.x < 0 or p.x >= 21 or p.y < 0 or p.y >= 20:
					continue
				var next := p.y * 21 + p.x
				if visited[next] == 0 and plan[next] != -1:
					visited[next] = 1
					queue.append(next)
		var count := 0
		var doors := 0
		var walls := 0
		for i in range(plan.size()):
			if plan[i] > 0:
				count += 1
				check(visited[i] == 1, "Unreachable brick in level %d index %d" % [n, i])
			if plan[i] == 2:
				doors += 1
			if plan[i] == -1:
				walls += 1
		check(count > 0 and doors > 0 and walls > 0, "Empty layout %d" % n)
		game.new_level()
		var factor := 1 if n < 6 else 4
		check(game.remaining == count * factor, "Wall excluded from remaining count %d" % n)
		check(game.door_cells.size() == doors * factor, "Door count %d" % n)
		check(game.cells.count(-1) == walls * factor, "Wall count %d" % n)
	game.level = 1
	game.new_level()
	game.cells.fill(0)
	var wi: int = 8 * game.COLS + 10
	game.cells[wi] = -1
	game.cells[0] = 1
	game.remaining = 1
	game.score = 0
	game.life_brick = -1
	game.damage(wi, true)
	game.shockwave(10, 8)
	check(game.cells[wi] == -1 and game.score == 0 and game.remaining == 1, "Walls must never score or be destroyed")
	var p: Vector2 = game.GRID + Vector2(10.5, 9.0) * game.TILE
	for power in [-1, 1]:
		game.effect = power
		game.ball = p + Vector2(0, game.R + 1.0)
		game.velocity = Vector2(0, -300)
		game.step(0.01)
		check(game.velocity.y > 0 and game.cells[wi] == -1, "Wall collision failed for effect %d" % power)
	# Split bricks remain active beyond the expiry of a temporary power.
	game.extras.clear()
	game.split_bricks.clear()
	game.split_bricks[0] = 3
	game.damage(0, true)
	game.flush_splits()
	check(game.extras.size() == 2, "Triple brick spawns two new balls")
	game.clear_effect()
	check(game.extras.size() == 2, "Permanent balls survive clearing a power")
	game.spawn_balls(20, false)
	check(game.extras.size() == 8, "Maximum nine total balls")
	game.extras.clear()
	game.spawn_balls(2, true)
	game.clear_effect()
	check(game.extras.is_empty(), "Temporary balls expire")
	# The original walls only weaken in the endgame; never add objectives.
	game.weakened = true
	game.cells[wi] = -1
	game.wall_hits.clear()
	game.remaining = 1
	game.cells[0] = 1
	for hit in range(3):
		game.ball = p + Vector2(0, game.R + 1.0)
		game.velocity = Vector2(0, -300)
		game.step(0.01)
	check(game.cells[wi] == 0 and game.remaining == 1, "Weak wall disappears without changing objective")
	game.stalled = 89.9
	game.advance_assistance(0.2)
	check(game.remaining == 0 and game.stalled == 0.0, "Endgame rescue pulse clears stranded brick")
	# No timed multiplication or hidden split from the rescue pulse.
	game.new_level()
	game.extras.clear()
	game.stalled = 29.9
	game.advance_assistance(0.2)
	check(game.extras.is_empty(), "No timer-based multiball")
	game.cells.fill(0)
	game.cells[0] = 1
	game.remaining = 1
	game.split_bricks.clear()
	game.split_bricks[0] = 3
	game.stalled = 89.9
	game.advance_assistance(0.2)
	check(game.remaining == 0 and game.pending_split == 0 and game.extras.is_empty(), "Rescue pulse never multiplies balls")
	# A ball confined to a narrow repetitive path receives a safe deflection.
	game.new_level()
	game.state = "playing"
	game.ball = Vector2(70, 180)
	game.velocity = Vector2(0, 370)
	game.motion_watch = {"time": 2.4, "min": Vector2(70, 150), "max": Vector2(70, 240), "bounces": 5}
	game.watch_motion(0.2)
	check(absf(game.velocity.x) > 10.0 and float(game.motion_watch.get("escape", 0.0)) > 0.0, "Repeated rigid bounces deflect ball")
	# Game over requires a choice; continue preserves exact progress.
	game.level = 3
	game.new_level()
	game.cells[0] = 0
	var snapshot: PackedInt32Array = game.cells.duplicate()
	var remaining_before: int = game.remaining
	game.score = 1234
	game.lives = 0
	game.state = "over"
	game.launch()
	check(game.state == "over" and game.level == 3, "Launch cannot bypass game-over choice")
	game.pointer_down(game.game_over_button(false).get_center())
	check(game.state == "ready" and game.level == 3 and game.lives == 5 and game.score == 1234 and game.remaining == remaining_before and game.cells == snapshot, "Continue preserves current level, score and bricks")
	game.lives = 0
	game.state = "over"
	game.pointer_down(game.game_over_button(true).get_center())
	check(game.state == "ready" and game.level == 1 and game.score == 0 and game.lives == 5, "Restart resets progress")
	game.free()
	print("Maze topology and permanent wall tests: %d failures" % failures)
	quit(0 if failures == 0 else 1)
