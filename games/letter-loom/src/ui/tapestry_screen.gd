class_name TapestryScreen
extends Control
## The tapestry being woven: every star is one stitch. A finished tapestry is claimed here
## (coins and hints) and joins the gallery. Draws and routes taps only.

var main: Node
var t := 0.0
var celebrate := 0.0
var particles: Array = []
var claim: Button
var back: Button
var anim := -1.0                 ## stitches shown in the current tapestry (rolls up to the real count)
var stepped := 0                 ## last whole stitch that played its tick


func _ready() -> void:
	claim = Button.new()
	claim.pressed.connect(_claim)
	Game.online_changed.connect(_refresh_on_change)
	tree_exiting.connect(func(): Game.online_changed.disconnect(_refresh_on_change))
	add_child(claim)
	# back: a round arrow at the top left, like every app (owner, 2026-11-26)
	back = IconButton.make("back", "", func(): main.show_home(), "plum")
	add_child(back)
	resized.connect(_layout)
	_layout()
	# an anchored banner at the bottom of this quiet page (never on the map, the shop or dialogs)
	Game.ads.banner_changed.connect(_layout)
	Game.want_banner(self)
	tree_exiting.connect(func():
		Game.ads.banner_changed.disconnect(_layout)
		Game.release_banner(self))
	_refresh()
	# the stitches earned since the last visit appear one by one
	var shown := _shown()
	var seen := clampi(Game.stitches_seen - Tapestry.total_before(shown[0]), 0, shown[1])
	anim = float(shown[1]) if Game.reduce_motion else float(seen)
	stepped = int(anim)
	Game.stitches_seen = Game.stitches()
	Game.save()


func _refresh_on_change(_on: bool) -> void:
	_refresh()


func _refresh() -> void:
	claim.visible = Game.tapestry_to_claim()
	claim.text = "Collect: +%d coins, +%d hints" % [Tapestry.REWARD_COINS, Tapestry.REWARD_HINTS] if Game.online \
		else "Connect to collect your reward"
	claim.disabled = not Game.online
	Look.gild(claim)


func _layout() -> void:
	back.position = Vector2(20, 38)
	back.size = Vector2(76, 76)
	back.pivot_offset = back.size / 2.0
	claim.position = Vector2(48, size.y - 140 - Look.banner_units(self))
	claim.size = Vector2(size.x - 96, 96)


## The tapestry on the loom: the first one not yet claimed, so a finished one can be admired
## before it is collected.
func _shown() -> Array:
	var at := Tapestry.locate(Game.stitches())
	if Game.tapestries_claimed < at[0]:
		var k := Game.tapestries_claimed
		return [k, Tapestry.stitches_of(k)]
	return at


func _claim() -> void:
	if not Game.tapestry_to_claim():
		return
	Game.claim_tapestry()
	anim = -1.0
	Sfx.play("win")
	Game.buzz(40)
	celebrate = 1.6
	if not Game.reduce_motion:
		for i in 60:
			var a := randf_range(-PI * 0.9, -PI * 0.1)
			particles.append({"p": Vector2(size.x * randf_range(0.2, 0.8), size.y * 0.55),
				"v": Vector2(cos(a), sin(a)) * randf_range(300, 700), "life": randf_range(1.0, 1.8),
				"rot": randf() * TAU, "spin": randf_range(-8, 8), "c": [Look.HONEY, Look.TEAL, Look.STITCH["r"], Look.WOOD][i % 4]})
	_refresh()


func _process(delta: float) -> void:
	t += delta
	celebrate = maxf(0.0, celebrate - delta)
	var target: int = _shown()[1]
	claim.visible = Game.tapestry_to_claim() and anim >= target # the reward waits for the last stitch
	if anim < 0.0 or anim > target:
		anim = float(target)
		stepped = target
	elif anim < target:
		anim = minf(float(target), anim + maxf(8.0, (target - anim) / 1.2) * delta)
		if int(anim) > stepped:
			stepped = int(anim)
			Sfx.play("tap", 0.9 + 0.4 * anim / Tapestry.stitches_of(_shown()[0]))
			if stepped == target and target >= Tapestry.stitches_of(_shown()[0]):
				Sfx.play("unlock")
				celebrate = 0.8
	for p in particles:
		p["v"] += Vector2(0, 900) * delta
		p["p"] += p["v"] * delta
		p["life"] -= delta
		p["rot"] += p["spin"] * delta
	particles = particles.filter(func(p): return p["life"] > 0.0)
	queue_redraw()


func _draw() -> void:
	var shown := _shown()
	var k: int = shown[0]
	var filled: int = int(anim) if anim >= 0.0 else shown[1]
	var total := Tapestry.stitches_of(k)
	draw_string(Look.bold(), Vector2(0, 92), "Tapestry", HORIZONTAL_ALIGNMENT_CENTER, size.x, 52, Look.INK)
	draw_string(Look.font(), Vector2(0, 140), "No. %d  -  %s" % [k + 1, Tapestry.name_of(k) if filled >= total else "?"],
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Look.INK_SOFT)
	var side := minf(size.x - 120.0, size.y - 560.0)
	var rect := Rect2((size.x - side) / 2.0, 190.0, side, side)
	# the loom's two bars hold the cloth
	for y in [rect.position.y - 34.0, rect.end.y + 18.0]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Look.WOOD
		bar.border_color = Look.WOOD_DARK
		bar.border_width_bottom = 5
		bar.set_corner_radius_all(8)
		draw_style_box(bar, Rect2(rect.position.x - 40, y, rect.size.x + 80, 16))
	var bounce := 1.0 + 0.04 * sin(celebrate * 12.0) * celebrate
	var shown_rect := Rect2(rect.get_center() - rect.size * bounce / 2.0, rect.size * bounce)
	Look.tapestry(self, shown_rect, k, filled, filled - 1, fmod(anim, 1.0) if anim >= 0.0 and anim < shown[1] else 1.0)
	# progress
	var bar_rect := Rect2(60, rect.end.y + 70, size.x - 120, 22)
	var back_bar := StyleBoxFlat.new()
	back_bar.bg_color = Look.PAPER_DEEP
	back_bar.set_corner_radius_all(11)
	draw_style_box(back_bar, bar_rect)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Look.HONEY_DEEP
	fill.set_corner_radius_all(11)
	draw_style_box(fill, Rect2(bar_rect.position, Vector2(maxf(22.0, bar_rect.size.x * filled / float(total)), bar_rect.size.y)))
	var line := "%d / %d stitches" % [filled, total]
	if filled >= total:
		line = "Finished! Collect your reward."
	draw_string(Look.font(), Vector2(0, bar_rect.end.y + 40), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Look.INK)
	draw_string(Look.font(), Vector2(0, bar_rect.end.y + 76), "Every star you earn adds one stitch.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Look.INK_SOFT)
	# gallery of collected tapestries
	var claimed := Game.tapestries_claimed
	if claimed > 0 and not claim.visible:
		var thumb := 64.0
		var count := mini(claimed, int((size.x - 80.0) / (thumb + 22.0)))
		var x0 := (size.x - count * (thumb + 22.0) + 22.0) / 2.0
		for i in count:
			var kk := claimed - count + i
			Look.tapestry(self, Rect2(x0 + i * (thumb + 22.0), size.y - 120.0 - Look.banner_units(self), thumb, thumb), kk, Tapestry.stitches_of(kk))
	for p in particles:
		draw_set_transform(p["p"], p["rot"], Vector2.ONE)
		draw_rect(Rect2(-7, -4, 14, 8), Color(p["c"], clampf(p["life"] * 2.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
