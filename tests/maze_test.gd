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
	game.free()
	print("Maze topology and permanent wall tests: %d failures" % failures)
	quit(0 if failures == 0 else 1)
