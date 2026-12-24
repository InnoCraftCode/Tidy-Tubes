extends SceneTree
## Opens every screen headless and plays for real (drags, undo, hints, wins, dialogs), to catch
## runtime errors that only happen while drawing or animating. ALWAYS run with a time limit:
## a script error stops the coroutine and Godot would then never quit.
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_screens.gd

var main: Control


func _init() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var game = root.get_node("Game")
	game.save_enabled = false
	game.language = "en" # the shots and checks read the same on any PC
	game.set_language("en") # words and texts in English
	game.unlocked = 200
	game.hints = 2
	game.coins = 300
	var today: int = game.today()
	game.daily_day = today - 2 # one missed day: the home screen offers to keep the streak
	game.daily_streak = 3
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)              # the opening plays
	main.show_home()
	await _frames(6)
	print("Smoke: streak offer shown=%s" % str(game.streak_offer_shown))
	main.current._save_streak_by_coins()
	await _frames(2)
	main.show_home()
	await _frames(3)
	main.show_settings()
	await _frames(3)
	print("Smoke: privacy policy row=%s" % str(main.current.rows.any(func(r): return r.title == "Privacy policy")))
	main.current._toggle("large_letters")
	main.current._toggle("high_contrast")
	await _frames(3)
	main.current._credits()
	await _frames(3)
	main.show_levels()
	await _frames(3)
	main.current.map.glide_to = 0.0
	await _frames(2)
	main.current.map.scroll = 900.0
	main.current.map.velocity = 1500.0
	await _frames(6)
	main.current.map._tap(main.current.map._node_pos(3))
	await _frames(3)
	# a star gate: level 41 reached with no stars, chapter 5 is closed until bought
	game.unlocked = 41
	main.show_home()
	await _frames(4)
	var play_text: String = main.current.play_button.text
	main.offer_gate(4)
	await _frames(3)
	var asked: bool = main.current.dialog != null
	main.current._open_gate_by_coins(4)
	await _frames(3)
	print("Smoke: gate play='%s' dialog=%s open=%s" % [play_text, str(asked), str(game.chapter_open(4))])
	game.unlocked = 200
	# side offers: free coins for a video, then the gift chest (opened, then waiting)
	main.show_home()
	await _frames(4)
	var before: int = game.coins
	main.current._free_coins()
	await _frames(6)
	main.current._chest()
	await _frames(4)
	if main.current.dialog != null:
		main.current.dialog.queue_free()
	await _frames(2)
	main.current._chest()
	await _frames(4)
	print("Smoke: offers coins %d -> %d, videos left %d, chest wait %d s, dialog=%s" % [before, game.coins,
		game.free_videos_left(), game.chest_wait(), str(main.current.dialog != null)])
	if main.current.dialog != null:
		main.current.dialog.queue_free()
	await _frames(2)
	var hints_before: int = game.hints
	main.current._star_chest()
	await _frames(3)
	print("Smoke: star chest ready before %d, claimed %d, hints %d -> %d" % [game.star_chests_ready() + game.star_chests_claimed, game.star_chests_claimed, hints_before, game.hints])
	if main.current.dialog != null:
		main.current.dialog.queue_free()
	# daily missions: finish the first one and claim it on its page
	var m0: Dictionary = game.missions_today()[0]
	game.note_mission(m0["kind"], int(m0["goal"]))
	main.show_missions()
	await _frames(25)
	var coins_m: int = game.coins
	main.current._claim(0)
	await _frames(4)
	print("Smoke: missions %s -> %s, coins %d -> %d" % [m0["id"], game.mission_state(0), coins_m, game.coins])
	main.show_home()
	await _frames(25)
	# lucky wheel: the free spin, played to its end
	main.show_wheel()
	await _frames(25)
	var coins_w: int = game.coins
	main.current._spin_free()
	for f in 3000: # the spin lasts ~3 s of real time, whatever the frame rate
		if main.current.spin_t < 0.0:
			break
		await process_frame
	print("Smoke: wheel landed on %d, coins %d -> %d, free ready %s" % [main.current.result, coins_w, game.coins, str(game.wheel_free_ready())])
	if main.current.dialog != null:
		main.current.dialog.queue_free()
	main.show_home()
	await _frames(25)
	var won := 0
	for n in [1, 2, 4, 20, 22, 42, 62, 72, 112, 149]:
		main.play_level(n)
		await _frames(3)
		var s = main.current
		if s.dialog != null:
			s.dialog.queue_free()  # the card that introduces a twist
			await _frames(2)
		s.idle_t = 99.0            # the guide appears
		await _frames(3)
		s.drag_col = 0             # a drag in progress, then released one tile down
		s.drag_px = s._cell() * 0.6
		await _frames(2)
		s.drag_px = s._cell()
		s._release()
		await _frames(3)
		s._undo()                  # and taken back
		await _frames(3)
		for k in 8:
			if s.won:
				break
			s._use_hint()
			await _frames(3)
		if s.won:
			won += 1
		await _frames(40)          # win card, stars, confetti
		if n == 62:
			s._grant_double()
		if n == 20:
			s._define(s.state.row_text(0)) # a tap on a word after the win
			await _frames(3)
	print("Smoke: %d of 10 levels won with hints" % won)
	# offline (option 1 + 2): coins wait, the card shows after 10 offline wins, they arrive online
	game.online = false
	game.offline_levels = 9
	main.play_level(30)
	await _frames(3)
	var off = main.current
	for k in 8:
		if off.won:
			break
		off._use_hint()
		await _frames(2)
	await create_timer(1.5).timeout # the win card (and the offline card after it) need real time
	await _frames(4)
	print("Smoke: offline win, pending=%d card=%s" % [game.pending_coins, str(off.dialog != null)])
	main.show_tapestry()
	await _frames(4)
	game.set_online(true)
	await _frames(30)
	print("Smoke: back online, pending=%d" % game.pending_coins)
	main.play_level(5)
	await _frames(3)
	game.hints = 0
	main.current._hint()           # out of hints: the offer card
	await _frames(3)
	main.current._hint_by_coins()
	await _frames(3)
	main.play_daily()
	await _frames(3)
	var d = main.current
	for k in 8:
		if d.won:
			break
		d._use_hint()
		await _frames(2)
	await _frames(40)
	print("Smoke: daily won=%s streak=%d coins=%d" % [str(d.won), game.daily_streak, game.coins])
	main.show_archive()
	await _frames(3)
	main.current._open(today - 3) # locked: the unlock card
	await _frames(3)
	main.current._open_by_coins(today - 3)
	await _frames(3)
	var a = main.current
	for k in 8:
		if a.won:
			break
		a._use_hint()
		await _frames(2)
	await _frames(40)
	print("Smoke: past puzzle won=%s stars=%d" % [str(a.won), game.day_stars(today - 3)])
	game.stars["999"] = 64 # enough stitches to finish the first tapestry
	main.show_tapestry()
	await _frames(4)
	main.current._claim()
	await _frames(30)
	print("Smoke: tapestries claimed=%d" % game.tapestries_claimed)
	for w in ["TIGER", "HORSE", "EAGLE", "SHEEP", "CAMEL"]:
		game.met_words[w] = true
	var coins_c: int = game.coins
	main.show_words()
	await _frames(4)
	main.current._family(0)
	await _frames(4)
	print("Smoke: collection coins %d -> %d" % [coins_c, game.coins])
	# Word Rush: start, solve three boards, let the clock run out
	main.play_rush()
	await _frames(4)
	var rush = main.current
	rush.dialog.queue_free()
	await _frames(2)
	rush._start_run()
	for k in 3:
		await _frames(2)
		for m in 8:
			if rush.gap > 0.0:
				break
			var h: Array = LoomSolver.hint(rush.state, game.words)
			rush.moves += 1
			rush._apply(rush.state.moved(h))
		rush.gap = 0.0
		rush._next_board()
	var rush_boards: int = rush.index
	rush.left = 0.01
	await _frames(6)
	# time is up: 30 more seconds for a video (once a run), then the result
	var offered: bool = rush.dialog != null and not rush.running and game.rush_best == 0
	rush.dialog.queue_free()
	rush._watch_for_time()
	var waited := 0
	while not rush.running and waited < 600:
		waited += 1
		await process_frame
	print("Smoke: rush extra time offered=%s running=%s left=%d" % [offered, rush.running, ceili(rush.left)])
	rush.left = 0.01
	await _frames(6)
	print("Smoke: rush boards=%d score=%d best=%d card=%s" % [rush_boards, rush.score, game.rush_best, str(rush.dialog != null)])
	main.show_style()
	await _frames(5)
	var painted: int = main.current.cards.paints
	main.current.scroll = main.current._max_scroll()
	await _frames(10)
	print("Smoke: shop cards painted once, scrolling paints nothing: ", painted >= 1 and main.current.cards.paints == painted)
	main.current._tab("fx")
	await _frames(3)
	print("Smoke: another shop tab paints its cards: ", main.current.cards.paints == painted + 1)
	main.current._tab("purl")
	await _frames(4)
	for kind in ["purl", "tiles", "bg"]:
		main.current._tab(kind)
		await _frames(2)
		main.current._choose(1)        # the buy card
		await _frames(3)
		main.current._buy(1)
		await _frames(10)
		main.current._choose(0)        # back to the free one
		await _frames(2)
	print("Smoke: styles owned=%d coins=%d" % [game.owned_styles.size(), game.coins])
	print("Smoke: word book has %d words" % game.word_book.size())
	main.show_home()
	await _frames(4)
	print("Smoke: all screens opened")
	quit()
