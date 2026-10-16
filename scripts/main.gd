extends Node
## Root scene: swaps between the family home and the dive.

const HOME := preload("res://scenes/home.tscn")
const DIVE := preload("res://scenes/dive.tscn")

var _current: Node


func _ready() -> void:
	add_child(preload("res://scripts/ui/analytics_overlay.gd").new())
	if Game.progress.dive is Dictionary:
		go_dive()
	else:
		go_home()


func go_home() -> void:
	_swap(HOME.instantiate())
	_current.dive_requested.connect(go_dive)


func go_dive() -> void:
	_swap(DIVE.instantiate())
	_current.finished.connect(go_home)


func _swap(next: Node) -> void:
	if _current != null:
		_current.queue_free()
	_current = next
	add_child.call_deferred(next)
