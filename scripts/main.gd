extends BTShell
## Screen and controls of Ocean Evolution.

const WATER_ICON := {"warm": "fan", "cold": "kelp", "deep": "vent", "stream": "stream"}
var game: OceanGame
var view: OceanStage
var _money: PanelContainer
var _coins: Label
var _rate: Label
var _where: PanelContainer
var _name: Label
var _age: Label
var _water: Label
var _water_art: TextureRect
var _hint: Label

func _ready() -> void:
	tabs = ["food", "tree", "more"]
	tab_icons = {"food": "things/shrimp.webp", "tree": "things/tree.webp", "more": "things/star.webp"}
	save_name = "ocean_evolution"
	save_version = OceanGame.SAVE_VERSION
	stage_share = 0.62
	lively = true
	gift_icon = "things/pearl.webp"
	coin_icon = "things/orb.webp"
	goal_defs = [{"stat": "bites", "step": 20, "growth": 1.25}, {"stat": "buys", "step": 4, "growth": 1.25}, {"stat": "grown", "step": 3, "growth": 1.15}, {"stat": "scared", "step": 1, "growth": 1.2}, {"stat": "lines", "step": 1}]
	colors.merge({"paper": Color("0d2b48"), "card": Color("164064"), "ink": Color("f0fbff"), "soft": Color("b2d2e4"), "line": Color("2f6a94"), "accent": Color("147fb8"), "good": Color("1f8a5c"), "night": Color("051424")}, true)
	for s in ["bite", "grow", "change", "line", "water", "shadow", "buy", "good", "no"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("sea", "res://audio/sea.wav")
	start()
	BT.audio.music("sea")

func _new_game() -> void:
	game = OceanGame.new()
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))
	game.grown.connect(func(_id: String) -> void:
		BT.audio.play("grow")
		BT.haptics.pulse(20)
		view.burst(view.pos, Color("fff2a0"), 18, 2.6, 0.5)
		if tab == "tree":
			open_tab.call_deferred(tab))
	game.changed.connect(_on_changed)
	game.line_done.connect(_on_line)
	game.water_came.connect(func(id: String) -> void:
		BT.audio.play("water")
		toast(BT.t("water." + id), load("res://assets/things/%s.webp" % WATER_ICON[id])))
	game.shadow_came.connect(func() -> void:
		view.start_hunter()
		BT.audio.play("shadow"))
	game.shadow_over.connect(func(scared: bool) -> void:
		if scared:
			view.say(view.hunter_at(), BT.t("say.gone"), Color("a8ffca"), 38)
			view.burst(view.hunter_at(), Color("ffe08a"), 22, 3.0)
			fly_coins(view.spot(view.hunter_at()), 8)
			BT.audio.play("good", 1.2, 0.6))

func life_art(id: String) -> Texture2D:
	return load("res://assets/life/%s.webp" % id)

func when(id: String) -> String:
	var n: float = game.nodes[id].mya
	return BT.t("when.billion", {"n": ("%.1f" % (n / 1000.0))}) if n >= 1000.0 else BT.t("when.million", {"n": ("%.1f" % n) if n != floorf(n) else str(int(n))})

func _on_changed(id: String, fresh: bool, fits: bool) -> void:
	view.change(game.info(id).from)
	BT.audio.play("change", 1.0 + 0.03 * game.depth())
	BT.haptics.pulse(30)
	view.say(view.pos + Vector3(0, 1.5, 0), BT.t("name." + id) + "!", Color("fff2a0"), 44)
	if fits:
		view.say(view.pos + Vector3(0, 0.8, 0), BT.t("say.home"), Color("a8ffca"), 30)
	if fresh:
		fly_coins(view.spot(view.pos), 7)
		later(popup.bind(life_art(id), when(id), BT.t("name." + id), BT.t("fact." + id), [], 200.0))
	if tab == "tree":
		open_tab.call_deferred(tab)
	store()

func _on_line(id: String, fresh: bool) -> void:
	view.change(id)
	BT.audio.play("line")
	fly_coins(view.spot(view.pos), 10)
	if fresh:
		later(popup.bind(life_art(id), BT.t("line.small", {"n": game.tips.size(), "all": 14}), BT.t("line.title", {"n": BT.t("name." + id)}), BT.t("line.info", {"n": roundi(float(game.cfg.bonus) * 100.0)}), [], 200.0))
	else:
		toast(BT.t("line.again", {"n": roundi(float(game.cfg.again) * 100.0)}), life_art(id))
	if tab == "tree":
		open_tab.call_deferred(tab)
	store()

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)

func _save_game() -> Dictionary:
	return game.to_dict()

func _make_stage() -> Control:
	view = OceanStage.new()
	view.game = game
	view.font = heading
	view.ate.connect(func() -> void:
		var v := game.bite()
		BT.audio.play("bite", randf_range(0.9, 1.25), 0.35)
		if randf() < 0.3:
			view.say(view.pos + Vector3(0, 0.7, 0), "+" + BTNumber.short(v), Color("d8ffb0"), 26))
	view.picked.connect(func(id: String) -> void: game.choose(id))
	view.new_line.connect(func() -> void: game.finish())
	view.scared.connect(func() -> void:
		BT.audio.play("bite", 0.6)
		game.scare())
	return view

func _worth() -> float:
	return game.worth()

func _auto() -> void:
	if not game.shadow.is_empty() and float(game.shadow.t) > 1.8:
		view._flinch = 0.2
		game.scare()
	var did := false
	for i in 3:
		did = auto_buy(game.helpers, 0.9) or did
	if did:
		game.stats.add("buys")

func _big() -> Callable:
	if game.is_grown():
		return func() -> void:
			if game.is_tip():
				game.finish()
			else:
				game.choose(game.best_choice())
	return Callable()

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var h := HBoxContainer.new()
	_money.add_child(h)
	h.add_child(BTUI.icon(load("res://assets/things/orb.webp"), 52))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10)
	h.add_child(v)
	_coins = title("0", 36, Color("dcffc0"))
	v.add_child(_coins)
	_rate = BTUI.label("", 20, Color("bcd6e6"))
	v.add_child(_rate)
	_where = dark_panel()
	hud.add_child(_where)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", -6)
	_where.add_child(w)
	_name = title("", 27, Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_name)
	_age = BTUI.label("", 20, Color("bcd6e6"))
	_age.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_age)
	var wh := HBoxContainer.new()
	wh.alignment = BoxContainer.ALIGNMENT_END
	w.add_child(wh)
	_water_art = BTUI.icon(load("res://assets/things/fan.webp"), 30)
	wh.add_child(_water_art)
	_water = BTUI.label("", 20, Color("bcd6e6"))
	wh.add_child(_water)
	_hint = title("", 25, Color("fff2b8"))
	_hint.add_theme_color_override("font_outline_color", col("night"))
	_hint.add_theme_constant_override("outline_size", 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(_hint)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	_hint.position = Vector2(20, 142 + inset)
	_hint.size = Vector2(hud.size.x - 40, 40)
	air.purse = Vector2(46, 50 + inset)

func _tick(delta: float) -> void:
	game.tick(delta)

func _hint_now() -> String:
	if not game.shadow.is_empty():
		return BT.t("hint.shadow")
	if game.is_grown():
		return BT.t("hint.tip") if game.is_tip() else (BT.t("hint.next") if game.choices().size() == 1 else BT.t("hint.choose"))
	if game.stats.value("bites") < 8:
		return BT.t("hint.start")
	return ""

func _update() -> void:
	view.hunt = auto
	_coins.text = BTNumber.short(floorf(game.wallet.get_amount("coins")))
	_rate.text = BT.t("hud.rate", {"n": BTNumber.short(game.income())})
	_money.reset_size()
	_name.text = BT.t("name." + game.at)
	_age.text = when(game.at)
	var w: String = game.cfg.waters[game.water]
	_water.text = BT.t("water." + w) + ("  x2" if game.fits() else "")
	_water.add_theme_color_override("font_color", Color("a8ffca") if game.fits() else Color("bcd6e6"))
	_water_art.texture = load("res://assets/things/%s.webp" % WATER_ICON[w])
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	_hint.text = _hint_now()
	air.kind = "motes"
	air.color = Color("d8fff6")
	air.rays = 0.0
	badge("food", game.helpers.defs.keys().any(func(id: String) -> bool: return game.wallet.get_amount("coins") >= game.helpers.next_cost(id)))
	badge("tree", game.is_grown())

func _fill_tab(id: String) -> void:
	match id:
		"food": _tab_food()
		"tree": _tab_tree()
		"more": _tab_more()

func _tab_food() -> void:
	for id: String in game.helpers.defs:
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/things/%s.webp" % id), 88))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass, load("res://assets/things/orb.webp"))
		b.pressed.connect(func() -> void:
			if game.buy(id):
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			w[0].text = "%s · %s" % [BT.t("help." + id), BT.t("ui.level", {"n": game.helpers.level(id)})]
			w[1].text = BT.t("help.mouth.info", {"n": BTNumber.short(game.bite_power())}) if id == "mouth" else BT.t("help.%s.info" % id) + "\n" + BT.t("help.does", {"n": BTNumber.short(game.power_of(id))})
			b.text = BTNumber.short(game.helpers.next_cost(id))
			b.disabled = game.wallet.get_amount("coins") < game.helpers.next_cost(id))

func _tab_tree() -> void:
	if game.is_grown():
		for id: String in view.bubbles():
			var h := card()
			var tip := game.is_tip()
			h.add_child(BTUI.icon(life_art(id), 88))
			words(h, BT.t("say.again") if tip else BT.t("name." + id), BT.t("line.go", {"n": BT.t("name." + game.at)}) if tip else (BT.t("tree.fits") if game.fits(id) else BT.t("tree.likes", {"w": BT.t("water." + str(game.nodes[id].water))})) + "\n" + BT.t("tree.left", {"n": game.tips_left(id)}))
			side_button(h, BT.t("tree.go"), col("good"), func() -> void:
				if tip:
					game.finish()
				else:
					game.choose(id))
	list.add_child(BTUI.label(BT.t("tree.info", {"n": game.tips.size(), "all": 14}) + (" " + BT.t("tree.bonus", {"n": BTNumber.short(game.bonus()) if game.bonus() >= 100.0 else "%.1f" % game.bonus()}) if game.lines > 0 else ""), 22, col("soft"), true))
	var t := Tree3.new()
	t.main = self
	list.add_child(t)

func show_life(id: String) -> void:
	if game.seen.has(id):
		popup(life_art(id), when(id), BT.t("name." + id), BT.t("fact." + id) + ("\n" + BT.t("tree.times", {"n": game.tips[id]}) if game.tips.has(id) else ""), [], 200.0)
	else:
		popup(null, when(id), BT.t("tree.secret"), BT.t("tree.find", {"n": BT.t("name." + game.nodes[id].from) if game.seen.has(game.nodes[id].from) else "?"}))

func _tab_more() -> void:
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("good") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	if v > 0.0:
		later(popup.bind(load("res://assets/things/shoal.webp"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

func _key(code: Key) -> void:
	match code:
		KEY_SPACE:
			if not game.shadow.is_empty():
				view._tap(view.spot(view.hunter_at()))
			else:
				view._eager = 3.0
		KEY_1, KEY_2, KEY_3:
			var b := view.bubbles()
			if code - KEY_1 < b.size():
				if game.is_tip():
					game.finish()
				else:
					game.choose(b[code - KEY_1])

## The tree of life, drawn from left to right, with one row for every tip.
class Tree3 extends Control:
	const ROW := 64.0
	var main: Node
	var _at := {}
	var _rows := 0
	var _buttons := {}
	## Kept here, because a picture that nobody holds is gone before it is drawn.
	var _art := {}
	func _ready() -> void:
		mouse_filter = MOUSE_FILTER_PASS
		_rows = 0
		_set_row("cell")
		custom_minimum_size.y = _rows * ROW
		for id: String in main.game.nodes:
			_art[id] = main.life_art(id)
			var b := Button.new()
			b.flat = true
			b.focus_mode = Control.FOCUS_ALL
			b.mouse_filter = MOUSE_FILTER_PASS
			b.tooltip_text = BT.t("name." + id) if main.game.seen.has(id) else "?"
			b.pressed.connect(func() -> void: main.show_life(id))
			add_child(b)
			_buttons[id] = b
		resized.connect(_place)
		_place()
	func _set_row(id: String) -> float:
		var next: Array = main.game.nodes[id].next
		var y := 0.0
		if next.is_empty():
			y = _rows + 0.5
			_rows += 1
		else:
			for k in next:
				y += _set_row(k) / next.size()
		_at[id] = Vector2(main.game.depth(id), y)
		return y
	func spot(id: String) -> Vector2:
		return Vector2(34.0 + _at[id].x * (size.x - 68.0) / 8.0, _at[id].y * ROW)
	func _place() -> void:
		for id in _buttons:
			_buttons[id].size = Vector2(66, 62)
			_buttons[id].position = spot(id) - Vector2(33, 31)
		queue_redraw()
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var g: OceanGame = main.game
		for id: String in g.nodes:
			var from: String = g.nodes[id].from
			if from != "":
				var a := spot(from)
				var b := spot(id)
				var on := g.path.has(id)
				var c: Color = Color("ffd24a") if on else (main.col("good") if g.seen.has(id) else main.col("line"))
				var pts := PackedVector2Array()
				for i in 13:
					var t := i / 12.0
					pts.append(Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, smoothstep(0.0, 1.0, t))))
				draw_polyline(pts, c, 7.0 if on else 5.0, true)
		for id: String in g.nodes:
			var p := spot(id)
			var known := g.seen.has(id)
			draw_circle(p, 30.0, Color("ffd24a") if id == g.at else (main.col("good") if g.tips.has(id) else main.col("line")), true, -1.0, true)
			draw_circle(p, 26.0, main.col("paper"), true, -1.0, true)
			if id == g.at:
				draw_arc(p, 33.0 + sin(Time.get_ticks_msec() * 0.005) * 2.0, 0, TAU, 40, Color("ffd24a"), 3.0, true)
			draw_texture_rect(_art[id], Rect2(p - Vector2(25, 25), Vector2(50, 50)), false, Color.WHITE if known else Color(0.35, 0.6, 0.8, 0.28))
