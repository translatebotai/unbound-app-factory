extends Area3D

func interact(player: Node3D) -> void:
    var world := get_tree().get_first_node_in_group("world_controller")
    var item_id: String = str(get_meta("item_id"))
    if world:
        world.collect_item(item_id)
    SoundManager.play("key")
    queue_free()

func _ready() -> void:
    add_to_group("interactables")
