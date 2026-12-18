extends Node2D

# 换帧+随机游走羊：在 home 半径内随机走动，按方向翻转
var frames: Array = []
var idx := 0
var t := 0.0
var spr: Sprite2D
var home := Vector2.ZERO
var target := Vector2.ZERO
var speed := 24.0
var radius := 40.0
var rng := RandomNumberGenerator.new()
var idle_t := 0.0
var bounds := Rect2()  # 所在牧区范围，非空则限制游走

func set_bounds(b: Rect2) -> void:
	bounds = b
	home = b.get_center()
	target = home

func set_breed(tex: Texture2D) -> void:
	if tex != null:
		frames = [tex]
		idx = 0
		if spr != null:
			spr.texture = tex

func set_visual(sc: float, flip: bool) -> void:
	if spr != null:
		spr.scale = Vector2(sc, sc)
		spr.flip_h = flip

func _clamp_to_bounds(v: Vector2) -> Vector2:
	if bounds.size != Vector2.ZERO:
		return v.clamp(bounds.position, bounds.end)
	return v

func _ready() -> void:
	rng.seed = int(position.x * 13 + position.y * 7) & 0x7FFFFFFF
	home = position
	target = position
	spr = Sprite2D.new()
	spr.name = "Sprite"
	add_child(spr)
	for i in range(1, 5):
		frames.append(load("res://assets/anim/sheep_walk_%d.png" % i))
	if frames.size() > 0:
		spr.texture = frames[0]

func _process(delta: float) -> void:
	if frames.size() > 1:
		t += delta
		if t >= 0.2:
			t = 0.0
			idx = (idx + 1) % frames.size()
			spr.texture = frames[idx]
	# 随机游走
	if position.distance_to(target) < 2.0:
		idle_t += delta
		if idle_t > 1.5 and rng.randf() < 0.02:
			idle_t = 0.0
			target = _clamp_to_bounds(home + Vector2(rng.randf_range(-radius, radius), rng.randf_range(-radius, radius)))
	else:
		var dir := (target - position)
		if dir.length() > 1:
			dir = dir.normalized()
			position = _clamp_to_bounds(position + dir * speed * delta)
			spr.flip_h = dir.x < 0.0