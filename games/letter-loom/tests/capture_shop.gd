extends SceneTree
## Renders the style shop tabs and the map in bought themes (needs a window, NOT --headless).
## A language code as second argument renders the tabs only, in that language.
##   Godot_v4.7.2-stable_win64_console.exe --path . --script res://tests/capture_shop.gd -- <out_dir>

var out := "user://captures"


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("Captured ", name)


func _run() -> void:
	root.size = Vector2i(1080, 1920) # store size; game units stay 720 wide
	var game = root.get_node("Game")
	game.save_enabled = false
	var lang := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "en"
	game.language = lang
	game.set_language(lang) # English by default: the shots read the same on any PC
	game.sound_on = false
	game.music_on = false
	game.unlocked = 140
	game.coins = 9000000
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(200)
	main.show_style()
	await _frames(40)
	for kind in ["purl", "fx", "tiles", "bg", "map"]: # every tab, top and bottom
		main.current._tab(kind)
		await _frames(20)
		await _shot("shop-%s-1" % kind)
		main.current.scroll = main.current._max_scroll()
		await _frames(20)
		await _shot("shop-%s-2" % kind)
	if lang != "en":
		quit()
		return
	game.unlocked = 260
	for look in [["purl.royal", "fx.halo", "map.starlight", "tiles.diamond", "bg.velvet"], ["purl.diamond", "fx.diamonds", "map.sakura", "tiles.ruby", "bg.opal"],
			["purl.lava", "fx.fireworks", "map.volcano", "tiles.obsidian", "bg.silk"], ["purl.leopard", "fx.butterflies", "map.dunes", "tiles.sapphire", "bg.champagne"]]:
		for id in look:
			game.buy_style(id)
		main.show_style()
		await _frames(30)
		await _shot("worn-%s" % String(look[0]).get_slice(".", 1))
		main.show_home()
		await _frames(100)
		await _shot("home-%s" % String(look[2]).get_slice(".", 1))
	main.play_level(30)
	await _frames(90)
	await _shot("level-silk")
	quit()
