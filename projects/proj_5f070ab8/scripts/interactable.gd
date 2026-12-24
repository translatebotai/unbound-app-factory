extends StaticBody3D
class_name HaveliInteractable

signal used(target: HaveliInteractable, actor: Node)

@export var action_text := "Interact"
@export var item_id := ""
@export var locked := false
@export var required_item := ""
@export var one_shot := false
var consumed := false
var game: Node

func interact(actor: Node) -> void:
	if consumed and one_shot:
		return
	if locked:
		if actor.has_method("has_item") and actor.has_item(required_item):
			actor.remove_item(required_item)
			locked = false
			if game: game.show_hint("ताला खुल गया!")
		else:
			if game: game.show_hint("यहाँ सही चाबी चाहिए!")
			return
	if item_id != "":
		if game and game.has_method("give_item"):
			game.give_item(item_id)
		consumed = true
		queue_free()
		return
	used.emit(self, actor)
	if one_shot:
		consumed = true
