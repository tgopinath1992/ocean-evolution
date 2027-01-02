extends Node
## Opens the real game without a screen and uses every tab and pop-up.
func _ready() -> void:
	var main: BTShell = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.game.wallet.add("coins", 3e4)
	for i in 9000:
		main._process(0.1)
		if i % 2 == 0:
			main.view._process(0.1)
			main.air._process(0.1)
		if i % 7 == 0:
			main.close_popup()
		if main.game.tips.size() > 1:
			break
	main._queue.clear()
	main.close_popup()
	print("     ", main.game.stats.values, " goals ", main.goals.number)
	var ok: bool = main.game.tips.size() > 1 and main.game.stats.value("buys") > 5 and main.goals.number > 1 and main.game.stats.value("bites") > 25
	main.air._gift = {}
	main.air.bring_gift()
	ok = ok and main.air.touch(main.air.gift_place())
	main.set_speed(4)
	main.set_speed(1)
	# By hand: lead it to food, choose a branch, chase the hunter off, start a new line.
	main.auto = false
	main.game.from_dict({})
	main._update()
	main.view.pos = OceanStage.HOME
	main.view._lead = Vector3.INF
	main.view._eager = 0.0
	tap(main, Vector2(200, 300))
	ok = check(ok and main.view._lead.is_finite(), "leads")
	var n: float = main.game.stats.value("bites")
	for i in 200:
		main.view._process(0.05)
	ok = check(ok and main.game.stats.value("bites") > n, "eats when led")
	main.game.grow = 1.0
	for i in 20:
		main.view._process(0.1)
	tap(main, main.view.spot(main.view.bubble_at(0)))
	ok = check(ok and main.game.at == "nucleus", "takes the branch")
	main.game.grow = 1.0
	for i in 20:
		main.view._process(0.1)
	tap(main, main.view.spot(main.view.bubble_at(0)))
	ok = check(ok and main.game.at == "sponge", "first of three")
	main.game.start_shadow()
	main._update()
	main.view._process(0.1)
	for i in 3:
		tap(main, main.view.spot(main.view.hunter_at()))
	ok = check(ok and main.game.shadow.is_empty(), "hunter gone")
	main.game.grow = 1.0
	for i in 20:
		main.view._process(0.1)
	tap(main, main.view.spot(main.view.bubble_at(0)))
	ok = check(ok and main.game.at == "cell" and main.game.tips.has("sponge"), "new line")
	# Every living thing and every water can be shown.
	for id: String in main.game.nodes:
		main.game.at = id
		main.game.tips[id] = 1
		main.game.water = (main.game.water + 1) % 4
		for i in 6:
			main.view._process(0.1)
	main.game.at = "cell"
	# Dragging turns the sea.
	var yaw: float = main.view.yaw
	main.view.press(main.view.size * 0.5)
	main.view.move(main.view.size * 0.5 + Vector2(60, 10))
	main.view.move(main.view.size * 0.5 + Vector2(140, 20))
	main.view.release(main.view.size * 0.5 + Vector2(140, 20))
	ok = check(ok and absf(main.view.yaw - yaw) > 0.1, "turns")
	main._key(KEY_SPACE)
	main.game.grow = 1.0
	main._key(KEY_1)
	main._queue.clear()
	main.close_popup()
	main.game.grow = 1.0
	for t in main.tabs:
		main.open_tab(t)
		main._update()
		await get_tree().process_frame
		ok = check(ok and main.list.get_child_count() > 0, t)
	main.show_life("cell")
	main.show_life("whale")
	main._came_back(4000.0)
	main.ask_reset()
	await get_tree().process_frame
	main.close_popup()
	BT.settings.set_value("high_contrast", true)
	BT.settings.set_value("large_text", true)
	BT.settings.set_value("reduced_motion", true)
	await get_tree().process_frame
	await get_tree().process_frame
	main.view._process(0.1)
	main.open_tab("more")
	ok = ok and main.list.get_child_count() > 4
	print("SMOKE ", "ok" if ok else "FAILED")
	get_tree().quit(0 if ok else 1)

func check(good: bool, what: String) -> bool:
	if not good:
		print("     stops at: ", what)
	return good

func tap(main: BTShell, at: Vector2) -> void:
	main.view.press(at)
	main.view.release(at)
