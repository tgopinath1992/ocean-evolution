extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [4]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 6:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if "achievements" in main.game:
				main._tick(0.001)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: OceanGame = main.game
	main.auto = i in [0, 1]
	g.from_dict({"path": [["cell", "nucleus", "worm", "fish", "jaws"], ["cell", "nucleus", "polyp"], ["cell", "nucleus", "worm", "joints", "trilobite"], ["cell", "nucleus", "worm", "shell", "octopus"], ["cell", "nucleus", "worm", "fish", "jaws", "bony", "legs", "paws", "whale"], ["cell"]][i], "water": [0, 0, 1, 2, 3, 0][i], "lines": i * 2})
	g.grow = [1.0, 0.8, 0.9, 0.7, 1.0, 0.1][i]
	g.water_left = 99.0
	for t in [["jelly", "star"], ["sponge"], ["jelly", "ammonite", "crab", "shark"], ["jelly", "ammonite", "crab", "shark", "tuna"], ["jelly", "ammonite", "star", "turtle", "tuna", "plesiosaur", "whale"], []][i]:
		g.tips[t] = 1
		while t != "":
			g.seen[t] = 1
			t = g.nodes[t].from
	for t in g.path:
		g.seen[t] = 1
	g.stats.values.merge({"bites": 90, "kinds": g.seen.size(), "tips": g.tips.size(), "lines": i * 2, "buys": 20, "scared": 3, "grown": 9}, true)
	g.wallet.add("coins", [2400.0, 45.0, 61000.0, 4.1e6, 9.3e8, 0.0][i])
	if i < 5:
		g.helpers.levels = {"mouth": i * 3 + 1, "shoal": i * 4 + 3, "bloom": i * 4 + 1, "reef": i * 3 + 2, "stream": i * 2, "vent": i * 2, "fall": 0 if i < 3 else 1}
	main._update()
	main.open_tab(["tree", "food", "food", "tree", "tree", "food"][i])
	main.view.yaw = [0.4, 1.4, 2.4, 4.2, 0.9, 0.0][i]
	main.view._clock = 9.0
	main.view._apply(9.0)
	main.view._sets = {"warm": 0.0, "cold": 0.0, "deep": 0.0, "stream": 0.0}
	main.view._sets[g.cfg.waters[g.water]] = 1.0
	main.view.pos = main.view.HOME
	main.view.has_turned = i != 5
	if i == 2:
		g.start_shadow()
		main.view.start_hunter()
	await get_tree().create_timer(1.8).timeout
	if i == 3:
		main._scroll.scroll_vertical = 190
	if i == 4:
		main._on_line("whale", true)
		main._process(0.1)
		await get_tree().process_frame
