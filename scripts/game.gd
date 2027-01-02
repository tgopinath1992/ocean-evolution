class_name OceanGame
## All rules of Ocean Evolution. No drawing and no input here, so tests can play it.
## Eat, grow, then follow one branch of the tree of life. At the tip a new line starts from one cell.

signal achievement(id: String)
signal grown(id: String)
signal changed(id: String, fresh: bool, fits: bool)
signal line_done(id: String, fresh: bool)
signal water_came(id: String)
signal shadow_came
signal shadow_over(scared: bool)

const SAVE_VERSION := 1
var cfg: Dictionary
var wallet := BTWallet.new()
var helpers: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
var nodes := {}
## The living thing you are now, and how much it has grown, from 0 to 1.
var at := "cell"
var grow := 0.0
var path: Array = ["cell"]
## Tips of the tree that were reached, and how often.
var tips := {}
var seen := {"cell": 1}
var lines := 0
var water := 0
var water_left := 30.0
## {t, taps} or empty.
var shadow := {}
var _wait := 50.0

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	for n in cfg.tree:
		n["next"] = []
		nodes[n.id] = n
		if n.from != "":
			nodes[n.from].next.append(n.id)
	helpers = BTLevels.new(cfg.helpers)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))

func info(id := "") -> Dictionary:
	return nodes[at if id == "" else id]

func depth(id := "") -> int:
	var n := 0
	var i: String = info(id).from
	while i != "":
		n += 1
		i = nodes[i].from
	return n

## Food this living thing needs until it is grown.
func need() -> float:
	return float(cfg.size) * pow(float(cfg.depth_growth), depth()) * pow(float(cfg.line_growth), pow(lines, float(cfg.line_bend)))

func bonus() -> float:
	var b := 1.0
	for t in tips:
		b *= (1.0 + float(cfg.bonus)) * (1.0 + float(cfg.again) * (int(tips[t]) - 1))
	return b

func fits(id := "") -> bool:
	return info(id).water == cfg.waters[water]

func is_tip() -> bool:
	return info().next.is_empty()

func is_grown() -> bool:
	return grow >= 1.0

func bite_power() -> float:
	return (float(cfg.tap) + float(helpers.defs.mouth.add) * helpers.level("mouth") + 0.3 * _helper_sum()) * bonus()

func power_of(id: String) -> float:
	var l := helpers.level(id)
	@warning_ignore("integer_division")
	return float(helpers.defs[id].get("power", 0.0)) * l * pow(2.0, l / 10) * bonus()

func _helper_sum() -> float:
	var s := 0.0
	for id in helpers.defs:
		s += power_of(id)
	return s / bonus()

func income() -> float:
	return (0.5 + _helper_sum()) * bonus()

func worth() -> float:
	return income() + bite_power()

func _eat(v: float) -> void:
	wallet.add("coins", v)
	if grow < 1.0:
		grow = minf(grow + v * (2.0 if fits() else 1.0) / need(), 1.0)
		if grow >= 1.0:
			stats.add("grown")
			grown.emit(at)

## One bite by your own creature.
func bite() -> float:
	var v := bite_power()
	_eat(v)
	stats.add("bites")
	achievements.check(stats)
	return v

## Undone tips that can still be reached from here.
func tips_left(id: String) -> int:
	if nodes[id].next.is_empty():
		return 0 if tips.has(id) else 1
	var n := 0
	for k in nodes[id].next:
		n += tips_left(k)
	return n

func choices() -> Array:
	return info().next if is_grown() else []

## The branch the autopilot takes: something new first, and at home in this water if it can.
func best_choice() -> String:
	var best := ""
	var top := -1.0
	for id in info().next:
		var left := tips_left(id)
		var s := (10.0 if left > 0 else 0.0) + (5.0 if nodes[id].next.is_empty() and left > 0 else 0.0) + (3.0 if fits(id) else 0.0) - float(seen.get(id, 0)) * 0.5
		if s > top or best == "":
			top = s
			best = id
	return best

func choose(id: String) -> bool:
	if not is_grown() or not info().next.has(id):
		return false
	var good := fits(id)
	at = id
	path.append(id)
	grow = 0.12 if good else 0.0
	var fresh := not seen.has(id)
	seen[id] = int(seen.get(id, 0)) + 1
	stats.raise_to("kinds", seen.size())
	if good:
		stats.add("fits")
	if fresh:
		wallet.add("coins", worth() * 12.0)
	changed.emit(id, fresh, good)
	achievements.check(stats)
	return true

## A grown tip of the tree: the line is complete, and a new one starts from a single cell.
func finish() -> bool:
	if not is_grown() or not is_tip():
		return false
	var id := at
	var fresh := not tips.has(id)
	tips[id] = int(tips.get(id, 0)) + 1
	lines += 1
	stats.add("lines")
	stats.raise_to("tips", tips.size())
	at = "cell"
	path = ["cell"]
	seen["cell"] = int(seen["cell"]) + 1
	grow = 0.0
	shadow = {}
	line_done.emit(id, fresh)
	achievements.check(stats)
	return true

func scare() -> bool:
	if shadow.is_empty():
		return false
	shadow.taps = int(shadow.taps) + 1
	if shadow.taps >= int(cfg.shadow_taps):
		_shadow_ends(true)
	return true

func start_shadow() -> void:
	shadow = {"t": 0.0, "taps": 0}
	shadow_came.emit()

func _shadow_ends(scared: bool) -> void:
	shadow = {}
	_wait = float(cfg.shadow_every)
	if scared:
		wallet.add("coins", worth() * 12.0)
		stats.add("scared")
		achievements.check(stats)
	shadow_over.emit(scared)

func tick(delta: float) -> void:
	# While a hunter passes, everybody hides and eats only half.
	_eat(income() * delta * (1.0 if shadow.is_empty() else 0.5))
	water_left -= delta
	if water_left <= 0.0:
		water = (water + 1 + randi() % (cfg.waters.size() - 1)) % cfg.waters.size()
		water_left = float(cfg.water_time)
		water_came.emit(cfg.waters[water])
	if not shadow.is_empty():
		shadow.t = float(shadow.t) + delta
		if shadow.t > float(cfg.shadow_time):
			_shadow_ends(false)
	elif depth() > 1:
		_wait -= delta
		if _wait <= 0.0:
			start_shadow()

func buy(id: String) -> bool:
	if helpers.buy(id, wallet):
		stats.add("buys")
		achievements.check(stats)
		return true
	return false

func apply_offline(seconds: float) -> float:
	var v := income() * seconds * 0.5
	_eat(v)
	return v

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "helpers": helpers.to_dict(), "stats": stats.values, "done": achievements.done, "path": path, "grow": grow, "tips": tips, "seen": seen, "lines": lines, "water": water}

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	helpers.from_dict(d.get("helpers", {}))
	for k in d.get("stats", {}):
		stats.values[k] = maxf(float(d.stats[k]), 0.0)
	achievements.from_dict(d.get("done", {}))
	path = ["cell"]
	at = "cell"
	for id in d.get("path", []).slice(1):
		if nodes[at].next.has(id):
			path.append(id)
			at = id
	grow = clampf(float(d.get("grow", 0.0)), 0.0, 1.0)
	tips = {}
	seen = {"cell": 1}
	for id in nodes:
		if int(d.get("tips", {}).get(id, 0)) > 0 and nodes[id].next.is_empty():
			tips[id] = mini(int(d.tips[id]), 100)
		if int(d.get("seen", {}).get(id, 0)) > 0:
			seen[id] = int(d.seen[id])
	lines = clampi(int(d.get("lines", 0)), 0, 300)
	water = clampi(int(d.get("water", 0)), 0, cfg.waters.size() - 1)
