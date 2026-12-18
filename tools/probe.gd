extends SceneTree
func _initialize():
	var s = load("res://scripts/hud.gd")
	print("LOADED=", s != null)
	quit()
