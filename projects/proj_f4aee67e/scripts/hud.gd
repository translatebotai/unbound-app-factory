class_name AureusHUD
extends CanvasLayer

## Sleek Obsidian-and-Gold Portrait Mobile HUD (720x1280)
## Includes top Score/Coins/Best/Speed bar, Power-Up active gauges,
## responsive bottom touch control dock (Left, Right, Jump, Surge),
## live story subtitle toast from audio/voice_manifest.json,
## Title overlay, and Game Over popup with instant "PLAY AGAIN".

signal start_pressed()
signal restart_pressed()
signal left_pressed()
signal right_pressed()
signal jump_pressed()
signal surge_pressed()
signal mute_toggled(muted: bool)

var _score_lbl: Label
var _coin_lbl: Label
var _best_lbl: Label
var _speed_lbl: Label
var _mute_btn: Button

var _power_box: HBoxContainer
var _shield_bar: ProgressBar
var _magnet_bar: ProgressBar

var _subtitle_panel: PanelContainer
var _subtitle_speaker: Label
var _subtitle_text: Label
var _subtitle_timer: float = 0.0
var _voice_cues: Dictionary = {}

var _touch_dock: Control
var _surge_btn: Button
var _surge_bar: ProgressBar

var _title_overlay: Control
var _title_best_lbl: Label

var _gameover_overlay: Control
var _go_score_lbl: Label
var _go_coins_lbl: Label
var _go_dist_lbl: Label
var _go_best_lbl: Label
var _go_new_record: Label

var _flash_rect: ColorRect
var _is_muted: bool = false


func _ready() -> void:
	_load_voice_manifest()
	_build_flash_overlay()
	_build_top_hud()
	_build_subtitle_toast()
	_build_bottom_touch_dock()
	_build_title_overlay()
	_build_gameover_overlay()


func _load_voice_manifest() -> void:
	var path := "res://audio/voice_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var txt := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary and parsed.has("cues"):
		for cue in parsed["cues"]:
			if cue is Dictionary and cue.has("id"):
				_voice_cues[cue["id"]] = cue


func _make_stylebox(bg: Color, border: Color, radius: int = 16, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 8
	return sb


func _build_flash_overlay() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.35, 0.15, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)


func _build_top_hud() -> void:
	var top_margin := MarginContainer.new()
	top_margin.name = "TopMargin"
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 18)
	top_margin.add_theme_constant_override("margin_right", 18)
	top_margin.add_theme_constant_override("margin_top", 26)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_margin)

	var vstack := VBoxContainer.new()
	vstack.add_theme_constant_override("separation", 10)
	vstack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(vstack)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vstack.add_child(row)

	var score_res := _make_stat_card("SCORE", "0", Color(0.05, 0.94, 1.0))
	row.add_child(score_res["panel"])
	_score_lbl = score_res["value"]

	var coin_res := _make_stat_card("GOLD", "0", Color(1.0, 0.82, 0.24))
	row.add_child(coin_res["panel"])
	_coin_lbl = coin_res["value"]

	var best_res := _make_stat_card("BEST", "0", Color(1.0, 0.56, 0.24))
	row.add_child(best_res["panel"])
	_best_lbl = best_res["value"]

	_mute_btn = Button.new()
	_mute_btn.text = "SFX"
	_mute_btn.custom_minimum_size = Vector2(72, 68)
	_mute_btn.add_theme_font_size_override("font_size", 18)
	_mute_btn.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45))
	_mute_btn.add_theme_stylebox_override("normal", _make_stylebox(Color(0.11, 0.09, 0.18, 0.92), Color(0.95, 0.75, 0.22), 14, 2))
	_mute_btn.pressed.connect(func():
		_is_muted = not _is_muted
		_mute_btn.text = "OFF" if _is_muted else "SFX"
		emit_signal("mute_toggled", _is_muted)
	)
	row.add_child(_mute_btn)

	# Power-up gauges & speed bar row
	_power_box = HBoxContainer.new()
	_power_box.add_theme_constant_override("separation", 14)
	_power_box.visible = false
	_power_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vstack.add_child(_power_box)

	_shield_bar = _make_power_gauge("AEGIS SHIELD", Color(0.1, 0.8, 1.0))
	_power_box.add_child(_shield_bar.get_parent())

	_magnet_bar = _make_power_gauge("AUREUS MAGNET", Color(1.0, 0.8, 0.2))
	_power_box.add_child(_magnet_bar.get_parent())


func _make_stat_card(title: String, init_val: String, accent: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.1, 0.08, 0.16, 0.9), accent, 14, 2))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)

	var tlbl := Label.new()
	tlbl.text = title
	tlbl.add_theme_font_size_override("font_size", 11)
	tlbl.add_theme_color_override("font_color", accent)
	vb.add_child(tlbl)

	var vlbl := Label.new()
	vlbl.text = init_val
	vlbl.add_theme_font_size_override("font_size", 18)
	vlbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(vlbl)

	return {"panel": panel, "value": vlbl}


func _make_power_gauge(label_text: String, col: Color) -> ProgressBar:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", _make_stylebox(Color(0.08, 0.07, 0.13, 0.9), col, 12, 1))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	pc.add_child(vb)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", col)
	vb.add_child(lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 7.5
	bar.value = 7.5
	bar.show_percentage = false
	var p_style := StyleBoxFlat.new()
	p_style.bg_color = col
	p_style.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", p_style)
	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.04, 0.03, 0.07, 0.9)
	bg_style.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg_style)
	vb.add_child(bar)
	return bar


func _build_subtitle_toast() -> void:
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_TOP_WIDE)
	mc.offset_top = 135
	mc.add_theme_constant_override("margin_left", 36)
	mc.add_theme_constant_override("margin_right", 36)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mc)

	_subtitle_panel = PanelContainer.new()
	_subtitle_panel.modulate.a = 0.0
	_subtitle_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.06, 0.05, 0.10, 0.94), Color(0.0, 0.94, 1.0), 16, 2))
	mc.add_child(_subtitle_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	_subtitle_panel.add_child(vb)

	_subtitle_speaker = Label.new()
	_subtitle_speaker.text = "ORACLE CORE"
	_subtitle_speaker.add_theme_font_size_override("font_size", 10)
	_subtitle_speaker.add_theme_color_override("font_color", Color(0.0, 0.94, 1.0))
	vb.add_child(_subtitle_speaker)

	_subtitle_text = Label.new()
	_subtitle_text.text = ""
	_subtitle_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_text.add_theme_font_size_override("font_size", 13)
	_subtitle_text.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(_subtitle_text)


func show_subtitle(cue_id: String) -> void:
	if not _voice_cues.has(cue_id):
		return
	var cue: Dictionary = _voice_cues[cue_id]
	_subtitle_speaker.text = String(cue.get("speaker", "Oracle Core")).to_upper()
	_subtitle_text.text = String(cue.get("text", ""))
	_subtitle_timer = float(cue.get("duration", 3.0))
	var col_hex := String(cue.get("color", "#00f0ff"))
	var col := Color(col_hex)
	_subtitle_panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.06, 0.05, 0.10, 0.94), col, 16, 2))
	_subtitle_speaker.add_theme_color_override("font_color", col)
	_subtitle_panel.modulate.a = 1.0


func _process(delta: float) -> void:
	if _subtitle_timer > 0.0:
		_subtitle_timer -= delta
		if _subtitle_timer <= 0.0:
			var tw := create_tween()
			tw.tween_property(_subtitle_panel, "modulate:a", 0.0, 0.6)

	if _flash_rect and _flash_rect.color.a > 0.0:
		_flash_rect.color.a = maxf(0.0, _flash_rect.color.a - delta * 2.0)


func flash_screen(col: Color) -> void:
	if _flash_rect:
		_flash_rect.color = col
		_flash_rect.color.a = col.a


func _build_bottom_touch_dock() -> void:
	_touch_dock = Control.new()
	_touch_dock.name = "TouchDock"
	_touch_dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_touch_dock.offset_top = -240
	_touch_dock.visible = false
	add_child(_touch_dock)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("margin_left", 24)
	hbox.add_theme_constant_override("margin_right", 24)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	_touch_dock.add_child(hbox)

	var left_btn := _make_hud_button("◀ LEFT", Color(0.12, 0.10, 0.20), Color(0.0, 0.94, 1.0))
	left_btn.pressed.connect(func(): emit_signal("left_pressed"))
	hbox.add_child(left_btn)

	var jump_btn := _make_hud_button("▲ JUMP", Color(0.12, 0.10, 0.20), Color(1.0, 0.78, 0.24))
	jump_btn.custom_minimum_size = Vector2(140, 96)
	jump_btn.pressed.connect(func(): emit_signal("jump_pressed"))
	hbox.add_child(jump_btn)

	var right_btn := _make_hud_button("RIGHT ▶", Color(0.12, 0.10, 0.20), Color(0.0, 0.94, 1.0))
	right_btn.pressed.connect(func(): emit_signal("right_pressed"))
	hbox.add_child(right_btn)

	_surge_btn = _make_hud_button("⚡ SURGE", Color(0.18, 0.12, 0.08), Color(1.0, 0.55, 0.15))
	_surge_btn.pressed.connect(func(): emit_signal("surge_pressed"))
	hbox.add_child(_surge_btn)


func _make_hud_button(txt: String, bg: Color, border: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(105, 96)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_stylebox_override("normal", _make_stylebox(bg, border, 18, 2))
	btn.add_theme_stylebox_override("pressed", _make_stylebox(border, bg, 18, 3))
	return btn


func _build_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.04, 0.11, 0.75)
	_title_overlay.add_child(bg)

	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.add_theme_constant_override("margin_left", 36)
	mc.add_theme_constant_override("margin_right", 36)
	mc.add_theme_constant_override("margin_top", 120)
	mc.add_theme_constant_override("margin_bottom", 120)
	_title_overlay.add_child(mc)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 24)
	mc.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.text = "AUREUS\nRUNNER 3D"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 48)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.24))
	vb.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Outrun the Sentinel Grid across the cyber-temple sanctum."
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 15)
	sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	vb.add_child(sub_lbl)

	_title_best_lbl = Label.new()
	_title_best_lbl.text = "HIGH SCORE: 0"
	_title_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_best_lbl.add_theme_font_size_override("font_size", 20)
	_title_best_lbl.add_theme_color_override("font_color", Color(0.0, 0.94, 1.0))
	vb.add_child(_title_best_lbl)

	var spc := Control.new()
	spc.custom_minimum_size = Vector2(0, 40)
	vb.add_child(spc)

	var start_btn := Button.new()
	start_btn.text = "▶ START RUN"
	start_btn.custom_minimum_size = Vector2(260, 72)
	start_btn.add_theme_font_size_override("font_size", 22)
	start_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	start_btn.add_theme_stylebox_override("normal", _make_stylebox(Color(0.15, 0.11, 0.24, 0.95), Color(1.0, 0.78, 0.24), 20, 3))
	start_btn.pressed.connect(func(): emit_signal("start_pressed"))
	vb.add_child(start_btn)


func _build_gameover_overlay() -> void:
	_gameover_overlay = Control.new()
	_gameover_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.visible = false
	add_child(_gameover_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.08, 0.04, 0.08, 0.85)
	_gameover_overlay.add_child(bg)

	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.add_theme_constant_override("margin_left", 42)
	mc.add_theme_constant_override("margin_right", 42)
	mc.add_theme_constant_override("margin_top", 100)
	mc.add_theme_constant_override("margin_bottom", 100)
	_gameover_overlay.add_child(mc)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	mc.add_child(vb)

	var go_lbl := Label.new()
	go_lbl.text = "SANCTUM LINK SEVERED"
	go_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_lbl.add_theme_font_size_override("font_size", 26)
	go_lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	vb.add_child(go_lbl)

	_go_new_record = Label.new()
	_go_new_record.text = "★ NEW HIGH SCORE! ★"
	_go_new_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_new_record.add_theme_font_size_override("font_size", 18)
	_go_new_record.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_go_new_record.visible = false
	vb.add_child(_go_new_record)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_stylebox(Color(0.10, 0.08, 0.16, 0.95), Color(1.0, 0.75, 0.2), 16, 2))
	vb.add_child(panel)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 10)
	panel.add_child(dvb)

	_go_score_lbl = Label.new()
	_go_score_lbl.text = "Score: 0"
	_go_score_lbl.add_theme_font_size_override("font_size", 18)
	dvb.add_child(_go_score_lbl)

	_go_coins_lbl = Label.new()
	_go_coins_lbl.text = "Gold Collected: 0"
	_go_coins_lbl.add_theme_font_size_override("font_size", 16)
	dvb.add_child(_go_coins_lbl)

	_go_dist_lbl = Label.new()
	_go_dist_lbl.text = "Distance: 0m"
	_go_dist_lbl.add_theme_font_size_override("font_size", 16)
	dvb.add_child(_go_dist_lbl)

	_go_best_lbl = Label.new()
	_go_best_lbl.text = "High Score: 0"
	_go_best_lbl.add_theme_font_size_override("font_size", 16)
	dvb.add_child(_go_best_lbl)

	var spc := Control.new()
	spc.custom_minimum_size = Vector2(0, 20)
	vb.add_child(spc)

	var restart_btn := Button.new()
	restart_btn.text = "↺ PLAY AGAIN"
	restart_btn.custom_minimum_size = Vector2(260, 72)
	restart_btn.add_theme_font_size_override("font_size", 22)
	restart_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	restart_btn.add_theme_stylebox_override("normal", _make_stylebox(Color(0.15, 0.11, 0.24, 0.95), Color(0.0, 0.94, 1.0), 20, 3))
	restart_btn.pressed.connect(func(): emit_signal("restart_pressed"))
	vb.add_child(restart_btn)


func set_mode_title(best: int) -> void:
	if _title_best_lbl:
		_title_best_lbl.text = "HIGH SCORE: %d" % best
	if _title_overlay:
		_title_overlay.visible = true
	if _touch_dock:
		_touch_dock.visible = false
	if _power_box:
		_power_box.visible = false
	if _gameover_overlay:
		_gameover_overlay.visible = false


func show_playing_hud() -> void:
	if _title_overlay:
		_title_overlay.visible = false
	if _gameover_overlay:
		_gameover_overlay.visible = false
	if _touch_dock:
		_touch_dock.visible = true
	if _power_box:
		_power_box.visible = true


func show_gameover_popup(score: int, coins: int, dist: int, best: int, is_new: bool) -> void:
	if _touch_dock:
		_touch_dock.visible = false
	if _power_box:
		_power_box.visible = false
	if _go_score_lbl:
		_go_score_lbl.text = "Score: %d" % score
	if _go_coins_lbl:
		_go_coins_lbl.text = "Gold Collected: %d" % coins
	if _go_dist_lbl:
		_go_dist_lbl.text = "Distance: %dm" % dist
	if _go_best_lbl:
		_go_best_lbl.text = "High Score: %d" % best
	if _go_new_record:
		_go_new_record.visible = is_new
	if _gameover_overlay:
		_gameover_overlay.visible = true


func update_stats(score: int, coins: int, best: int, speed: float, shield_t: float = 0.0, magnet_t: float = 0.0, surge_c: float = 0.0) -> void:
	if _score_lbl:
		_score_lbl.text = str(score)
	if _coin_lbl:
		_coin_lbl.text = str(coins)
	if _best_lbl:
		_best_lbl.text = str(best)
	if _shield_bar:
		_shield_bar.value = shield_t
		_shield_bar.get_parent().visible = shield_t > 0.0
	if _magnet_bar:
		_magnet_bar.value = magnet_t
		_magnet_bar.get_parent().visible = magnet_t > 0.0
	if _surge_btn:
		if surge_c >= 1.0:
			_surge_btn.text = "⚡ SURGE READY"
			_surge_btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2))
		else:
			_surge_btn.text = "⚡ %d%%" % int(surge_c * 100.0)
			_surge_btn.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))