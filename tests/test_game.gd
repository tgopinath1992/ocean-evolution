extends BTTest

func test_tree_is_one_tree() -> void:
	var g := OceanGame.new()
	eq(g.nodes.size(), 25)
	var ends := g.nodes.keys().filter(func(id: String) -> bool: return g.nodes[id].next.is_empty())
	eq(ends.size(), 14)
	eq(g.tips_left("cell"), 14)
	for id in g.nodes:
		ok(g.nodes[id].from == "" or g.nodes.has(g.nodes[id].from), id)
		ok(g.cfg.waters.has(g.nodes[id].water), id + " has a water")
	eq(g.depth("whale"), 8)

func test_eat_grow_choose() -> void:
	var g := OceanGame.new()
	ok(not g.choose("nucleus"), "not grown yet")
	g.grow = 0.999
	g.bite()
	ok(g.is_grown(), "grown")
	ok(not g.choose("whale"), "no jumps in the tree")
	ok(g.choose("nucleus"), "next branch")
	eq(g.at, "nucleus")
	ok(not g.finish(), "not a tip")
	g.grow = 1.0
	eq(g.choices(), ["sponge", "polyp", "worm"])
	g.water = g.cfg.waters.find("deep")
	ok(g.choose("sponge"), "a tip")
	near(g.grow, 0.12, 0.001, "at home from the start")
	g.grow = 1.0
	var p := g.bonus()
	ok(g.finish(), "line complete")
	eq(g.at, "cell")
	near(g.bonus(), p * 1.6, 0.001, "every new tip makes all lines stronger")

func test_water_suits() -> void:
	var g := OceanGame.new()
	g.water = 0
	var v := g.bite()
	near(g.grow, v * 2.0 / g.need(), 0.0001, "the right water doubles growth")
	g.water = 1
	g.grow = 0.0
	g.bite()
	near(g.grow, v / g.need(), 0.0001)

func test_shadow() -> void:
	var g := OceanGame.new()
	g.start_shadow()
	for i in 3:
		ok(g.scare(), "tap")
	ok(g.shadow.is_empty(), "gone")
	eq(g.stats.value("scared"), 1.0)
	g.start_shadow()
	for i in 300:
		g.tick(0.05)
	ok(g.shadow.is_empty(), "leaves by itself")

func test_autopilot_finds_new_tips() -> void:
	var g := OceanGame.new()
	for i in 14:
		while not g.is_tip():
			g.grow = 1.0
			ok(g.choose(g.best_choice()), "moves on")
		g.grow = 1.0
		g.finish()
	eq(g.tips.size(), 14, "fourteen lines, fourteen different tips")

func test_save() -> void:
	var g := OceanGame.new()
	g.grow = 1.0
	g.choose("nucleus")
	g.grow = 1.0
	g.choose("worm")
	g.wallet.add("coins", 900)
	g.buy("shoal")
	g.tips = {"shark": 2}
	var h := OceanGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.at, "worm")
	eq(h.tips, {"shark": 2})
	near(h.income(), g.income(), 0.001)
	var b := OceanGame.new()
	b.from_dict({"path": ["cell", "whale", "nope"], "grow": "x", "tips": {"cell": 4, "bad": 1}, "lines": -4})
	eq(b.at, "cell")
	eq(b.tips.size(), 0)
	eq(b.lines, 0)

func test_pace() -> void:
	seed(3)
	var g := OceanGame.new()
	var at := []
	var last := 0.0
	var gap := 0.0
	var t := 0.0
	while t < 60.0 * 60.0 and g.tips.size() < 14:
		t += 0.5
		g.tick(0.5)
		if int(t * 2) % 2 == 0:
			g.bite()
		if not g.shadow.is_empty():
			g.scare()
		for i in 3:
			var best := ""
			for id in g.helpers.defs:
				if best == "" or g.helpers.next_cost(id) < g.helpers.next_cost(best):
					best = id
			if g.helpers.next_cost(best) < g.wallet.get_amount("coins") * 0.9:
				g.buy(best)
		if g.is_grown():
			gap = maxf(gap, t - last)
			last = t
			if g.is_tip():
				g.finish()
				at.append(snappedf(t / 60.0, 0.1))
			else:
				g.choose(g.best_choice())
	print("     lines at minutes ", at, " longest wait ", roundi(gap), " s, tips ", g.tips.size())
	ok(at.size() >= 5 and at[0] > 0.7 and at[0] < 6.0, "first line in a good time")
	ok(gap < 400.0, "never stuck")
