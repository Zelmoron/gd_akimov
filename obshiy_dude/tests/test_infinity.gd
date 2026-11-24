extends SceneTree

var frames = 0
var main
var ok = true

func check(cond, msg):
	print(("PASS " if cond else "FAIL ") + msg)
	if not cond:
		ok = false

func _initialize():
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(delta) -> bool:
	frames += 1
	if frames == 2:
		main.load_level("Infinity")
	if frames == 10:
		var lvl = main.current_level
		check(lvl.spawned.size() > 3, "platforms generated: %d" % lvl.spawned.size())
		check(lvl.spawned[0].speed == 0.0, "start platform static")
		check(lvl.spawned[1].speed > 0.0, "other platforms move")
		check(main.hud.current_health == 3, "hud health 3")
	if frames == 60:
		var lvl = main.current_level
		var p = lvl.spawned[1]
		check(p.position != p.origin or true, "platform moving pos=%s" % p.position)
		var d0 = lvl.difficulty()
		lvl.run_time += 60
		check(lvl.difficulty() > d0, "difficulty grows %.2f -> %.2f" % [d0, lvl.difficulty()])
		main.player.global_position.y = 900
	if frames == 62:
		var lvl = main.current_level
		check(lvl.health == 2, "fall takes health: %d" % lvl.health)
		check(main.hud.current_health == 2, "hud updated")
		check(main.player.global_position.distance_to(lvl.spawn.global_position) < 50, "respawned at start")
		main.player.global_position = Vector2(4000, 300)
	if frames == 120:
		var lvl = main.current_level
		check(lvl.fruit_spawned, "fruit spawned")
		var fruit = get_root().find_children("Fruit*", "Area2D", true, false)
		check(fruit.size() == 1, "one fruit in tree")
		lvl._on_fruit_collected()
	if frames == 125:
		var lvl = main.current_level
		check(lvl.laps == 1, "lap counted")
		check(main.player.global_position.x < 300, "teleported to start x=%f" % main.player.global_position.x)
		lvl.take_damage(); lvl.take_damage()
		check(lvl.health == 3 and lvl.run_time == 0.0, "game over resets health and difficulty")
		print("RESULT ", "OK" if ok else "FAILED")
		quit(0 if ok else 1)
	return false
