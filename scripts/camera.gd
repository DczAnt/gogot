extends Node2D

# 纯镜头：拖拽平移 + 外部 center_on 聚焦（无玩家角色）
var cam: Camera2D
var dragging := false
var last_pos := Vector2.ZERO

func _ready() -> void:
	cam = Camera2D.new()
	cam.zoom = Vector2(3.2, 3.2)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 7680
	cam.limit_bottom = 5760
	add_child(cam)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		dragging = e.pressed
		last_pos = e.position
	elif e is InputEventMouseMotion and dragging:
		var rel: Vector2 = e.position - last_pos
		last_pos = e.position
		position -= rel / cam.zoom

func center_on(p: Vector2) -> void:
	position = p