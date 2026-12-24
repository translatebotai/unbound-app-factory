extends Area3D

var opened := false
var busy := false

func interact(_player: Node3D) -> void:
    if busy:
        return
    busy = true
    opened = not opened
    SoundManager.play("creak")
    var pivot: Node3D = get_meta("door_pivot")
    var tween := create_tween()
    tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    tween.tween_property(pivot, "rotation:y", deg_to_rad(90.0 if opened else 0.0), 0.75)
    tween.finished.connect(func(): busy = false)
