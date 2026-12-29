extends Node3D

const STAGE_SCRIPT := preload("res://scripts/tapri_stage.gd")
const DIRECTOR_SCRIPT := preload("res://scripts/shot_director.gd")

var _stage: Node3D
var _director: Node
var _speaker_lbl: Label
var _line_lbl: Label
var _timer_lbl: Label

func _ready() -> void:
	_stage = STAGE_SCRIPT.new()
	add_child(_stage)

	_director = DIRECTOR_SCRIPT.new()
	add_child(_director)
	_director.setup(_stage)
	_director.shot_updated.connect(_on_shot_updated)

	_build_subtitle_hud()

func _build_subtitle_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_timer_lbl = Label.new()
	_timer_lbl.position = Vector2(20, 16)
	_timer_lbl.add_theme_font_size_override("font_size", 18)
	layer.add_child(_timer_lbl)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.1
	panel.anchor_right = 0.9
	panel.anchor_top = 0.80
	panel.anchor_bottom = 0.95
	layer.add_child(panel)

	var vb := VBoxContainer.new()
	panel.add_child(vb)

	_speaker_lbl = Label.new()
	_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	vb.add_child(_speaker_lbl)

	_line_lbl = Label.new()
	_line_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_lbl.add_theme_font_size_override("font_size", 22)
	vb.add_child(_line_lbl)

func _on_shot_updated(speaker: String, line: String, time_left: float) -> void:
	_speaker_lbl.text = speaker
	_line_lbl.text = line
	_timer_lbl.text = "Shot: %.1fs" % time_left
