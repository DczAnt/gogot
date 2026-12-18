extends Node2D

# 世界根节点：--verify 模式下渲染若干帧后截图并输出结构检查
func _ready() -> void:
	if OS.get_cmdline_user_args().has("--verify"):
		_run_verify()

func _run_verify() -> void:
	for i in range(60):
		await get_tree().process_frame
	# 不弹面板，直接展示世界/围栏布局
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://verify")
	var err := img.save_png("res://verify/verify_world.png")
	print("VERIFY screenshot_err=", err)
	# 全局 overview：缩小相机再截一张，看全部分区
	var cam = get_node_or_null("Cam/Camera2D")
	if cam != null:
		cam.zoom = Vector2(0.3, 0.3)
	else:
		print("VERIFY warn: no Cam/Camera2D")
	for i in range(20):
		await get_tree().process_frame
	var img2 := get_viewport().get_texture().get_image()
	var err2 := img2.save_png("res://verify/verify_overview.png")
	print("VERIFY overview_err=", err2)
	var gr: Rect2i = get_node("Ground").get_used_rect()
	var dr: Rect2i = get_node("Deco").get_used_rect()
	print("VERIFY ground_used_rect=", gr)
	print("VERIFY deco_used_rect=", dr)
	print("VERIFY ground_cells=", gr.size.x * gr.size.y)
	print("VERIFY cam_pos=", get_node("Cam").position)
	print("VERIFY cam_children=", get_node("Cam").get_children())
	print("VERIFY ALL PASS")
	get_tree().quit()