class_name GameHud
extends CanvasLayer
## Retro CRT UI: HUD, title, note reader, pause, death/jumpscare, win screens. Built entirely in code.

var f_mono: Font
var f_mono_b: Font
var f_serif: Font
var f_serif_b: Font
var face_tex: Texture2D
var sil_tex: Texture2D

var hud_root: Control
var loc_lbl: Label
var obj_lbl: Label
var prompt_holder: Control
var prompt_panel: PanelContainer
var prompt_lbl: Label
var hint_lbl: Label
var hint_raw: String = ""
var stamina_box: Control
var stamina_fill: ColorRect
var chips: Array = []
var chip_lbls: Array = []

var title_root: Control
var t_main: Label
var t_red: Label
var t_cyan: Label
var t_start: Label
var t_kicker: Label
var t_story: Label
var t_endings: Label

var note_root: Control
var note_title: Label
var note_text: Label
var note_paper: PanelContainer

var pause_root: Control
var dead_root: Control
var dead_box: PanelContainer
var win_root: Control
var win_box: PanelContainer
var win_stats: Label
var win_kicker: Label
var win_title: Label
var win_sub: Label
var win_epi: Label
var win_endings: Label
var win_style_key: String = ""

var narr_lbl: Label
var card_root: Control
var card_num: Label
var card_title: Label
var card_l1: Label
var card_l2: Label

var vis_root: Control
var vis_ts: Label
var vis_text: Label
var vis_sil: TextureRect
var vis_dots: Label

var tape_root: Control
var tape_ts: Label
var tape_who: Label
var tape_text: Label
var tape_dots: Label

var choice_root: Control
var choice_panels: Array = []
var choice_title_lbls: Array = []
var choice_desc_lbls: Array = []
var choice_msg_lbl: Label
var choice_click_cb: Callable = Callable()
var choice_cache: String = ""

var js_holder: Control
var js_rect: TextureRect

var cache: Dictionary = {}


static func _sf(bg: Color, border: Color, bw: int = 1, mh: int = 0, mv: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.content_margin_left = mh
	s.content_margin_right = mh
	s.content_margin_top = mv
	s.content_margin_bottom = mv
	return s


func _font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	return null


func _lbl(text: String, font: Font, size: int, col: Color, shadow: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
		l.add_theme_constant_override("shadow_outline_size", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _color_rect(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func build(tex: Dictionary) -> void:
	f_mono = _font("res://fonts/DejaVuSansMono.ttf")
	f_mono_b = _font("res://fonts/DejaVuSansMono-Bold.ttf")
	f_serif = _font("res://fonts/DejaVuSerif.ttf")
	f_serif_b = _font("res://fonts/DejaVuSerif-Bold.ttf")
	face_tex = tex.get("face")
	sil_tex = tex.get("silhouette")
	_build_hud()
	_build_title()
	_build_note()
	_build_pause()
	_build_dead()
	_build_win()
	_build_jumpscare()
	_build_story()


# ------------------------------------------------------------------ HUD
func _build_hud() -> void:
	hud_root = _full(Control.new())
	add_child(hud_root)

	# top-left: location + objective
	var tl := VBoxContainer.new()
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.anchor_left = 0.0
	tl.anchor_top = 0.0
	tl.anchor_right = 0.0
	tl.anchor_bottom = 0.0
	tl.offset_left = 28
	tl.offset_top = 20
	tl.offset_right = 760
	tl.offset_bottom = 110
	tl.add_theme_constant_override("separation", 8)
	hud_root.add_child(tl)
	loc_lbl = _lbl("INTAKE CELL 3", f_mono, 17, Color("9fd4b8"))
	tl.add_child(loc_lbl)
	var obj_row := HBoxContainer.new()
	obj_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_row.add_theme_constant_override("separation", 10)
	var bar := _color_rect(Color("7a2a1e"))
	bar.custom_minimum_size = Vector2(3, 22)
	obj_row.add_child(bar)
	obj_lbl = _lbl("Find a light source", f_mono, 18, Color("e6dfb8"))
	obj_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	obj_row.add_child(obj_lbl)
	tl.add_child(obj_row)

	# top-right: REC
	var tr := HBoxContainer.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.anchor_left = 1.0
	tr.anchor_top = 0.0
	tr.anchor_right = 1.0
	tr.anchor_bottom = 0.0
	tr.offset_left = -300
	tr.offset_top = 22
	tr.offset_right = -28
	tr.offset_bottom = 50
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 10)
	hud_root.add_child(tr)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(10, 10)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dstyle := StyleBoxFlat.new()
	dstyle.bg_color = Color("d83a2a")
	dstyle.set_corner_radius_all(5)
	dot.add_theme_stylebox_override("panel", dstyle)
	tr.add_child(dot)
	var rec_lbl := _lbl("REC", f_mono, 16, Color("c9c2b4"))
	tr.add_child(rec_lbl)
	var cam_lbl := _lbl("CAM 04", f_mono, 16, Color("7b8f84"))
	tr.add_child(cam_lbl)

	# crosshair
	var cross := Panel.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.anchor_left = 0.5
	cross.anchor_top = 0.5
	cross.anchor_right = 0.5
	cross.anchor_bottom = 0.5
	cross.offset_left = -2
	cross.offset_top = -2
	cross.offset_right = 2
	cross.offset_bottom = 2
	var cstyle := StyleBoxFlat.new()
	cstyle.bg_color = Color(0.86, 0.92, 0.86, 0.6)
	cstyle.set_corner_radius_all(2)
	cstyle.border_color = Color(0, 0, 0, 0.6)
	cstyle.set_border_width_all(1)
	cross.add_theme_stylebox_override("panel", cstyle)
	hud_root.add_child(cross)

	# prompt (interaction)
	prompt_holder = Control.new()
	prompt_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_holder.anchor_left = 0.0
	prompt_holder.anchor_right = 1.0
	prompt_holder.anchor_top = 0.55
	prompt_holder.anchor_bottom = 0.55
	prompt_holder.offset_top = 0
	prompt_holder.offset_bottom = 44
	hud_root.add_child(prompt_holder)
	var ph := HBoxContainer.new()
	_full(ph)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_holder.add_child(ph)
	prompt_panel = PanelContainer.new()
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_theme_stylebox_override("panel", _sf(Color(0.016, 0.031, 0.035, 0.62), Color(0.55, 0.745, 0.647, 0.35), 1, 10, 5))
	prompt_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(prompt_panel)
	var prow := HBoxContainer.new()
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_theme_constant_override("separation", 10)
	prompt_panel.add_child(prow)
	var e_chip := PanelContainer.new()
	e_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e_chip.add_theme_stylebox_override("panel", _sf(Color("c8b46a"), Color.BLACK, 1, 8, 1))
	e_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(e_chip)
	e_chip.add_child(_lbl("E", f_mono_b, 18, Color("15120a"), false))
	prompt_lbl = _lbl("Open", f_mono, 19, Color("f1ead0"))
	prow.add_child(prompt_lbl)
	prompt_panel.visible = false

	# hint
	hint_lbl = _lbl("", f_mono, 18, Color("e9dcc0"))
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.anchor_left = 0.12
	hint_lbl.anchor_right = 0.88
	hint_lbl.anchor_top = 0.0
	hint_lbl.anchor_bottom = 0.0
	hint_lbl.offset_top = 690
	hint_lbl.offset_bottom = 750
	hint_lbl.visible = false
	hud_root.add_child(hint_lbl)

	# stamina
	stamina_box = HBoxContainer.new()
	stamina_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina_box.anchor_left = 1.0
	stamina_box.anchor_top = 1.0
	stamina_box.anchor_right = 1.0
	stamina_box.anchor_bottom = 1.0
	stamina_box.offset_left = -330
	stamina_box.offset_top = -82
	stamina_box.offset_right = -30
	stamina_box.offset_bottom = -54
	stamina_box.alignment = BoxContainer.ALIGNMENT_END
	stamina_box.add_theme_constant_override("separation", 10)
	hud_root.add_child(stamina_box)
	var st_lbl := _lbl("STAMINA", f_mono, 12, Color("9fb8aa"))
	st_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamina_box.add_child(st_lbl)
	var bar_bg := Panel.new()
	bar_bg.custom_minimum_size = Vector2(150, 9)
	bar_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bstyle := StyleBoxFlat.new()
	bstyle.bg_color = Color(0.012, 0.024, 0.031, 0.7)
	bstyle.border_color = Color(0.627, 0.784, 0.706, 0.55)
	bstyle.set_border_width_all(1)
	bar_bg.add_theme_stylebox_override("panel", bstyle)
	stamina_box.add_child(bar_bg)
	stamina_fill = ColorRect.new()
	stamina_fill.color = Color("9fd8b8")
	stamina_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamina_fill.anchor_left = 0.0
	stamina_fill.anchor_top = 0.0
	stamina_fill.anchor_right = 1.0
	stamina_fill.anchor_bottom = 1.0
	stamina_fill.offset_left = 1
	stamina_fill.offset_top = 1
	stamina_fill.offset_right = -1
	stamina_fill.offset_bottom = -1
	bar_bg.add_child(stamina_fill)
	stamina_box.visible = false

	# chips
	var chips_row := HBoxContainer.new()
	chips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_row.anchor_left = 0.0
	chips_row.anchor_top = 1.0
	chips_row.anchor_right = 0.0
	chips_row.anchor_bottom = 1.0
	chips_row.offset_left = 28
	chips_row.offset_top = -86
	chips_row.offset_right = 1100
	chips_row.offset_bottom = -50
	chips_row.add_theme_constant_override("separation", 8)
	hud_root.add_child(chips_row)
	for i in 6:
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cl := _lbl("", f_mono, 14, Color("b9cfc2"))
		chip.add_child(cl)
		chips_row.add_child(chip)
		chips.append(chip)
		chip_lbls.append(cl)

	# bottom controls hint
	var ch := _lbl("WASD move · SHIFT sprint · E interact · F flashlight · ESC pause", f_mono, 13, Color(0.667, 0.765, 0.706, 0.6))
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch.anchor_left = 0.0
	ch.anchor_right = 1.0
	ch.anchor_top = 1.0
	ch.anchor_bottom = 1.0
	ch.offset_top = -36
	ch.offset_bottom = -12
	hud_root.add_child(ch)


func _contacts_grid(cols: int, pairs: Array, font_size: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 8)
	for p in pairs:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 7)
		row.add_child(_lbl(p[0], f_mono_b, font_size, Color("e6d9a8")))
		row.add_child(_lbl(p[1], f_mono, font_size, Color("9fb5a8")))
		g.add_child(row)
	return g


# ------------------------------------------------------------------ title
func _build_title() -> void:
	title_root = _full(Control.new())
	add_child(title_root)
	title_root.add_child(_full(_color_rect(Color(0.008, 0.016, 0.024, 0.55))))
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.anchor_left = 0.0
	inner.anchor_top = 0.0
	inner.anchor_right = 0.56
	inner.anchor_bottom = 1.0
	inner.offset_left = 110
	inner.offset_top = 60
	inner.offset_bottom = -50
	inner.offset_right = 0
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 6)
	title_root.add_child(inner)

	t_kicker = _lbl("ASHGROVE SANITARIUM  ·  EAST WING  ·  03:12 AM", f_mono, 16, Color("7fae98"))
	inner.add_child(t_kicker)

	var glitch := Control.new()
	glitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glitch.custom_minimum_size = Vector2(760, 128)
	inner.add_child(glitch)
	t_red = _lbl("ASHGROVE", f_serif_b, 112, Color("b1332a"), false)
	t_cyan = _lbl("ASHGROVE", f_serif_b, 112, Color("4fd1b0", 0.5), false)
	t_main = _lbl("ASHGROVE", f_serif_b, 112, Color("d8ead9"), true)
	t_main.add_theme_color_override("font_shadow_color", Color(0.59, 0.12, 0.086, 0.65))
	t_main.add_theme_constant_override("shadow_offset_x", 4)
	t_main.add_theme_constant_override("shadow_offset_y", 4)
	for l in [t_red, t_cyan, t_main]:
		l.position = Vector2(0, -10)
		l.size = Vector2(760, 130)
		glitch.add_child(l)
	t_red.position = Vector2(-3, -9)
	t_red.modulate = Color(1, 1, 1, 0.55)
	t_cyan.position = Vector2(3, -11)

	var sub := _lbl("E A S T   W I N G", f_mono, 28, Color("e2c98a"))
	inner.add_child(sub)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(10, 22)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sp)
	var tag := _lbl("The power is out. The doors are locked.\nMatron Hale still does her rounds.", f_mono, 19, Color("b7c9be"))
	inner.add_child(tag)

	var sp_st := Control.new()
	sp_st.custom_minimum_size = Vector2(10, 10)
	sp_st.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sp_st)
	t_story = _lbl("14 November 1987. You signed the lock order and ran.\nTonight the east wing is still waiting.", f_mono, 16, Color("8fa79b"))
	inner.add_child(t_story)

	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(10, 20)
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sp2)
	t_start = _lbl("▶  CLICK OR PRESS ENTER TO BEGIN", f_mono_b, 21, Color("f4e6b0"))
	inner.add_child(t_start)

	var sp_e := Control.new()
	sp_e.custom_minimum_size = Vector2(10, 12)
	sp_e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sp_e)
	t_endings = _lbl("", f_mono, 13, Color("c8b46a"))
	inner.add_child(t_endings)

	var sp3 := Control.new()
	sp3.custom_minimum_size = Vector2(10, 26)
	sp3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sp3)
	inner.add_child(_contacts_grid(4, [
		["W A S D", "move"], ["MOUSE", "look"], ["SHIFT", "sprint"], ["E", "interact / read"],
		["F", "flashlight"], ["ESC", "pause"], ["R", "restart"], ["M", "mute"],
	], 14))

	var sp4 := Control.new()
	sp4.custom_minimum_size = Vector2(10, 24)
	sp4.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(sp4)
	inner.add_child(_lbl("HEADPHONES RECOMMENDED  ·  SHE FREEZES WHILE YOU WATCH HER", f_mono, 13, Color("8a5a4a")))


# ------------------------------------------------------------------ note
func _build_note() -> void:
	note_root = _full(Control.new())
	add_child(note_root)
	note_root.add_child(_full(_color_rect(Color(0.008, 0.016, 0.02, 0.78))))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(center)
	note_root.add_child(center)
	note_paper = PanelContainer.new()
	note_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("cdc29c")
	ps.border_color = Color("8d8362")
	ps.set_border_width_all(1)
	ps.content_margin_left = 60
	ps.content_margin_right = 52
	ps.content_margin_top = 40
	ps.content_margin_bottom = 30
	ps.shadow_color = Color(0, 0, 0, 0.8)
	ps.shadow_size = 24
	note_paper.add_theme_stylebox_override("panel", ps)
	note_paper.rotation = deg_to_rad(-0.8)
	note_paper.custom_minimum_size = Vector2(720, 0)
	center.add_child(note_paper)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 14)
	note_paper.add_child(v)
	note_title = _lbl("", f_serif_b, 26, Color("2a1e14"), false)
	v.add_child(note_title)
	var sep := _color_rect(Color(0.235, 0.176, 0.098, 0.4))
	sep.custom_minimum_size = Vector2(10, 1)
	v.add_child(sep)
	note_text = _lbl("", f_mono, 18, Color("2b2418"), false)
	note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_text.custom_minimum_size = Vector2(600, 0)
	note_text.add_theme_constant_override("line_spacing", 8)
	v.add_child(note_text)
	var foot := _lbl("[E] put the note away", f_mono, 13, Color("5c4a30"), false)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(foot)


# ------------------------------------------------------------------ menu boxes
func _menu_cover(alpha: float, col: Color = Color(0.008, 0.016, 0.02, 0.72)) -> Array:
	var root := _full(Control.new())
	add_child(root)
	root.add_child(_full(_color_rect(Color(col.r, col.g, col.b, alpha))))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(center)
	root.add_child(center)
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", _sf(Color(0.016, 0.031, 0.035, 0.82), Color(0.588, 0.745, 0.667, 0.3), 1, 54, 36))
	center.add_child(box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	return [root, box, v]


func _build_pause() -> void:
	var r := _menu_cover(0.72)
	pause_root = r[0]
	var v: VBoxContainer = r[2]
	var h := _lbl("PAUSED", f_serif_b, 56, Color("e4ead8"))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_color_override("font_shadow_color", Color(0.55, 0.11, 0.078, 0.75))
	h.add_theme_constant_override("shadow_offset_x", 3)
	h.add_theme_constant_override("shadow_offset_y", 3)
	v.add_child(h)
	var sub := _lbl("The East Wing waits.", f_mono, 17, Color("a9bdb0"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(10, 14)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	var grid := _contacts_grid(2, [
		["W A S D", "move"], ["MOUSE", "look"], ["SHIFT", "sprint"], ["E", "interact / read"],
		["F", "flashlight"], ["ESC", "resume"], ["R", "restart run"], ["M", "mute"],
	], 14)
	var gc := CenterContainer.new()
	gc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gc.add_child(grid)
	v.add_child(gc)
	var sp2 := Control.new()
	sp2.custom_minimum_size = Vector2(10, 16)
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp2)
	var foot := _lbl("ESC / CLICK — resume      R — restart", f_mono, 15, Color("f0dfa6"))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)


func _build_dead() -> void:
	dead_root = _full(Control.new())
	add_child(dead_root)
	dead_root.add_child(_full(_color_rect(Color(0.10, 0.02, 0.012, 0.88))))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(center)
	dead_root.add_child(center)
	dead_box = PanelContainer.new()
	dead_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dead_box.add_theme_stylebox_override("panel", _sf(Color(0.02, 0.016, 0.016, 0.86), Color(0.6, 0.35, 0.3, 0.35), 1, 60, 38))
	center.add_child(dead_box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 10)
	dead_box.add_child(v)
	var h := _lbl("SHE FOUND YOU", f_serif_b, 62, Color("f0c9b8"))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_color_override("font_shadow_color", Color(0.43, 0.075, 0.047, 0.95))
	h.add_theme_constant_override("shadow_offset_x", 4)
	h.add_theme_constant_override("shadow_offset_y", 4)
	h.add_theme_constant_override("shadow_outline_size", 6)
	v.add_child(h)
	var sub := _lbl("Matron Hale never left the East Wing.", f_mono, 17, Color("a9bdb0"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(10, 20)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	var foot := _lbl("PRESS  R  TO TRY AGAIN", f_mono_b, 17, Color("f0dfa6"))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)


func _build_win() -> void:
	win_root = _full(Control.new())
	add_child(win_root)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(center)
	win_root.add_child(center)
	win_box = PanelContainer.new()
	win_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win_box.add_theme_stylebox_override("panel", _sf(Color(0.063, 0.102, 0.086, 0.88), Color(0.784, 0.863, 0.667, 0.4), 1, 60, 38))
	center.add_child(win_box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 10)
	win_box.add_child(v)
	win_kicker = _lbl("", f_mono, 15, Color("9cc7a8"))
	win_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(win_kicker)
	win_title = _lbl("", f_serif_b, 58, Color("eef3d8"))
	win_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_title.add_theme_color_override("font_shadow_color", Color(0.196, 0.353, 0.235, 0.85))
	win_title.add_theme_constant_override("shadow_offset_x", 3)
	win_title.add_theme_constant_override("shadow_offset_y", 3)
	v.add_child(win_title)
	win_sub = _lbl("", f_mono, 17, Color("e2c98a"))
	win_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(win_sub)
	win_epi = _lbl("", f_mono, 16, Color("c9d6c8"))
	win_epi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_epi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	win_epi.custom_minimum_size = Vector2(620, 0)
	win_epi.add_theme_constant_override("line_spacing", 6)
	v.add_child(win_epi)
	win_stats = _lbl("", f_mono, 17, Color("a9bdb0"))
	win_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(win_stats)
	win_endings = _lbl("", f_mono, 13, Color("8fae9c"))
	win_endings.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(win_endings)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(10, 20)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	var foot := _lbl("PRESS  R  TO PLAY AGAIN", f_mono_b, 17, Color("f0dfa6"))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)


func _build_jumpscare() -> void:
	js_holder = Control.new()
	js_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	js_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(js_holder)
	js_rect = TextureRect.new()
	js_rect.texture = face_tex
	js_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	js_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	js_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	js_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	js_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	js_rect.modulate = Color(1.05, 1.0, 1.0, 1.0)
	js_holder.add_child(js_rect)
	js_holder.visible = false


func _build_story() -> void:
	# inner monologue subtitle (attached to HUD so it hides with it)
	narr_lbl = _lbl("", f_mono, 19, Color("efe2b8"))
	narr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	narr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	narr_lbl.anchor_left = 0.14
	narr_lbl.anchor_right = 0.86
	narr_lbl.anchor_top = 0.0
	narr_lbl.anchor_bottom = 0.0
	narr_lbl.offset_top = 622
	narr_lbl.offset_bottom = 682
	narr_lbl.visible = false
	hud_root.add_child(narr_lbl)

	# chapter card
	card_root = _full(Control.new())
	add_child(card_root)
	var band := _color_rect(Color(0.004, 0.008, 0.012, 0.66))
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 0.5
	band.anchor_bottom = 0.5
	band.offset_top = -128
	band.offset_bottom = 128
	card_root.add_child(band)
	var card_v := VBoxContainer.new()
	card_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_v.anchor_left = 0.0
	card_v.anchor_right = 1.0
	card_v.anchor_top = 0.5
	card_v.anchor_bottom = 0.5
	card_v.offset_top = -110
	card_v.offset_bottom = 110
	card_v.alignment = BoxContainer.ALIGNMENT_CENTER
	card_v.add_theme_constant_override("separation", 5)
	card_root.add_child(card_v)
	card_num = _lbl("", f_mono, 17, Color("c8b46a"))
	card_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_v.add_child(card_num)
	card_title = _lbl("", f_serif_b, 54, Color("eef3e2"))
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_title.add_theme_color_override("font_shadow_color", Color(0.35, 0.10, 0.07, 0.8))
	card_title.add_theme_constant_override("shadow_offset_x", 3)
	card_title.add_theme_constant_override("shadow_offset_y", 3)
	card_v.add_child(card_title)
	var csep := _color_rect(Color(0.784, 0.706, 0.416, 0.55))
	csep.custom_minimum_size = Vector2(120, 1)
	var csc := CenterContainer.new()
	csc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	csc.add_child(csep)
	card_v.add_child(csc)
	card_l1 = _lbl("", f_mono, 17, Color("c9d6c8"))
	card_l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_v.add_child(card_l1)
	card_l2 = _lbl("", f_mono, 17, Color("c9d6c8"))
	card_l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_v.add_child(card_l2)
	card_root.visible = false

	# power-restored vision
	vis_root = _full(Control.new())
	add_child(vis_root)
	vis_root.add_child(_full(_color_rect(Color(0.004, 0.007, 0.01, 0.88))))
	vis_sil = TextureRect.new()
	vis_sil.texture = sil_tex
	vis_sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vis_sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vis_sil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vis_sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vis_sil.anchor_left = 0.62
	vis_sil.anchor_top = 0.08
	vis_sil.anchor_right = 0.96
	vis_sil.anchor_bottom = 0.92
	vis_sil.modulate = Color(0.8, 0.86, 0.92, 0.5)
	vis_root.add_child(vis_sil)
	var vv := VBoxContainer.new()
	vv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vv.anchor_left = 0.08
	vv.anchor_right = 0.57
	vv.anchor_top = 0.14
	vv.anchor_bottom = 0.86
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	vv.add_theme_constant_override("separation", 10)
	vis_root.add_child(vv)
	var vkick := _lbl("WHAT THE LIGHT REMEMBERS", f_mono_b, 16, Color("c8b46a"))
	vv.add_child(vkick)
	vis_ts = _lbl("14 NOV 1987  ·  03:10", f_mono, 15, Color("8fb3c8"))
	vv.add_child(vis_ts)
	vis_text = _lbl("", f_mono, 20, Color("e8eef2"))
	vis_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vis_text.custom_minimum_size = Vector2(700, 0)
	vis_text.add_theme_constant_override("line_spacing", 8)
	vv.add_child(vis_text)
	vis_dots = _lbl("", f_mono, 14, Color("7f9cb0"))
	vv.add_child(vis_dots)
	var vfoot := _lbl("[E] skip", f_mono, 13, Color("6f8798"))
	vv.add_child(vfoot)
	vis_root.visible = false

	# records-room PA tape
	tape_root = _full(Control.new())
	add_child(tape_root)
	tape_root.add_child(_full(_color_rect(Color(0.006, 0.009, 0.012, 0.84))))
	var tp := PanelContainer.new()
	tp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tp.add_theme_stylebox_override("panel", _sf(Color(0.03, 0.04, 0.045, 0.92), Color(0.55, 0.62, 0.6, 0.4), 1, 44, 30))
	tp.anchor_left = 0.16
	tp.anchor_right = 0.84
	tp.anchor_top = 0.2
	tp.anchor_bottom = 0.2
	tp.offset_bottom = 272
	tape_root.add_child(tp)
	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_theme_constant_override("separation", 10)
	tp.add_child(tv)
	tape_ts = _lbl("", f_mono, 15, Color("8fb3c8"))
	tv.add_child(tape_ts)
	tape_who = _lbl("", f_mono_b, 16, Color("c8b46a"))
	tv.add_child(tape_who)
	var tsep := _color_rect(Color(0.55, 0.62, 0.6, 0.3))
	tsep.custom_minimum_size = Vector2(10, 1)
	tv.add_child(tsep)
	tape_text = _lbl("", f_mono, 22, Color("eef1ea"))
	tape_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tape_text.custom_minimum_size = Vector2(880, 92)
	tape_text.add_theme_constant_override("line_spacing", 8)
	tv.add_child(tape_text)
	tape_dots = _lbl("", f_mono, 14, Color("8fa7b5"))
	tv.add_child(tape_dots)
	var tfoot := _lbl("[E] next / close", f_mono, 13, Color("7f97a8"))
	tv.add_child(tfoot)
	tape_root.visible = false

	# final choice at the east door
	choice_root = _full(Control.new())
	add_child(choice_root)
	choice_root.add_child(_full(_color_rect(Color(0.004, 0.007, 0.01, 0.86))))
	var csil := TextureRect.new()
	csil.texture = sil_tex
	csil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	csil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	csil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	csil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	csil.anchor_left = 0.0
	csil.anchor_top = 0.0
	csil.anchor_right = 0.38
	csil.anchor_bottom = 1.0
	csil.modulate = Color(0.55, 0.62, 0.72, 0.22)
	choice_root.add_child(csil)
	var cv := VBoxContainer.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.anchor_left = 0.06
	cv.anchor_right = 0.94
	cv.anchor_top = 0.12
	cv.anchor_bottom = 0.9
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 12)
	choice_root.add_child(cv)
	var ck := _lbl("THE EAST DOOR  ·  FINAL CHOICE", f_mono_b, 16, Color("c8b46a"))
	ck.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(ck)
	var cpr := _lbl(Story.CHOICE_PROMPT, f_mono, 17, Color("c9d6c8"))
	cpr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cpr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(cpr)
	for i in 3:
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.add_theme_stylebox_override("panel", _sf(Color(0.03, 0.045, 0.05, 0.9), Color(0.6, 0.7, 0.64, 0.3), 1, 22, 14))
		p.gui_input.connect(_on_choice_panel_input.bind(i))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 16)
		p.add_child(row)
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.add_theme_stylebox_override("panel", _sf(Color("c8b46a"), Color.BLACK, 1, 11, 2))
		chip.add_child(_lbl(str(i + 1), f_mono_b, 20, Color("15120a"), false))
		row.add_child(chip)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var tl := _lbl("", f_mono_b, 19, Color("eef3e2"))
		col.add_child(tl)
		var dl := _lbl("", f_mono, 14, Color("9fb5a8"))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(dl)
		cv.add_child(p)
		choice_panels.append(p)
		choice_title_lbls.append(tl)
		choice_desc_lbls.append(dl)
	choice_msg_lbl = _lbl("", f_mono, 16, Color("e07a5a"))
	choice_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(choice_msg_lbl)
	var cfoot := _lbl("1 / 2 / 3 or click — choose      ESC — step back", f_mono, 13, Color("8aa094"))
	cfoot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(cfoot)
	choice_root.visible = false


func _on_choice_panel_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if choice_click_cb.is_valid():
				choice_click_cb.call(idx)


# ------------------------------------------------------------------ per-frame sync
func _set_text(lbl: Label, key: String, text: String) -> void:
	if cache.get(key, null) != text:
		cache[key] = text
		lbl.text = text


static func _chip_style(on: bool, off: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_border_width_all(1)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	if on:
		s.bg_color = Color(0.016, 0.031, 0.035, 0.62)
		s.border_color = Color(0.886, 0.769, 0.431, 0.65)
	elif off:
		s.border_color = Color(0.471, 0.549, 0.51, 0.22)
		s.bg_color = Color(0.016, 0.031, 0.035, 0.45)
	else:
		s.border_color = Color(0.549, 0.706, 0.627, 0.35)
		s.bg_color = Color(0.016, 0.031, 0.035, 0.55)
	return s


func refresh(g: Game, t: float) -> void:
	var st: String = g.state
	var in_game: bool = st != "title"
	hud_root.visible = in_game and st != "dead" and st != "won" and st != "vision" and st != "choice" and st != "tape"
	title_root.visible = st == "title"
	note_root.visible = st == "reading"
	pause_root.visible = st == "paused"
	var dead_cover: bool = st == "dead" and g.death_t > Game.CATCH_TIME
	dead_root.visible = dead_cover
	win_root.visible = st == "won"
	var scaring: bool = st == "dead" and g.death_t <= Game.CATCH_TIME
	js_holder.visible = scaring

	# title animations
	if st == "title":
		var flick: float = 1.0
		var tm: float = fmod(t, 5.5)
		if tm > 2.3 and tm < 2.42:
			flick = 0.72
		elif tm > 4.2 and tm < 4.3:
			flick = 0.86
		t_main.modulate = Color(1, 1, 1, flick)
		var ga: float = fmod(t, 3.7)
		if ga < 0.3:
			t_red.position = Vector2(-8, -8)
			t_cyan.position = Vector2(4, 2)
		elif ga < 0.55:
			t_red.position = Vector2(5, -9)
			t_cyan.position = Vector2(-5, -11)
		else:
			t_red.position = Vector2(-3, -9)
			t_cyan.position = Vector2(3, -11)
		t_start.modulate = Color(1, 1, 1, 0.68 + 0.32 * cos(t * TAU / 1.5))
		_set_text(t_endings, "tend", Story.endings_line(g.endings_seen))

	if scaring:
		var k: float = g.death_t
		var sx: float = sin(k * 90.0) * 18.0
		var sy: float = cos(k * 77.0) * 14.0
		var sc: float = 1.05 + k * 0.75 + sin(k * 55.0) * 0.05
		js_holder.size = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1600, 900)
		js_holder.pivot_offset = js_holder.size * 0.5
		js_holder.position = Vector2(sx, sy)
		js_holder.scale = Vector2(sc, sc)

	if dead_cover:
		var dj: float = 1.0 if int(t * 6.0) % 2 == 0 else 0.0
		dead_box.position = Vector2(dj, -dj)

	if not in_game:
		return

	# HUD text
	var room: Dictionary = GData.room_at(g.player.x, g.player.z)
	_set_text(loc_lbl, "loc", (room.name if not room.is_empty() else "East Wing").to_upper())
	_set_text(obj_lbl, "obj", g.objective())
	var show_prompt: bool = st == "playing" and g.prompt != ""
	if prompt_panel.visible != show_prompt:
		prompt_panel.visible = show_prompt
	if show_prompt:
		_set_text(prompt_lbl, "prompt", g.prompt)
	var hint_show: bool = st == "playing" and g.hint_t > 0.0 and g.hint_text != ""
	if hint_show:
		hint_raw = g.hint_text
	if hint_lbl.visible != hint_show:
		hint_lbl.visible = hint_show
	if hint_show:
		_set_text(hint_lbl, "hint", hint_raw)

	var inv: Dictionary = g.inv
	var light_txt: String = "FLASHLIGHT —" if not inv.flashlight else ("FLASHLIGHT %s [F]" % ("ON" if inv.flashlight_on else "OFF"))
	var key_txt: String = "WARD KEY ✓" if inv.wardkey else "WARD KEY —"
	var fuse_txt: String = "FUSES %d/2" % inv.fuses
	var note_txt: String = "NOTES %d/%d" % [inv.notes, inv.notes_total]
	var locket_on: bool = bool(inv.get("locket", false))
	var file_on: bool = bool(inv.get("file", false))
	var locket_txt: String = "LOCKET ✓" if locket_on else "LOCKET —"
	var file_txt: String = "FILE ✓" if file_on else "FILE —"
	var key: String = light_txt + "|" + key_txt + "|" + fuse_txt + "|" + note_txt + "|" + locket_txt + "|" + file_txt
	if cache.get("chips", "") != key:
		cache["chips"] = key
		_set_text(chip_lbls[0], "c0", light_txt)
		_set_text(chip_lbls[1], "c1", key_txt)
		_set_text(chip_lbls[2], "c2", fuse_txt)
		_set_text(chip_lbls[3], "c3", note_txt)
		_set_text(chip_lbls[4], "c4", locket_txt)
		_set_text(chip_lbls[5], "c5", file_txt)
		chips[0].add_theme_stylebox_override("panel", _chip_style(inv.flashlight and inv.flashlight_on, not inv.flashlight))
		chip_lbls[0].add_theme_color_override("font_color", Color("f2e3a4") if inv.flashlight and inv.flashlight_on else (Color("7d8c85") if not inv.flashlight else Color("b9cfc2")))
		chips[1].add_theme_stylebox_override("panel", _chip_style(inv.wardkey, not inv.wardkey))
		chip_lbls[1].add_theme_color_override("font_color", Color("f2e3a4") if inv.wardkey else Color("7d8c85"))
		chips[2].add_theme_stylebox_override("panel", _chip_style(inv.fuses >= 2, false))
		chips[2].add_theme_color_override("font_color", Color("f2e3a4") if inv.fuses >= 2 else Color("b9cfc2"))
		chips[3].add_theme_stylebox_override("panel", _chip_style(false, false))
		chip_lbls[3].add_theme_color_override("font_color", Color("b9cfc2"))
		chips[4].add_theme_stylebox_override("panel", _chip_style(locket_on, not locket_on))
		chip_lbls[4].add_theme_color_override("font_color", Color("f2e3a4") if locket_on else Color("7d8c85"))
		chips[5].add_theme_stylebox_override("panel", _chip_style(file_on, not file_on))
		chip_lbls[5].add_theme_color_override("font_color", Color("f2e3a4") if file_on else Color("7d8c85"))

	# stamina
	var st_show: bool = inv.flashlight and g.player.stamina < 99.5
	if stamina_box.visible != st_show:
		stamina_box.visible = st_show
	var frac: float = clampf(g.player.stamina / 100.0, 0.0, 1.0)
	stamina_fill.anchor_right = frac
	stamina_fill.color = Color("d8553a") if g.player.stamina < 30.0 else Color("9fd8b8")

	# note
	if st == "reading" and g.note != null:
		_set_text(note_title, "nt", g.note.title)
		_set_text(note_text, "nx", g.note.text)

	# inner monologue
	var narr_show: bool = st == "playing" and g.narr_t > 0.0 and g.narr_text != ""
	if narr_lbl.visible != narr_show:
		narr_lbl.visible = narr_show
	if narr_show:
		_set_text(narr_lbl, "narr", g.narr_text)
		narr_lbl.modulate = Color(1, 1, 1, clampf(g.narr_t / 0.45, 0.0, 1.0))

	# chapter card
	var card_show: bool = st == "playing" and g.card_t > 0.0
	if card_root.visible != card_show:
		card_root.visible = card_show
	if card_show:
		var ca: float = clampf((g.card_dur - g.card_t) / 0.4, 0.0, 1.0) * clampf(g.card_t / 0.7, 0.0, 1.0)
		card_root.modulate = Color(1, 1, 1, ca)
		if cache.get("card_i", -1) != g.chapter:
			cache["card_i"] = g.chapter
			var ci: int = clampi(g.chapter, 0, Story.CHAPTERS.size() - 1)
			var ch: Dictionary = Story.CHAPTERS[ci]
			card_num.text = "CHAPTER  " + str(ch.num)
			card_title.text = str(ch.title)
			var ln: Array = ch.lines
			card_l1.text = str(ln[0]) if ln.size() > 0 else ""
			card_l2.text = str(ln[1]) if ln.size() > 1 else ""

	# power vision
	var vis_show: bool = st == "vision"
	if vis_root.visible != vis_show:
		vis_root.visible = vis_show
	if vis_show:
		var vi: int = clampi(g.vision_idx, 0, Story.POWER_VISION.size() - 1)
		var vl: Dictionary = Story.POWER_VISION[vi]
		_set_text(vis_ts, "vts", "14 NOV 1987  ·  " + str(vl.ts))
		_set_text(vis_text, "vtx", str(vl.text))
		_set_text(vis_dots, "vdot", "%d / %d" % [vi + 1, Story.POWER_VISION.size()])
		vis_sil.modulate = Color(0.8, 0.86, 0.92, 0.42 + 0.16 * sin(t * 7.0))

	# PA tape
	var tape_show: bool = st == "tape"
	if tape_root.visible != tape_show:
		tape_root.visible = tape_show
	if tape_show:
		var ti: int = clampi(g.tape_idx, 0, Story.TAPE_LINES.size() - 1)
		var tl: Dictionary = Story.TAPE_LINES[ti]
		_set_text(tape_ts, "tts", "REC  ·  " + str(tl.ts) + "  ·  14 NOV 1987")
		_set_text(tape_who, "twho", str(tl.who))
		_set_text(tape_text, "ttx", str(tl.text))
		_set_text(tape_dots, "tdot", "LINE %d / %d" % [ti + 1, Story.TAPE_LINES.size()])

	# final choice
	var choice_show: bool = st == "choice"
	if choice_root.visible != choice_show:
		choice_root.visible = choice_show
	if choice_show:
		var opts: Array = Story.choice_options(g.inv)
		var ck2: String = ""
		for o in opts:
			ck2 += str(o.id) + ("1" if bool(o.available) else "0")
		if choice_cache != ck2:
			choice_cache = ck2
			for i in choice_panels.size():
				var o2: Dictionary = opts[i]
				var avail: bool = bool(o2.available)
				var bg := Color(0.03, 0.045, 0.05, 0.9) if avail else Color(0.02, 0.028, 0.032, 0.82)
				var bd := Color(0.784, 0.706, 0.416, 0.6) if avail else Color(0.4, 0.46, 0.44, 0.25)
				choice_panels[i].add_theme_stylebox_override("panel", _sf(bg, bd, 1, 22, 14))
				choice_title_lbls[i].text = str(o2.title)
				choice_title_lbls[i].add_theme_color_override("font_color", Color("f2e3a4") if avail else Color("7d8c85"))
				choice_desc_lbls[i].text = str(o2.desc) if avail else str(o2.need)
				choice_desc_lbls[i].add_theme_color_override("font_color", Color("9fb5a8") if avail else Color("a8674f"))
		_set_text(choice_msg_lbl, "cmsg", g.choice_msg)

	if st == "won":
		var ed: Dictionary = Story.ending_for(g.ending_id)
		var eid: String = str(g.ending_id)
		if win_style_key != eid:
			win_style_key = eid
			var grade: String = str(ed.get("grade", "green"))
			var bg2 := Color(0.063, 0.102, 0.086, 0.88)
			var bd2 := Color(0.784, 0.863, 0.667, 0.4)
			var tcol := Color("eef3d8")
			var shc := Color(0.196, 0.353, 0.235, 0.85)
			var kcol := Color("9cc7a8")
			if grade == "gold":
				bg2 = Color(0.10, 0.082, 0.04, 0.9)
				bd2 = Color(0.886, 0.769, 0.431, 0.6)
				tcol = Color("ffe9a8")
				shc = Color(0.55, 0.40, 0.12, 0.9)
				kcol = Color("e2c98a")
			elif grade == "ember":
				bg2 = Color(0.092, 0.032, 0.02, 0.92)
				bd2 = Color(0.72, 0.34, 0.2, 0.6)
				tcol = Color("ffc39a")
				shc = Color(0.55, 0.14, 0.05, 0.95)
				kcol = Color("d98b5f")
			win_box.add_theme_stylebox_override("panel", _sf(bg2, bd2, 1, 60, 38))
			win_title.add_theme_color_override("font_color", tcol)
			win_title.add_theme_color_override("font_shadow_color", shc)
			win_kicker.add_theme_color_override("font_color", kcol)
			win_sub.add_theme_color_override("font_color", kcol)
		_set_text(win_kicker, "wk", str(ed.kicker))
		_set_text(win_title, "wt", str(ed.title))
		_set_text(win_sub, "wsub", str(ed.sub))
		_set_text(win_epi, "wepi", str(ed.epilogue))
		var mm: int = int(floor(g.time / 60.0))
		var ss: int = int(floor(g.time)) % 60
		var stats: String = "Ending: %s   ·   Time %d:%02d   ·   Notes read %d/%d   ·   Caught %d time%s" % [str(ed.name), mm, ss, inv.notes, inv.notes_total, g.kills, "" if g.kills == 1 else "s"]
		_set_text(win_stats, "ws", stats)
		_set_text(win_endings, "we", Story.endings_line(g.endings_seen))
