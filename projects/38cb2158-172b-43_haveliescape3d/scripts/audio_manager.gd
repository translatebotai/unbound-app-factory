extends Node

const DIALOGUES := {
	"intro": "Is purani haveli mein bahut andhera hai... bahar nikalne ke liye pehle fuse aur main gate ki chabi dhundhni hogi.",
	"fuse_pickup": "Fuse mil gaya! Ab main hall ke power box aur golden key ko dhundhte hain.",
	"hide_almirah": "Koi aa raha hai... jaldi is almari ke andar chhup jate hain!",
	"key_pickup": "Sone ki chabi mil gayi! Ab seedha main gate ki taraf bhagte hain.",
	"door_locked": "Main gate band hai... pehle power switch mein fuse lagao aur chabi lao.",
	"escaped": "Bach gaye! Tumne is darawni haveli se safely escape kar liya hai."
}

var player_audio: AudioStreamPlayer

func _ready() -> void:
	player_audio = AudioStreamPlayer.new()
	player_audio.bus = "Master"
	player_audio.volume_db = 0.0
	add_child(player_audio)

func _load_voice_stream(event_name: String) -> AudioStream:
	var candidates := [
		"res://audio/%s.wav" % event_name,
		"res://audio/%s.mp3" % event_name
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			var res := load(path)
			if res is AudioStream:
				return res
		if FileAccess.file_exists(path):
			var res := load(path)
			if res is AudioStream:
				return res
	return null

func play_event(event_name: String) -> void:
	var dialogue := str(DIALOGUES.get(event_name, ""))
	var hud := get_parent().get_node_or_null("HUD")
	if hud and hud.has_method("show_subtitle"):
		hud.show_subtitle(dialogue)
	var stream := _load_voice_stream(event_name)
	if stream != null:
		if player_audio.playing:
			player_audio.stop()
		player_audio.stream = stream
		player_audio.play()
