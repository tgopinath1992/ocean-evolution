class_name OceanStage
extends BTStage3D
## The sea as a 3D place: your living thing hunts here, and everything you evolved swims along.

signal ate
signal picked(id: String)
signal new_line
signal scared

const HOME := Vector3(0, 2.7, 0)
## These stay on the rock and let the food come.
const FIXED := ["sponge", "polyp", "coral"]
const CRAWL := ["star", "trilobite", "crab"]
## These keep their head up whatever way they go.
const UPRIGHT := ["sponge", "polyp", "coral", "star", "jelly", "octopus", "nucleus", "crab", "trilobite"]
const WAVES := ["nucleus", "jelly"]
const LOOK := {
	"warm": [Color("8af4f0"), Color("2fb8d4"), Color("1f8fb0"), Color("d8b878"), 0.66, 0.4, 0.034, 1.0],
	"cold": [Color("8ecbd2"), Color("3f8aa0"), Color("2a5f78"), Color("8f9c88"), 0.56, 0.42, 0.036, 0.5],
	"deep": [Color("1c3f78"), Color("10264e"), Color("081430"), Color("46507c"), 0.36, 0.52, 0.034, 0.0],
	"stream": [Color("86c4ff"), Color("2f78dc"), Color("1c4aa0"), Color("a8b0b0"), 0.62, 0.42, 0.030, 0.85]}
var game: OceanGame
## True while your living thing hunts by itself.
var hunt := true
var pos := HOME
var dir := Vector3(0.6, 0, 0.8)
var _pace := 1.0
var _step := 0.0
var _food: Array = []
var _goal := -1
var _lead := Vector3.INF
var _eager := 0.0
var _pop := 0.0
var _old := ""
var _morph := 1.0
var _ask := 0.0
var _look: Array = LOOK.warm.duplicate()
var _sets := {"warm": 1.0, "cold": 0.0, "deep": 0.0, "stream": 0.0}
var _plants: Array = []
var _motes: Array = []
var _shoal: Array = []
var _hunter := 0.0
var _flinch := 0.0
var _floor := ShaderMaterial.new()
var _beam := ShaderMaterial.new()
var _balls: Array = []

func _ready() -> void:
	super()
	models("res://assets/models.bin")
	fit = Vector2(6.9, 6.9)
	target = Vector3(0, 2.55, 0)
	pitch = 0.24
	pitch_min = -0.02
	pitch_max = 1.1
	idle_turn = 0.045
	turn_hint_at = 0.3
	env.fog_enabled = true
	env.fog_sun_scatter = 0.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_curve = 0.8
	sky.set_shader_parameter("clouds", 0.0)
	_floor.shader = load("res://shaders/floor.gdshader")
	_mesh(_plane(Vector2(90, 90), 70), _floor)
	_beam.shader = load("res://shaders/beam.gdshader")
	# Above the sky, which is drawn late too.
	_beam.render_priority = 1
	for i in 7:
		var b := _mesh(_quad(1.6 + 0.5 * (i % 3), 12.0), _beam)
		var a := i * 0.9 + 0.3
		b.position = Vector3(sin(a) * (3.0 + i % 3 * 1.6), 6.2, cos(a) * (3.0 + i % 3 * 1.6))
		b.rotation = Vector3(0, a * 2.0, 0.28)
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bubble.gdshader")
		m.render_priority = 2
		var s := SphereMesh.new()
		s.radial_segments = 28
		s.rings = 14
		s.radius = 1.0
		s.height = 2.0
		_balls.append(_mesh(s, m))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var kinds := {"warm": ["coral", "fan", "brain", "plates", "weed", "fan", "coral"], "cold": ["kelp", "kelp", "weed", "boulder", "kelp"], "deep": ["chimney", "tubes", "tubes", "boulder", "sponge"], "stream": ["weed", "boulder", "arch", "weed", "rock"]}
	for w: String in kinds:
		for i in 22:
			var a := i * 2.4 + rng.randf() * 0.5
			var r := 4.0 + sqrt(i) * 1.75 + rng.randf()
			var id: String = kinds[w][i % kinds[w].size()]
			_plants.append({"w": w, "id": id, "p": Vector3(sin(a) * r, 0, cos(a) * r), "t": rng.randf() * TAU, "s": rng.randf_range(0.8, 1.5) * (0.9 if id == "arch" else 1.0)})
	for i in 46:
		_motes.append(Vector3(rng.randf_range(-7, 7), rng.randf_range(0, 7), rng.randf_range(-7, 7)))
	for i in 26:
		_shoal.append({"a": rng.randf() * TAU, "r": rng.randf_range(-0.7, 0.7), "y": rng.randf_range(-0.5, 0.5), "k": rng.randf_range(0.9, 1.1)})
	for i in 17:
		_food.append({"p": _place(), "s": 0.0, "k": rng.randf() * TAU})
	_apply(9.0)
	_aim(0.0)

func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(n)
	return n

static func _plane(s: Vector2, n: int) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = s
	p.subdivide_width = n
	p.subdivide_depth = n
	return p

static func _quad(w: float, h: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	return q

func _place() -> Vector3:
	var low := CRAWL.has(game.at) if game else false
	return Vector3(randf_range(-3.1, 3.1), randf_range(0.35, 0.6) if low else randf_range(1.2, 4.3), randf_range(-3.1, 3.1))

func _apply(k: float) -> void:
	var want: Array = LOOK[game.cfg.waters[game.water]]
	var t := clampf(k, 0.0, 1.0)
	for i in want.size():
		_look[i] = _look[i].lerp(want[i], t) if want[i] is Color else lerpf(_look[i], want[i], t)
	for w: String in _sets:
		_sets[w] = move_toward(_sets[w], 1.0 if w == game.cfg.waters[game.water] else 0.0, k * 0.7)
	sky.set_shader_parameter("high", _look[0])
	sky.set_shader_parameter("low", _look[1])
	sky.set_shader_parameter("under", _look[2])
	env.fog_light_color = _look[1]
	# Clear water round you, haze behind.
	var far := cam.position.distance_to(target)
	env.fog_density = 0.94
	env.fog_depth_begin = maxf(far - 1.0, 1.0)
	env.fog_depth_end = far + _look[6] * 700.0
	_floor.set_shader_parameter("sand", _look[3])
	_floor.set_shader_parameter("sunny", _look[7])
	_beam.set_shader_parameter("power", _look[7])
	light(Vector3(-62, 30, 0), Color("fff6dc"), _look[4], _look[1].lerp(Color.WHITE, 0.78), _look[5])

func size_now() -> float:
	return (0.8 + 0.58 * game.grow) * (1.0 + 0.12 * _pop)

## The first choice, or a new line at the tip of the tree.
func bubbles() -> Array:
	if not game.is_grown():
		return []
	return game.choices() if not game.is_tip() else ["cell"]

func bubble_at(i: int) -> Vector3:
	var n := bubbles().size()
	var x := (i - (n - 1) * 0.5) * 2.35
	var c := cam.basis
	return HOME + c.x * x + c.y * (1.75 - absf(x) * 0.1) + c.z * 1.2

func change(from: String) -> void:
	_old = from
	_morph = 0.0
	burst(pos, Color("d8fff0"), 30, 3.4, 0.5)
	burst(pos, Color("ffe28a"), 16, 2.2, 0.5)
	for f in _food:
		f.p = _place()
		f.s = 0.0

func start_hunter() -> void:
	_hunter = 0.01
	_flinch = 0.0

func hunter_at() -> Vector3:
	var a := _clock * 0.5
	return Vector3(sin(a) * 3.6, 3.7 + sin(_clock) * 0.4, cos(a) * 3.6)

static func face(d: Vector3) -> Basis:
	return Basis.looking_at(-d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)

## Things that come between you and the middle get small, so nothing blocks the view.
func _clear(p: Vector3, room := 3.4) -> float:
	return clampf((room - (p - target).dot(cam.basis.z)) * 0.9, 0.0, 1.0)

func _hunt(d: float) -> void:
	var fixed := FIXED.has(game.at)
	var crawl := CRAWL.has(game.at)
	var s := size_now()
	var base := HOME
	if fixed:
		base = Vector3(0, 0.62 + 0.85 * s, 0)
	elif crawl:
		base = Vector3(0, 0.35 + 0.18 * s, 0)
	_eager = maxf(_eager - d, 0.0)
	_flinch = maxf(_flinch - d, 0.0)
	var go := base
	var rush := 1.0
	var ready := _ask <= 0.0 and game.shadow.is_empty()
	if fixed:
		_lead = Vector3.INF
	elif _lead.is_finite():
		go = _lead
		if crawl:
			go.y = base.y
		rush = 1.7
		if pos.distance_to(go) < 0.35:
			_lead = Vector3.INF
	elif ready and (hunt or _eager > 0.0):
		if _goal < 0 or _food[_goal].s < 0.4:
			var near := INF
			for i in _food.size():
				var f: Dictionary = _food[i]
				var q: float = pos.distance_to(f.p) - (f.p - pos).normalized().dot(dir) * 0.8
				if f.s > 0.6 and q < near:
					near = q
					_goal = i
		if _goal >= 0:
			go = _food[_goal].p
			if crawl:
				go.y = base.y
	elif not game.shadow.is_empty():
		go = Vector3(0, 1.0, 0)
	elif _ask <= 0.0:
		go = base + Vector3(sin(_clock * 0.4) * 2.0, sin(_clock * 0.7) * 0.5 * float(not crawl), cos(_clock * 0.31) * 2.0)
	if fixed:
		pos = pos.lerp(base, minf(d * 3.0, 1.0))
	else:
		var to := go - pos
		if to.length() > 0.05:
			dir = dir.slerp(to.normalized(), clampf(d * 4.2 * rush, 0.0, 1.0)).normalized() if dir.dot(to.normalized()) > -0.99 else (dir + cam.basis.x * 0.1).normalized()
		_pace = lerpf(_pace, clampf(to.length() * 1.6, 0.35, 2.6) * rush * (0.75 if crawl else 1.0), minf(d * 4.0, 1.0))
		pos += (dir * 0.45 + to.normalized() * 0.55) * minf(_pace * d, to.length())
	_step += d * (3.0 + _pace * 2.4)
	_pop = maxf(_pop - d * 4.0, 0.0)
	for i in _food.size():
		var f: Dictionary = _food[i]
		f.s = minf(f.s + d * 1.4, 1.0)
		f.p += Vector3(sin(_clock * 0.8 + f.k), cos(_clock * 0.9 + f.k * 2.0) * 0.5, cos(_clock * 0.7 + f.k)) * d * 0.22
		if game.cfg.waters[game.water] == "stream":
			f.p.x += d * 0.5
			if f.p.x > 3.6:
				f.p.x = -3.4
		var reach: float = pos.distance_to(f.p)
		if fixed and ready and (hunt or _eager > 0.0) and f.s >= 1.0:
			if i == _goal:
				f.p = f.p.move_toward(pos + Vector3(0, 0.55 * s, 0), d * (2.6 + _eager))
				reach = f.p.distance_to(pos + Vector3(0, 0.55 * s, 0)) + 0.35
			elif _goal < 0 or _food[_goal].s < 1.0:
				_goal = i
		if f.s > 0.6 and reach < 0.5 + 0.45 * s and ready:
			burst(f.p, _food_color(), 5, 1.3, 1.0)
			f.p = _place()
			f.s = 0.0
			_pop = 1.0
			if i == _goal:
				_goal = -1
			ate.emit()

func _food_id() -> String:
	return "orb" if game.depth() < 3 else ("small" if game.at in ["shark", "tuna", "plesiosaur", "paws", "jaws"] else "shrimp")

func _food_color() -> Color:
	return Color("c8ff9a") if game.depth() < 3 else Color("ffb090")

func _life(id: String, p: Vector3, d: Vector3, s: float, pace: float, inner := 0.0, tint := Color.WHITE) -> void:
	var b := Basis(Vector3.UP, atan2(d.x, d.z)) if UPRIGHT.has(id) else face(d)
	var k := Vector3.ONE * s
	if id in WAVES:
		var w := sin(_clock * 3.0 + p.x) * 0.09
		k = Vector3(s * (1.0 + w), s * (1.0 - w * 1.4), s * (1.0 + w))
	put_t(id, Transform3D(b.scaled_local(k), p), Color(_step if pace > 0.0 else _clock * 2.5 + p.x, 1.0, inner, 0), tint)

func _scene(real: float) -> void:
	var d := real * Engine.time_scale
	_apply(real * 1.3)
	_floor.set_shader_parameter("clock", _clock if BT.motion() else 0.0)
	_beam.set_shader_parameter("clock", _clock if BT.motion() else 0.0)
	_ask = minf(_ask + real * 1.6, 1.0) if game.is_grown() else 0.0
	_hunt(minf(d, 0.2))
	_morph = minf(_morph + real * 0.9, 1.0)
	var dark: float = _sets.deep * 0.16
	# You.
	var s := size_now()
	var away := 0.0 if game.shadow.is_empty() else 0.25
	if _morph < 0.5 and _old != "":
		_life(_old, pos, dir.rotated(Vector3.UP, _morph * 14.0), s * (1.0 - _morph * 2.0) + 0.05, 1.0, _morph * 0.8)
	else:
		var k := 1.0 if _morph >= 1.0 else ease(clampf(_morph * 2.0 - 1.0, 0.0, 1.0), 0.4) * (1.0 + 0.25 * sin(_morph * PI))
		_life(game.at, pos, dir.rotated(Vector3.UP, (1.0 - _morph) * 14.0), s * k * (1.0 - away), 1.0, dark + (1.0 - _morph) * 0.5 + 0.07 * sin(_clock * 4.0) * float(_ask > 0.0) + 0.04 * _pop)
	if FIXED.has(game.at):
		put("rock", Vector3(0, 0, 0), 0.4, 1.5)
	# Food.
	var id := _food_id()
	for f in _food:
		var fade := 0.55 if _ask > 0.0 else 1.0
		var fs: float = f.s * (1.0 if id == "orb" else 1.25) * fade
		if id == "orb":
			put(id, f.p, _clock + f.k, fs * (1.0 + 0.12 * sin(_clock * 4.0 + f.k)))
		else:
			put_t(id, Transform3D(Basis(Vector3.UP, f.k + sin(_clock * 0.7 + f.k) * 0.8).scaled(Vector3.ONE * fs), f.p), Color(f.k, 1, 0.12 + dark, 0), Color("ffd27a") if id == "small" else Color.WHITE)
	_around(real, dark)
	_show_bubbles()
	_show_hunter(real)

func _around(real: float, dark: float) -> void:
	for p in _plants:
		var w: float = _sets[p.w]
		if w > 0.01:
			var near := clampf((6.4 - (p.p - target).dot(cam.basis.z)) * 0.8, 0.0, 1.0) if p.id != "kelp" and p.id != "arch" else _clear(p.p, 4.2)
			if near > 0.02:
				put(p.id, p.p + Vector3(0, 0.8 * p.s if p.id in ["sponge", "coral"] else -0.05, 0), p.t, p.s * ease(w, 0.5) * near, Color(p.t, 0, dark * 0.7, 0))
	# What your helpers bring.
	var h := game.helpers
	for i in mini(h.level("reef"), 12):
		var a := i * 2.4 + 0.7
		var q := Vector3(sin(a), 0, cos(a)) * (2.3 + 0.16 * i)
		put(["brain", "fan", "plates", "weed"][i % 4], q, a, 0.55 + 0.05 * (i % 4), Color(a, 0, dark, 0))
	for i in mini(ceili(h.level("vent") / 3.0), 4):
		var a := i * 1.7 + 2.6
		var q := Vector3(sin(a), 0, cos(a)) * 5.0
		put("chimney", q, a, 0.8 * _clear(q, 5.0), Color(0, 0, dark, 0))
		for j in 4:
			var t := fmod(_clock * 0.5 + j * 0.25 + i * 0.1, 1.0)
			put("bubble", q + Vector3(sin(t * 9.0) * 0.15, 1.8 + t * 3.0, 0), 0, (0.8 + t) * _clear(q, 5.0))
	if h.level("fall") > 0:
		put("ribs", Vector3(-4.4, 0.0, -3.4), 0.8, 1.1 * _clear(Vector3(-4.4, 0, -3.4), 4.4))
	for i in mini(h.level("shoal") * 2, _shoal.size()):
		var b: Dictionary = _shoal[i]
		var a: float = _clock * 0.55 * b.k + b.a * 0.16
		var r := 3.5 + b.r as float
		var q := Vector3(sin(a) * r, 2.6 + b.y + sin(_clock * 0.6) * 0.6, cos(a) * r)
		put("small", q, a + PI * 0.5, 0.8 * _clear(q, 3.2), Color(b.a, 1, 0.1 + dark, 0), [Color("ffd24a"), Color("7ae8ff"), Color("ff9ac0")][i % 3])
	var flow: float = _sets.stream
	for i in _motes.size():
		var m: Vector3 = _motes[i]
		m.y += real * (0.12 if i % 4 else 0.7)
		m.x += real * (0.05 + flow * 2.4)
		if m.y > 7.0:
			m.y = 0.0
		if m.x > 7.0:
			m.x = -7.0
		_motes[i] = m
		if i % 4 == 0:
			put("bubble", m + Vector3(sin(_clock * 2.0 + i) * 0.1, 0, 0), 0, 0.5 + 0.1 * (i % 5))
		elif i < 20 + h.level("bloom") * 2:
			put("orb", m, 0, 0.16 + 0.05 * (i % 3), Color(0, 0, 0, 0), Color("ffffff") if h.level("bloom") == 0 else Color("b8ffb0"))
	# Every line you finished lives on here.
	var n := 0
	for t: String in game.tips:
		n += 1
		var a := n * 2.4
		if FIXED.has(t) or CRAWL.has(t):
			var q := Vector3(sin(a), 0, cos(a)) * (3.4 + 0.12 * n)
			if CRAWL.has(t):
				q = Vector3(sin(a + _clock * 0.07), 0, cos(a + _clock * 0.07)) * (3.4 + 0.12 * n)
			_life(t, q + Vector3(0, 0.62 if FIXED.has(t) else 0.26, 0), Vector3(cos(a + _clock * 0.07), 0, -sin(a + _clock * 0.07)), 0.66 * _clear(q, 4.6), 0.0, dark)
		else:
			var big := 2.3 if t == "whale" else 0.8
			var r := 7.6 if t == "whale" else 4.4 + 0.22 * (n % 7)
			var v := (0.1 if t == "whale" else 0.2 + 0.02 * (n % 4)) * (1.0 if n % 2 else -1.0)
			var b := a + _clock * v
			var q := Vector3(sin(b) * r, 1.5 + fmod(n * 1.37, 3.4) + sin(_clock * 0.5 + n) * 0.3, cos(b) * r)
			if t == "whale":
				q.y = 4.0
			_life(t, q, Vector3(cos(b), 0, -sin(b)) * signf(v), big * _clear(q, 2.9), 0.0, dark)
	var ra := _clock * 0.16
	var rp := Vector3(sin(ra) * 6.4, 4.9 + sin(_clock * 0.4) * 0.3, cos(ra) * 6.4)
	if game.depth() > 4:
		put("ray", rp, ra + PI * 0.5, 1.5 * _clear(rp, 3.4), Color(_clock, 1, dark, 0))

func _show_bubbles() -> void:
	var b := bubbles()
	for i in _balls.size():
		var on: bool = i < b.size() and _ask > 0.3
		_balls[i].visible = on
		if on:
			var s := ease(clampf((_ask - 0.3) * 1.6, 0.0, 1.0), 0.4)
			var p := bubble_at(i) + Vector3(0, sin(_clock * 1.6 + i * 2.0) * 0.07, 0)
			_balls[i].position = p
			_balls[i].scale = Vector3.ONE * 0.95 * s
			var good := not game.is_tip() and game.fits(b[i])
			_balls[i].material_override.set_shader_parameter("color", Color("b8ffb0") if good else (Color("ffe08a") if game.is_tip() else Color("cdf2ff")))
			put_t(b[i], Transform3D(Basis(Vector3.UP, _clock * 0.9 + i).scaled(Vector3.ONE * 0.52 * s), p), Color(_clock * 4.0, 0.7, 0.16, 0))

func _show_hunter(real: float) -> void:
	_hunter = move_toward(_hunter, 0.0 if game.shadow.is_empty() else 1.0, real * 1.2)
	if _hunter > 0.01:
		var p := hunter_at() + Vector3(0, (1.0 - _hunter) * 3.0, 0)
		var a := _clock * 0.5
		var shake := Vector3(sin(_clock * 50.0), cos(_clock * 43.0), 0) * 0.12 * float(_flinch > 0.0)
		put_t("hunter", Transform3D(face(Vector3(cos(a), -0.1, -sin(a))).scaled(Vector3.ONE * 1.25 * _hunter), p + shake), Color(_clock * 4.0, 1, 0.12 + 0.5 * float(_flinch > 0.0), 0))

func _tap(at: Vector2) -> void:
	if not game.shadow.is_empty() and at.distance_to(spot(hunter_at())) < 150.0:
		_flinch = 0.25
		burst(hunter_at(), Color("ffe08a"), 10, 2.4)
		scared.emit()
		return
	var b := bubbles()
	if _ask > 0.5:
		for i in b.size():
			if at.distance_to(spot(bubble_at(i))) < scale_at(bubble_at(i)) * 1.15:
				if game.is_tip():
					new_line.emit()
				else:
					picked.emit(b[i])
				return
	_hold(at)

func _hold(at: Vector2) -> void:
	_eager = 3.0
	for i in _food.size():
		if _food[i].s > 0.6 and at.distance_to(spot(_food[i].p)) < 46.0:
			_goal = i
			if not FIXED.has(game.at):
				_lead = _food[i].p
			return
	var r := ray(at)
	var k := (pos - (r[0] as Vector3)).dot(cam.basis.z) / (r[1] as Vector3).dot(cam.basis.z)
	var p: Vector3 = r[0] + r[1] * k
	_lead = p.clamp(Vector3(-3.2, 0.5, -3.2), Vector3(3.2, 4.6, 3.2))

func _over() -> void:
	var b := bubbles()
	if _ask > 0.6:
		for i in b.size():
			var p := spot(bubble_at(i)) + Vector2(0, scale_at(bubble_at(i)) * 1.28)
			var s := 22 if b.size() > 2 else 25
			word(p, BT.t("name." + b[i]) if not game.is_tip() else BT.t("say.again"), s)
			if not game.is_tip() and game.fits(b[i]):
				word(p + Vector2(0, 25), BT.t("say.fits"), 20, Color("b0ffb0"))
	# How far you have grown.
	var w := minf(size.x * 0.5, 330.0)
	var at := Vector2((size.x - w) * 0.5, size.y - 62)
	over.draw_style_box(BTUI.box(Color(0.02, 0.07, 0.14, 0.72), 16, 0), Rect2(at, Vector2(w, 32)))
	if game.grow > 0.03:
		over.draw_style_box(BTUI.box(Color("3fd08a") if game.fits() else Color("38a8e0"), 12, 0), Rect2(at + Vector2(4, 4), Vector2(maxf((w - 8) * game.grow, 24), 24)))
	word(at + Vector2(w * 0.5, 24), BT.t("hud.grown") if game.is_grown() else BT.t("hud.grow", {"n": int(game.grow * 100.0)}), 21)
	if not game.shadow.is_empty():
		var p := spot(hunter_at())
		var r := 70.0 + sin(_clock * 7.0) * 7.0
		over.draw_arc(p, r, 0, TAU, 40, Color("ffd24a"), 6.0, true)
