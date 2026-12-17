extends Node3D
## ASHGROVE: EAST WING - Godot 4 bootstrap: low-res PS1-style render pipeline, input, HUD wiring, test hooks.

const LOW_W := 480
const LOW_H := 270
const FLASH_INTENSITY := 22.0
const FLASH_SCALE := 0.40
const FILL_SCALE := 0.36
const SENS := 0.0022

var tex: Dictionary = {}
var game: Game
var audio: SynthAudio
var world: WorldView
var ev_view: EntityView
var hud: GameHud
var sv: SubViewport
var camera: Camera3D
var flash: SpotLight3D
var fill: OmniLight3D
var post_layer: CanvasLayer
var post_rect: ColorRect
var post_mat: ShaderMaterial
var env: Environment

var clock: float = 0.0
var flash_cur: float = 0.0
var won_t: float = 0.0
var title_t: float = 0.0
var last_state: String = "title"
var auto: bool = true
var shots_mode: bool = false
var shots_dir: String = ""


func _ready() -> void:
	shots_mode = "--shots" in OS.get_cmdline_user_args()
	_build_pipeline()
	_build_game()
	if shots_mode:
		call_deferred("_run_shots")


func _build_pipeline() -> void:
	sv = SubViewport.new()
	sv.name = "LowRes"
	sv.size = Vector2i(LOW_W, LOW_H)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	sv.use_taa = false
	sv.use_debanding = false
	sv.transparent_bg = false
	sv.handle_input_locally = false
	sv.gui_disable_input = true
	sv.positional_shadow_atlas_size = 1024
	add_child(sv)

	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(3.0 / 255.0, 5.0 / 255.0, 7.0 / 255.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("33464f")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color("050a0c")
	env.fog_light_energy = 1.0
	env.fog_density = 0.058
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.0
	env.adjustment_enabled = false
	we.environment = env
	sv.add_child(we)

	camera = Camera3D.new()
	camera.name = "Eye"
	camera.fov = 68.0
	camera.near = 0.08
	camera.far = 90.0
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.current = true
	camera.position = Vector3(-18.6, 1.62, -7.4)
	sv.add_child(camera)

	flash = SpotLight3D.new()
	flash.name = "Flashlight"
	flash.position = Vector3(0.2, -0.16, 0.02)
	flash.rotation = Vector3(0.01491, 0.03729, 0.0)
	flash.light_color = Color("fff0c8")
	flash.light_energy = 0.0
	flash.light_specular = 0.0
	flash.spot_range = 17.0
	flash.spot_angle = rad_to_deg(0.5)
	flash.spot_angle_attenuation = 1.5
	flash.spot_attenuation = 1.2
	flash.shadow_enabled = true
	flash.shadow_bias = 0.03
	flash.shadow_normal_bias = 0.6
	flash.shadow_blur = 1.0
	flash.visible = false
	camera.add_child(flash)

	fill = OmniLight3D.new()
	fill.name = "Fill"
	fill.position = Vector3(0.0, 0.15, 0.25)
	fill.light_color = Color("6f96a8")
	fill.light_energy = 0.5 * FILL_SCALE
	fill.omni_range = 4.6
	fill.omni_attenuation = 1.7
	fill.shadow_enabled = false
	camera.add_child(fill)

	post_layer = CanvasLayer.new()
	post_layer.name = "Post"
	post_layer.layer = 0
	add_child(post_layer)
	post_rect = ColorRect.new()
	post_rect.name = "CRT"
	post_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://shaders/post.gdshader")
	post_mat.set_shader_parameter("src", sv.get_texture())
	post_mat.set_shader_parameter("low_res", Vector2(LOW_W, LOW_H))
	post_mat.set_shader_parameter("u_exposure", 1.16)
	post_rect.material = post_mat
	post_layer.add_child(post_rect)


func _build_game() -> void:
	tex = TexGen.build_all()
	audio = SynthAudio.new()
	audio.name = "Audio"
	add_child(audio)
	game = Game.new()
	game.audio = audio

	world = WorldView.new()
	world.name = "World"
	sv.add_child(world)
	world.build(game, tex)

	ev_view = EntityView.new()
	ev_view.name = "Matron"
	sv.add_child(ev_view)
	ev_view.build(tex)
	ev_view.sync(game.entity)

	hud = GameHud.new()
	hud.name = "Hud"
	hud.layer = 1
	add_child(hud)
	hud.build(tex)
	hud.choice_click_cb = Callable(self, "_on_choice_click")
	hud.refresh(game, 0.0)


func _on_choice_click(idx: int) -> void:
	if game.state == "choice":
		game.choose(idx)


# ------------------------------------------------------------------ runtime
func _advance(dt: float) -> void:
	clock += dt
	if game.state != last_state:
		if game.state == "won":
			won_t = 0.0
		if game.state == "playing":
			_capture_mouse()
		elif game.state == "choice" or game.state == "vision" or game.state == "tape" or game.state == "dead" or game.state == "won":
			_release_mouse()
		last_state = game.state
	if game.state == "title":
		title_t += dt
		var x: float = -20.3 + fmod(title_t * 0.42, 2.6)
		camera.position = Vector3(x, 1.5 + sin(title_t * 0.7) * 0.02, 0.32 + sin(title_t * 0.31) * 0.12)
		camera.rotation = Vector3(0.01 + sin(title_t * 0.23) * 0.015, -PI / 2.0 + sin(title_t * 0.27) * 0.06, 0.0)
		game.update(dt)
	else:
		game.update(dt)
		if game.state == "won":
			won_t += dt
		game.player.apply_camera(camera)
		var sh: float = game.shake
		if sh > 0.001:
			camera.rotation.z += sin(clock * 47.0) * 0.045 * sh
			camera.rotation.x += sin(clock * 71.0 + 1.3) * 0.035 * sh
			camera.position.y += cos(clock * 53.0) * 0.03 * sh
			camera.position.x += sin(clock * 61.0) * 0.03 * sh
	var want_on: bool = game.state == "playing" and game.inv.flashlight and game.inv.flashlight_on and game.win_t <= 0.0
	var target: float = FLASH_INTENSITY * FLASH_SCALE * (0.93 + 0.07 * sin(clock * 37.0)) if want_on else 0.0
	flash_cur += (target - flash_cur) * minf(1.0, dt * 16.0)
	flash.light_energy = flash_cur
	flash.visible = flash_cur > 0.05
	fill.light_energy = (0.5 + (0.25 if game.state == "title" else 0.0)) * FILL_SCALE


func _sync_visual(vis_dt: float) -> void:
	world.update(vis_dt, game, camera)
	ev_view.sync(game.entity)
	hud.refresh(game, clock)
	post_mat.set_shader_parameter("u_time", clock)
	post_mat.set_shader_parameter("u_fear", game.fear)
	post_mat.set_shader_parameter("u_death", maxf(0.0, 1.0 - game.death_t / 0.85) * 0.8 if game.state == "dead" else 0.0)
	var won_glow: float = minf(0.92, won_t / 1.3) if game.state == "won" else 0.0
	post_mat.set_shader_parameter("u_win", won_glow if game.ending_id == "leave" else 0.0)
	post_mat.set_shader_parameter("u_free", won_glow if game.ending_id == "free" else 0.0)
	post_mat.set_shader_parameter("u_ash", won_glow if game.ending_id == "ashes" else 0.0)
	var vis_a: float = 1.0 if game.state == "vision" else (0.55 if game.state == "tape" else 0.0)
	post_mat.set_shader_parameter("u_vision", vis_a)
	post_mat.set_shader_parameter("u_fade", 0.0)


func _process(dt: float) -> void:
	if shots_mode:
		return
	if not (dt > 0.0):
		dt = 1.0 / 60.0
	var step_dt: float = minf(0.05, dt)
	if auto:
		_poll_keys()
		_advance(step_dt)
		var vis_dt: float = 0.0 if (game.state == "paused" or game.state == "reading") else step_dt
		_sync_visual(vis_dt)


func _poll_keys() -> void:
	if game.state != "playing":
		return
	var k: Dictionary = game.player.keys
	k["fwd"] = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	k["back"] = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	k["left"] = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	k["right"] = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	k["sprint"] = Input.is_key_pressed(KEY_SHIFT)


func _capture_mouse() -> void:
	if not shots_mode:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _release_mouse() -> void:
	if not shots_mode:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _start_from_gesture() -> void:
	if game.state != "title":
		return
	audio.init()
	game.start()
	_capture_mouse()


func handle_key(code: int) -> void:
	if code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE:
		if game.state == "title":
			_start_from_gesture()
			return
	if code == KEY_M:
		audio.set_muted(not audio.muted)
		return
	if code == KEY_R:
		if game.state != "title":
			game.restart()
			_capture_mouse()
		return
	if game.state == "choice":
		if code == KEY_1 or code == KEY_KP_1:
			game.choose(0)
		elif code == KEY_2 or code == KEY_KP_2:
			game.choose(1)
		elif code == KEY_3 or code == KEY_KP_3:
			game.choose(2)
		elif code == KEY_ESCAPE:
			game.cancel_choice()
		return
	if game.state == "vision":
		if code == KEY_E or code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE or code == KEY_ESCAPE:
			game.vision_advance()
		return
	if game.state == "tape":
		if code == KEY_E or code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE or code == KEY_ESCAPE:
			game.tape_advance()
		return
	if code == KEY_ESCAPE:
		if game.state == "reading":
			game.close_note()
			return
		if game.state == "playing" or game.state == "paused":
			game.toggle_pause()
			if game.state == "playing":
				_capture_mouse()
			else:
				_release_mouse()
			return
	if game.state == "playing":
		if code == KEY_E:
			game.interact()
			return
		if code == KEY_F:
			game.toggle_flashlight()
			return
	elif game.state == "reading" and (code == KEY_E or code == KEY_ENTER or code == KEY_KP_ENTER):
		game.close_note()
	elif (game.state == "dead" or game.state == "won") and (code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE):
		game.restart()
		_capture_mouse()


func _unhandled_input(event: InputEvent) -> void:
	if shots_mode:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo:
			handle_key(ke.keycode)
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if game.state == "title":
				_start_from_gesture()
			elif game.state == "paused":
				game.toggle_pause()
				_capture_mouse()
			elif game.state == "playing":
				_capture_mouse()
		return
	if event is InputEventMouseMotion:
		if game.state == "playing" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var mm: InputEventMouseMotion = event
			game.player.look(mm.relative.x, mm.relative.y, SENS)


# ------------------------------------------------------------------ scripted screenshot mode (-- --shots)
func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(fname: String) -> void:
	await _frames(3)
	var img: Image = get_viewport().get_texture().get_image()
	var p: String = shots_dir.path_join(fname)
	img.save_png(p)
	print("SHOT ", p)


func _tele(x: float, z: float, yaw: float = NAN, pitch: float = NAN) -> void:
	game.player.teleport(x, z, yaw, pitch)
	game.player.apply_camera(camera)


func _step(n: int = 1, dt: float = 1.0 / 30.0) -> void:
	for i in n:
		_advance(dt)
		var vis_dt: float = 0.0 if (game.state == "paused" or game.state == "reading") else dt
		_sync_visual(vis_dt)


func _clear_story() -> void:
	game.card_t = 0.0
	game.narr_t = 0.0
	game.narr_text = ""
	game.narr_q = []


func _reset_narr() -> void:
	game.narr_t = 0.0
	game.narr_text = ""
	game.narr_q = []
	game.hint_text = ""
	game.hint_t = 0.0
	game.timers.clear()


func _run_shots() -> void:
	await _frames(4)
	auto = false
	shots_dir = ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(shots_dir)
	var pi: float = PI
	game.endings_persist = false
	game.endings_seen = {}

	# 01: title (no endings yet)
	_step(24)
	await _shot("01_title.png")

	# start the game (as if Enter was pressed) -> chapter card
	audio.init()
	game.start()
	_step(12)
	await _shot("16_chapter_card.png")
	_clear_story()
	_step(14)

	# 11: note overlay (dorm note) + closing monologue
	_tele(-10.9, -8.15, 0.0, -0.45)
	_step(2)
	game.interact()
	_step(3)
	await _shot("11_note.png")
	game.close_note()
	_step(2)

	# 17: records room PA tape
	_reset_narr()
	_tele(3.55, 7.0, pi, -0.35)
	_step(2)
	game.interact()
	_step(1)
	game.tape_advance()
	_step(2)
	await _shot("17_tape.png")
	for i in 4:
		game.tape_advance()
	_step(2)
	# 22: title with all endings discovered (taken before run resets clear the record)
	game.endings_seen = {"leave": true, "free": true, "ashes": true}
	game.state = "title"
	_step(3)
	await _shot("22_title_endings.png")

	# 18: power-restored vision -> skip to end -> 08 corridor hunt
	game.restart()
	_step(2)
	_clear_story()
	game.inv.flashlight = true
	game.inv.flashlight_on = true
	game.inv.fuses = 2
	_tele(17.0, -5.2, -pi / 2.0, 0.05)
	_step(2)
	game.interact()
	_step(30)
	await _shot("18_vision.png")
	for i in 4:
		game.vision_advance()
	_step(2)
	# 08: corridor hunt (power on, Matron hunting down the hall)
	_tele(2.0, 0.10, -pi / 2.0, 0.0)
	game.ev.corridor = true
	game.entity.place(6.6, 0.0, "hunt")
	game.hint("Power restored! The main doors are unlocked — run EAST!", 5.0)
	_clear_story()
	_step(14)
	await _shot("08_corridor_hunt.png")

	# 19: final choice at the east door (all options unlocked) -> 12: leave ending
	game.restart()
	_step(2)
	_clear_story()
	game.inv.flashlight = true
	game.inv.flashlight_on = true
	game.inv.locket = true
	game.inv.file = true
	game.power_on = true
	game.unlock_exit()
	_tele(20.5, 0.0, -pi / 2.0, 0.0)
	_step(2)
	game.interact()
	_step(3)
	await _shot("19_choice.png")
	game.time = 311.0
	game.inv.notes = 2
	game.choose(0)
	_step(1)
	_step(45)
	_step(40)
	await _shot("12_win.png")

	# 20: ending II — Her Name (locket + file)
	game.restart()
	_step(2)
	_clear_story()
	game.inv.flashlight = true
	game.inv.flashlight_on = true
	game.inv.locket = true
	game.inv.file = true
	game.power_on = true
	game.unlock_exit()
	_tele(20.5, 0.0, -pi / 2.0, 0.0)
	_step(2)
	game.interact()
	_step(2)
	game.time = 401.0
	game.inv.notes = 4
	game.choose(1)
	_step(1)
	_step(45)
	_step(45)
	await _shot("20_ending_free.png")

	# 21: ending III — Ashes (file only)
	game.restart()
	_step(2)
	_clear_story()
	game.inv.flashlight = true
	game.inv.flashlight_on = true
	game.inv.file = true
	game.power_on = true
	game.unlock_exit()
	_tele(20.5, 0.0, -pi / 2.0, 0.0)
	_step(2)
	game.interact()
	_step(2)
	game.time = 452.0
	game.inv.notes = 3
	game.choose(2)
	_step(1)
	_step(45)
	_step(45)
	await _shot("21_ending_ashes.png")

	# 09 + 10: caught -> jumpscare -> death screen
	game.restart()
	_step(2)
	_clear_story()
	_tele(2.0, 0.0, -pi / 2.0, 0.0)
	game.entity.place(1.2, 0.0, "hunt")
	_step(3)
	await _shot("09_jumpscare.png")
	_step(30)
	await _shot("10_dead_screen.png")

	# 13: pause overlay
	game.restart()
	_step(2)
	_clear_story()
	handle_key(KEY_ESCAPE)
	_step(2)
	await _shot("13_pause.png")
	handle_key(KEY_ESCAPE)
	_step(2)

	# ---- gameplay scene screenshots (fresh run, mirrors WebGL set) ----
	game.restart()
	_step(2)
	_clear_story()
	# 02: intake cell, flashlight on
	_tele(-16.5, -7.55, 0.0, -0.25)
	_step(2)
	game.interact()
	_step(8)
	await _shot("02_intake_flashlight.png")
	# 03: corridor + figure at far end
	_reset_narr()
	_tele(-17.7, 0.0, -pi / 2.0, 0.0)
	_step(40)
	game.entity.place(11.6, 0.05, "apparition")
	_tele(2.0, 0.12, -pi / 2.0, 0.0)
	_step(8)
	await _shot("03_corridor_figure.png")
	# 04: dorm lockers slam + apparition
	_reset_narr()
	game.entity.place(-30.0, -30.0, "dormant")
	_tele(-6.2, -3.3, 0.78, -0.1)
	_step(20)
	await _shot("04_dorm_apparition.png")
	# 05: washroom mirror scare
	_reset_narr()
	_tele(-9.0, 6.2, pi, 0.02)
	_step(26)
	game.trigger_mirror_scare()
	_step(3)
	await _shot("05_washroom_mirror.png")
	# 06: treatment room + entity
	_reset_narr()
	_tele(4.0, -2.6, 0.0, -0.02)
	game.entity.place(4.15, -5.55, "apparition")
	_step(8)
	await _shot("06_treatment_entity.png")
	# 07: generator fuse box
	_reset_narr()
	game.entity.place(-30.0, -30.0, "dormant")
	_tele(16.9, -5.2, -pi / 2.0, 0.05)
	_step(6)
	await _shot("07_generator_fusebox.png")

	print("SHOTS_DONE")
	get_tree().quit()
