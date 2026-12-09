extends Node2D

const WIDTH := 480.0
const HEIGHT := 800.0
const SHIP_Y := 665.0
const TARGET_RADIUS := 25.0
const MAX_HEALTH := 3
const FIRE_BUTTON_RECT := Rect2(162, 723, 156, 59)
const DAMAGE := Color("#ff8c9e")
const INK := Color("#091121")
const PANEL := Color("#152341")
const EDGE := Color("#2b4267")
const WHITE := Color("#f1f6ff")
const MUTED := Color("#a9bce2")
const MINT := Color("#68ecd1")
const GOLD := Color("#ffcd79")
const LILAC := Color("#b9a9ff")
const Vocabulary := preload("res://vocabulary.gd")
const WordNetVocabulary := preload("res://wordnet_vocabulary.gd")
const LENGTH_STAGE_COUNTS := [10, 10, 6, 6, 4]
const MAX_DIFFICULTY_STAGE := 40
const SHIELD_WIDTH := 62.0
const SHIELD_HEIGHT := 13.0
const SHIELD_COLOR := Color("#80b4f5")
const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const SAVE_PATH := "user://settings.cfg"
const SWAP_WARNING := 0.72
const SWAP_DURATION := 0.60
const MUSIC_TRACK := preload("res://audio/orbit_loop.wav")
const MUSIC_LEVEL := -15.0
const DUCKED_MUSIC_LEVEL := -32.0
const CLEAR_ENGLISH_VOICES := ["ava", "samantha", "zoe", "allison", "tom", "daniel", "karen"]
const NOVELTY_VOICES := ["albert", "bad news", "bahh", "bells", "boing", "bubbles", "cellos",
	"fred", "good news", "jester", "junior", "kathy", "organ", "superstar",
	"trinoids", "whisper", "wobble", "zarvox"]

enum Screen { HOME, PLAY, PAUSED, WON, RUN_OVER }
enum Mode { LEARNING, CHALLENGER }

var screen := Screen.HOME
var mode := Mode.LEARNING
var practice_shown := false
var is_practice := false
var score := 0
var best_scores := [0, 0]
var high_score: int:
	get:
		return best_scores[mode]
var stage_word := ""
var word_definitions := Vocabulary.DEFINITIONS.duplicate()
var remaining_words: Array = []
var letter_index := 0
var ship_x := WIDTH / 2
var aim_x := WIDTH / 2
var finger := -1
var mouse_dragging := false
var time := 0.0
var round_time := 0.0
var shot_clock := 0.0
var cue_time := 0.0
var health := MAX_HEALTH
var damage_flash := 0.0
var enemy_shot_clock := 0.0
var enemy_shooters: Array[int] = []
var formation_y := 335.0
var swap_pair := Vector2i(-1, -1)
var swap_starts_at := 0.0
var next_swap_at := 0.0
var stars: Array[Vector2] = []
var targets: Array[Dictionary] = []
var shots: Array[Vector2] = []
var enemy_shots: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var music_on := true
var effects_on := true
var audio_in_background := false
var speech_grace := 0.0
var music: AudioStreamPlayer
var feedback: AudioStreamPlayer
var player_fire_player: AudioStreamPlayer
var enemy_fire_player: AudioStreamPlayer
var swap_player: AudioStreamPlayer
var correct_tone: AudioStreamWAV
var gentle_tone: AudioStreamWAV
var finish_tone: AudioStreamWAV
var damage_tone: AudioStreamWAV
var player_fire_tone: AudioStreamWAV
var enemy_fire_tone: AudioStreamWAV
var swap_tone: AudioStreamWAV
var ui := CanvasLayer.new()
var music_button: Button
var effects_button: Button
var font := ThemeDB.fallback_font


func _ready() -> void:
	word_definitions.merge(WordNetVocabulary.DEFINITIONS)
	var random := RandomNumberGenerator.new()
	random.seed = 74
	for index in range(92):
		stars.append(Vector2(random.randf_range(0, WIDTH), random.randf_range(0, HEIGHT)))
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		var legacy_sound: bool = config.get_value("player", "sound", true)
		music_on = config.get_value("player", "music", legacy_sound)
		effects_on = config.get_value("player", "effects", legacy_sound)
		practice_shown = config.get_value("player", "practice_shown", false)
		best_scores[Mode.LEARNING] = maxi(0, config.get_value("player", "high_score", 0))
		best_scores[Mode.CHALLENGER] = maxi(0, config.get_value("player", "challenger_high_score", 0))
	add_child(ui)
	music = add_audio_player(MUSIC_LEVEL)
	var loop := MUSIC_TRACK.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	music.stream = loop
	update_music_playback()
	feedback = add_audio_player(-5.0)
	player_fire_player = add_audio_player(-10.0)
	enemy_fire_player = add_audio_player(-13.0)
	swap_player = add_audio_player(-10.0)
	correct_tone = make_tone([523.25, 659.25], 0.075)
	gentle_tone = make_tone([329.63], 0.12)
	finish_tone = make_tone([523.25, 659.25, 783.99, 1046.50], 0.105)
	damage_tone = make_sweep(175.0, 73.0, 0.20, 0.38)
	player_fire_tone = make_sweep(660.0, 1240.0, 0.075, 0.18)
	enemy_fire_tone = make_sweep(850.0, 325.0, 0.11, 0.20)
	swap_tone = make_sweep(430.0, 960.0, 0.28, 0.14)
	if practice_shown:
		show_screen(Screen.HOME)
	else:
		practice_shown = true
		save_settings()
		start_tutorial()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "music", music_on)
	config.set_value("player", "effects", effects_on)
	config.set_value("player", "practice_shown", practice_shown)
	config.set_value("player", "high_score", best_scores[Mode.LEARNING])
	config.set_value("player", "challenger_high_score", best_scores[Mode.CHALLENGER])
	config.save(SAVE_PATH)


func word_length_for_stage() -> int:
	var stages_left := score
	for tier in range(LENGTH_STAGE_COUNTS.size()):
		if stages_left < LENGTH_STAGE_COUNTS[tier]:
			return tier + 3
		stages_left -= LENGTH_STAGE_COUNTS[tier]
	return LENGTH_STAGE_COUNTS.size() + 3


func current_word() -> String:
	return stage_word


func current_definition() -> String:
	return word_definitions[current_word()]


func start_run(new_mode: Mode) -> void:
	is_practice = false
	mode = new_mode
	score = 0
	stage_word = ""
	remaining_words.clear()
	begin_round()


func begin_round() -> void:
	stage_word = "CAT" if is_practice else draw_next_word()
	letter_index = 0
	round_time = 0.0
	shot_clock = 0.0
	cue_time = 0.0
	health = MAX_HEALTH
	damage_flash = 0.0
	enemy_shot_clock = 0.90 if mode == Mode.CHALLENGER else 2.0
	enemy_shooters.clear()
	if mode == Mode.CHALLENGER:
		formation_y = (randf_range(295.0, 310.0) if current_word().length() == 8
			else randf_range(305.0, 345.0))
	swap_pair = Vector2i(-1, -1)
	next_swap_at = randf_range(3.8, 5.0)
	ship_x = WIDTH / 2
	aim_x = ship_x
	shots.clear()
	enemy_shots.clear()
	sparks.clear()
	setup_targets()
	show_screen(Screen.PLAY)
	speak_word()


func draw_next_word() -> String:
	var length := word_length_for_stage()
	if remaining_words.is_empty() or stage_word.length() != length:
		remaining_words = word_definitions.keys().filter(
			func(word: String) -> bool: return word.length() == length)
		remaining_words.shuffle()
		if remaining_words.size() > 1 and remaining_words.back() == stage_word:
			var swap: String = remaining_words[0]
			remaining_words[0] = stage_word
			remaining_words[-1] = swap
	return remaining_words.pop_back()


func setup_targets() -> void:
	targets.clear()
	if is_practice:
		for index in range(current_word().length()):
			targets.append({"letter": current_word()[index], "ready": 0.0, "lane": index, "armor": 0})
		return
	var letters := [current_word()[0]]
	var distractors := ALPHABET
	for letter in current_word():
		distractors = distractors.replace(letter, "")
	for index in range(5):
		var choice := randi_range(0, distractors.length() - 1)
		letters.append(distractors[choice])
		distractors = distractors.erase(choice)
	letters.shuffle()
	for index in range(letters.size()):
		targets.append({"letter": letters[index], "ready": 0.0, "lane": index, "armor": 0})
	if mode == Mode.CHALLENGER and score >= 3:
		var armored := range(targets.size())
		armored.shuffle()
		var count := 1 if score < 10 else (2 if score < 26 else 3)
		for index in range(count):
			targets[armored[index]].armor = 2 if score >= 20 and index == 0 else 1


func start_tutorial() -> void:
	mode = Mode.LEARNING
	is_practice = true
	begin_round()


func finish_practice() -> void:
	is_practice = false
	sparks.clear()
	show_screen(Screen.HOME)


func end_run() -> void:
	show_screen(Screen.RUN_OVER)


func show_screen(value: Screen) -> void:
	screen = value
	finger = -1
	mouse_dragging = false
	aim_x = ship_x
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	match screen:
		Screen.HOME:
			add_button("Learning Mode", Rect2(76, 529, 328, 55), start_run.bind(Mode.LEARNING), true)
			add_button("Challenger Mode", Rect2(76, 630, 328, 55), start_run.bind(Mode.CHALLENGER))
			add_button("Replay tutorial", Rect2(142, 734, 196, 48), start_tutorial)
		Screen.PLAY:
			add_hear_button(Rect2(28, 189, 128, 42))
			if is_practice:
				add_button("Skip", Rect2(350, 28, 102, 46), finish_practice)
			else:
				add_button("Pause", Rect2(350, 28, 102, 46), func(): show_screen(Screen.PAUSED))
			var fire_button := add_button("Fire", FIRE_BUTTON_RECT, fire, true)
			fire_button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			fire_button.focus_mode = Control.FOCUS_NONE
		Screen.PAUSED:
			add_button("Resume", Rect2(100, 384, 280, 62), func(): show_screen(Screen.PLAY), true)
			add_button("Skip tutorial" if is_practice else "End run", Rect2(100, 463, 280, 55),
				finish_practice if is_practice else end_run)
		Screen.WON:
			if is_practice:
				add_button("Start", Rect2(100, 549, 280, 62), finish_practice, true)
			else:
				add_button("Next stage", Rect2(100, 549, 280, 62), begin_round, true)
				add_hear_button(Rect2(100, 627, 160, 49), true)
				add_button("End run", Rect2(272, 627, 108, 49), end_run)
			add_definition_label()
		Screen.RUN_OVER:
			add_button("New run", Rect2(100, 446, 280, 62), start_run.bind(mode), true)
			add_button("Home", Rect2(100, 526, 280, 55), func(): show_screen(Screen.HOME))
	music_button = null
	effects_button = null
	if screen != Screen.PLAY:
		music_button = add_button(audio_label("Music", music_on), Rect2(203, 28, 115, 46), toggle_music)
		effects_button = add_button(audio_label("Effects", effects_on), Rect2(327, 28, 125, 46), toggle_effects)
	queue_redraw()


func audio_label(category: String, enabled: bool) -> String:
	return "%s %s" % [category, "on" if enabled else "off"]


func toggle_music() -> void:
	music_on = not music_on
	update_music_playback()
	music_button.text = audio_label("Music", music_on)
	save_settings()


func toggle_effects() -> void:
	effects_on = not effects_on
	if not effects_on:
		feedback.stop()
		player_fire_player.stop()
		enemy_fire_player.stop()
		swap_player.stop()
	effects_button.text = audio_label("Effects", effects_on)
	save_settings()


func add_hear_button(rect: Rect2, include_definition := false) -> void:
	var button := add_button("Hear meaning" if include_definition else "Hear word", rect,
		speak_definition if include_definition else speak_word)
	var available := not english_voice().is_empty()
	button.disabled = not available
	if not available:
		button.text = "No voice"


func add_definition_label() -> void:
	var label := Label.new()
	label.text = current_definition()
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", WHITE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(75, 345)
	label.size = Vector2(330, 151)
	ui.add_child(label)


func add_button(label: String, rect: Rect2, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = label
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 24 if primary else 17)
	for color_state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_state, INK if primary else WHITE)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("disabled", box(INK, EDGE, 18))
	button.add_theme_stylebox_override("normal", box(MINT if primary else PANEL, EDGE, 18))
	button.add_theme_stylebox_override("hover", box(Color("#a5ffed") if primary else EDGE, MINT, 18))
	button.add_theme_stylebox_override("pressed", box(Color("#4bc7b3") if primary else EDGE, MINT, 18))
	button.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOLD, 18))
	button.pressed.connect(action)
	ui.add_child(button)
	return button


func box(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	return style


func english_voice() -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	return preferred_english_voice(DisplayServer.tts_get_voices())


func preferred_english_voice(voices: Array[Dictionary]) -> String:
	var best_id := ""
	var best_rank := -1
	for voice in voices:
		var language := String(voice.get("language", "")).to_lower().replace("_", "-")
		var id := String(voice.get("id", ""))
		if id.is_empty() or (language != "en" and not language.begins_with("en-")):
			continue
		var voice_name := String(voice.get("name", "")).to_lower()
		var base_name := voice_name.get_slice(" (", 0)
		var description := (voice_name + " " + id).to_lower()
		if base_name in NOVELTY_VOICES or description.contains("novelty") or description.contains("-network"):
			continue
		var rank := 0
		if description.contains("premium") or description.contains("neural"):
			rank += 40
		elif description.contains("enhanced") or description.contains("natural"):
			rank += 30
		if base_name in CLEAR_ENGLISH_VOICES or description.ends_with("-local"):
			rank += 8
		if language == "en-us":
			rank += 4
		if rank > best_rank or (rank == best_rank and id < best_id):
			best_id = id
			best_rank = rank
	return best_id


func speak_word() -> void:
	speak(current_word().capitalize() + ".", 0.82)


func speak_definition() -> void:
	speak("%s. %s" % [current_word().capitalize(), current_definition()], 0.88)


func speak(text: String, rate: float) -> void:
	var voice := english_voice()
	if not voice.is_empty():
		speech_grace = 0.5
		music.volume_db = DUCKED_MUSIC_LEVEL
		DisplayServer.tts_speak(text, voice, 85, 1.0, rate, 0, true)


func add_audio_player(level: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.volume_db = level
	add_child(player)
	return player


func update_music_playback() -> void:
	if not music:
		return
	var audible := music_on and not audio_in_background
	if audible and not music.playing:
		music.play()
	music.stream_paused = not audible


func update_music_duck(delta: float) -> void:
	speech_grace = maxf(speech_grace - delta, 0.0)
	var speaking := DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH) and DisplayServer.tts_is_speaking()
	var level := DUCKED_MUSIC_LEVEL if speaking or speech_grace > 0 else MUSIC_LEVEL
	music.volume_db = move_toward(music.volume_db, level, 42.0 * delta)


func play_feedback(tone: AudioStreamWAV) -> void:
	play_effect(feedback, tone)


func play_effect(player: AudioStreamPlayer, tone: AudioStreamWAV) -> void:
	if effects_on:
		player.stream = tone
		player.play()


func make_tone(notes: Array, duration: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var count := int(duration * stream.mix_rate)
	var samples := PackedByteArray()
	samples.resize(notes.size() * count * 2)
	for note in range(notes.size()):
		for index in range(count):
			var seconds := float(index) / stream.mix_rate
			var envelope := minf(seconds / 0.012, 1.0) * (1.0 - seconds / duration)
			var sample := int(sin(TAU * notes[note] * seconds) * envelope * 5800.0)
			samples.encode_s16((note * count + index) * 2, sample)
	stream.data = samples
	return stream


func make_sweep(start_hz: float, end_hz: float, duration: float, harmonic: float) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var count := roundi(duration * stream.mix_rate)
	var samples := PackedByteArray()
	samples.resize(count * 2)
	var phase := 0.0
	for index in range(count):
		var progress := float(index) / (count - 1)
		phase += TAU * lerpf(start_hz, end_hz, progress) / stream.mix_rate
		var envelope := minf(progress / 0.08, 1.0) * pow(1.0 - progress, 1.6)
		var wave := sin(phase) + harmonic * sin(phase * 2.0)
		samples.encode_s16(index * 2, roundi(wave * envelope * 7300.0))
	stream.data = samples
	return stream


func _input(event: InputEvent) -> void:
	if screen == Screen.PLAY:
		if event is InputEventKey and event.keycode == KEY_SPACE:
			if event.pressed and not event.echo:
				fire()
			get_viewport().set_input_as_handled()
		elif event is InputEventScreenTouch and event.pressed and FIRE_BUTTON_RECT.has_point(event.position):
			fire()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
			# The touch event handles both steering and firing in the playfield.
			if event.position.y >= 241:
				get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and not event.pressed and finger == event.index:
		finger = -1
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		mouse_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if screen == Screen.PLAY:
			show_screen(Screen.PAUSED)
		elif screen == Screen.PAUSED:
			show_screen(Screen.PLAY)
		return
	if screen != Screen.PLAY:
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and event.position.y >= 241:
			finger = event.index
			aim_x = event.position.x
	elif event is InputEventScreenDrag and finger == event.index:
		aim_x = event.position.x
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.y >= 241:
			mouse_dragging = true
			aim_x = event.position.x
	elif event is InputEventMouseMotion and mouse_dragging:
		aim_x = event.position.x


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		audio_in_background = true
		update_music_playback()
		if screen == Screen.PLAY:
			show_screen(Screen.PAUSED)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		audio_in_background = false
		update_music_playback()


func _process(delta: float) -> void:
	time += delta
	update_music_duck(delta)
	if screen == Screen.PLAY:
		advance_round(delta)
	if screen != Screen.PAUSED:
		for index in range(sparks.size() - 1, -1, -1):
			var spark := sparks[index]
			spark.life -= delta
			spark.pos += spark.velocity * delta
			spark.velocity.y += 70.0 * delta
			if spark.life <= 0:
				sparks.remove_at(index)
	queue_redraw()


func target_position(index: int) -> Vector2:
	var lane: int = targets[index].lane
	var at := lane_position(lane)
	if swap_pair.x < 0 or round_time < swap_starts_at:
		return at
	if index == swap_pair.x or index == swap_pair.y:
		var first := index == swap_pair.x
		var other := swap_pair.y if first else swap_pair.x
		var progress := smoothstep(0.0, 1.0, (round_time - swap_starts_at) / SWAP_DURATION)
		at = at.lerp(lane_position(targets[other].lane), progress)
		at.y += sin(progress * PI) * (35.0 if first else -35.0)
	return at


func lane_position(lane: int) -> Vector2:
	if is_practice:
		return Vector2(116.0 + 124.0 * lane, 335.0)
	if mode == Mode.LEARNING:
		var drift := sin(round_time * lerpf(1.35, 2.9, difficulty())) * 24.0
		return Vector2(67.5 + 69.0 * lane + drift, 335.0)
	var phase := round_time * lerpf(2.0, 3.5, difficulty())
	var row_offset := 86.0 if current_word().length() == 8 and lane % 2 == 1 else 0.0
	return Vector2(67.5 + 69.0 * lane + sin(phase) * 33.0,
		formation_y + row_offset + sin(phase * 0.73) * 11.0)


func advance_swap() -> void:
	if mode != Mode.CHALLENGER:
		return
	if swap_pair.x >= 0:
		if round_time >= swap_starts_at + SWAP_DURATION:
			var first_lane: int = targets[swap_pair.x].lane
			targets[swap_pair.x].lane = targets[swap_pair.y].lane
			targets[swap_pair.y].lane = first_lane
			swap_pair = Vector2i(-1, -1)
			next_swap_at = round_time + randf_range(3.2, 4.5) - difficulty()
		return
	if round_time < next_swap_at:
		return
	var possible: Array[Vector2i] = []
	var lane_gap := 2 if current_word().length() == 8 else 1
	for first in range(targets.size()):
		for second in range(first + 1, targets.size()):
			if targets[first].ready <= round_time and targets[second].ready <= round_time:
				if absi(targets[first].lane - targets[second].lane) == lane_gap:
					possible.append(Vector2i(first, second))
	if possible.is_empty():
		next_swap_at = round_time + 0.5
		return
	swap_pair = possible.pick_random()
	swap_starts_at = round_time + SWAP_WARNING
	play_effect(swap_player, swap_tone)


func difficulty() -> float:
	return minf(float(score) / (MAX_DIFFICULTY_STAGE - 1), 1.0)


func shield_positions() -> Array[Rect2]:
	var shields: Array[Rect2] = []
	var length := current_word().length()
	if length >= 5:
		var phase := round_time * lerpf(0.85, 1.55, difficulty())
		var x := 240.0 + sin(phase) * 148.0
		var shield_y := 475.0 if mode == Mode.CHALLENGER else 451.0
		shields.append(Rect2(x - SHIELD_WIDTH / 2.0, shield_y, SHIELD_WIDTH, SHIELD_HEIGHT))
		if length >= 7:
			x = 240.0 - sin(phase + 0.65) * 148.0
			shields.append(Rect2(x - SHIELD_WIDTH / 2.0, shield_y + 77.0, SHIELD_WIDTH, SHIELD_HEIGHT))
	return shields


func shield_hit(start: Vector2, finish: Vector2, shields: Array[Rect2]) -> bool:
	for shield in shields:
		var left := Vector2(shield.position.x, shield.get_center().y)
		var right := Vector2(shield.end.x, left.y)
		if shield.has_point(start) or shield.has_point(finish):
			return true
		if Geometry2D.segment_intersects_segment(start, finish, left, right) != null:
			return true
	return false


func fire() -> void:
	if screen == Screen.PLAY and shot_clock <= 0:
		shots.append(Vector2(ship_x, SHIP_Y - 31))
		shot_clock = 0.16
		play_effect(player_fire_player, player_fire_tone)


func advance_round(delta: float) -> void:
	round_time += delta
	advance_swap()
	cue_time = maxf(cue_time - delta, 0)
	var keys := Input.get_axis("ui_left", "ui_right")
	if keys != 0:
		aim_x = ship_x + keys * 900
	ship_x = move_toward(ship_x, clampf(aim_x, 37, WIDTH - 37), 460 * delta)
	if keys != 0:
		aim_x = ship_x
	shot_clock -= delta
	damage_flash = maxf(damage_flash - delta, 0.0)
	var shields := shield_positions()
	advance_player_shots(delta, shields)
	if screen == Screen.PLAY and not is_practice:
		advance_enemy_shots(delta, shields)


func advance_player_shots(delta: float, shields: Array[Rect2]) -> void:
	for shot_index in range(shots.size() - 1, -1, -1):
		var start := shots[shot_index]
		var finish := start + Vector2(0, -780 * delta)
		if shield_hit(start, finish, shields):
			shots.remove_at(shot_index)
			burst(finish, SHIELD_COLOR, 5)
			continue
		shots[shot_index] = finish
		var positions := range(targets.size() - 1, -1, -1)
		var hit := false
		for target_index in positions:
			if targets[target_index].ready > round_time:
				continue
			var center := target_position(target_index)
			var closest := Geometry2D.get_closest_point_to_segment(center, start, finish)
			if center.distance_squared_to(closest) <= TARGET_RADIUS * TARGET_RADIUS:
				shots.remove_at(shot_index)
				if hit_target(target_index):
					# Clear shots fired at the previous letter and stop iterating them.
					shots.clear()
					return
				hit = true
				break
		if not hit and finish.y < (232.0 if mode == Mode.CHALLENGER else 255.0):
			shots.remove_at(shot_index)


func advance_enemy_shots(delta: float, shields: Array[Rect2]) -> void:
	enemy_shot_clock -= delta
	if enemy_shot_clock <= 0.0:
		if enemy_shooters.is_empty():
			var ready_targets: Array[int] = []
			for index in range(targets.size()):
				if targets[index].ready <= round_time:
					ready_targets.append(index)
			ready_targets.shuffle()
			var count := 1
			if mode == Mode.CHALLENGER:
				count = 3 if score >= 12 else 2
			enemy_shooters.assign(ready_targets.slice(0, count))
			enemy_shot_clock = (lerpf(0.39, 0.25, difficulty()) if mode == Mode.CHALLENGER
				else lerpf(0.52, 0.38, difficulty()))
		else:
			var speed := (lerpf(295.0, 460.0, difficulty()) if mode == Mode.CHALLENGER
				else lerpf(205.0, 335.0, difficulty()))
			var shot_count := enemy_shots.size()
			for slot in range(enemy_shooters.size()):
				var shooter := enemy_shooters[slot]
				if targets[shooter].ready > round_time:
					continue
				var origin := target_position(shooter) + Vector2(0, TARGET_RADIUS + 6)
				var direction := origin.direction_to(Vector2(ship_x, SHIP_Y))
				if slot > 0:
					direction = direction.rotated(0.18 if slot == 1 else -0.18)
				enemy_shots.append({"pos": origin, "velocity": direction * speed})
			if enemy_shots.size() > shot_count:
				play_effect(enemy_fire_player, enemy_fire_tone)
			enemy_shooters.clear()
			enemy_shot_clock = (lerpf(0.77, 0.19, difficulty()) if mode == Mode.CHALLENGER
				else lerpf(1.45, 0.66, difficulty()))
	for index in range(enemy_shots.size() - 1, -1, -1):
		var shot := enemy_shots[index]
		var start: Vector2 = shot.pos
		var finish: Vector2 = start + shot.velocity * delta
		if shield_hit(start, finish, shields):
			enemy_shots.remove_at(index)
			burst(finish, SHIELD_COLOR, 5)
			continue
		shot.pos = finish
		var ship_center := Vector2(ship_x, SHIP_Y)
		var closest := Geometry2D.get_closest_point_to_segment(ship_center, start, finish)
		if ship_center.distance_squared_to(closest) <= 23.0 * 23.0:
			enemy_shots.remove_at(index)
			if damage_flash <= 0.0:
				health -= 1
				damage_flash = 0.48 if mode == Mode.CHALLENGER else 0.65
				play_feedback(damage_tone)
				burst(ship_center, DAMAGE, 14)
				if health == 0:
					end_run()
					return
		elif finish.y > HEIGHT or finish.x < -12.0 or finish.x > WIDTH + 12.0:
			enemy_shots.remove_at(index)


func hit_target(index: int) -> bool:
	var word := current_word()
	var target := targets[index]
	if target.armor > 0:
		target.armor -= 1
		play_feedback(gentle_tone)
		burst(target_position(index), SHIELD_COLOR, 10)
		return false
	var correct: bool = target.letter == word[letter_index]
	if not correct:
		if not is_practice:
			target.ready = round_time + 2.0
		cue_time = 1.3
		play_feedback(gentle_tone)
		burst(target_position(index), LILAC, 8)
		return false
	burst(target_position(index), MINT, 18)
	letter_index += 1
	cue_time = 0.0
	if letter_index == word.length():
		if not is_practice:
			score += 1
			if score > high_score:
				best_scores[mode] = score
				save_settings()
		play_feedback(finish_tone)
		speak_word()
		show_screen(Screen.WON)
		return true
	if is_practice:
		target.ready = INF
		play_feedback(correct_tone)
		return true
	# Reuse a visible match, or put the new letter in another lane.
	var required := word[letter_index]
	var next_index := (index + randi_range(1, targets.size() - 1)) % targets.size()
	var choices := ALPHABET.replace(required, "")
	for lane in range(targets.size()):
		choices = choices.replace(targets[lane].letter, "")
		if lane != index and targets[lane].letter == required:
			next_index = lane
	target.letter = choices[randi_range(0, choices.length() - 1)]
	target.ready = round_time + 0.45
	targets[next_index].letter = word[letter_index]
	targets[next_index].ready = round_time + 0.30
	play_feedback(correct_tone)
	return true


func burst(at: Vector2, color: Color, count: int) -> void:
	for index in range(count):
		var angle := randf_range(0, TAU)
		sparks.append({"pos": at, "velocity": Vector2.from_angle(angle) * randf_range(35, 140),
			"color": color, "life": randf_range(0.24, 0.78)})


func _draw() -> void:
	draw_rect(Rect2(0, 0, WIDTH, HEIGHT), INK)
	draw_circle(Vector2(240, 378), 185, Color("#101d38"), true, -1, true)
	draw_arc(Vector2(240, 378), 208, 0, TAU, 100, Color("#142340"), 1.0, true)
	draw_arc(Vector2(240, 378), 235, 0, TAU, 100, Color("#142340"), 1.0, true)
	for index in range(stars.size()):
		var glow := 0.38 + sin(time * 1.2 + index) * 0.17
		draw_circle(stars[index], 1.75 if index % 8 == 0 else 1.0,
			Color(0.61, 0.73, 0.98, glow), true, -1, true)
	if screen == Screen.PLAY or screen == Screen.PAUSED:
		draw_round()
	elif screen == Screen.HOME:
		draw_home()
	elif screen == Screen.WON:
		draw_win()
	else:
		draw_run_over()
	for spark in sparks:
		var color: Color = spark.color
		color.a = minf(spark.life * 2, 1)
		draw_circle(spark.pos, 3, color, true, -1, true)
	if screen == Screen.PAUSED:
		draw_rect(Rect2(0, 0, WIDTH, HEIGHT), Color(0.025, 0.047, 0.10, 0.87))
		draw_style_box(box(PANEL, EDGE, 28), Rect2(53, 250, 374, 300))
		center_text("Paused", Vector2(240, 331), 44, WHITE)


func draw_home() -> void:
	center_text("SPELLING ARCADE", Vector2(240, 131), 17, MINT)
	center_text("Wordlaga", Vector2(240, 212), 77, WHITE)
	center_text("Zap the letters in order", Vector2(240, 259), 24, MUTED)
	for index in range(3):
		var bob := sin(time * 2 + index) * 8
		draw_target(Vector2(140 + 100 * index, 364 + bob), "CAT"[index], index == 0)
	draw_ship(Vector2(240, 476 + sin(time * 2) * 7), 1.28)
	center_text("Spelling hints  ·  Best %d" % best_scores[Mode.LEARNING],
		Vector2(240, 608), 17, MUTED)
	center_text("No spelling hints  ·  Best %d" % best_scores[Mode.CHALLENGER],
		Vector2(240, 710), 17, MUTED)


func draw_round() -> void:
	if is_practice:
		center_text("Tutorial", Vector2(240, 57), 24, MINT)
		center_text("Drag to move. Tap Fire to shoot.", Vector2(240, 560), 21, WHITE)
	else:
		center_text("STAGE %d" % (score + 1), Vector2(91, 43), 16, MINT)
		center_text("Score %d   Best %d" % [score, high_score], Vector2(91, 64), 14, WHITE)
		draw_health()
	draw_style_box(box(PANEL, EDGE, 22), Rect2(25, 87, 430, 92))
	draw_slots(240, 133, 54, 391.0, false)
	if mode == Mode.LEARNING:
		var letter := current_word()[letter_index]
		var prompt := "Try %s next" % letter if cue_time > 0 else "Find %s" % letter
		center_text(prompt, Vector2(346, 218), 25, GOLD if cue_time > 0 else MINT)
	else:
		center_text("Challenger Mode", Vector2(346, 218), 17, MUTED)
	var swap_warning := swap_pair.x >= 0 and round_time < swap_starts_at
	if swap_warning:
		draw_line(target_position(swap_pair.x), target_position(swap_pair.y), GOLD, 2.0, true)
	for index in range(targets.size()):
		var target := targets[index]
		if target.ready <= round_time:
			var at := target_position(index)
			var highlighted: bool = mode == Mode.LEARNING and target.letter == current_word()[letter_index]
			draw_target(at, target.letter, highlighted)
			for layer in range(target.armor):
				draw_arc(at, TARGET_RADIUS + 4 + layer * 4, -PI * 0.05, PI * 1.05,
					36, SHIELD_COLOR, 2.5, true)
			if swap_warning and (index == swap_pair.x or index == swap_pair.y):
				draw_arc(at, TARGET_RADIUS + 9, 0, TAU, 48, GOLD, 2.0, true)
			if enemy_shooters.has(index):
				var ring_offset := 12.0 if mode == Mode.CHALLENGER else 6.0
				draw_arc(at, TARGET_RADIUS + ring_offset, 0, TAU, 48, DAMAGE, 3.0, true)
	for shot in shots:
		draw_line(shot, shot + Vector2(0, 14), MINT, 5, true)
		draw_circle(shot, 3, WHITE, true, -1, true)
	for shot in enemy_shots:
		var at: Vector2 = shot.pos
		var velocity: Vector2 = shot.velocity
		draw_line(at, at - velocity.normalized() * 15, DAMAGE, 6, true)
		draw_circle(at, 4, WHITE, true, -1, true)
	for shield in shield_positions():
		draw_style_box(box(EDGE, SHIELD_COLOR, 6), shield)
	draw_line(Vector2(44, 698), Vector2(436, 698), EDGE, 2, true)
	var flash_threshold := 0.29 if mode == Mode.CHALLENGER else 0.45
	draw_ship(Vector2(ship_x, SHIP_Y), 1, DAMAGE if damage_flash > flash_threshold else MINT)


func draw_health() -> void:
	center_text("HEALTH %d / %d" % [health, MAX_HEALTH], Vector2(240, 42), 14, WHITE)
	for index in range(MAX_HEALTH):
		var color := EDGE
		if index < health:
			color = DAMAGE if health == 1 else MINT
		draw_style_box(box(color, color, 4), Rect2(183 + index * 39, 51, 36, 10))


func draw_run_over() -> void:
	draw_style_box(box(PANEL, EDGE, 28), Rect2(53, 219, 374, 178))
	center_text("Game over" if health == 0 else "Run ended", Vector2(240, 291), 49, WHITE)
	draw_scores(347)


func draw_win() -> void:
	if not is_practice:
		draw_scores(112)
	center_text("Tutorial complete!" if is_practice else "Well done!", Vector2(240, 190),
		43 if is_practice else 48, WHITE)
	center_text("You spelled", Vector2(240, 244), 25, MUTED)
	draw_style_box(box(PANEL, EDGE, 28), Rect2(54, 274, 372, 240))
	draw_slots(240, 318, 52, 342.0, true)
	for index in range(12):
		var angle := index * TAU / 12 + time * 0.12
		var distance := 1.0 + sin(time * 2 + index) * 0.04
		var direction := Vector2.from_angle(angle)
		var at := Vector2(240, 386) + direction * Vector2(218, 134) * distance
		draw_circle(at, 3.0, GOLD if index % 2 == 0 else MINT, true, -1, true)


func draw_scores(y: float) -> void:
	center_text("Score %d     Best %d" % [score, high_score], Vector2(240, y), 23, GOLD)


func draw_slots(center_x: float, center_y: float, max_cell: float, width: float, won: bool) -> void:
	var word := current_word()
	var gap := 5.0
	var cell := minf(max_cell, (width - gap * (word.length() - 1)) / word.length())
	var font_size := mini(36, roundi(cell * 0.7))
	for index in range(word.length()):
		var at := Vector2(center_x + (index - (word.length() - 1) * 0.5) * (cell + gap), center_y)
		var done := index < letter_index or won
		var next := mode == Mode.LEARNING and index == letter_index and not won
		var color := MINT if done else (GOLD if next else EDGE)
		draw_style_box(box(Color("#203855") if done or next else INK, color, 13),
			Rect2(at - Vector2(cell, cell) * 0.5, Vector2(cell, cell)))
		center_text(word[index], at + Vector2(0, font_size * 0.35), font_size,
			color if done or next else MUTED)


func draw_target(at: Vector2, letter: String, required: bool) -> void:
	var color := MINT if required else LILAC
	if required:
		draw_circle(at, TARGET_RADIUS + 6 + sin(time * 4) * 2, Color("#17423f"), true, -1, true)
	draw_circle(at + Vector2(0, 4), TARGET_RADIUS, Color("#091120"), true, -1, true)
	draw_circle(at, TARGET_RADIUS, Color("#164342") if required else Color("#292852"), true, -1, true)
	draw_arc(at, TARGET_RADIUS, 0, TAU, 48, color, 2.5, true)
	center_text(letter, at + Vector2(0, 10), 29, WHITE)


func draw_ship(at: Vector2, scale: float, color := MINT) -> void:
	var hull := PackedVector2Array([Vector2(0, -33), Vector2(29, 22), Vector2(12, 16),
		Vector2(0, 23), Vector2(-12, 16), Vector2(-29, 22)])
	for index in range(hull.size()):
		hull[index] = at + hull[index] * scale
	draw_circle(at + Vector2(0, 20) * scale, (10 + sin(time * 26) * 3) * scale, GOLD, true, -1, true)
	draw_colored_polygon(hull, color)
	draw_circle(at + Vector2(0, -4) * scale, 8 * scale, PANEL, true, -1, true)
	draw_circle(at + Vector2(-2, -6) * scale, 2.8 * scale, WHITE, true, -1, true)


func center_text(label: String, at: Vector2, size: int, color: Color) -> void:
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, at - Vector2(width * 0.5, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
