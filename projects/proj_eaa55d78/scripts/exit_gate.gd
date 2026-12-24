extends StaticBody3D

var unlocked := false

func interact(_player: Node3D) -> void:
    var world := get_tree().get_first_node_in_group("world_controller")
    if world and world.inventory.get("master_key", false) and world.inventory.get("crowbar", false):
        if not unlocked:
            unlocked = true
            SoundManager.play("unlock")
            var tween := create_tween()
            tween.tween_property(self, "position:y", position.y + 3.5, 1.4)
        else:
            world.win_game()
    elif world and world.inventory.get("study_key", false):
        world.show_message("The main gate needs the Master Key and Crowbar.")
    else:
        if world:
            world.show_message("Locked. Find the Study Key in the bedroom.")
